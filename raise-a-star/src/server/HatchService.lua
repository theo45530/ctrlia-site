--!strict
-- HatchService — rolls a new Lumi: rarity (weighted, with optional luck boost),
-- species (weighted), and an independent mutation. Spends Stardust, enforces a
-- pity rule on multi-hatches, and returns the new Lumi(s) for the reveal.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local MutationConfig = require(Shared.Config.MutationConfig)
local LumiConfig = require(Shared.Config.LumiConfig)
local Remotes = require(Shared.Remotes)
local Util = require(Shared.Util)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)
local IslandService = require(Server.IslandService)

local HatchService = {}

local rng = Random.new()

-- Monetization injects luck resolver (Lucky Hatch pass) to avoid a require cycle.
local luckMultFn: ((Player) -> number)? = nil
function HatchService.setLuckResolver(fn: (Player) -> number)
	luckMultFn = fn
end

-- Build rarity weight entries, applying a luck multiplier to rare+ tiers.
local function rarityEntries(luck: number)
	local entries = {}
	for _, id in ipairs(RarityConfig.Order) do
		local tier = RarityConfig.get(id)
		local w = tier.weight
		if tier.isRarePlus and luck > 1 then
			w *= luck
		end
		table.insert(entries, { id = id, weight = w })
	end
	return entries
end

local function rollMutation(): string
	for _, id in ipairs(MutationConfig.RollOrder) do
		if id == "None" then
			return "None"
		end
		local m = MutationConfig.get(id)
		if rng:NextNumber() <= m.chance then
			return id
		end
	end
	return "None"
end

local function rollRarity(luck: number, forceRarePlus: boolean): string
	if forceRarePlus then
		-- pity: roll only among rare+ tiers
		local entries = {}
		for _, id in ipairs(RarityConfig.Order) do
			local tier = RarityConfig.get(id)
			if tier.isRarePlus then
				table.insert(entries, { id = id, weight = tier.weight * luck })
			end
		end
		return Util.weightedPick(entries, rng)
	end
	return Util.weightedPick(rarityEntries(luck), rng)
end

local function makeLumi(rarity: string): any
	local species = Util.weightedPick(LumiConfig.PickList, rng)
	local mutation = rollMutation()
	local uid = PlayerData.makeUid()
	return {
		uid = uid,
		species = species,
		rarity = rarity,
		mutation = mutation,
		stage = 1,
		growth = 0,
		born = os.time(),
	}
end

-- Hatch `count` eggs. Returns { lumis = {...}, ok = bool, reason = string? }.
function HatchService.hatch(player: Player, count: number): any
	count = math.clamp(math.floor(count or 1), 1, 10)
	local profile = PlayerData.get(player)
	if not profile then
		return { ok = false, reason = "no_profile" }
	end

	local totalCost = GameConfig.Hatch.StardustCost * count
	if profile.stardust < totalCost then
		return { ok = false, reason = "not_enough_stardust" }
	end

	local luck = luckMultFn and luckMultFn(player) or 1.0
	profile.stardust -= totalCost

	local results = {}
	local gotRarePlus = false
	for i = 1, count do
		-- pity: on the final egg of a full PityHatchCount pack with nothing rare yet, force rare+
		local forcePity = (count >= GameConfig.Hatch.PityHatchCount) and (i == count) and (not gotRarePlus)
		local rarity = rollRarity(luck, forcePity)
		if RarityConfig.get(rarity).isRarePlus then
			gotRarePlus = true
		end
		local lumi = makeLumi(rarity)
		profile.lumis[lumi.uid] = lumi
		table.insert(results, lumi)
	end

	profile.stats.hatches += count
	PlayerData.markDirty(player)

	-- sync currency + island, then return the new Lumi for the reveal
	Remotes.event("ProfileUpdated"):FireClient(player, {
		stardust = profile.stardust,
		lumis = profile.lumis,
		stats = profile.stats,
	})
	IslandService.recompute(player)

	return { ok = true, lumis = results }
end

function HatchService.start()
	Remotes.func("Hatch").OnServerInvoke = function(player, count)
		return HatchService.hatch(player, tonumber(count) or 1)
	end
end

return HatchService

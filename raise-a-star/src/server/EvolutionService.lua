--!strict
-- EvolutionService — feeding grows a Lumi; crossing a growth threshold triggers
-- an evolution and fires the Starbloom reveal (cinematic on the client, scaled by
-- rarity). Also handles equipping the active Lumi.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local LumiConfig = require(Shared.Config.LumiConfig)
local ProgressionConfig = require(Shared.Config.ProgressionConfig)
local Remotes = require(Shared.Remotes)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)
local IslandService = require(Server.IslandService)
local LumiMath = require(Server.LumiMath)
local QuestService = require(Server.QuestService)
local RateLimiter = require(Server.RateLimiter)
local BiomeService = require(Server.BiomeService)

local EvolutionService = {}

local lastFeed: { [number]: number } = {} -- userId -> os.clock, simple anti-spam

local function maxStage(): number
	return #GameConfig.Stages
end

-- Apply one or more stage advances if growth crossed the threshold(s).
-- Returns the number of evolutions performed.
local function tryEvolve(player: Player, lumi: any): number
	local evolutions = 0
	while lumi.stage < maxStage() do
		local needed = GameConfig.GrowthToNext[lumi.stage]
		if not needed or lumi.growth < needed then
			break
		end
		lumi.growth -= needed
		lumi.stage += 1
		evolutions += 1

		-- at the branch point (stage 3), lock in the divergent path from the
		-- biome the player is currently standing in (fallback: species default).
		if lumi.stage == 3 and not lumi.path then
			local biome = BiomeService.getBiome(player)
			lumi.path = LumiConfig.branchForBiome(lumi.species, biome)
				or LumiConfig.get(lumi.species).defaultBranch
		end

		local rarity = RarityConfig.get(lumi.rarity)
		-- fire the Starbloom reveal — the iconic clippable moment
		Remotes.event("StarbloomReveal"):FireClient(player, {
			uid = lumi.uid,
			species = lumi.species,
			displayName = LumiConfig.displayName(lumi.species, lumi.stage, lumi.path),
			rarity = lumi.rarity,
			mutation = lumi.mutation,
			stage = lumi.stage,
			path = lumi.path,
			tier = rarity.starbloomTier,
			colorR = rarity.color.R, colorG = rarity.color.G, colorB = rarity.color.B,
		})
	end
	return evolutions
end

function EvolutionService.feed(player: Player, uid: string): any
	local profile = PlayerData.get(player)
	if not profile then
		return { ok = false, reason = "no_profile" }
	end
	local lumi = profile.lumis[uid]
	if not lumi then
		return { ok = false, reason = "no_lumi" }
	end

	-- anti-spam cooldown
	local now = os.clock()
	if lastFeed[player.UserId] and (now - lastFeed[player.UserId]) < GameConfig.Feed.CooldownSeconds then
		return { ok = false, reason = "cooldown" }
	end
	lastFeed[player.UserId] = now

	if lumi.stage >= maxStage() then
		return { ok = false, reason = "max_stage" }
	end
	if profile.stardust < GameConfig.Feed.StardustCost then
		return { ok = false, reason = "not_enough_stardust" }
	end

	profile.stardust -= GameConfig.Feed.StardustCost
	lumi.growth += GameConfig.Feed.GrowthPerFeed

	local evolved = tryEvolve(player, lumi)
	if evolved > 0 then
		profile.stats.evolutions += evolved
		IslandService.recompute(player)
		QuestService.bump(player, "evolutions", evolved)
	end

	PlayerData.markDirty(player)
	QuestService.bump(player, "feeds", 1)
	Remotes.event("ProfileUpdated"):FireClient(player, {
		stardust = profile.stardust,
		lumis = profile.lumis,
		stats = profile.stats,
	})
	return { ok = true, evolved = evolved }
end

-- Recycle a Lumi into Stardust. Can't release your last Lumi or the equipped one
-- (unequip first) so the player is never left with nothing.
function EvolutionService.release(player: Player, uid: string): any
	local profile = PlayerData.get(player)
	if not profile then return { ok = false } end
	local lumi = profile.lumis[uid]
	if not lumi then return { ok = false, reason = "no_lumi" } end
	if uid == profile.equipped then return { ok = false, reason = "equipped" } end

	local n = 0
	for _ in pairs(profile.lumis) do n += 1 end
	if n <= 1 then return { ok = false, reason = "last_lumi" } end

	local refund = math.floor(ProgressionConfig.Release.BasePerRadiance * LumiMath.radiance(lumi))
	profile.lumis[uid] = nil
	profile.stardust += refund
	PlayerData.markDirty(player)
	Remotes.event("ProfileUpdated"):FireClient(player, {
		stardust = profile.stardust,
		lumis = profile.lumis,
	})
	Remotes.event("Toast"):FireClient(player, { text = ("♻️ Released for %d ✨"):format(refund) })
	IslandService.recompute(player)
	return { ok = true, refund = refund }
end

function EvolutionService.equip(player: Player, uid: string): any
	local profile = PlayerData.get(player)
	if not profile then
		return { ok = false }
	end
	if not profile.lumis[uid] then
		return { ok = false }
	end
	profile.equipped = uid
	PlayerData.markDirty(player)
	Remotes.event("ProfileUpdated"):FireClient(player, { equipped = uid })
	return { ok = true }
end

function EvolutionService.start()
	Remotes.func("FeedLumi").OnServerInvoke = function(player, uid)
		return EvolutionService.feed(player, tostring(uid))
	end
	Remotes.func("EquipLumi").OnServerInvoke = function(player, uid)
		return EvolutionService.equip(player, tostring(uid))
	end
	Remotes.func("ReleaseLumi").OnServerInvoke = function(player, uid)
		return EvolutionService.release(player, tostring(uid))
	end
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		lastFeed[player.UserId] = nil
	end)
end

return EvolutionService

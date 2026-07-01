--!strict
-- AscendService — prestige, reimagined as "enshrine". A Star-stage Lumi can be
-- immortalized into your Night Sky for a PERMANENT account-wide Stardust
-- multiplier. You don't lose the Lumi to a reset — you turn it into a star and a
-- flex. The multiplier scales with the Lumi's rarity radiance.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProgressionConfig = require(Shared.Config.ProgressionConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local LumiConfig = require(Shared.Config.LumiConfig)
local Remotes = require(Shared.Remotes)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)
local LumiMath = require(Server.LumiMath)
local IslandService = require(Server.IslandService)

local AscendService = {}

function AscendService.multiplier(player: Player): number
	local profile = PlayerData.get(player)
	return profile and profile.ascend.multiplier or 1.0
end

local function recomputeMultiplier(profile: any)
	local cfg = ProgressionConfig.Ascend
	local m = 1.0
	for _, star in ipairs(profile.ascend.stars) do
		m += cfg.BaseMultPerStar + (star.radiance or 0) * cfg.MultPerRadiance
	end
	profile.ascend.multiplier = m
end

function AscendService.ascend(player: Player, uid: string): any
	local profile = PlayerData.get(player)
	if not profile then return { ok = false } end
	local lumi = profile.lumis[uid]
	if not lumi then return { ok = false, reason = "no_lumi" } end
	if lumi.stage < ProgressionConfig.Ascend.RequireStage then
		return { ok = false, reason = "not_max_stage" }
	end

	local rarity = RarityConfig.get(lumi.rarity)
	local radiance = LumiMath.radiance(lumi)

	-- enshrine: record the star, remove the living Lumi
	table.insert(profile.ascend.stars, {
		species = lumi.species,
		rarity = lumi.rarity,
		mutation = lumi.mutation,
		radiance = radiance,
		name = LumiConfig.displayName(lumi.species, lumi.stage, lumi.path),
		at = os.time(),
	})
	profile.ascend.count += 1
	profile.lumis[uid] = nil
	if profile.equipped == uid then
		-- re-equip any remaining Lumi
		profile.equipped = next(profile.lumis)
	end
	recomputeMultiplier(profile)
	PlayerData.markDirty(player)

	-- reveal cinematic + resync
	Remotes.event("AscendReveal"):FireClient(player, {
		name = LumiConfig.displayName(lumi.species, lumi.stage, lumi.path),
		rarity = lumi.rarity,
		colorR = rarity.color.R, colorG = rarity.color.G, colorB = rarity.color.B,
		multiplier = profile.ascend.multiplier,
		starCount = profile.ascend.count,
	})
	Remotes.event("ProfileUpdated"):FireClient(player, {
		lumis = profile.lumis,
		equipped = profile.equipped,
		ascend = profile.ascend,
	})
	IslandService.recompute(player)
	return { ok = true, multiplier = profile.ascend.multiplier }
end

function AscendService.start()
	Remotes.func("AscendLumi").OnServerInvoke = function(player, uid)
		return AscendService.ascend(player, tostring(uid))
	end
end

return AscendService

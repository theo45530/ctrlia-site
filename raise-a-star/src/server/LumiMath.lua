--!strict
-- LumiMath — pure functions that turn a Lumi's (rarity, mutation, stage) into
-- numbers the game uses: Light Tide contribution and island radiance.
-- Kept separate so both StardustService and IslandService share one source of truth.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local MutationConfig = require(Shared.Config.MutationConfig)
local LumiConfig = require(Shared.Config.LumiConfig)

local LumiMath = {}

type LumiLike = { rarity: string, mutation: string, stage: number, species: string?, path: string? }

-- Stardust/sec a single Lumi contributes (before account-wide multipliers).
function LumiMath.tideContribution(lumi: LumiLike): number
	local rarity = RarityConfig.get(lumi.rarity)
	local mutation = MutationConfig.get(lumi.mutation)
	local stageMult = GameConfig.StageTideMultiplier[math.clamp(lumi.stage, 1, 4)]
	local branchBonus = lumi.species and LumiConfig.tideBonus(lumi.species, lumi.stage, lumi.path) or 1.0
	return GameConfig.LightTide.BasePerSecond
		* rarity.tideMultiplier
		* mutation.tideMultiplier
		* stageMult
		* branchBonus
end

-- Radiance score a single Lumi adds to the island.
function LumiMath.radiance(lumi: LumiLike): number
	local rarity = RarityConfig.get(lumi.rarity)
	return rarity.radianceWeight * lumi.stage
end

-- Total Stardust/sec from a player's whole collection.
function LumiMath.totalTide(lumis: { [string]: LumiLike }): number
	local sum = 0
	for _, l in pairs(lumis) do
		sum += LumiMath.tideContribution(l)
	end
	return sum
end

-- Island visual tier (0..N) from the player's BEST single Lumi radiance.
-- "Best Lumi reshapes the world" (GDD) — your rarest/most-evolved drives the look.
function LumiMath.islandTier(lumis: { [string]: LumiLike }): number
	local best = 0
	for _, l in pairs(lumis) do
		local r = LumiMath.radiance(l)
		if r > best then
			best = r
		end
	end
	local tier = 0
	for i, threshold in ipairs(GameConfig.Island.TierThresholds) do
		if best >= threshold then
			tier = i - 1
		end
	end
	return tier
end

return LumiMath

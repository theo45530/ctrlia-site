--!strict
-- GameConfig — global tunables for the core loop.
-- Tweak everything here first; the services read from this module.

local GameConfig = {}

-- ───────────────────────────────────────────────
-- LIGHT TIDE (idle / offline Stardust generation)
-- ───────────────────────────────────────────────
GameConfig.LightTide = {
	BasePerSecond = 0.75,       -- base Stardust/sec with one Spark-stage common Lumi
	OfflineCapSeconds = 8 * 60 * 60, -- offline accrual capped at 8h (GDD)
	OfflineEfficiency = 0.75,   -- offline tide at 75% of online — keeps the idle hook
	                            -- strong while still rewarding active play (knob).
	TickSeconds = 1.0,          -- server accrual tick
}

-- ───────────────────────────────────────────────
-- GROWTH / EVOLUTION
-- Stages: 1 Spark → 2 Glow → 3 Radiant → 4 Star
-- Growth is gained by feeding; each stage needs a cumulative threshold.
-- ───────────────────────────────────────────────
GameConfig.Stages = { "Spark", "Glow", "Radiant", "Star" }

-- Growth required to advance FROM a given stage TO the next.
-- Index 1 = Spark→Glow, 2 = Glow→Radiant, 3 = Radiant→Star. Star is max.
-- With Feed = +20 growth / 25 Stardust: 6 / 18 / 45 feeds  =  150 / 450 / 1125 ✨.
GameConfig.GrowthToNext = { 120, 360, 900 }

-- Stardust multiplier a Lumi contributes to Light Tide per stage.
-- Steeper than linear so evolving is always the biggest lever on income.
GameConfig.StageTideMultiplier = { 1.0, 1.8, 3.2, 6.0 }

-- ───────────────────────────────────────────────
-- FEEDING
-- ───────────────────────────────────────────────
GameConfig.Feed = {
	StardustCost = 25,   -- cost per feed
	GrowthPerFeed = 20,  -- growth granted per feed
	CooldownSeconds = 0.5,
}

-- ───────────────────────────────────────────────
-- HATCHING
-- ───────────────────────────────────────────────
GameConfig.Hatch = {
	StardustCost = 150,        -- cost of a basic Dream Egg in Stardust
	IncubationSeconds = 3,     -- basic incubation (Instant Grow / Triple Hatch shorten this later)
	PityHatchCount = 10,       -- a 10-pack guarantees at least one Rare+ (anti-frustration)
}

-- ───────────────────────────────────────────────
-- ISLAND RADIANCE
-- Drives how transformed the player's island looks. Tiers 0..N.
-- Computed from the player's best Lumi (stage * rarity weight).
-- ───────────────────────────────────────────────
GameConfig.Island = {
	-- radiance score thresholds → visual tier
	TierThresholds = { 0, 5, 12, 25, 45, 80 },
}

-- ───────────────────────────────────────────────
-- SAVING
-- ───────────────────────────────────────────────
GameConfig.Save = {
	AutosaveSeconds = 60,
	DataStoreName = "RaiseAStar_Profiles_v1",
	KeyPrefix = "player_",
}

return GameConfig

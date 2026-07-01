--!strict
-- ProgressionConfig — Dawn Gift (daily), Daily Dreams (quests), Ascend (prestige),
-- release values, and redeem codes. All server-validated.

local ProgressionConfig = {}

-- ───────────────────────────────────────────────
-- DAWN GIFT (daily login). Streak SOFTENS on a miss (GDD: no toxic nuke).
-- ───────────────────────────────────────────────
ProgressionConfig.DawnGift = {
	-- escalating 7-day cycle, then it loops on the last tier
	Rewards = {
		{ stardust = 250 },
		{ stardust = 400 },
		{ stardust = 600 },
		{ stardust = 900, luckBoostMins = 15 },
		{ stardust = 1300 },
		{ stardust = 1800 },
		{ stardust = 3000, premiumEgg = 1 }, -- day 7 payoff
	},
	-- on a missed day the streak drops by this many days instead of resetting to 0
	MissSoftenDrop = 2,
	StreakStarEvery = 7, -- cosmetic streak milestone cadence
}

-- ───────────────────────────────────────────────
-- DAILY DREAMS (3 quests/day). Progress is visible (no pure-RNG frustration).
-- Pool is sampled each day; each quest grants Stardust + a progress token.
-- ───────────────────────────────────────────────
ProgressionConfig.QuestCount = 3
ProgressionConfig.QuestPool = {
	{ id = "hatch3",   text = "Hatch 3 Dream Eggs",        metric = "hatches",    goal = 3,  stardust = 300, tokens = 1 },
	{ id = "feed10",   text = "Feed your Lumi 10 times",   metric = "feeds",      goal = 10, stardust = 250, tokens = 1 },
	{ id = "collect5", text = "Collect the Light Tide 5×", metric = "collects",   goal = 5,  stardust = 200, tokens = 1 },
	{ id = "evolve1",  text = "Evolve a Lumi once",        metric = "evolutions", goal = 1,  stardust = 400, tokens = 2 },
	{ id = "rare1",    text = "Hatch a Rare or better",    metric = "rareHatches",goal = 1,  stardust = 500, tokens = 2 },
}
-- what tokens buy: a weekly limited cosmetic track (guaranteed progress)
ProgressionConfig.TokenReward = { at = 15, cosmetic = "DreamweaverTrail" }

-- ───────────────────────────────────────────────
-- ASCEND (prestige). Enshrine a maxed (Star-stage) Lumi into your Night Sky for
-- a PERMANENT account-wide Stardust multiplier. You immortalize, you don't lose.
-- ───────────────────────────────────────────────
ProgressionConfig.Ascend = {
	RequireStage = 4, -- must be Star stage
	-- multiplier added per enshrined Lumi, weighted by its rarity radiance
	MultPerRadiance = 0.01,  -- e.g. radiance 32 (Secret Star) => +0.32x
	BaseMultPerStar = 0.05,  -- flat bonus per enshrined star
}

-- ───────────────────────────────────────────────
-- RELEASE (recycle a Lumi you don't want into Stardust).
-- ───────────────────────────────────────────────
ProgressionConfig.Release = {
	-- refund = base * rarityRadiance * stage
	BasePerRadiance = 15,
}

-- ───────────────────────────────────────────────
-- REDEEM CODES (launch/marketing). Add/rotate freely; server validates + dedupes.
-- ───────────────────────────────────────────────
ProgressionConfig.Codes = {
	STARFALL     = { stardust = 1000 },
	WELCOME      = { stardust = 500 },
	TWINKLE      = { stardust = 250, luckBoostMins = 10 },
	LUMICA1M     = { stardust = 2000, premiumEgg = 1 }, -- e.g. "1M visits" code
}

return ProgressionConfig

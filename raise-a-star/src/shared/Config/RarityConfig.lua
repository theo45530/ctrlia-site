--!strict
-- RarityConfig — rarity tiers, hatch weights, glow colors, Starbloom intensity.
-- Glow color codes rarity (GDD): white/blue common → purple rare → gold epic → rainbow/galaxy secret.

export type Rarity = {
	id: string,
	name: string,
	weight: number,        -- relative hatch weight (higher = more common)
	color: Color3,         -- signature glow color
	tideMultiplier: number, -- Stardust contribution multiplier
	radianceWeight: number, -- how much island radiance this rarity adds
	starbloomTier: number,  -- 1..5, drives reveal cinematic + stinger scale
	isRarePlus: boolean,    -- counts toward pity
}

local RarityConfig = {}

-- Ordered from most common to rarest. `weight` only matters relative to others.
RarityConfig.Order = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Secret" }

RarityConfig.Tiers = {
	Common = {
		id = "Common", name = "Common",
		weight = 1000, color = Color3.fromRGB(210, 235, 255),
		tideMultiplier = 1.0, radianceWeight = 1, starbloomTier = 1, isRarePlus = false,
	},
	Uncommon = {
		id = "Uncommon", name = "Uncommon",
		weight = 420, color = Color3.fromRGB(120, 230, 180),
		tideMultiplier = 1.4, radianceWeight = 2, starbloomTier = 1, isRarePlus = false,
	},
	Rare = {
		id = "Rare", name = "Rare",
		weight = 120, color = Color3.fromRGB(170, 120, 255),
		tideMultiplier = 2.2, radianceWeight = 4, starbloomTier = 2, isRarePlus = true,
	},
	Epic = {
		id = "Epic", name = "Epic",
		weight = 32, color = Color3.fromRGB(255, 200, 80),
		tideMultiplier = 3.6, radianceWeight = 8, starbloomTier = 3, isRarePlus = true,
	},
	Legendary = {
		id = "Legendary", name = "Legendary",
		weight = 7, color = Color3.fromRGB(255, 120, 160),
		tideMultiplier = 6.0, radianceWeight = 16, starbloomTier = 4, isRarePlus = true,
	},
	Secret = {
		id = "Secret", name = "Secret",
		weight = 1, color = Color3.fromRGB(120, 255, 255), -- shimmer handled client-side (rainbow/galaxy)
		tideMultiplier = 10.0, radianceWeight = 32, starbloomTier = 5, isRarePlus = true,
	},
}

function RarityConfig.get(id: string): Rarity
	local tier = RarityConfig.Tiers[id]
	assert(tier, "Unknown rarity id: " .. tostring(id))
	return tier
end

return RarityConfig

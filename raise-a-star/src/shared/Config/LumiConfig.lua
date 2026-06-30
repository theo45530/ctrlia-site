--!strict
-- LumiConfig — the Lumi species. Each species can roll at any rarity.
-- For the MVP we ship a small roster; add species here as you expand biomes.
-- `evolutions` are the per-stage display names (Spark→Glow→Radiant→Star) used by the UI.

export type Species = {
	id: string,
	name: string,        -- fun-to-say base name (GDD)
	biome: string,       -- where it's themed; used later for divergent paths
	evolutions: { string }, -- 4 stage names
	-- relative chance for this species to be the one hatched (within a rarity)
	pickWeight: number,
}

local LumiConfig = {}

LumiConfig.Species = {
	Twinkle = {
		id = "Twinkle", name = "Twinkle", biome = "DawnMeadow",
		evolutions = { "Twinkle", "Twinkleling", "Twinklora", "Twinklestar" },
		pickWeight = 100,
	},
	Pebbleglow = {
		id = "Pebbleglow", name = "Pebbleglow", biome = "DawnMeadow",
		evolutions = { "Pebbleglow", "Pebblelume", "Pebblara", "Pebblestar" },
		pickWeight = 80,
	},
	Frostwisp = {
		id = "Frostwisp", name = "Frostwisp", biome = "AuroraTundra",
		evolutions = { "Frostwisp", "Frostglow", "Glacira", "Auroris" },
		pickWeight = 55,
	},
	Deepling = {
		id = "Deepling", name = "Deepling", biome = "TheDeep",
		evolutions = { "Deepling", "Glowling", "Abyssa", "Spectross" },
		pickWeight = 45,
	},
	Cottoncloud = {
		id = "Cottoncloud", name = "Cottoncloud", biome = "CandyNebula",
		evolutions = { "Cottoncloud", "Sugarpuff", "Prismara", "Nebustar" },
		pickWeight = 35,
	},
	Emberkit = {
		id = "Emberkit", name = "Emberkit", biome = "EmberfallCanyon",
		evolutions = { "Emberkit", "Cinderglow", "Pyrara", "Eclipsis" },
		pickWeight = 25,
	},
}

LumiConfig.StarterSpecies = "Twinkle"

LumiConfig.PickList = {} -- flattened for weighted pick
for id, s in pairs(LumiConfig.Species) do
	table.insert(LumiConfig.PickList, { id = id, weight = s.pickWeight })
end

function LumiConfig.get(id: string): Species
	local s = LumiConfig.Species[id]
	assert(s, "Unknown species id: " .. tostring(id))
	return s
end

-- Display name for a Lumi at a given stage (1..4)
function LumiConfig.displayName(speciesId: string, stage: number): string
	local s = LumiConfig.get(speciesId)
	return s.evolutions[math.clamp(stage, 1, #s.evolutions)]
end

return LumiConfig

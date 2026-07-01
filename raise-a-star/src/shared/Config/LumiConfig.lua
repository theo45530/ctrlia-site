--!strict
-- LumiConfig — the Lumi species + their DIVERGENT evolution trees.
--   Stages 1–2 (Spark→Glow) are a shared line.
--   At stage 3 the Lumi BRANCHES: which path it takes depends on the biome the
--   player is standing in when it evolves (LumiConfig.branchForBiome), falling
--   back to the species' default branch. Each branch has its own stage-3/4 names
--   and a small tide bonus — so where you raise a Lumi changes what it becomes.

export type Branch = {
	id: string,
	biome: string,       -- biome that steers a Lumi onto this path
	stages: { [number]: string }, -- stage 3 & 4 display names
	tideBonus: number,   -- multiplier applied at stage >= 3 on this path
}

export type Species = {
	id: string,
	name: string,
	biome: string,           -- origin biome
	line: { string },        -- stage 1 & 2 names (shared)
	branches: { [string]: Branch },
	defaultBranch: string,
	pickWeight: number,
}

local LumiConfig = {}

LumiConfig.Species = {
	Twinkle = {
		id = "Twinkle", name = "Twinkle", biome = "DawnMeadow",
		line = { "Twinkle", "Twinkleling" },
		branches = {
			Radiant = { id = "Radiant", biome = "DawnMeadow", stages = { [3] = "Twinklora", [4] = "Twinklestar" }, tideBonus = 1.0 },
			Prism   = { id = "Prism",   biome = "CandyNebula", stages = { [3] = "Twinkleprism", [4] = "Prismstar" }, tideBonus = 1.12 },
		},
		defaultBranch = "Radiant", pickWeight = 100,
	},
	Pebbleglow = {
		id = "Pebbleglow", name = "Pebbleglow", biome = "DawnMeadow",
		line = { "Pebbleglow", "Pebblelume" },
		branches = {
			Terra = { id = "Terra", biome = "DawnMeadow", stages = { [3] = "Pebblora", [4] = "Pebblestar" }, tideBonus = 1.0 },
			Ember = { id = "Ember", biome = "EmberfallCanyon", stages = { [3] = "Pebblember", [4] = "Emberstone" }, tideBonus = 1.12 },
		},
		defaultBranch = "Terra", pickWeight = 80,
	},
	Frostwisp = {
		id = "Frostwisp", name = "Frostwisp", biome = "AuroraTundra",
		line = { "Frostwisp", "Frostglow" },
		branches = {
			Glacial  = { id = "Glacial",  biome = "AuroraTundra", stages = { [3] = "Glacira", [4] = "Auroris" }, tideBonus = 1.15 },
			Spectral = { id = "Spectral", biome = "TheDeep", stages = { [3] = "Frostshade", [4] = "Spectrifrost" }, tideBonus = 1.15 },
		},
		defaultBranch = "Glacial", pickWeight = 55,
	},
	Deepling = {
		id = "Deepling", name = "Deepling", biome = "TheDeep",
		line = { "Deepling", "Glowling" },
		branches = {
			Abyssal = { id = "Abyssal", biome = "TheDeep", stages = { [3] = "Abyssa", [4] = "Spectross" }, tideBonus = 1.18 },
			Sugar   = { id = "Sugar",   biome = "CandyNebula", stages = { [3] = "Sugarling", [4] = "Nebustar" }, tideBonus = 1.1 },
		},
		defaultBranch = "Abyssal", pickWeight = 45,
	},
	Cottoncloud = {
		id = "Cottoncloud", name = "Cottoncloud", biome = "CandyNebula",
		line = { "Cottoncloud", "Sugarpuff" },
		branches = {
			Prism = { id = "Prism", biome = "CandyNebula", stages = { [3] = "Prismara", [4] = "Nebustar" }, tideBonus = 1.12 },
			Frost = { id = "Frost", biome = "AuroraTundra", stages = { [3] = "Frostpuff", [4] = "Glacloud" }, tideBonus = 1.15 },
		},
		defaultBranch = "Prism", pickWeight = 35,
	},
	Emberkit = {
		id = "Emberkit", name = "Emberkit", biome = "EmberfallCanyon",
		line = { "Emberkit", "Cinderglow" },
		branches = {
			Ember   = { id = "Ember",   biome = "EmberfallCanyon", stages = { [3] = "Pyrara", [4] = "Emberstar" }, tideBonus = 1.2 },
			Eclipse = { id = "Eclipse", biome = "Dreamrift", stages = { [3] = "Umbrakit", [4] = "Eclipsis" }, tideBonus = 1.3 },
		},
		defaultBranch = "Ember", pickWeight = 25,
	},
	Mistling = {
		id = "Mistling", name = "Mistling", biome = "AuroraTundra",
		line = { "Mistling", "Mistglow" },
		branches = {
			Glacial = { id = "Glacial", biome = "AuroraTundra", stages = { [3] = "Mistira", [4] = "Auromyst" }, tideBonus = 1.15 },
			Abyssal = { id = "Abyssal", biome = "TheDeep", stages = { [3] = "Mistshade", [4] = "Deepmyst" }, tideBonus = 1.18 },
		},
		defaultBranch = "Glacial", pickWeight = 30,
	},
	Glimmerfin = {
		id = "Glimmerfin", name = "Glimmerfin", biome = "TheDeep",
		line = { "Glimmerfin", "Glimmerglow" },
		branches = {
			Abyssal = { id = "Abyssal", biome = "TheDeep", stages = { [3] = "Glimmera", [4] = "Abyssfin" }, tideBonus = 1.18 },
			Prism   = { id = "Prism",   biome = "CandyNebula", stages = { [3] = "Glimprism", [4] = "Prismfin" }, tideBonus = 1.12 },
		},
		defaultBranch = "Abyssal", pickWeight = 20,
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

-- The branch a Lumi is on (defaulting when path unset / invalid).
function LumiConfig.branch(speciesId: string, path: string?): Branch
	local s = LumiConfig.get(speciesId)
	local b = (path and s.branches[path]) or s.branches[s.defaultBranch]
	return b
end

-- Which path a biome steers this species onto (nil if the biome has no branch).
function LumiConfig.branchForBiome(speciesId: string, biomeId: string): string?
	local s = LumiConfig.get(speciesId)
	for pathId, b in pairs(s.branches) do
		if b.biome == biomeId then
			return pathId
		end
	end
	return nil
end

-- Display name for a Lumi at a given stage (1..4) on a given path.
function LumiConfig.displayName(speciesId: string, stage: number, path: string?): string
	local s = LumiConfig.get(speciesId)
	stage = math.clamp(stage, 1, 4)
	if stage <= 2 then
		return s.line[stage]
	end
	return LumiConfig.branch(speciesId, path).stages[stage]
end

-- Tide bonus from the chosen branch (only applies once branched, stage >= 3).
function LumiConfig.tideBonus(speciesId: string, stage: number, path: string?): number
	if stage < 3 then
		return 1.0
	end
	return LumiConfig.branch(speciesId, path).tideBonus
end

return LumiConfig

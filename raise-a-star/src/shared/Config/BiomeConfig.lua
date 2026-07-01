--!strict
-- BiomeConfig — the biomes of Lumica. Each has a mood + accent, and (crucially)
-- an evolution affinity: evolving a Lumi WHILE standing in a biome steers it down
-- that biome's divergent path (see LumiConfig branches). This is the theorycraft
-- hook — players discover "evolve X in the Deep to get the Abyssal form".

local BiomeConfig = {}

BiomeConfig.Order = {
	"DawnMeadow", "AuroraTundra", "TheDeep", "CandyNebula", "EmberfallCanyon", "Dreamrift",
}

BiomeConfig.Biomes = {
	DawnMeadow = {
		id = "DawnMeadow", name = "Dawn Meadow", tag = "🌅 Dawn Meadow",
		accent = Color3.fromRGB(255, 210, 130), ground = Color3.fromRGB(90, 78, 130),
	},
	AuroraTundra = {
		id = "AuroraTundra", name = "Aurora Tundra", tag = "❄️ Aurora Tundra",
		accent = Color3.fromRGB(150, 220, 255), ground = Color3.fromRGB(70, 90, 130),
	},
	TheDeep = {
		id = "TheDeep", name = "The Deep", tag = "🌊 The Deep",
		accent = Color3.fromRGB(120, 255, 220), ground = Color3.fromRGB(40, 60, 90),
	},
	CandyNebula = {
		id = "CandyNebula", name = "Candy Nebula", tag = "🍬 Candy Nebula",
		accent = Color3.fromRGB(255, 160, 220), ground = Color3.fromRGB(110, 70, 120),
	},
	EmberfallCanyon = {
		id = "EmberfallCanyon", name = "Emberfall Canyon", tag = "🔥 Emberfall Canyon",
		accent = Color3.fromRGB(255, 140, 90), ground = Color3.fromRGB(110, 60, 60),
	},
	Dreamrift = {
		id = "Dreamrift", name = "The Dreamrift", tag = "🌀 The Dreamrift",
		accent = Color3.fromRGB(190, 130, 255), ground = Color3.fromRGB(30, 24, 54),
	},
}

BiomeConfig.Default = "DawnMeadow"

function BiomeConfig.get(id: string): any
	return BiomeConfig.Biomes[id] or BiomeConfig.Biomes[BiomeConfig.Default]
end

return BiomeConfig

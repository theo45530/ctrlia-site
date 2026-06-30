--!strict
-- MutationConfig — optional mutation rolled on hatch, independent of rarity.
-- Mutations stack a multiplier and a visual flair. Odds are transparent (GDD: show odds).

export type Mutation = {
	id: string,
	name: string,
	chance: number,        -- probability 0..1, rolled independently after rarity
	tideMultiplier: number,
	tint: Color3?,
}

local MutationConfig = {}

-- Rolled in order; first hit wins (rarest checked first so it isn't masked).
MutationConfig.RollOrder = { "Galaxy", "Glitched", "Golden", "Frost", "None" }

MutationConfig.Mutations = {
	None    = { id = "None",    name = "",         chance = 1.00, tideMultiplier = 1.0, tint = nil },
	Frost   = { id = "Frost",   name = "Frost",    chance = 0.08, tideMultiplier = 1.5, tint = Color3.fromRGB(160, 220, 255) },
	Golden  = { id = "Golden",  name = "Golden",   chance = 0.03, tideMultiplier = 2.0, tint = Color3.fromRGB(255, 215, 90) },
	Glitched= { id = "Glitched",name = "Glitched", chance = 0.008, tideMultiplier = 3.0, tint = Color3.fromRGB(120, 255, 200) },
	Galaxy  = { id = "Galaxy",  name = "Galaxy",   chance = 0.002, tideMultiplier = 5.0, tint = Color3.fromRGB(180, 120, 255) },
}

function MutationConfig.get(id: string): Mutation
	return MutationConfig.Mutations[id] or MutationConfig.Mutations.None
end

return MutationConfig

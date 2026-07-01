--!strict
-- BiomeService — tracks which biome each player is currently in (set by walking
-- onto a biome zone in the world). EvolutionService reads this to steer divergent
-- evolutions. Purely session state; defaults to Dawn Meadow.

local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BiomeConfig = require(Shared.Config.BiomeConfig)
local Remotes = require(Shared.Remotes)

local BiomeService = {}

local current: { [number]: string } = {}

function BiomeService.getBiome(player: Player): string
	return current[player.UserId] or BiomeConfig.Default
end

function BiomeService.setBiome(player: Player, biomeId: string)
	if not BiomeConfig.Biomes[biomeId] then
		return
	end
	if current[player.UserId] == biomeId then
		return
	end
	current[player.UserId] = biomeId
	local biome = BiomeConfig.get(biomeId)
	Remotes.event("ProfileUpdated"):FireClient(player, { biome = biomeId })
	Remotes.event("Toast"):FireClient(player, {
		text = ("📍 Entered %s — evolve here for its path"):format(biome.name),
	})
end

-- Called by WorldBuilder when a player touches a biome zone.
function BiomeService.registerZone(zone: BasePart, biomeId: string)
	zone.Touched:Connect(function(hit)
		local character = hit.Parent
		local player = character and Players:GetPlayerFromCharacter(character)
		if player then
			BiomeService.setBiome(player, biomeId)
		end
	end)
end

function BiomeService.start()
	Players.PlayerRemoving:Connect(function(player)
		current[player.UserId] = nil
	end)
end

return BiomeService

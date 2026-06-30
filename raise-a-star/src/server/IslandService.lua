--!strict
-- IslandService — computes the player's island visual tier from their collection
-- and tells the client when it changes. The MVP keeps the *visual* on the client
-- (lighting/flora swap by tier); the server is the authority on which tier.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)
local LumiMath = require(Server.LumiMath)

local IslandService = {}

-- Recompute tier; fire to client only if it changed (so an evolution that bumps
-- the island reads as a real transformation moment).
function IslandService.recompute(player: Player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local tier = LumiMath.islandTier(profile.lumis)
	if tier ~= profile.islandTier then
		local up = tier > profile.islandTier
		profile.islandTier = tier
		PlayerData.markDirty(player)
		Remotes.event("IslandTier"):FireClient(player, { tier = tier, leveledUp = up })
	end
end

-- Push the current tier without requiring a change (used on join).
function IslandService.push(player: Player)
	local profile = PlayerData.get(player)
	if profile then
		Remotes.event("IslandTier"):FireClient(player, { tier = profile.islandTier, leveledUp = false })
	end
end

return IslandService

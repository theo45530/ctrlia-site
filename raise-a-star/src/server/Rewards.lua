--!strict
-- Rewards — single place that applies a reward table to a player. Used by Dawn
-- Gift, Daily Dreams, and redeem codes so grants stay consistent everywhere.
-- Reward shape: { stardust?, luckBoostMins?, stardustBoostMins?, premiumEgg?, cosmetic? }

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)
local StardustService = require(Server.StardustService)
local Boosts = require(Server.Boosts)

local Rewards = {}

-- Applies `reward`, syncs the player, returns a human-readable summary string.
function Rewards.apply(player: Player, reward: any): string
	local profile = PlayerData.get(player)
	if not profile then
		return ""
	end
	local parts = {}

	if reward.stardust and reward.stardust > 0 then
		profile.stardust += reward.stardust
		table.insert(parts, ("✨ %d Stardust"):format(reward.stardust))
	end
	if reward.luckBoostMins and reward.luckBoostMins > 0 then
		Boosts.grantLuck(player, 2.0, reward.luckBoostMins)
		table.insert(parts, ("🍀 x2 Luck (%dm)"):format(reward.luckBoostMins))
	end
	if reward.stardustBoostMins and reward.stardustBoostMins > 0 then
		Boosts.grantStardust(player, 2.0, reward.stardustBoostMins)
		table.insert(parts, ("🌊 x2 Stardust (%dm)"):format(reward.stardustBoostMins))
	end
	if reward.premiumEgg and reward.premiumEgg > 0 then
		profile.pendingEggs += reward.premiumEgg
		table.insert(parts, ("🥚 %d Premium Egg"):format(reward.premiumEgg))
	end
	if reward.cosmetic then
		profile.cosmetics[reward.cosmetic] = true
		table.insert(parts, ("🎀 %s"):format(tostring(reward.cosmetic)))
	end

	PlayerData.markDirty(player)
	StardustService.sync(player)
	Remotes.event("ProfileUpdated"):FireClient(player, {
		stardust = profile.stardust,
		pendingEggs = profile.pendingEggs,
		cosmetics = profile.cosmetics,
	})

	return table.concat(parts, "  ")
end

return Rewards

--!strict
-- CodeService — redeem codes (launch/marketing). Server validates, dedupes per
-- player, and applies the reward. Codes are case-insensitive.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProgressionConfig = require(Shared.Config.ProgressionConfig)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)
local Rewards = require(Server.Rewards)
local RateLimiter = require(Server.RateLimiter)

local CodeService = {}

function CodeService.redeem(player: Player, rawCode: string): any
	if not RateLimiter.check(player, "redeem", 5, 20) then
		return { ok = false, reason = "slow_down" }
	end
	local profile = PlayerData.get(player)
	if not profile then return { ok = false } end

	local code = string.upper(string.gsub(tostring(rawCode), "%s", ""))
	local reward = ProgressionConfig.Codes[code]
	if not reward then
		return { ok = false, reason = "invalid" }
	end
	if profile.redeemedCodes[code] then
		return { ok = false, reason = "used" }
	end

	profile.redeemedCodes[code] = true
	local summary = Rewards.apply(player, reward)
	PlayerData.markDirty(player)
	return { ok = true, reward = summary }
end

function CodeService.start()
	require(Shared.Remotes).func("RedeemCode").OnServerInvoke = function(player, code)
		return CodeService.redeem(player, tostring(code))
	end
end

return CodeService

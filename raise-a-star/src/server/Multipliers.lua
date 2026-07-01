--!strict
-- Multipliers — the single source of truth for a player's effective multipliers.
-- Combines game passes, Ascend prestige, temporary boosts, and active events.
-- StardustService and HatchService receive these via injection (no require cycle).

local Server = script.Parent
local MonetizationService = require(Server.MonetizationService)
local AscendService = require(Server.AscendService)
local Boosts = require(Server.Boosts)
local EventService = require(Server.EventService)

local Multipliers = {}

function Multipliers.stardust(player: Player): number
	return MonetizationService.stardustMult(player)
		* AscendService.multiplier(player)
		* Boosts.stardust(player)
		* EventService.stardustMult()
end

function Multipliers.luck(player: Player): number
	return MonetizationService.luckMult(player)
		* Boosts.luck(player)
		* EventService.luckMult()
end

function Multipliers.autoCollect(player: Player): boolean
	return MonetizationService.autoCollect(player)
end

return Multipliers

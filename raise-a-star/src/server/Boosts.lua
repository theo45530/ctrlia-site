--!strict
-- Boosts — temporary per-player multipliers (luck / stardust) with expiry.
-- Granted by rewards, codes, boosts DevProducts. Session-only (not persisted),
-- which keeps them simple and exploit-safe.

local Players = game:GetService("Players")

local Boosts = {}

type Boost = { mult: number, expires: number }
-- userId -> { luck = {Boost...}, stardust = {Boost...} }
local active: { [number]: { luck: { Boost }, stardust: { Boost } } } = {}

local function ensure(userId: number)
	if not active[userId] then
		active[userId] = { luck = {}, stardust = {} }
	end
	return active[userId]
end

local function product(list: { Boost }): number
	local now = os.time()
	local m = 1.0
	local i = 1
	while i <= #list do
		local b = list[i]
		if b.expires <= now then
			table.remove(list, i)
		else
			m *= b.mult
			i += 1
		end
	end
	return m
end

function Boosts.grantLuck(player: Player, mult: number, minutes: number)
	local a = ensure(player.UserId)
	table.insert(a.luck, { mult = mult, expires = os.time() + minutes * 60 })
end

function Boosts.grantStardust(player: Player, mult: number, minutes: number)
	local a = ensure(player.UserId)
	table.insert(a.stardust, { mult = mult, expires = os.time() + minutes * 60 })
end

function Boosts.luck(player: Player): number
	local a = active[player.UserId]
	return a and product(a.luck) or 1.0
end

function Boosts.stardust(player: Player): number
	local a = active[player.UserId]
	return a and product(a.stardust) or 1.0
end

Players.PlayerRemoving:Connect(function(player)
	active[player.UserId] = nil
end)

return Boosts

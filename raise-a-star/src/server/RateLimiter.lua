--!strict
-- RateLimiter — token-bucket per (player, action). Cheap defense against remote
-- spam / auto-clickers. Services call RateLimiter.check(player, "hatch", 5, 10)
-- meaning "at most 5 per 10s". Returns true if the action is allowed.

local Players = game:GetService("Players")

local RateLimiter = {}

type Bucket = { count: number, windowStart: number }
local buckets: { [number]: { [string]: Bucket } } = {}

function RateLimiter.check(player: Player, action: string, maxPerWindow: number, windowSeconds: number): boolean
	local uid = player.UserId
	buckets[uid] = buckets[uid] or {}
	local b = buckets[uid][action]
	local now = os.clock()
	if not b or (now - b.windowStart) >= windowSeconds then
		buckets[uid][action] = { count = 1, windowStart = now }
		return true
	end
	if b.count >= maxPerWindow then
		return false
	end
	b.count += 1
	return true
end

Players.PlayerRemoving:Connect(function(player)
	buckets[player.UserId] = nil
end)

return RateLimiter

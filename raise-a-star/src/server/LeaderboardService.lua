--!strict
-- LeaderboardService — global leaderboards via OrderedDataStore. Tracks a
-- "Radiance" score (island + prestige + collection). Writes periodically and on
-- leave; reads the top N on demand for in-world boards / UI.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)

local LeaderboardService = {}

local BOARDS = {
	Radiance = DataStoreService:GetOrderedDataStore("LB_Radiance_v1"),
}
local TOP_N = 25
local UPDATE_INTERVAL = 90

-- Radiance score: island tier + prestige strength + collection breadth.
local function scoreFor(profile: any): number
	local codex = 0
	for _ in pairs(profile.codex) do codex += 1 end
	local prestige = math.floor((profile.ascend.multiplier - 1.0) * 1000)
	return math.max(0, profile.islandTier * 50 + prestige + codex * 10)
end

local function write(player: Player)
	local profile = PlayerData.get(player)
	if not profile then return end
	local score = scoreFor(profile)
	pcall(function()
		BOARDS.Radiance:SetAsync(tostring(player.UserId), score)
	end)
end

function LeaderboardService.getTop(boardKey: string): any
	local board = BOARDS[boardKey]
	if not board then return {} end
	local ok, pages = pcall(function()
		return board:GetSortedAsync(false, TOP_N)
	end)
	if not ok then return {} end
	local entries = {}
	for _, entry in ipairs(pages:GetCurrentPage()) do
		local userId = tonumber(entry.key)
		local name = "Dreamer"
		if userId then
			local okName, result = pcall(function()
				return Players:GetNameFromUserIdAsync(userId)
			end)
			if okName then name = result end
		end
		table.insert(entries, { name = name, score = entry.value })
	end
	return entries
end

function LeaderboardService.start()
	Remotes.func("GetLeaderboard").OnServerInvoke = function(_player, boardKey)
		return LeaderboardService.getTop(tostring(boardKey or "Radiance"))
	end

	task.spawn(function()
		while true do
			task.wait(UPDATE_INTERVAL)
			for _, player in ipairs(Players:GetPlayers()) do
				write(player)
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		task.spawn(write, player)
	end)
end

return LeaderboardService

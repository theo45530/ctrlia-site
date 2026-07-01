--!strict
-- EventService — Dream Storms: periodic server-wide events that surge rare odds
-- and Stardust, announced with a lead-in toast (staged spectacle → clip bait).
-- Also resolves the current seasonal Dreamscape. Global multipliers are exposed
-- for the Multipliers aggregator.

local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventConfig = require(Shared.Config.EventConfig)
local Remotes = require(Shared.Remotes)

local EventService = {}

local stormActive = false
local stormEndsAt = 0

function EventService.isStorm(): boolean
	return stormActive and os.time() < stormEndsAt
end

function EventService.luckMult(): number
	return EventService.isStorm() and EventConfig.DreamStorm.LuckMultiplier or 1.0
end

function EventService.stardustMult(): number
	return EventService.isStorm() and EventConfig.DreamStorm.StardustMultiplier or 1.0
end

function EventService.currentSeasonTag(): string
	local month = tonumber(os.date("!*t").month) or 6
	local _, season = EventConfig.currentSeason(month)
	return season.tag
end

local function broadcast(active: boolean)
	Remotes.event("DreamStorm"):FireAllClients({
		active = active,
		endsAt = stormEndsAt,
		season = EventService.currentSeasonTag(),
	})
	if active then
		for _, p in ipairs(Players:GetPlayers()) do
			Remotes.event("Toast"):FireClient(p, { text = "🌠 DREAM STORM! Rare eggs are raining — luck surged!" })
		end
	end
end

local function announce()
	for _, p in ipairs(Players:GetPlayers()) do
		Remotes.event("Toast"):FireClient(p, { text = "⚡ A Dream Storm approaches…" })
	end
end

function EventService.start()
	local cfg = EventConfig.DreamStorm
	task.spawn(function()
		while true do
			task.wait(cfg.IntervalSeconds - cfg.AnnounceLeadSeconds)
			announce()
			task.wait(cfg.AnnounceLeadSeconds)
			stormActive = true
			stormEndsAt = os.time() + cfg.DurationSeconds
			broadcast(true)
			task.wait(cfg.DurationSeconds)
			stormActive = false
			broadcast(false)
		end
	end)
end

return EventService

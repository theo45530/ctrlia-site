--!strict
-- Client bootstrap (StarterPlayerScripts.Client). Builds the HUD, mirrors the
-- profile, and reacts to server events: ProfileUpdated, StarbloomReveal,
-- IslandTier, Toast.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local ClientState = require(script.ClientState)
local UI = require(script.UI)
local Starbloom = require(script.Starbloom)
local IslandVisual = require(script.IslandVisual)

UI.build()

-- pull a full snapshot first (covers reconnects / late joins)
task.spawn(function()
	local profile = Remotes.func("GetProfile"):InvokeServer()
	if profile then
		ClientState.patch(profile)
		IslandVisual.applyTier(profile.islandTier or 0, false)
	end
end)

Remotes.event("ProfileUpdated").OnClientEvent:Connect(function(payload)
	ClientState.patch(payload)
end)

Remotes.event("StarbloomReveal").OnClientEvent:Connect(function(data)
	Starbloom.play(data)
end)

Remotes.event("IslandTier").OnClientEvent:Connect(function(data)
	IslandVisual.applyTier(data.tier or 0, data.leveledUp)
end)

Remotes.event("Toast").OnClientEvent:Connect(function(data)
	if data and data.text then
		UI.toast(data.text)
	end
end)

print("[RaiseAStar] Client ready 🌟")

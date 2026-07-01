--!strict
-- Client bootstrap (StarterPlayerScripts.Client). Builds the HUD, starts sound,
-- mirrors the profile, and reacts to server events.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local ClientState = require(script.ClientState)
local UI = require(script.UI)
local Starbloom = require(script.Starbloom)
local IslandVisual = require(script.IslandVisual)
local SoundManager = require(script.SoundManager)

UI.build()
SoundManager.start()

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

Remotes.event("AscendReveal").OnClientEvent:Connect(function(data)
	-- reuse the Starbloom cinematic, themed gold + a Star tier burst
	Starbloom.play({
		displayName = "⭐ " .. tostring(data.name) .. " enshrined!",
		rarity = data.rarity,
		mutation = "None",
		stage = 4,
		tier = 5,
		colorR = data.colorR, colorG = data.colorG, colorB = data.colorB,
	})
	UI.toast(("🌌 Ascended! Account Stardust x%.2f  (%d stars)"):format(data.multiplier or 1, data.starCount or 0))
end)

Remotes.event("IslandTier").OnClientEvent:Connect(function(data)
	IslandVisual.applyTier(data.tier or 0, data.leveledUp)
end)

Remotes.event("Codex").OnClientEvent:Connect(function(data)
	ClientState.patch({
		codex = data.discovered,
		codexCount = data.count,
		codexTotal = data.total,
	})
end)

Remotes.event("DreamStorm").OnClientEvent:Connect(function(data)
	ClientState.patch({ stormActive = data.active == true, seasonTag = data.season })
end)

Remotes.event("Toast").OnClientEvent:Connect(function(data)
	if data and data.text then
		UI.toast(data.text)
	end
end)

print("[RaiseAStar] Client ready 🌟")

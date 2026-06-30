--!strict
-- Starbloom — the evolution reveal cinematic. THE clippable moment (GDD).
-- Escalation: dim → light gathers → rising chime ladder → shimmer-burst →
-- new form name + rarity-colored shockwave. Intensity scales with `tier` (1..5).
--
-- Built fully in code (ScreenGui + TweenService + procedural Sound ramp) so it
-- works with zero pre-made assets. Swap in real VFX/SFX assets later by setting
-- CHIME_SOUND_ID / BURST_SOUND_ID and parenting particle emitters to the Lumi.

local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local Starbloom = {}

-- Optional real SFX (leave 0 to use the procedural chime ramp).
local CHIME_SOUND_ID = 0
local BURST_SOUND_ID = 0

local player = Players.LocalPlayer

local function playChimeLadder(tier: number)
	-- a rising ladder of notes; more notes + brighter for higher tiers
	local notes = 4 + tier * 2
	local base = 0.85
	task.spawn(function()
		for i = 1, notes do
			local s = Instance.new("Sound")
			s.SoundId = CHIME_SOUND_ID > 0 and ("rbxassetid://" .. CHIME_SOUND_ID) or "rbxasset://sounds/electronicpingshort.wav"
			s.Volume = 0.35 + 0.05 * tier
			s.PlaybackSpeed = base + (i / notes) * (0.9 + tier * 0.15)
			s.Parent = SoundService
			s:Play()
			game:GetService("Debris"):AddItem(s, 2)
			task.wait(0.07 + 0.005 * (notes - i)) -- accelerate slightly = tension
		end
	end)
end

local function playBurst(tier: number)
	local s = Instance.new("Sound")
	s.SoundId = BURST_SOUND_ID > 0 and ("rbxassetid://" .. BURST_SOUND_ID) or "rbxasset://sounds/impact_water.mp3"
	s.Volume = 0.5 + 0.08 * tier
	s.PlaybackSpeed = 1.0 + 0.1 * tier
	s.Parent = SoundService
	s:Play()
	game:GetService("Debris"):AddItem(s, 4)
end

-- data: { displayName, rarity, mutation, stage, tier, colorR/G/B }
function Starbloom.play(data: any)
	local tier = math.clamp(tonumber(data.tier) or 1, 1, 5)
	local color = Color3.new(data.colorR or 1, data.colorG or 1, data.colorB or 1)

	local gui = Instance.new("ScreenGui")
	gui.Name = "StarbloomReveal"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 50
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	-- 1) DIM
	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.fromRGB(8, 6, 20)
	dim.BackgroundTransparency = 1
	dim.BorderSizePixel = 0
	dim.Parent = gui
	TweenService:Create(dim, TweenInfo.new(0.5), { BackgroundTransparency = 0.35 }):Play()

	-- 2) LIGHT GATHERS (a core that grows)
	local core = Instance.new("Frame")
	core.AnchorPoint = Vector2.new(0.5, 0.5)
	core.Position = UDim2.fromScale(0.5, 0.45)
	core.Size = UDim2.fromOffset(0, 0)
	core.BackgroundColor3 = color
	core.BackgroundTransparency = 0.1
	core.BorderSizePixel = 0
	core.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = core
	local glow = Instance.new("UIStroke")
	glow.Color = color
	glow.Thickness = 2 + tier
	glow.Transparency = 0.2
	glow.Parent = core

	local gatherTime = 0.5 + tier * 0.18
	playChimeLadder(tier)
	local gatherSize = 60 + tier * 18
	TweenService:Create(core, TweenInfo.new(gatherTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = UDim2.fromOffset(gatherSize, gatherSize),
	}):Play()

	task.wait(gatherTime)

	-- 3) BURST + shockwave
	playBurst(tier)
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = color
	flash.BackgroundTransparency = 0.0
	flash.BorderSizePixel = 0
	flash.Parent = gui
	TweenService:Create(flash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()

	local wave = Instance.new("Frame")
	wave.AnchorPoint = Vector2.new(0.5, 0.5)
	wave.Position = UDim2.fromScale(0.5, 0.45)
	wave.Size = UDim2.fromOffset(gatherSize, gatherSize)
	wave.BackgroundTransparency = 1
	wave.BorderSizePixel = 0
	wave.Parent = gui
	local waveCorner = Instance.new("UICorner")
	waveCorner.CornerRadius = UDim.new(1, 0)
	waveCorner.Parent = wave
	local waveStroke = Instance.new("UIStroke")
	waveStroke.Color = color
	waveStroke.Thickness = 6 + tier * 2
	waveStroke.Parent = wave
	TweenService:Create(wave, TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(1.6, 1.6),
	}):Play()
	TweenService:Create(waveStroke, TweenInfo.new(0.7), { Transparency = 1 }):Play()

	-- 4) NEW FORM LABEL
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.72)
	label.Size = UDim2.fromScale(0.8, 0.16)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeColor3 = color
	label.TextStrokeTransparency = 0
	local rarityTag = (data.rarity and data.rarity ~= "Common") and ("[" .. data.rarity .. "] ") or ""
	local mutTag = (data.mutation and data.mutation ~= "None") and (data.mutation .. " ") or ""
	label.Text = ("🌟 %s%s%s"):format(rarityTag, mutTag, tostring(data.displayName or "Evolved!"))
	label.TextTransparency = 1
	label.Parent = gui
	TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()

	-- 5) settle + cleanup
	task.delay(1.8 + tier * 0.15, function()
		for _, child in ipairs(gui:GetChildren()) do
			if child:IsA("GuiObject") then
				TweenService:Create(child, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
			end
			if child:IsA("TextLabel") then
				TweenService:Create(child, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			end
		end
		task.wait(0.5)
		gui:Destroy()
	end)
end

return Starbloom

--!strict
-- IslandVisual — makes island progression *visible* (GDD: growth reshapes the
-- world, not just a number). The MVP drives Lighting by tier and pulses the
-- atmosphere on a tier-up. Hook your real flora/terrain swaps into applyTier().

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local IslandVisual = {}

-- Per-tier ambience. Darker/cooler at low tiers → brighter/dreamier as you grow.
local TIERS = {
	[0] = { ambient = Color3.fromRGB(40, 38, 70),  brightness = 1.2, clock = 6.0,  fog = Color3.fromRGB(60, 55, 90) },
	[1] = { ambient = Color3.fromRGB(55, 50, 95),  brightness = 1.6, clock = 6.5,  fog = Color3.fromRGB(80, 70, 120) },
	[2] = { ambient = Color3.fromRGB(80, 70, 130), brightness = 2.0, clock = 17.5, fog = Color3.fromRGB(120, 90, 150) },
	[3] = { ambient = Color3.fromRGB(120, 95, 170),brightness = 2.4, clock = 18.0, fog = Color3.fromRGB(160, 110, 190) },
	[4] = { ambient = Color3.fromRGB(150, 120, 210),brightness = 2.8, clock = 18.5, fog = Color3.fromRGB(190, 140, 220) },
	[5] = { ambient = Color3.fromRGB(180, 150, 240),brightness = 3.2, clock = 0.0,  fog = Color3.fromRGB(210, 170, 255) },
}

local function ensureAtmosphere(): Atmosphere
	local a = Lighting:FindFirstChildOfClass("Atmosphere")
	if not a then
		a = Instance.new("Atmosphere")
		a.Parent = Lighting
	end
	return a
end

function IslandVisual.applyTier(tier: number, leveledUp: boolean?)
	local cfg = TIERS[math.clamp(tier, 0, 5)] or TIERS[0]
	local a = ensureAtmosphere()

	TweenService:Create(Lighting, TweenInfo.new(1.2), {
		Ambient = cfg.ambient,
		OutdoorAmbient = cfg.ambient,
		Brightness = cfg.brightness,
		ClockTime = cfg.clock,
	}):Play()
	TweenService:Create(a, TweenInfo.new(1.2), {
		Color = cfg.fog,
		Density = 0.3,
		Glare = 0.2 + tier * 0.1,
		Haze = 1 + tier,
	}):Play()

	-- a quick bloom pulse to sell the transformation on tier-up
	if leveledUp then
		local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect", Lighting)
		bloom.Intensity = 1
		bloom.Size = 24
		bloom.Threshold = 0.8
		local pulse = TweenService:Create(bloom, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true), {
			Intensity = 3,
		})
		pulse:Play()
	end
end

return IslandVisual

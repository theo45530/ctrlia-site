--!strict
-- WorldBuilder — generates the starter world in code so the place is playable
-- with zero manual building: a floating dreamcore island, spawn, a Dream Egg
-- pedestal (hatch), a Feeding altar, an Ascend shrine, and a leaderboard pillar.
-- Interactions use ProximityPrompts wired to the gameplay services.
--
-- Replace this with hand-built biomes later; the prompt hookups stay the same.

local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BiomeConfig = require(Shared.Config.BiomeConfig)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)
local HatchService = require(Server.HatchService)
local EvolutionService = require(Server.EvolutionService)
local AscendService = require(Server.AscendService)
local LeaderboardService = require(Server.LeaderboardService)
local BiomeService = require(Server.BiomeService)

local WorldBuilder = {}

local INDIGO = Color3.fromRGB(40, 34, 74)
local GLOW = Color3.fromRGB(150, 120, 255)
local GOLD = Color3.fromRGB(255, 210, 110)

local function part(props: any, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function glowPillar(cframe: CFrame, color: Color3, label: string, parent: Instance): (Part, ProximityPrompt)
	local pedestal = part({
		Size = Vector3.new(6, 3, 6),
		CFrame = cframe,
		Color = INDIGO,
		Material = Enum.Material.SmoothPlastic,
	}, parent)
	local orb = part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2, 2, 2),
		CFrame = cframe * CFrame.new(0, 3.5, 0),
		Color = color,
		Material = Enum.Material.Neon,
		Name = "Orb",
	}, parent)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = 1.5
	light.Range = 12
	light.Parent = orb

	-- big readable label so you know what each station does
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(240, 52)
	bb.StudsOffset = Vector3.new(0, 3, 0)
	bb.AlwaysOnTop = true
	bb.Adornee = orb
	bb.Parent = orb
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(20, 18, 38)
	lbl.BackgroundTransparency = 0.25
	lbl.Text = label
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextStrokeTransparency = 0.4
	lbl.Parent = bb
	local uic = Instance.new("UICorner")
	uic.CornerRadius = UDim.new(0, 10)
	uic.Parent = lbl

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = label
	prompt.ObjectText = "🌟"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = orb

	-- gentle bob
	task.spawn(function()
		local base = orb.CFrame
		local t = 0
		while orb.Parent do
			t += 0.05
			orb.CFrame = base * CFrame.new(0, math.sin(t) * 0.4, 0) * CFrame.Angles(0, 0.02, 0)
			base = base * CFrame.Angles(0, 0.01, 0)
			task.wait(0.05)
		end
	end)

	return orb, prompt
end

function WorldBuilder.build()
	if Workspace:FindFirstChild("DreamWorld") then
		return -- idempotent
	end
	local world = Instance.new("Folder")
	world.Name = "DreamWorld"
	world.Parent = Workspace

	-- floating island disc
	local island = part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(4, 90, 90),
		CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = INDIGO,
		Material = Enum.Material.SmoothPlastic,
		Name = "Island",
	}, world)

	-- a soft glow ring around the rim (small, decorative — not blinding)
	for i = 0, 11 do
		local a = math.rad(i * 30)
		part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.1, 1.1, 1.1),
			CFrame = CFrame.new(math.cos(a) * 43, 2.4, math.sin(a) * 43),
			Color = (i % 2 == 0) and GLOW or GOLD,
			Material = Enum.Material.Neon,
			Name = "RimGlow",
		}, world)
	end

	-- spawn
	local spawn = Instance.new("SpawnLocation")
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(0, 2.5, 20)
	spawn.Color = GLOW
	spawn.Material = Enum.Material.Neon
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Parent = world

	-- biome zones — walk onto one, then evolve, to steer the divergent path
	local biomeFolder = Instance.new("Folder")
	biomeFolder.Name = "Biomes"
	biomeFolder.Parent = world
	local biomeCount = #BiomeConfig.Order
	for i, biomeId in ipairs(BiomeConfig.Order) do
		local biome = BiomeConfig.get(biomeId)
		local angle = math.rad((i - 1) * (360 / biomeCount))
		local px, pz = math.cos(angle) * 30, math.sin(angle) * 30
		-- tinted floor pad
		local pad = part({
			Size = Vector3.new(14, 1, 14),
			CFrame = CFrame.new(px, 2.5, pz),
			Color = biome.ground,
			Material = Enum.Material.SmoothPlastic,
			Name = "Pad_" .. biomeId,
		}, biomeFolder)
		part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(2, 2, 2),
			CFrame = CFrame.new(px, 5, pz),
			Color = biome.accent,
			Material = Enum.Material.Neon,
			Name = "Accent",
		}, biomeFolder)
		-- name label
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(180, 40)
		bb.StudsOffset = Vector3.new(0, 4, 0)
		bb.AlwaysOnTop = true
		bb.Adornee = pad
		bb.Parent = pad
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Text = biome.tag
		lbl.Font = Enum.Font.FredokaOne
		lbl.TextSize = 20
		lbl.TextColor3 = biome.accent
		lbl.TextStrokeTransparency = 0.4
		lbl.Parent = bb
		-- invisible trigger zone
		local zone = part({
			Size = Vector3.new(14, 8, 14),
			CFrame = CFrame.new(px, 6, pz),
			Transparency = 1,
			CanCollide = false,
			Name = "Zone_" .. biomeId,
		}, biomeFolder)
		BiomeService.registerZone(zone, biomeId)
	end

	-- interaction pillars
	local _, hatchPrompt = glowPillar(CFrame.new(0, 2, -6), GLOW, "🥚 Hatch a Dream Egg", world)
	local _, feedPrompt = glowPillar(CFrame.new(-16, 2, 0), Color3.fromRGB(120, 220, 150), "🍬 Feed your Lumi", world)
	local _, ascendPrompt = glowPillar(CFrame.new(16, 2, 0), GOLD, "⭐ Ascend a Star Lumi", world)

	-- leaderboard pillar with a SurfaceGui the server keeps fresh
	local board = part({
		Size = Vector3.new(1, 20, 14),
		CFrame = CFrame.new(0, 12, 40),
		Color = INDIGO,
		Material = Enum.Material.SmoothPlastic,
		Name = "LeaderboardPillar",
	}, world)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(400, 560)
	sg.Parent = board
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(18, 16, 34)
	frame.Parent = sg
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 60)
	title.BackgroundTransparency = 1
	title.Text = "🌟 Most Radiant Dreamers"
	title.Font = Enum.Font.FredokaOne
	title.TextSize = 30
	title.TextColor3 = GOLD
	title.Parent = frame
	local listLabel = Instance.new("TextLabel")
	listLabel.Position = UDim2.fromOffset(20, 70)
	listLabel.Size = UDim2.new(1, -40, 1, -80)
	listLabel.BackgroundTransparency = 1
	listLabel.Font = Enum.Font.GothamMedium
	listLabel.TextSize = 22
	listLabel.TextColor3 = Color3.new(1, 1, 1)
	listLabel.TextXAlignment = Enum.TextXAlignment.Left
	listLabel.TextYAlignment = Enum.TextYAlignment.Top
	listLabel.Text = "Loading…"
	listLabel.Parent = frame

	-- ── prompt wiring ──
	hatchPrompt.Triggered:Connect(function(player)
		HatchService.hatch(player, 1)
	end)
	feedPrompt.Triggered:Connect(function(player)
		local profile = PlayerData.get(player)
		if profile and profile.equipped then
			EvolutionService.feed(player, profile.equipped)
		end
	end)
	ascendPrompt.Triggered:Connect(function(player)
		local profile = PlayerData.get(player)
		if profile and profile.equipped then
			AscendService.ascend(player, profile.equipped)
		end
	end)

	-- keep the board fresh
	task.spawn(function()
		while board.Parent do
			local top = LeaderboardService.getTop("Radiance")
			local lines = {}
			for i, e in ipairs(top) do
				table.insert(lines, ("%d. %s — %d"):format(i, e.name, e.score))
				if i >= 15 then break end
			end
			listLabel.Text = (#lines > 0) and table.concat(lines, "\n") or "Be the first to shine ✨"
			task.wait(45)
		end
	end)

	-- a pleasant default sky/lighting baseline (client refines per-tier)
	Lighting.Ambient = Color3.fromRGB(50, 45, 85)
	Lighting.OutdoorAmbient = Color3.fromRGB(50, 45, 85)
	Lighting.Brightness = 2
	Lighting.ClockTime = 18
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmo = Instance.new("Atmosphere")
		atmo.Density = 0.3
		atmo.Color = Color3.fromRGB(90, 80, 140)
		atmo.Parent = Lighting
	end
end

return WorldBuilder

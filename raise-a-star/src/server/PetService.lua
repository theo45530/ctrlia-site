--!strict
-- PetService — spawns a VISIBLE Lumi companion that follows the player and
-- reflects their equipped Lumi (rarity color, stage size, mutation tint, name).
-- Built from primitives (glowing body + big cute eyes) so it needs no 3D assets;
-- swap in a real MeshPart later by replacing buildBody(). Rebuilds when the
-- equipped Lumi changes or evolves; a Heartbeat loop makes it float alongside you.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RarityConfig = require(Shared.Config.RarityConfig)
local MutationConfig = require(Shared.Config.MutationConfig)
local LumiConfig = require(Shared.Config.LumiConfig)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)

local PetService = {}

type PetRec = { model: Model, sig: string }
local pets: { [number]: PetRec } = {}
local folder: Folder

local function ball(size: number, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(size, size, size)
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	return p
end

-- Build a cute Lumi model. `lumi` = the equipped Lumi data.
local function buildBody(lumi: any): Model
	local rarity = RarityConfig.get(lumi.rarity)
	local mutation = MutationConfig.get(lumi.mutation)
	local color = rarity.color
	if mutation.tint then
		color = color:Lerp(mutation.tint, 0.5)
	end

	local s = 2.0 + (lumi.stage - 1) * 0.55 -- grows as it evolves
	local r = s / 2

	local model = Instance.new("Model")
	model.Name = "Lumi"

	local body = ball(s, color, Enum.Material.Neon)
	body.Name = "Body"
	body.CFrame = CFrame.new(0, 0, 0)
	body.Parent = model
	model.PrimaryPart = body

	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = 3
	light.Range = 10
	light.Parent = body

	-- eyes (white) + pupils (dark) on the +Z face
	for _, side in ipairs({ -1, 1 }) do
		local eye = ball(s * 0.36, Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic)
		eye.Name = "Eye"
		eye.CFrame = CFrame.new(side * r * 0.42, r * 0.18, r * 0.82)
		eye.Parent = model
		local pupil = ball(s * 0.17, Color3.fromRGB(30, 26, 45), Enum.Material.SmoothPlastic)
		pupil.Name = "Pupil"
		pupil.CFrame = CFrame.new(side * r * 0.42, r * 0.18, r * 0.98)
		pupil.Parent = model
	end

	-- little rosy cheeks for cuteness
	for _, side in ipairs({ -1, 1 }) do
		local cheek = ball(s * 0.2, Color3.fromRGB(255, 150, 170), Enum.Material.Neon)
		cheek.Transparency = 0.35
		cheek.CFrame = CFrame.new(side * r * 0.7, -r * 0.05, r * 0.7)
		cheek.Parent = model
	end

	-- floating name tag
	local tagPart = model.PrimaryPart
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(190, 44)
	bb.StudsOffset = Vector3.new(0, r + 1.6, 0)
	bb.AlwaysOnTop = true
	bb.Parent = tagPart
	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.fromScale(1, 1)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.FredokaOne
	nameLbl.TextScaled = true
	nameLbl.TextColor3 = Color3.new(1, 1, 1)
	nameLbl.TextStrokeColor3 = color
	nameLbl.TextStrokeTransparency = 0
	local tag = (lumi.rarity ~= "Common") and ("[" .. lumi.rarity .. "] ") or ""
	nameLbl.Text = tag .. LumiConfig.displayName(lumi.species, lumi.stage, lumi.path)
	nameLbl.Parent = bb

	return model
end

local function signature(lumi: any): string
	return table.concat({ lumi.uid, lumi.stage, lumi.rarity, lumi.mutation, lumi.path or "-" }, "|")
end

-- (Re)build the pet if the equipped Lumi changed.
function PetService.refresh(player: Player)
	local profile = PlayerData.get(player)
	if not profile then return end
	local uid = profile.equipped
	local lumi = uid and profile.lumis[uid]

	local rec = pets[player.UserId]
	if not lumi then
		if rec then rec.model:Destroy() pets[player.UserId] = nil end
		return
	end

	local sig = signature(lumi)
	if rec and rec.sig == sig and rec.model.Parent then
		return -- unchanged
	end
	if rec then rec.model:Destroy() end

	local model = buildBody(lumi)
	model.Parent = folder
	-- place near the character to start
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		model:PivotTo((root :: BasePart).CFrame * CFrame.new(3, 2, 1))
	end
	pets[player.UserId] = { model = model, sig = sig }
end

function PetService.start()
	folder = Instance.new("Folder")
	folder.Name = "Lumis"
	folder.Parent = Workspace

	-- follow loop
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		for userId, rec in pairs(pets) do
			local player = Players:GetPlayerByUserId(userId)
			local char = player and player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root and rec.model.PrimaryPart then
				local bob = math.sin(elapsed * 2 + userId) * 0.35
				local target = (root :: BasePart).CFrame * CFrame.new(3, 2.4 + bob, 1.5)
				local current = rec.model:GetPivot()
				rec.model:PivotTo(current:Lerp(target, math.clamp(dt * 6, 0, 1)))
			end
		end
	end)

	-- keep pets in sync with the equipped Lumi (cheap poll + on spawn)
	local function hook(player: Player)
		player.CharacterAdded:Connect(function()
			task.wait(0.5)
			PetService.refresh(player)
		end)
		if player.Character then
			PetService.refresh(player)
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do hook(p) end
	Players.PlayerAdded:Connect(hook)

	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in ipairs(Players:GetPlayers()) do
				PetService.refresh(player)
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		local rec = pets[player.UserId]
		if rec then rec.model:Destroy() end
		pets[player.UserId] = nil
	end)
end

return PetService

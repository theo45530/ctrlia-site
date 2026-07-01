--!strict
-- PhotoMode — hides the HUD and shows a clean "Share your Dream" frame with a
-- discreet watermark, so every screenshot is free marketing (GDD viralité).
-- Roblox has no screenshot API, so we prep the clean shot + prompt the player to
-- capture (default screenshot hotkey). Toggled from the HUD camera button.

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local PhotoMode = {}

local player = Players.LocalPlayer
local active = false
local overlay: ScreenGui? = nil
local hidden: { ScreenGui } = {}

local function setHudVisible(visible: boolean)
	local pg = player:WaitForChild("PlayerGui")
	if visible then
		for _, gui in ipairs(hidden) do
			if gui and gui.Parent then gui.Enabled = true end
		end
		hidden = {}
	else
		hidden = {}
		for _, gui in ipairs(pg:GetChildren()) do
			if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "PhotoOverlay" then
				gui.Enabled = false
				table.insert(hidden, gui)
			end
		end
	end
end

function PhotoMode.toggle()
	active = not active
	if active then
		setHudVisible(false)
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
		end)

		overlay = Instance.new("ScreenGui")
		overlay.Name = "PhotoOverlay"
		overlay.IgnoreGuiInset = true
		overlay.ResetOnSpawn = false
		overlay.Parent = player:WaitForChild("PlayerGui")

		-- discreet watermark (bottom-right)
		local wm = Instance.new("TextLabel")
		wm.AnchorPoint = Vector2.new(1, 1)
		wm.Position = UDim2.new(1, -16, 1, -12)
		wm.Size = UDim2.fromOffset(220, 28)
		wm.BackgroundTransparency = 1
		wm.Text = "Raise a Star 🌟 · Lumica"
		wm.Font = Enum.Font.FredokaOne
		wm.TextSize = 20
		wm.TextColor3 = Color3.fromRGB(255, 230, 160)
		wm.TextXAlignment = Enum.TextXAlignment.Right
		wm.TextStrokeTransparency = 0.4
		wm.Parent = overlay

		-- exit button (top-right)
		local exit = Instance.new("TextButton")
		exit.AnchorPoint = Vector2.new(1, 0)
		exit.Position = UDim2.new(1, -16, 0, 16)
		exit.Size = UDim2.fromOffset(150, 36)
		exit.BackgroundColor3 = Color3.fromRGB(20, 18, 38)
		exit.BackgroundTransparency = 0.2
		exit.Text = "✕ Exit Photo"
		exit.Font = Enum.Font.GothamBold
		exit.TextSize = 15
		exit.TextColor3 = Color3.new(1, 1, 1)
		exit.Parent = overlay
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = exit
		exit.Activated:Connect(PhotoMode.toggle)

		local tip = Instance.new("TextLabel")
		tip.AnchorPoint = Vector2.new(0.5, 0)
		tip.Position = UDim2.fromScale(0.5, 0.03)
		tip.Size = UDim2.fromOffset(420, 26)
		tip.BackgroundTransparency = 1
		tip.Text = "📸 Frame your Dream and screenshot to share!"
		tip.Font = Enum.Font.GothamMedium
		tip.TextSize = 16
		tip.TextColor3 = Color3.fromRGB(240, 238, 255)
		tip.TextStrokeTransparency = 0.5
		tip.Parent = overlay
	else
		if overlay then overlay:Destroy() overlay = nil end
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true)
		end)
		setHudVisible(true)
	end
end

return PhotoMode

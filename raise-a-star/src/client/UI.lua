--!strict
-- UI — a code-built HUD so the MVP runs with zero manual Studio GUI work.
-- HUD: Stardust counter, Light Tide pool + Collect, Hatch, Feed (equipped), Shop.
-- Shop panel: live-priced passes & products via GetShopInfo / PromptPurchase.
-- Replace with a designed UI later; the remote calls stay identical.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local LumiConfig = require(Shared.Config.LumiConfig)
local BiomeConfig = require(Shared.Config.BiomeConfig)
local Util = require(Shared.Util)

local Client = script.Parent
local ClientState = require(Client.ClientState)
local Panels = require(Client.Panels)
local PhotoMode = require(Client.PhotoMode)

local UI = {}

local player = Players.LocalPlayer

local DARK = Color3.fromRGB(20, 18, 38)
local PANEL = Color3.fromRGB(34, 30, 60)
local ACCENT = Color3.fromRGB(150, 120, 255)
local GOLD = Color3.fromRGB(255, 210, 110)

local function corner(p: Instance, r: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 12)
	c.Parent = p
	return c
end

local function pad(p: Instance, n: number)
	local u = Instance.new("UIPadding")
	u.PaddingTop = UDim.new(0, n); u.PaddingBottom = UDim.new(0, n)
	u.PaddingLeft = UDim.new(0, n); u.PaddingRight = UDim.new(0, n)
	u.Parent = p
end

local function button(text: string, color: Color3, parent: Instance): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 44)
	b.BackgroundColor3 = color
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.FredokaOne
	b.TextSize = 18
	b.AutoButtonColor = true
	b.Parent = parent
	corner(b)
	return b
end

local shopFrame: Frame? = nil

local function buildShop(screen: ScreenGui)
	local frame = Instance.new("Frame")
	frame.Name = "Shop"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(360, 460)
	frame.BackgroundColor3 = DARK
	frame.Visible = false
	frame.Parent = screen
	corner(frame, 16)
	pad(frame, 14)
	shopFrame = frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -40, 0, 36)
	title.BackgroundTransparency = 1
	title.Text = "✨ Dream Shop"
	title.Font = Enum.Font.FredokaOne
	title.TextSize = 24
	title.TextColor3 = GOLD
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = frame

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, 0, 0, 0)
	close.Size = UDim2.fromOffset(32, 32)
	close.BackgroundColor3 = Color3.fromRGB(200, 80, 90)
	close.Text = "✕"
	close.Font = Enum.Font.GothamBold
	close.TextColor3 = Color3.new(1, 1, 1)
	close.Parent = frame
	corner(close, 8)
	close.Activated:Connect(function() frame.Visible = false end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(0, 44)
	scroll.Size = UDim2.new(1, 0, 1, -44)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 4
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = frame
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.Parent = scroll

	-- populate from live shop info
	task.spawn(function()
		local info = Remotes.func("GetShopInfo"):InvokeServer()
		if not info then return end

		local function section(headerText: string)
			local h = Instance.new("TextLabel")
			h.Size = UDim2.new(1, 0, 0, 24)
			h.BackgroundTransparency = 1
			h.Text = headerText
			h.Font = Enum.Font.GothamBold
			h.TextSize = 14
			h.TextColor3 = ACCENT
			h.TextXAlignment = Enum.TextXAlignment.Left
			h.Parent = scroll
		end

		local function entry(name: string, price: number, configured: boolean, onBuy: () -> ())
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, 0, 0, 50)
			row.BackgroundColor3 = PANEL
			row.Parent = scroll
			corner(row, 10)
			pad(row, 8)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -90, 1, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = name
			lbl.Font = Enum.Font.Gotham
			lbl.TextSize = 15
			lbl.TextColor3 = Color3.new(1, 1, 1)
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextWrapped = true
			lbl.Parent = row

			local buy = Instance.new("TextButton")
			buy.AnchorPoint = Vector2.new(1, 0.5)
			buy.Position = UDim2.new(1, 0, 0.5, 0)
			buy.Size = UDim2.fromOffset(80, 34)
			buy.BackgroundColor3 = configured and GOLD or Color3.fromRGB(90, 85, 110)
			buy.Text = configured and ("R$ " .. tostring(price)) or "setup"
			buy.Font = Enum.Font.FredokaOne
			buy.TextSize = 14
			buy.TextColor3 = configured and DARK or Color3.new(1, 1, 1)
			buy.Active = configured
			buy.Parent = row
			corner(buy, 8)
			if configured then
				buy.Activated:Connect(onBuy)
			end
		end

		section("Game Passes")
		for key, p in pairs(info.passes) do
			entry(p.name, p.price, p.configured, function()
				Remotes.func("PromptPurchase"):InvokeServer("pass", key)
			end)
		end
		section("Dream Eggs & Stardust")
		for key, p in pairs(info.products) do
			entry(p.name, p.price, p.configured, function()
				Remotes.func("PromptPurchase"):InvokeServer("product", key)
			end)
		end
	end)
end

function UI.build()
	local screen = Instance.new("ScreenGui")
	screen.Name = "RaiseAStarHUD"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = player:WaitForChild("PlayerGui")

	-- top-left currency cluster
	local top = Instance.new("Frame")
	top.Position = UDim2.fromOffset(12, 12)
	top.Size = UDim2.fromOffset(230, 112)
	top.BackgroundColor3 = DARK
	top.BackgroundTransparency = 0.1
	top.Parent = screen
	corner(top, 14)
	pad(top, 10)
	local topList = Instance.new("UIListLayout")
	topList.Padding = UDim.new(0, 4)
	topList.Parent = top

	local stardustLabel = Instance.new("TextLabel")
	stardustLabel.Size = UDim2.new(1, 0, 0, 26)
	stardustLabel.BackgroundTransparency = 1
	stardustLabel.Font = Enum.Font.FredokaOne
	stardustLabel.TextSize = 20
	stardustLabel.TextColor3 = GOLD
	stardustLabel.TextXAlignment = Enum.TextXAlignment.Left
	stardustLabel.Text = "✨ 0"
	stardustLabel.Parent = top

	local tideBtn = button("🌊 Collect Tide: 0", ACCENT, top)
	tideBtn.Size = UDim2.new(1, 0, 0, 32)
	tideBtn.TextSize = 14

	local biomeLabel = Instance.new("TextLabel")
	biomeLabel.Size = UDim2.new(1, 0, 0, 20)
	biomeLabel.BackgroundTransparency = 1
	biomeLabel.Font = Enum.Font.GothamMedium
	biomeLabel.TextSize = 13
	biomeLabel.TextColor3 = Color3.fromRGB(200, 195, 230)
	biomeLabel.TextXAlignment = Enum.TextXAlignment.Left
	biomeLabel.Text = "📍 Dawn Meadow"
	biomeLabel.Parent = top

	-- Dream Storm banner (top-center, shown only during a storm)
	local stormBanner = Instance.new("TextLabel")
	stormBanner.AnchorPoint = Vector2.new(0.5, 0)
	stormBanner.Position = UDim2.fromScale(0.5, 0.04)
	stormBanner.Size = UDim2.fromOffset(360, 34)
	stormBanner.BackgroundColor3 = Color3.fromRGB(90, 60, 160)
	stormBanner.BackgroundTransparency = 0.05
	stormBanner.Text = "🌠 DREAM STORM — luck & tide surged!"
	stormBanner.Font = Enum.Font.FredokaOne
	stormBanner.TextSize = 16
	stormBanner.TextColor3 = Color3.new(1, 1, 1)
	stormBanner.Visible = false
	stormBanner.Parent = screen
	corner(stormBanner, 10)

	-- bottom action bar
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -14)
	bar.Size = UDim2.fromOffset(476, 56)
	bar.BackgroundColor3 = DARK
	bar.BackgroundTransparency = 0.1
	bar.Parent = screen
	corner(bar, 16)
	pad(bar, 8)
	local barList = Instance.new("UIListLayout")
	barList.FillDirection = Enum.FillDirection.Horizontal
	barList.Padding = UDim.new(0, 8)
	barList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	barList.Parent = bar

	local function barButton(text: string, color: Color3): TextButton
		local b = button(text, color, bar)
		b.Size = UDim2.new(0, 108, 1, 0)
		return b
	end
	local hatchBtn = barButton("🥚 Hatch", Color3.fromRGB(110, 90, 200))
	local feedBtn = barButton("🍬 Feed", Color3.fromRGB(90, 170, 120))
	local shopBtn = barButton("🛒 Shop", GOLD)
	shopBtn.TextColor3 = DARK
	local photoBtn = barButton("📸 Photo", Color3.fromRGB(80, 120, 200))

	buildShop(screen)
	Panels.build(screen)

	photoBtn.Activated:Connect(function()
		PhotoMode.toggle()
	end)

	-- ── wiring ──
	tideBtn.Activated:Connect(function()
		Remotes.event("CollectTide"):FireServer()
	end)
	hatchBtn.Activated:Connect(function()
		local res = Remotes.func("Hatch"):InvokeServer(1)
		if res and not res.ok and res.reason == "not_enough_stardust" then
			UI.toast("Not enough Stardust to hatch (need 150)")
		end
	end)
	feedBtn.Activated:Connect(function()
		local uid = ClientState.data.equipped
		if not uid then UI.toast("No Lumi equipped") return end
		local res = Remotes.func("FeedLumi"):InvokeServer(uid)
		if res and not res.ok then
			if res.reason == "not_enough_stardust" then UI.toast("Not enough Stardust to feed")
			elseif res.reason == "max_stage" then UI.toast("This Lumi is already a Star ⭐") end
		end
	end)
	shopBtn.Activated:Connect(function()
		if shopFrame then shopFrame.Visible = not shopFrame.Visible end
	end)

	-- ── reactive updates ──
	ClientState.subscribe(function(data)
		stardustLabel.Text = "✨ " .. Util.abbreviate(data.stardust or 0)
		tideBtn.Text = "🌊 Collect Tide: " .. Util.abbreviate(data.tidePool or 0)
		local uid = data.equipped
		if uid and data.lumis and data.lumis[uid] then
			local l = data.lumis[uid]
			feedBtn.Text = "🍬 Feed\n" .. LumiConfig.displayName(l.species, l.stage, l.path)
		else
			feedBtn.Text = "🍬 Feed"
		end
		local eggs = data.pendingEggs or 0
		hatchBtn.Text = (eggs > 0) and ("🥚 Hatch\n✨ x" .. eggs .. " premium") or "🥚 Hatch"
		stormBanner.Visible = data.stormActive == true
		local biome = BiomeConfig.get(data.biome or "DawnMeadow")
		biomeLabel.Text = "📍 " .. biome.name
	end)
end

-- lightweight toast
local toastGui: ScreenGui? = nil
function UI.toast(text: string)
	if not toastGui then
		toastGui = Instance.new("ScreenGui")
		toastGui.Name = "Toasts"
		toastGui.ResetOnSpawn = false
		toastGui.Parent = player:WaitForChild("PlayerGui")
	end
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = UDim2.fromScale(0.5, 0.12)
	t.Size = UDim2.fromOffset(360, 40)
	t.BackgroundColor3 = DARK
	t.BackgroundTransparency = 0.1
	t.Text = text
	t.Font = Enum.Font.Gotham
	t.TextSize = 15
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextWrapped = true
	t.Parent = toastGui
	corner(t, 10)
	game:GetService("TweenService"):Create(t, TweenInfo.new(0.3), { BackgroundTransparency = 0.1 }):Play()
	task.delay(2.6, function()
		game:GetService("TweenService"):Create(t, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		task.wait(0.5)
		t:Destroy()
	end)
end

return UI

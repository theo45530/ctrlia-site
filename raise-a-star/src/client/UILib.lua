--!strict
-- UILib — shared UI builders + theme so panels stay consistent.

local UILib = {}

UILib.Theme = {
	DARK = Color3.fromRGB(20, 18, 38),
	PANEL = Color3.fromRGB(34, 30, 60),
	ROW = Color3.fromRGB(44, 38, 74),
	ACCENT = Color3.fromRGB(150, 120, 255),
	GOLD = Color3.fromRGB(255, 210, 110),
	GREEN = Color3.fromRGB(120, 200, 150),
	RED = Color3.fromRGB(210, 90, 100),
	TEXT = Color3.fromRGB(240, 238, 255),
}

function UILib.corner(inst: Instance, r: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 12)
	c.Parent = inst
	return c
end

function UILib.pad(inst: Instance, n: number)
	local u = Instance.new("UIPadding")
	u.PaddingTop = UDim.new(0, n); u.PaddingBottom = UDim.new(0, n)
	u.PaddingLeft = UDim.new(0, n); u.PaddingRight = UDim.new(0, n)
	u.Parent = inst
	return u
end

function UILib.list(inst: Instance, padding: number?, horizontal: boolean?)
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, padding or 8)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
	l.Parent = inst
	return l
end

function UILib.label(text: string, parent: Instance): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Text = text
	t.Font = Enum.Font.GothamMedium
	t.TextSize = 15
	t.TextColor3 = UILib.Theme.TEXT
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextWrapped = true
	t.Size = UDim2.new(1, 0, 0, 22)
	t.Parent = parent
	return t
end

function UILib.button(text: string, color: Color3, parent: Instance): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 40)
	b.BackgroundColor3 = color
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.FredokaOne
	b.TextSize = 16
	b.AutoButtonColor = true
	b.Parent = parent
	UILib.corner(b, 10)
	return b
end

-- A centered modal panel with title + close button. Returns (frame, body Scroll).
function UILib.panel(screen: ScreenGui, titleText: string, size: UDim2): (Frame, ScrollingFrame)
	local frame = Instance.new("Frame")
	frame.Name = titleText
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = size
	frame.BackgroundColor3 = UILib.Theme.DARK
	frame.Visible = false
	frame.Parent = screen
	UILib.corner(frame, 16)
	UILib.pad(frame, 14)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -40, 0, 34)
	title.BackgroundTransparency = 1
	title.Text = titleText
	title.Font = Enum.Font.FredokaOne
	title.TextSize = 22
	title.TextColor3 = UILib.Theme.GOLD
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = frame

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, 0, 0, 0)
	close.Size = UDim2.fromOffset(32, 32)
	close.BackgroundColor3 = UILib.Theme.RED
	close.Text = "✕"
	close.Font = Enum.Font.GothamBold
	close.TextColor3 = Color3.new(1, 1, 1)
	close.Parent = frame
	UILib.corner(close, 8)
	close.Activated:Connect(function() frame.Visible = false end)

	local body = Instance.new("ScrollingFrame")
	body.Position = UDim2.fromOffset(0, 42)
	body.Size = UDim2.new(1, 0, 1, -42)
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.ScrollBarThickness = 4
	body.CanvasSize = UDim2.new()
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.Parent = frame
	UILib.list(body, 8)

	return frame, body
end

function UILib.row(parent: Instance, height: number?): Frame
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, height or 48)
	row.BackgroundColor3 = UILib.Theme.ROW
	row.Parent = parent
	UILib.corner(row, 10)
	UILib.pad(row, 8)
	return row
end

return UILib

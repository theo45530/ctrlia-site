--!strict
-- Panels — the secondary menus: Lumi inventory, Constellation, Daily Dreams,
-- Dawn Gift, Codes, Leaderboard, Trade. Built with UILib; each refreshes from
-- ClientState / server functions when opened. A right-side menu toggles them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local LumiConfig = require(Shared.Config.LumiConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local Util = require(Shared.Util)

local Client = script.Parent
local ClientState = require(Client.ClientState)
local UILib = require(Client.UILib)

local Panels = {}
local T = UILib.Theme
local player = Players.LocalPlayer

local function clear(scroll: Instance)
	for _, c in ipairs(scroll:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
end

local function rarityColor(id: string): Color3
	local ok, r = pcall(RarityConfig.get, id)
	return ok and r.color or Color3.new(1, 1, 1)
end

-- ── LUMI INVENTORY ──────────────────────────────
local function buildInventory(screen: ScreenGui): (Frame, () -> ())
	local frame, body = UILib.panel(screen, "📦 My Lumi", UDim2.fromOffset(380, 480))
	local function refresh()
		clear(body)
		local data = ClientState.data
		local any = false
		for uid, l in pairs(data.lumis or {}) do
			any = true
			local row = UILib.row(body, 64)
			local name = UILib.label(("%s  %s"):format(
				(l.rarity ~= "Common") and ("[" .. l.rarity .. "]") or "",
				LumiConfig.displayName(l.species, l.stage, l.path)), row)
			name.Size = UDim2.new(1, -0, 0, 18)
			name.TextColor3 = rarityColor(l.rarity)
			name.Font = Enum.Font.FredokaOne
			local sub = UILib.label(("Stage %d/4 · %s%s"):format(
				l.stage,
				(l.mutation ~= "None") and (l.mutation .. " · ") or "",
				(uid == data.equipped) and "✅ Equipped" or ""), row)
			sub.Position = UDim2.fromOffset(0, 20)
			sub.TextSize = 12
			sub.TextColor3 = Color3.fromRGB(190, 185, 220)

			local btns = Instance.new("Frame")
			btns.Position = UDim2.fromOffset(0, 38)
			btns.Size = UDim2.new(1, 0, 0, 22)
			btns.BackgroundTransparency = 1
			btns.Parent = row
			UILib.list(btns, 6, true)

			local function mini(txt: string, color: Color3, cb: () -> ())
				local b = Instance.new("TextButton")
				b.Size = UDim2.fromOffset(84, 22)
				b.BackgroundColor3 = color
				b.Text = txt
				b.Font = Enum.Font.GothamBold
				b.TextSize = 12
				b.TextColor3 = Color3.new(1, 1, 1)
				b.Parent = btns
				UILib.corner(b, 6)
				b.Activated:Connect(cb)
			end
			if uid ~= data.equipped then
				mini("Equip", T.ACCENT, function() Remotes.func("EquipLumi"):InvokeServer(uid) end)
			end
			mini("Feed", T.GREEN, function() Remotes.func("FeedLumi"):InvokeServer(uid) end)
			if l.stage >= 4 then
				mini("Ascend ⭐", T.GOLD, function() Remotes.func("AscendLumi"):InvokeServer(uid) end)
			end
			mini("Release ♻️", T.RED, function() Remotes.func("ReleaseLumi"):InvokeServer(uid) end)
		end
		if not any then
			UILib.label("No Lumi yet — hatch a Dream Egg!", body)
		end
	end
	return frame, refresh
end

-- ── CONSTELLATION (collection) ──────────────────
local function buildCollection(screen: ScreenGui): (Frame, () -> ())
	local frame, body = UILib.panel(screen, "📖 Constellation", UDim2.fromOffset(380, 480))
	local function refresh()
		clear(body)
		local data = ClientState.data
		local header = UILib.row(body, 40)
		local pct = (data.codexTotal > 0) and math.floor((data.codexCount / data.codexTotal) * 100) or 0
		local h = UILib.label(("Discovered %d / %d  (%d%%)"):format(data.codexCount or 0, data.codexTotal or 0, pct), header)
		h.Font = Enum.Font.FredokaOne
		h.TextColor3 = T.GOLD

		for speciesId in pairs(LumiConfig.Species) do
			local row = UILib.row(body, 44)
			local name = UILib.label(LumiConfig.displayName(speciesId, 1), row)
			name.Font = Enum.Font.FredokaOne
			name.Size = UDim2.new(1, 0, 0, 18)
			local marks = {}
			for _, rid in ipairs(RarityConfig.Order) do
				local discovered = (data.codex or {})[speciesId .. ":" .. rid]
				table.insert(marks, discovered and rid:sub(1, 1) or "·")
			end
			local sub = UILib.label(table.concat(marks, " "), row)
			sub.Position = UDim2.fromOffset(0, 22)
			sub.TextSize = 13
			sub.TextColor3 = Color3.fromRGB(180, 175, 210)
		end
	end
	return frame, refresh
end

-- ── DAILY DREAMS (quests) ───────────────────────
local function buildQuests(screen: ScreenGui): (Frame, () -> ())
	local frame, body = UILib.panel(screen, "📋 Daily Dreams", UDim2.fromOffset(380, 440))
	local function refresh()
		clear(body)
		local q = ClientState.data.quests or { list = {}, tokens = 0 }
		UILib.label(("🎟️ Tokens: %d"):format(q.tokens or 0), body).TextColor3 = T.GOLD
		for i, quest in ipairs(q.list or {}) do
			local row = UILib.row(body, 58)
			local name = UILib.label(quest.text, row)
			name.Size = UDim2.new(1, -90, 0, 18)
			-- progress bar
			local barBg = Instance.new("Frame")
			barBg.Position = UDim2.fromOffset(0, 30)
			barBg.Size = UDim2.new(1, -90, 0, 12)
			barBg.BackgroundColor3 = T.DARK
			barBg.Parent = row
			UILib.corner(barBg, 6)
			local frac = math.clamp((quest.progress or 0) / math.max(1, quest.goal), 0, 1)
			local fill = Instance.new("Frame")
			fill.Size = UDim2.fromScale(frac, 1)
			fill.BackgroundColor3 = T.GREEN
			fill.BorderSizePixel = 0
			fill.Parent = barBg
			UILib.corner(fill, 6)
			local plabel = UILib.label(("%d/%d"):format(quest.progress or 0, quest.goal), row)
			plabel.Position = UDim2.fromOffset(0, 30)
			plabel.Size = UDim2.new(1, -90, 0, 12)
			plabel.TextSize = 11
			plabel.TextXAlignment = Enum.TextXAlignment.Center

			local claim = Instance.new("TextButton")
			claim.AnchorPoint = Vector2.new(1, 0.5)
			claim.Position = UDim2.new(1, 0, 0.5, 0)
			claim.Size = UDim2.fromOffset(80, 34)
			local done = (quest.progress or 0) >= quest.goal
			claim.BackgroundColor3 = quest.claimed and Color3.fromRGB(90, 85, 110) or (done and T.GOLD or T.PANEL)
			claim.Text = quest.claimed and "Claimed" or (done and ("+" .. quest.stardust) or "…")
			claim.Font = Enum.Font.GothamBold
			claim.TextSize = 13
			claim.TextColor3 = done and not quest.claimed and T.DARK or Color3.new(1, 1, 1)
			claim.Active = done and not quest.claimed
			claim.Parent = row
			UILib.corner(claim, 8)
			if done and not quest.claimed then
				claim.Activated:Connect(function()
					Remotes.func("ClaimQuest"):InvokeServer(i)
				end)
			end
		end
	end
	return frame, refresh
end

-- ── DAWN GIFT ───────────────────────────────────
local function buildDawnGift(screen: ScreenGui): (Frame, () -> ())
	local frame, body = UILib.panel(screen, "🎁 Dawn Gift", UDim2.fromOffset(340, 300))
	local function refresh()
		clear(body)
		task.spawn(function()
			local s = Remotes.func("GetDawnGift"):InvokeServer()
			if not s then return end
			UILib.label(("🔥 Streak: %d days"):format(s.streak or 0), body).TextColor3 = T.GOLD
			local rowPrev = UILib.row(body, 44)
			local rw = s.preview or {}
			UILib.label(("Next: ✨%d%s"):format(rw.stardust or 0, rw.premiumEgg and "  🥚" or ""), rowPrev)
			local claim = UILib.button(s.canClaim and "Claim today's gift ✨" or "Come back tomorrow 🌙",
				s.canClaim and T.GOLD or Color3.fromRGB(90, 85, 110), body)
			claim.TextColor3 = s.canClaim and T.DARK or Color3.new(1, 1, 1)
			claim.Active = s.canClaim
			if s.canClaim then
				claim.Activated:Connect(function()
					local r = Remotes.func("ClaimDawnGift"):InvokeServer()
					if r and r.ok then refresh() end
				end)
			end
		end)
	end
	return frame, refresh
end

-- ── CODES ───────────────────────────────────────
local function buildCodes(screen: ScreenGui): (Frame, () -> ())
	local frame, body = UILib.panel(screen, "🎟️ Codes", UDim2.fromOffset(340, 240))
	local function refresh()
		clear(body)
		local box = Instance.new("TextBox")
		box.Size = UDim2.new(1, 0, 0, 40)
		box.BackgroundColor3 = T.PANEL
		box.PlaceholderText = "Enter a code…"
		box.Text = ""
		box.Font = Enum.Font.Gotham
		box.TextSize = 16
		box.TextColor3 = Color3.new(1, 1, 1)
		box.ClearTextOnFocus = false
		box.Parent = body
		UILib.corner(box, 8)
		local result = UILib.label("", body)
		result.TextXAlignment = Enum.TextXAlignment.Center
		local btn = UILib.button("Redeem", T.ACCENT, body)
		btn.Activated:Connect(function()
			local r = Remotes.func("RedeemCode"):InvokeServer(box.Text)
			if r and r.ok then
				result.Text = "✅ " .. (r.reward or "Redeemed!")
				result.TextColor3 = T.GREEN
			else
				local reason = r and r.reason or "error"
				local msg = ({ invalid = "Invalid code", used = "Already used", slow_down = "Slow down!" })[reason] or reason
				result.Text = "❌ " .. msg
				result.TextColor3 = T.RED
			end
		end)
	end
	return frame, refresh
end

-- ── LEADERBOARD ─────────────────────────────────
local function buildLeaderboard(screen: ScreenGui): (Frame, () -> ())
	local frame, body = UILib.panel(screen, "🏆 Leaderboard", UDim2.fromOffset(340, 460))
	local function refresh()
		clear(body)
		UILib.label("Loading…", body)
		task.spawn(function()
			local top = Remotes.func("GetLeaderboard"):InvokeServer("Radiance")
			clear(body)
			if not top or #top == 0 then
				UILib.label("Be the first to shine ✨", body)
				return
			end
			for i, e in ipairs(top) do
				local row = UILib.row(body, 36)
				local l = UILib.label(("%d.  %s"):format(i, e.name), row)
				l.Size = UDim2.new(1, -80, 1, 0)
				if i <= 3 then l.TextColor3 = T.GOLD end
				local score = UILib.label(Util.abbreviate(e.score), row)
				score.AnchorPoint = Vector2.new(1, 0)
				score.Position = UDim2.new(1, 0, 0, 0)
				score.Size = UDim2.fromOffset(76, 22)
				score.TextXAlignment = Enum.TextXAlignment.Right
			end
		end)
	end
	return frame, refresh
end

-- ── TRADE ───────────────────────────────────────
local function buildTrade(screen: ScreenGui): (Frame, () -> ())
	local frame, body = UILib.panel(screen, "🤝 Trade", UDim2.fromOffset(400, 500))
	local selected: { [string]: boolean } = {}

	local function refresh()
		clear(body)
		local trade = ClientState.data.trade
		if type(trade) ~= "table" then
			-- no active session: pending accept + invite others
			UILib.label("Accept an incoming request:", body)
			local rowA = UILib.row(body, 40)
			UILib.list(rowA, 6, true)
			local acc = Instance.new("TextButton")
			acc.Size = UDim2.fromOffset(140, 24); acc.BackgroundColor3 = T.GREEN
			acc.Text = "Accept request"; acc.Font = Enum.Font.GothamBold; acc.TextSize = 13
			acc.TextColor3 = Color3.new(1,1,1); acc.Parent = rowA; UILib.corner(acc, 6)
			acc.Activated:Connect(function() Remotes.func("TradeRespond"):InvokeServer(true); refresh() end)
			local dec = Instance.new("TextButton")
			dec.Size = UDim2.fromOffset(90, 24); dec.BackgroundColor3 = T.RED
			dec.Text = "Decline"; dec.Font = Enum.Font.GothamBold; dec.TextSize = 13
			dec.TextColor3 = Color3.new(1,1,1); dec.Parent = rowA; UILib.corner(dec, 6)
			dec.Activated:Connect(function() Remotes.func("TradeRespond"):InvokeServer(false) end)

			UILib.label("Invite a player:", body)
			for _, other in ipairs(Players:GetPlayers()) do
				if other ~= player then
					local row = UILib.row(body, 36)
					UILib.label(other.DisplayName, row).Size = UDim2.new(1, -100, 1, 0)
					local inv = Instance.new("TextButton")
					inv.AnchorPoint = Vector2.new(1, 0.5)
					inv.Position = UDim2.new(1, 0, 0.5, 0)
					inv.Size = UDim2.fromOffset(90, 28)
					inv.BackgroundColor3 = T.ACCENT
					inv.Text = "Invite"; inv.Font = Enum.Font.GothamBold; inv.TextSize = 13
					inv.TextColor3 = Color3.new(1,1,1); inv.Parent = row; UILib.corner(inv, 6)
					inv.Activated:Connect(function() Remotes.func("TradeRequest"):InvokeServer(other.UserId) end)
				end
			end
			return
		end

		-- active session
		local partner = Players:GetPlayerByUserId(trade.partner)
		UILib.label(("Trading with %s"):format(partner and partner.DisplayName or "?"), body).TextColor3 = T.GOLD
		UILib.label(("Their offer: %d Lumi %s"):format(#(trade.theirOffer or {}),
			trade.theirConfirm and "✅" or "…"), body).TextColor3 = T.GREEN

		UILib.label("Your Lumi (tap to offer, max 4):", body)
		for uid, l in pairs(ClientState.data.lumis or {}) do
			if uid ~= ClientState.data.equipped then
				local row = UILib.row(body, 32)
				local on = selected[uid]
				row.BackgroundColor3 = on and T.ACCENT or T.ROW
				local lbl = UILib.label(("%s %s"):format(l.rarity, LumiConfig.displayName(l.species, l.stage, l.path)), row)
				lbl.Size = UDim2.new(1, 0, 1, 0)
				local btn = Instance.new("TextButton")
				btn.Size = UDim2.fromScale(1,1); btn.BackgroundTransparency = 1; btn.Text = ""
				btn.Parent = row
				btn.Activated:Connect(function()
					selected[uid] = not selected[uid]
					refresh()
				end)
			end
		end

		local updateBtn = UILib.button("Update Offer", T.ACCENT, body)
		updateBtn.Activated:Connect(function()
			local list = {}
			for uid, on in pairs(selected) do if on then table.insert(list, uid) end end
			Remotes.func("TradeOffer"):InvokeServer(list)
		end)
		local confirmBtn = UILib.button(trade.yourConfirm and "✅ Confirmed (tap to undo)" or "Confirm Trade",
			trade.yourConfirm and T.GREEN or T.GOLD, body)
		confirmBtn.TextColor3 = trade.yourConfirm and Color3.new(1,1,1) or T.DARK
		confirmBtn.Activated:Connect(function()
			Remotes.func("TradeConfirm"):InvokeServer(not trade.yourConfirm)
		end)
		local cancelBtn = UILib.button("Cancel", T.RED, body)
		cancelBtn.Activated:Connect(function()
			selected = {}
			Remotes.func("TradeCancel"):InvokeServer()
		end)
	end
	return frame, refresh
end

-- ── ASSEMBLY ────────────────────────────────────
function Panels.build(screen: ScreenGui)
	local defs = {
		{ icon = "📦", title = "Lumi",         build = buildInventory },
		{ icon = "📖", title = "Constellation",build = buildCollection },
		{ icon = "📋", title = "Dreams",       build = buildQuests },
		{ icon = "🎁", title = "Gift",         build = buildDawnGift },
		{ icon = "🏆", title = "Ranks",        build = buildLeaderboard },
		{ icon = "🤝", title = "Trade",        build = buildTrade },
		{ icon = "🎟️", title = "Codes",        build = buildCodes },
	}

	-- right-side menu column
	local menu = Instance.new("Frame")
	menu.AnchorPoint = Vector2.new(1, 0.5)
	menu.Position = UDim2.new(1, -12, 0.5, 0)
	menu.Size = UDim2.fromOffset(56, #defs * 60)
	menu.BackgroundTransparency = 1
	menu.Parent = screen
	UILib.list(menu, 6)

	local frames = {}
	local refreshers = {}
	for _, def in ipairs(defs) do
		local frame, refresh = def.build(screen)
		frames[def.title] = frame
		refreshers[def.title] = refresh

		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(56, 54)
		b.BackgroundColor3 = T.DARK
		b.BackgroundTransparency = 0.1
		b.Text = def.icon .. "\n" .. def.title
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Parent = menu
		UILib.corner(b, 12)
		b.Activated:Connect(function()
			local wasOpen = frame.Visible
			for _, f in pairs(frames) do f.Visible = false end
			frame.Visible = not wasOpen
			if frame.Visible then refresh() end
		end)
	end

	-- live-refresh open panels only on structural changes (not currency ticks),
	-- and never auto-refresh input/expensive panels (they refetch on open).
	local NO_AUTO = { Gift = true, Ranks = true, Codes = true }
	ClientState.subscribeStructural(function()
		for title, frame in pairs(frames) do
			if frame.Visible and not NO_AUTO[title] then
				refreshers[title]()
			end
		end
	end)
end

return Panels

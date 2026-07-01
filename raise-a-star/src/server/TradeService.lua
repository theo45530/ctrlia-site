--!strict
-- TradeService — safe two-party Lumi trading. Server-authoritative:
--   • ownership is re-validated at EXECUTION time (not just when offered), so a
--     Lumi can't be duped by offering it in two places.
--   • any change to an offer resets both confirmations.
--   • a player can be in at most one session; equipped Lumi can't be offered.
--   • swap is atomic — either both sides move or neither does.

local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)
local IslandService = require(Server.IslandService)
local RateLimiter = require(Server.RateLimiter)

local TradeService = {}

local MAX_OFFER = 4

-- userId -> sessionId ; sessions[sessionId] = { a, b, offers = {[uid]=list}, confirmed = {} }
local playerSession: { [number]: string } = {}
local sessions: { [string]: any } = {}
local pendingRequests: { [number]: number } = {} -- targetUserId -> requesterUserId

local function toast(player: Player, text: string)
	if player then
		Remotes.event("Toast"):FireClient(player, { text = text })
	end
end

local function sessionIdFor(a: number, b: number): string
	return (a < b) and (a .. "_" .. b) or (b .. "_" .. a)
end

local function pushState(session: any)
	for _, uid in ipairs({ session.a, session.b }) do
		local player = Players:GetPlayerByUserId(uid)
		if player then
			Remotes.event("ProfileUpdated"):FireClient(player, {
				trade = {
					partner = (uid == session.a) and session.b or session.a,
					yourOffer = session.offers[uid],
					theirOffer = session.offers[(uid == session.a) and session.b or session.a],
					yourConfirm = session.confirmed[uid],
					theirConfirm = session.confirmed[(uid == session.a) and session.b or session.a],
				},
			})
		end
	end
end

local function endSession(session: any, reason: string?)
	for _, uid in ipairs({ session.a, session.b }) do
		playerSession[uid] = nil
		local p = Players:GetPlayerByUserId(uid)
		if p then
			Remotes.event("ProfileUpdated"):FireClient(p, { trade = false })
			if reason then toast(p, reason) end
		end
	end
	sessions[sessionIdFor(session.a, session.b)] = nil
end

function TradeService.request(player: Player, targetUserId: number): any
	if not RateLimiter.check(player, "traderq", 6, 20) then
		return { ok = false, reason = "slow_down" }
	end
	if playerSession[player.UserId] then return { ok = false, reason = "in_trade" } end
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target or target == player then return { ok = false, reason = "no_target" } end
	if playerSession[targetUserId] then return { ok = false, reason = "target_busy" } end

	pendingRequests[targetUserId] = player.UserId
	toast(target, ("🤝 %s wants to trade — open Trade to accept"):format(player.Name))
	return { ok = true }
end

function TradeService.respond(player: Player, accept: boolean): any
	local requesterId = pendingRequests[player.UserId]
	pendingRequests[player.UserId] = nil
	if not requesterId then return { ok = false, reason = "no_request" } end
	local requester = Players:GetPlayerByUserId(requesterId)
	if not accept then
		if requester then toast(requester, ("%s declined the trade"):format(player.Name)) end
		return { ok = true, accepted = false }
	end
	if not requester then return { ok = false, reason = "requester_left" } end
	if playerSession[player.UserId] or playerSession[requesterId] then
		return { ok = false, reason = "busy" }
	end

	local session = {
		a = requesterId, b = player.UserId,
		offers = { [requesterId] = {}, [player.UserId] = {} },
		confirmed = { [requesterId] = false, [player.UserId] = false },
	}
	sessions[sessionIdFor(session.a, session.b)] = session
	playerSession[requesterId] = sessionIdFor(session.a, session.b)
	playerSession[player.UserId] = sessionIdFor(session.a, session.b)
	pushState(session)
	return { ok = true, accepted = true }
end

function TradeService.setOffer(player: Player, uidList: { string }): any
	local sid = playerSession[player.UserId]
	local session = sid and sessions[sid]
	if not session then return { ok = false, reason = "no_session" } end
	local profile = PlayerData.get(player)
	if not profile then return { ok = false } end

	local clean = {}
	local seen = {}
	for _, uid in ipairs(uidList) do
		uid = tostring(uid)
		if not seen[uid] and profile.lumis[uid] and uid ~= profile.equipped then
			seen[uid] = true
			table.insert(clean, uid)
			if #clean >= MAX_OFFER then break end
		end
	end
	session.offers[player.UserId] = clean
	-- any change invalidates both confirmations
	session.confirmed[session.a] = false
	session.confirmed[session.b] = false
	pushState(session)
	return { ok = true }
end

local function executeSwap(session: any): boolean
	local pa = Players:GetPlayerByUserId(session.a)
	local pb = Players:GetPlayerByUserId(session.b)
	if not pa or not pb then return false end
	local profA = PlayerData.get(pa)
	local profB = PlayerData.get(pb)
	if not profA or not profB then return false end

	-- re-validate ownership NOW (dupe protection)
	for _, uid in ipairs(session.offers[session.a]) do
		if not profA.lumis[uid] or uid == profA.equipped then return false end
	end
	for _, uid in ipairs(session.offers[session.b]) do
		if not profB.lumis[uid] or uid == profB.equipped then return false end
	end

	-- move A→B
	for _, uid in ipairs(session.offers[session.a]) do
		local lumi = profA.lumis[uid]
		profA.lumis[uid] = nil
		profB.lumis[uid] = lumi
	end
	-- move B→A
	for _, uid in ipairs(session.offers[session.b]) do
		local lumi = profB.lumis[uid]
		profB.lumis[uid] = nil
		profA.lumis[uid] = lumi
	end

	PlayerData.markDirty(pa)
	PlayerData.markDirty(pb)
	PlayerData.save(pa, true)
	PlayerData.save(pb, true)

	for _, p in ipairs({ pa, pb }) do
		local prof = PlayerData.get(p)
		Remotes.event("ProfileUpdated"):FireClient(p, { lumis = prof.lumis })
		IslandService.recompute(p)
		toast(p, "✅ Trade complete!")
	end
	return true
end

function TradeService.confirm(player: Player, confirmed: boolean): any
	local sid = playerSession[player.UserId]
	local session = sid and sessions[sid]
	if not session then return { ok = false, reason = "no_session" } end
	session.confirmed[player.UserId] = confirmed and true or false
	pushState(session)

	if session.confirmed[session.a] and session.confirmed[session.b] then
		local ok = executeSwap(session)
		endSession(session, ok and nil or "⚠️ Trade failed — items changed. Cancelled.")
	end
	return { ok = true }
end

function TradeService.cancel(player: Player): any
	local sid = playerSession[player.UserId]
	local session = sid and sessions[sid]
	if session then
		endSession(session, "❌ Trade cancelled")
	end
	return { ok = true }
end

function TradeService.start()
	Remotes.func("TradeRequest").OnServerInvoke = function(player, targetUserId)
		return TradeService.request(player, tonumber(targetUserId) or 0)
	end
	Remotes.func("TradeRespond").OnServerInvoke = function(player, accept)
		return TradeService.respond(player, accept == true)
	end
	Remotes.func("TradeOffer").OnServerInvoke = function(player, uidList)
		return TradeService.setOffer(player, typeof(uidList) == "table" and uidList or {})
	end
	Remotes.func("TradeConfirm").OnServerInvoke = function(player, confirmed)
		return TradeService.confirm(player, confirmed == true)
	end
	Remotes.func("TradeCancel").OnServerInvoke = function(player)
		return TradeService.cancel(player)
	end

	Players.PlayerRemoving:Connect(function(player)
		pendingRequests[player.UserId] = nil
		local sid = playerSession[player.UserId]
		if sid and sessions[sid] then
			endSession(sessions[sid], "❌ Partner left — trade cancelled")
		end
	end)
end

return TradeService

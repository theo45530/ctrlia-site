--!strict
-- Remotes — single source of truth for the client/server network surface.
-- The server calls Remotes.init() once to create the instances; both sides use
-- Remotes.event(name) / Remotes.func(name) to fetch them safely.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local FOLDER_NAME = "RaiseAStarRemotes"

-- Declared surface. Keep this list authoritative.
Remotes.Events = {
	-- server → client
	"ProfileUpdated",   -- full/partial profile sync payload
	"StarbloomReveal",  -- play the evolution cinematic { species, rarity, mutation, stage, tier }
	"AscendReveal",     -- play the Ascend/enshrine cinematic
	"IslandTier",       -- set island visual tier { tier }
	"Toast",            -- lightweight client notification { text }
	"DreamStorm",       -- server-wide event broadcast { active, endsAt }
	"Codex",            -- collection/constellation sync { discovered, completion }
	-- client → server
	"CollectTide",      -- collect accumulated Light Tide
}

Remotes.Functions = {
	"Hatch",        -- (count?) -> { lumis = {...} }
	"FeedLumi",     -- (uid) -> { ok }
	"EquipLumi",    -- (uid) -> { ok }
	"ReleaseLumi",  -- (uid) -> { ok, stardust } (recycle a Lumi for Stardust)
	"AscendLumi",   -- (uid) -> enshrine a maxed Lumi for a permanent multiplier
	"GetProfile",   -- () -> profile snapshot
	"PromptPurchase", -- (kind, key) -> server triggers MarketplaceService prompt
	"GetShopInfo",  -- () -> live prices via GetProductInfo
	"ClaimDawnGift", -- () -> { ok, reward, streak }
	"GetDawnGift",  -- () -> { canClaim, streak, nextIndex }
	"GetQuests",    -- () -> { day, quests }
	"ClaimQuest",   -- (index) -> { ok, reward }
	"RedeemCode",   -- (code) -> { ok, reward, reason }
	"GetLeaderboard", -- (boardKey) -> sorted entries
	-- trading
	"TradeRequest", -- (targetUserId) -> { ok }
	"TradeRespond", -- (accept) -> { ok }
	"TradeOffer",   -- (uidList) -> { ok } set your offered Lumi
	"TradeConfirm", -- (confirmed) -> { ok }
	"TradeCancel",  -- () -> { ok }
}

local function folder(): Folder
	local f = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if not f then
		if RunService:IsServer() then
			f = Instance.new("Folder")
			f.Name = FOLDER_NAME
			f.Parent = ReplicatedStorage
		else
			f = ReplicatedStorage:WaitForChild(FOLDER_NAME, 30)
		end
	end
	return f :: Folder
end

-- Server-only: create every remote instance up front.
function Remotes.init()
	assert(RunService:IsServer(), "Remotes.init() must run on the server")
	local f = folder()
	for _, name in ipairs(Remotes.Events) do
		if not f:FindFirstChild(name) then
			local r = Instance.new("RemoteEvent")
			r.Name = name
			r.Parent = f
		end
	end
	for _, name in ipairs(Remotes.Functions) do
		if not f:FindFirstChild(name) then
			local r = Instance.new("RemoteFunction")
			r.Name = name
			r.Parent = f
		end
	end
end

function Remotes.event(name: string): RemoteEvent
	local f = folder()
	local r = f:FindFirstChild(name)
	if not r and RunService:IsClient() then
		r = f:WaitForChild(name, 30)
	end
	return r :: RemoteEvent
end

function Remotes.func(name: string): RemoteFunction
	local f = folder()
	local r = f:FindFirstChild(name)
	if not r and RunService:IsClient() then
		r = f:WaitForChild(name, 30)
	end
	return r :: RemoteFunction
end

return Remotes

--!strict
-- PlayerDataService — load/save player profiles with a single DataStore,
-- session caching, throttled autosave, BindToClose flush, and a clean default
-- schema. Other services read/mutate the in-memory profile and call markDirty().
--
-- This is intentionally dependency-light (no ProfileService) so it drops into a
-- fresh place. For production scale, swap the DataStore calls for ProfileService
-- or a session-lock library — the public API here stays the same.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local LumiConfig = require(Shared.Config.LumiConfig)

local PlayerDataService = {}

type LumiData = {
	uid: string,
	species: string,
	rarity: string,
	mutation: string,
	stage: number,   -- 1..4
	growth: number,  -- progress toward next stage
	born: number,    -- os.time at hatch
	path: string?,   -- divergent branch, chosen at stage 3 (nil while stage <= 2)
}

export type Profile = {
	version: number,
	stardust: number,
	lumis: { [string]: LumiData },
	equipped: string?,    -- uid of active Lumi
	islandTier: number,
	lastSeen: number,     -- os.time of last save / leave (for offline tide)
	stats: { hatches: number, evolutions: number },
	processedReceipts: { [string]: boolean }, -- ProcessReceipt idempotency

	-- progression / LiveOps
	dawnGift: { streak: number, lastClaimDay: number, index: number },
	quests: { day: number, list: { any }, tokens: number },
	dailyMetrics: { [string]: number }, -- resets each day: hatches/feeds/collects/…
	ascend: { count: number, multiplier: number, stars: { any } },
	codex: { [string]: boolean },       -- discovered "species:rarity" combos
	redeemedCodes: { [string]: boolean },
}

local store = DataStoreService:GetDataStore(GameConfig.Save.DataStoreName)

-- session state
local profiles: { [number]: Profile } = {}
local dirty: { [number]: boolean } = {}
local loaded: { [number]: boolean } = {}

local CURRENT_VERSION = 1

-- Collision-proof across sessions/servers (GUID), readable prefix for logs.
local function makeUid(): string
	return "L_" .. HttpService:GenerateGUID(false)
end

local function defaultProfile(): Profile
	return {
		version = CURRENT_VERSION,
		stardust = 200, -- small starter grant so the first hatch is reachable
		lumis = {},
		equipped = nil,
		islandTier = 0,
		lastSeen = os.time(),
		stats = { hatches = 0, evolutions = 0 },
		processedReceipts = {},

		dawnGift = { streak = 0, lastClaimDay = 0, index = 0 },
		quests = { day = 0, list = {}, tokens = 0 },
		dailyMetrics = {},
		ascend = { count = 0, multiplier = 1.0, stars = {} },
		codex = {},
		redeemedCodes = {},
		cosmetics = {},     -- owned cosmetic ids
		pendingEggs = 0,    -- premium eggs waiting to be opened
	}
end

-- Migrate older schemas forward. Add cases as the schema evolves.
local function migrate(data: any): Profile
	if type(data) ~= "table" then
		return defaultProfile()
	end
	local p = defaultProfile()
	for k, v in pairs(data) do
		(p :: any)[k] = v
	end
	-- backfill any nested structure a partial/older save might be missing
	local shape = defaultProfile()
	for key, defaultVal in pairs(shape) do
		if type(defaultVal) == "table" and type((p :: any)[key]) == "table" then
			for subKey, subVal in pairs(defaultVal) do
				if (p :: any)[key][subKey] == nil then
					(p :: any)[key][subKey] = subVal
				end
			end
		elseif (p :: any)[key] == nil then
			(p :: any)[key] = defaultVal
		end
	end
	p.version = CURRENT_VERSION
	return p
end

-- Grant the player a starter Lumi the very first time they load.
local function ensureStarter(profile: Profile)
	if next(profile.lumis) ~= nil then
		return
	end
	local uid = makeUid()
	profile.lumis[uid] = {
		uid = uid,
		species = LumiConfig.StarterSpecies,
		rarity = "Common",
		mutation = "None",
		stage = 1,
		growth = 0,
		born = os.time(),
		path = nil,
	}
	profile.equipped = uid
end

local KEY = function(userId: number): string
	return GameConfig.Save.KeyPrefix .. tostring(userId)
end

-- Public ────────────────────────────────────────

function PlayerDataService.get(player: Player): Profile?
	return profiles[player.UserId]
end

function PlayerDataService.markDirty(player: Player)
	dirty[player.UserId] = true
end

function PlayerDataService.makeUid(): string
	return makeUid()
end

-- Loads (or creates) a profile. Retries the DataStore a few times.
function PlayerDataService.load(player: Player): Profile
	local userId = player.UserId
	if profiles[userId] then
		return profiles[userId]
	end

	local data
	local ok = false
	for attempt = 1, 4 do
		local success, result = pcall(function()
			return store:GetAsync(KEY(userId))
		end)
		if success then
			data = result
			ok = true
			break
		else
			warn(("[PlayerData] load attempt %d failed for %s: %s"):format(attempt, player.Name, tostring(result)))
			task.wait(2 ^ attempt)
		end
	end

	local profile: Profile
	if ok then
		profile = data and migrate(data) or defaultProfile()
	else
		-- Could not reach the DataStore: give a session profile but DO NOT save
		-- over good data. Mark as not-loaded so save() skips it.
		warn(("[PlayerData] using volatile profile for %s (DataStore unreachable)"):format(player.Name))
		profile = defaultProfile()
		profiles[userId] = profile
		return profile
	end

	ensureStarter(profile)
	profiles[userId] = profile
	loaded[userId] = true
	return profile
end

-- Persists one player's profile. Safe to call often; only writes when dirty
-- (or when `force`). Returns true on success.
function PlayerDataService.save(player: Player, force: boolean?): boolean
	local userId = player.UserId
	local profile = profiles[userId]
	if not profile then
		return false
	end
	if not loaded[userId] then
		return false -- never overwrite real data with a volatile session profile
	end
	if not force and not dirty[userId] then
		return true
	end

	profile.lastSeen = os.time()

	local ok = false
	for attempt = 1, 4 do
		local success, err = pcall(function()
			store:UpdateAsync(KEY(userId), function(_old)
				return profile
			end)
		end)
		if success then
			ok = true
			dirty[userId] = false
			break
		else
			warn(("[PlayerData] save attempt %d failed for %s: %s"):format(attempt, player.Name, tostring(err)))
			task.wait(2 ^ attempt)
		end
	end
	return ok
end

function PlayerDataService.release(player: Player)
	local userId = player.UserId
	PlayerDataService.save(player, true)
	profiles[userId] = nil
	dirty[userId] = nil
	loaded[userId] = nil
end

-- Wire up lifecycle + autosave loop. Call once from the bootstrap.
function PlayerDataService.start()
	Players.PlayerRemoving:Connect(function(player)
		PlayerDataService.release(player)
	end)

	-- autosave loop
	task.spawn(function()
		while true do
			task.wait(GameConfig.Save.AutosaveSeconds)
			for _, player in ipairs(Players:GetPlayers()) do
				PlayerDataService.save(player, false)
			end
		end
	end)

	-- flush on shutdown
	game:BindToClose(function()
		if RunService:IsStudio() then
			return
		end
		for _, player in ipairs(Players:GetPlayers()) do
			task.spawn(function()
				PlayerDataService.save(player, true)
			end)
		end
		task.wait(3)
	end)
end

return PlayerDataService

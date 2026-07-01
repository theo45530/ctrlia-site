--!strict
-- QuestService — Daily Dreams. Rolls 3 quests/day, tracks daily metrics that
-- other services report via QuestService.bump(), and pays out on claim. Progress
-- is always visible (no pure-RNG frustration). Token milestone → weekly cosmetic.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProgressionConfig = require(Shared.Config.ProgressionConfig)
local Remotes = require(Shared.Remotes)
local Util = require(Shared.Util)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)
local Rewards = require(Server.Rewards)

local QuestService = {}

local rng = Random.new()

local function rollQuests()
	local pool = table.clone(ProgressionConfig.QuestPool)
	local out = {}
	for _ = 1, math.min(ProgressionConfig.QuestCount, #pool) do
		local i = rng:NextInteger(1, #pool)
		local q = table.remove(pool, i)
		table.insert(out, {
			id = q.id, text = q.text, metric = q.metric, goal = q.goal,
			stardust = q.stardust, tokens = q.tokens,
			progress = 0, claimed = false,
		})
	end
	return out
end

-- Ensure the player's quests match today; reset metrics on a new day.
function QuestService.ensureDaily(player: Player)
	local profile = PlayerData.get(player)
	if not profile then return end
	local today = Util.dayNumber()
	if profile.quests.day ~= today then
		profile.quests.day = today
		profile.quests.list = rollQuests()
		profile.dailyMetrics = {}
		PlayerData.markDirty(player)
	end
end

local function recompute(profile: any)
	for _, q in ipairs(profile.quests.list) do
		q.progress = math.min(q.goal, profile.dailyMetrics[q.metric] or 0)
	end
end

function QuestService.sync(player: Player)
	local profile = PlayerData.get(player)
	if not profile then return end
	Remotes.event("ProfileUpdated"):FireClient(player, {
		quests = profile.quests,
	})
end

-- Called by other services when the player does something quest-worthy.
function QuestService.bump(player: Player, metric: string, amount: number)
	local profile = PlayerData.get(player)
	if not profile then return end
	QuestService.ensureDaily(player)
	profile.dailyMetrics[metric] = (profile.dailyMetrics[metric] or 0) + amount
	recompute(profile)
	PlayerData.markDirty(player)
	QuestService.sync(player)
end

function QuestService.getQuests(player: Player): any
	QuestService.ensureDaily(player)
	local profile = PlayerData.get(player)
	return profile and { day = profile.quests.day, quests = profile.quests.list, tokens = profile.quests.tokens } or nil
end

function QuestService.claim(player: Player, index: number): any
	local profile = PlayerData.get(player)
	if not profile then return { ok = false } end
	QuestService.ensureDaily(player)
	local q = profile.quests.list[index]
	if not q then return { ok = false, reason = "no_quest" } end
	if q.claimed then return { ok = false, reason = "claimed" } end
	if q.progress < q.goal then return { ok = false, reason = "incomplete" } end

	q.claimed = true
	profile.quests.tokens += q.tokens
	local summary = Rewards.apply(player, { stardust = q.stardust })

	-- token milestone → guaranteed weekly cosmetic (visible progress)
	local tr = ProgressionConfig.TokenReward
	if profile.quests.tokens >= tr.at and not profile.cosmetics[tr.cosmetic] then
		Rewards.apply(player, { cosmetic = tr.cosmetic })
		profile.quests.tokens -= tr.at
		Remotes.event("Toast"):FireClient(player, { text = "🎀 Token track complete: " .. tr.cosmetic .. "!" })
	end

	PlayerData.markDirty(player)
	QuestService.sync(player)
	return { ok = true, reward = summary, tokens = profile.quests.tokens }
end

function QuestService.start()
	Remotes.func("GetQuests").OnServerInvoke = function(player)
		return QuestService.getQuests(player)
	end
	Remotes.func("ClaimQuest").OnServerInvoke = function(player, index)
		return QuestService.claim(player, tonumber(index) or 0)
	end
end

return QuestService

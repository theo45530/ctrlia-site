--!strict
-- DailyRewardService — the Dawn Gift. Escalating 7-day cycle. Missing a day
-- SOFTENS the streak (drops a couple days) instead of nuking it to zero — return
-- traction without the toxic loss-aversion pattern (GDD garde-fous).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProgressionConfig = require(Shared.Config.ProgressionConfig)
local Remotes = require(Shared.Remotes)
local Util = require(Shared.Util)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)
local Rewards = require(Server.Rewards)

local DailyRewardService = {}

local function rewardForIndex(index: number)
	local list = ProgressionConfig.DawnGift.Rewards
	local i = ((index - 1) % #list) + 1
	return list[i]
end

function DailyRewardService.status(player: Player): any
	local profile = PlayerData.get(player)
	if not profile then return nil end
	local today = Util.dayNumber()
	local dg = profile.dawnGift
	local canClaim = dg.lastClaimDay ~= today
	return {
		canClaim = canClaim,
		streak = dg.streak,
		nextIndex = dg.index + 1,
		preview = rewardForIndex(dg.index + 1),
	}
end

function DailyRewardService.claim(player: Player): any
	local profile = PlayerData.get(player)
	if not profile then return { ok = false } end
	local today = Util.dayNumber()
	local dg = profile.dawnGift

	if dg.lastClaimDay == today then
		return { ok = false, reason = "already_claimed" }
	end

	-- streak logic: consecutive day → +1; a gap → soften instead of reset
	if dg.lastClaimDay == today - 1 then
		dg.streak += 1
	elseif dg.lastClaimDay == 0 then
		dg.streak = 1
	else
		local gap = today - dg.lastClaimDay
		dg.streak = math.max(1, dg.streak - ProgressionConfig.DawnGift.MissSoftenDrop * (gap - 1))
	end

	dg.index += 1
	dg.lastClaimDay = today

	local reward = rewardForIndex(dg.index)
	local summary = Rewards.apply(player, reward)

	local streakStar = (dg.streak % ProgressionConfig.DawnGift.StreakStarEvery == 0)
	if streakStar then
		Remotes.event("Toast"):FireClient(player, { text = ("⭐ Streak Star! %d days"):format(dg.streak) })
	end

	PlayerData.markDirty(player)
	Remotes.event("ProfileUpdated"):FireClient(player, { dawnGift = dg })
	return { ok = true, reward = summary, streak = dg.streak }
end

function DailyRewardService.start()
	Remotes.func("ClaimDawnGift").OnServerInvoke = function(player)
		return DailyRewardService.claim(player)
	end
	Remotes.func("GetDawnGift").OnServerInvoke = function(player)
		return DailyRewardService.status(player)
	end
end

return DailyRewardService

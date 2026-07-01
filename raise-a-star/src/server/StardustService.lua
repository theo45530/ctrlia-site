--!strict
-- StardustService — the Light Tide. Accrues Stardust over time from the player's
-- Lumi collection, both online (tick) and offline (computed on join, capped 8h).
-- Players collect the pooled tide; Auto-Collect pass collects it automatically.

local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Remotes = require(Shared.Remotes)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)
local LumiMath = require(Server.LumiMath)

local StardustService = {}

-- Per-session pooled, uncollected tide (kept out of the saved profile until
-- collected so a crash never grants un-collected currency).
local pool: { [number]: number } = {}

-- Injected to avoid require cycles (Quest/Rewards depend on StardustService).
local stardustMultFn: ((Player) -> number)? = nil
local autoCollectFn: ((Player) -> boolean)? = nil
local collectHook: ((Player) -> ())? = nil

function StardustService.setMultiplierResolver(fn: (Player) -> number)
	stardustMultFn = fn
end
function StardustService.setAutoCollectResolver(fn: (Player) -> boolean)
	autoCollectFn = fn
end
function StardustService.setCollectHook(fn: (Player) -> ())
	collectHook = fn
end

local function multFor(player: Player): number
	return stardustMultFn and stardustMultFn(player) or 1.0
end

function StardustService.getPool(player: Player): number
	return pool[player.UserId] or 0
end

-- Compute & grant offline tide once when the player joins.
function StardustService.applyOffline(player: Player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local elapsed = math.max(0, os.time() - (profile.lastSeen or os.time()))
	elapsed = math.min(elapsed, GameConfig.LightTide.OfflineCapSeconds)
	if elapsed <= 0 then
		return
	end
	local rate = LumiMath.totalTide(profile.lumis) * GameConfig.LightTide.OfflineEfficiency
	local gained = math.floor(rate * elapsed * multFor(player))
	if gained > 0 then
		pool[player.UserId] = (pool[player.UserId] or 0) + gained
		StardustService.syncPool(player)
		Remotes.event("Toast"):FireClient(player, {
			text = ("🌙 While you were away your Lumi gathered %d Stardust"):format(gained),
		})
	end
end

-- Move pooled tide into spendable Stardust. `manual` = player pressed Collect
-- (counts toward the collect quest); auto-collect ticks pass false.
function StardustService.collect(player: Player, manual: boolean?): number
	local profile = PlayerData.get(player)
	if not profile then
		return 0
	end
	local amount = math.floor(pool[player.UserId] or 0)
	if amount <= 0 then
		return 0
	end
	pool[player.UserId] = 0
	profile.stardust += amount
	PlayerData.markDirty(player)
	StardustService.syncPool(player)
	StardustService.sync(player)
	if manual and collectHook then
		collectHook(player)
	end
	return amount
end

function StardustService.syncPool(player: Player)
	Remotes.event("ProfileUpdated"):FireClient(player, { tidePool = math.floor(pool[player.UserId] or 0) })
end

function StardustService.sync(player: Player)
	local profile = PlayerData.get(player)
	if profile then
		Remotes.event("ProfileUpdated"):FireClient(player, { stardust = profile.stardust })
	end
end

function StardustService.start()
	Remotes.event("CollectTide").OnServerEvent:Connect(function(player)
		StardustService.collect(player, true)
	end)

	-- accrual tick
	task.spawn(function()
		while true do
			task.wait(GameConfig.LightTide.TickSeconds)
			for _, player in ipairs(Players:GetPlayers()) do
				local profile = PlayerData.get(player)
				if profile then
					local rate = LumiMath.totalTide(profile.lumis) * multFor(player)
					local add = rate * GameConfig.LightTide.TickSeconds
					if add > 0 then
						pool[player.UserId] = (pool[player.UserId] or 0) + add
						if autoCollectFn and autoCollectFn(player) then
							StardustService.collect(player)
						else
							StardustService.syncPool(player)
						end
					end
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		pool[player.UserId] = nil
	end)
end

return StardustService

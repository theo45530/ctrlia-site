--!strict
-- Server bootstrap. This script (ServerScriptService.Server) owns the lifecycle:
-- creates remotes, starts every service, and handles each player's join sequence.

local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.PlayerDataService)
local StardustService = require(script.StardustService)
local HatchService = require(script.HatchService)
local EvolutionService = require(script.EvolutionService)
local IslandService = require(script.IslandService)
local MonetizationService = require(script.MonetizationService)

-- 1) network surface must exist before clients ask for it
Remotes.init()

-- 2) start services
PlayerData.start()
StardustService.start()
HatchService.start()
EvolutionService.start()
MonetizationService.start()

-- inject cross-service resolvers (kept out of requires to avoid cycles)
HatchService.setLuckResolver(MonetizationService.luckMult)

-- GetProfile lets the client pull a full snapshot on demand
Remotes.func("GetProfile").OnServerInvoke = function(player)
	local profile = PlayerData.get(player)
	if not profile then
		return nil
	end
	return {
		stardust = profile.stardust,
		lumis = profile.lumis,
		equipped = profile.equipped,
		islandTier = profile.islandTier,
		stats = profile.stats,
		tidePool = StardustService.getPool(player),
	}
end

-- 3) per-player join sequence
local function onPlayerAdded(player: Player)
	PlayerData.load(player)
	MonetizationService.onJoin(player)   -- resolve pass ownership first…
	StardustService.applyOffline(player) -- …so offline tide uses the right multiplier
	IslandService.push(player)

	-- send an initial snapshot
	local profile = PlayerData.get(player)
	if profile then
		Remotes.event("ProfileUpdated"):FireClient(player, {
			stardust = profile.stardust,
			lumis = profile.lumis,
			equipped = profile.equipped,
			stats = profile.stats,
			tidePool = StardustService.getPool(player),
		})
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
-- handle players who joined before the script ran (Studio fast start)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

print("[RaiseAStar] Server ready 🌟")

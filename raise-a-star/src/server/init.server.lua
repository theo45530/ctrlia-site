--!strict
-- Server bootstrap. Owns the lifecycle: creates remotes, starts every service,
-- injects cross-service resolvers (to avoid require cycles), builds the world,
-- and handles each player's join sequence.

local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

-- core
local PlayerData = require(script.PlayerDataService)
local StardustService = require(script.StardustService)
local HatchService = require(script.HatchService)
local EvolutionService = require(script.EvolutionService)
local IslandService = require(script.IslandService)
local MonetizationService = require(script.MonetizationService)
-- progression / liveops
local QuestService = require(script.QuestService)
local DailyRewardService = require(script.DailyRewardService)
local CollectionService = require(script.CollectionService)
local AscendService = require(script.AscendService)
local CodeService = require(script.CodeService)
local LeaderboardService = require(script.LeaderboardService)
local TradeService = require(script.TradeService)
local EventService = require(script.EventService)
local BiomeService = require(script.BiomeService)
local PetService = require(script.PetService)
local Multipliers = require(script.Multipliers)
local WorldBuilder = require(script.WorldBuilder)

-- 1) network surface must exist before clients ask for it
Remotes.init()

-- 1b) GUARANTEED FLOOR + SPAWN. Created directly here (NOT inside WorldBuilder,
-- which could error) so a solid, collidable floor and a SpawnLocation always
-- exist before any player spawns. This makes falling into the void impossible.
local Workspace = game:GetService("Workspace")
local ISLAND_SPAWN = CFrame.new(0, 8, 20)

do
	Workspace.FallenPartsDestroyHeight = -500

	local safety = Instance.new("Part")
	safety.Name = "SafetyFloor"
	safety.Anchored = true
	safety.CanCollide = true
	safety.Size = Vector3.new(220, 4, 220)
	safety.Position = Vector3.new(0, -0.1, 0) -- top surface at y = 1.9 (just under the island)
	safety.Color = Color3.fromRGB(34, 30, 60)
	safety.Material = Enum.Material.SmoothPlastic
	safety.TopSurface = Enum.SurfaceType.Smooth
	safety.Parent = Workspace

	-- an explicit spawn point on the floor
	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "SafeSpawn"
	spawnPad.Anchored = true
	spawnPad.CanCollide = true
	spawnPad.Size = Vector3.new(10, 1, 10)
	spawnPad.CFrame = CFrame.new(0, 2.5, 20)
	spawnPad.Color = Color3.fromRGB(150, 120, 255)
	spawnPad.Material = Enum.Material.Neon
	spawnPad.Neutral = true
	spawnPad.Parent = Workspace
end

-- decorative world on top (guarded — if it errors, the floor above still stands)
local okWorld, worldErr = pcall(WorldBuilder.build)
if not okWorld then
	warn("[RaiseAStar] WorldBuilder.build failed: " .. tostring(worldErr))
end

-- per-spawn safety net: drop the character onto the floor no matter what
local function placeOnIsland(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	if root then
		task.wait(0.2) -- let default spawn finish, then override
		root.CFrame = ISLAND_SPAWN
	end
end
local function watchSpawns(player: Player)
	player.CharacterAdded:Connect(placeOnIsland)
	if player.Character then
		task.spawn(placeOnIsland, player.Character)
	end
end
Players.PlayerAdded:Connect(watchSpawns)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(watchSpawns, p)
end

-- 2) start services
PlayerData.start()
StardustService.start()
HatchService.start()
EvolutionService.start()
MonetizationService.start()
QuestService.start()
DailyRewardService.start()
AscendService.start()
CodeService.start()
LeaderboardService.start()
TradeService.start()
EventService.start()
BiomeService.start()
PetService.start()

-- 3) inject cross-service resolvers/hooks (kept out of requires to avoid cycles)
StardustService.setMultiplierResolver(Multipliers.stardust)
StardustService.setAutoCollectResolver(Multipliers.autoCollect)
StardustService.setCollectHook(function(player)
	QuestService.bump(player, "collects", 1)
end)
HatchService.setLuckResolver(Multipliers.luck)

-- 5) full snapshot on demand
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
		dawnGift = profile.dawnGift,
		quests = profile.quests,
		ascend = profile.ascend,
		cosmetics = profile.cosmetics,
		pendingEggs = profile.pendingEggs,
		tidePool = StardustService.getPool(player),
	}
end

-- 6) per-player join sequence
local function onPlayerAdded(player: Player)
	PlayerData.load(player)
	MonetizationService.onJoin(player)   -- resolve pass ownership first…
	StardustService.applyOffline(player) -- …so offline tide uses the right multiplier
	IslandService.push(player)
	QuestService.ensureDaily(player)
	CollectionService.sync(player)

	local profile = PlayerData.get(player)
	if profile then
		Remotes.event("ProfileUpdated"):FireClient(player, {
			stardust = profile.stardust,
			lumis = profile.lumis,
			equipped = profile.equipped,
			stats = profile.stats,
			dawnGift = profile.dawnGift,
			quests = profile.quests,
			ascend = profile.ascend,
			cosmetics = profile.cosmetics,
			pendingEggs = profile.pendingEggs,
			tidePool = StardustService.getPool(player),
		})
	end

	-- current Dream Storm state
	Remotes.event("DreamStorm"):FireClient(player, {
		active = EventService.isStorm(),
		season = EventService.currentSeasonTag(),
	})

	-- spawn the visible Lumi companion + a short welcome tutorial
	PetService.refresh(player)
	task.spawn(function()
		task.wait(2)
		Remotes.event("Toast"):FireClient(player, { text = "🌟 Welcome to Lumica! This glowing buddy beside you is your Lumi." })
		task.wait(4)
		Remotes.event("Toast"):FireClient(player, { text = "🍬 Press Feed (or the Feed pillar) to grow it — watch the Starbloom!" })
		task.wait(4)
		Remotes.event("Toast"):FireClient(player, { text = "📍 Stand on a biome pad before it evolves to choose its path." })
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

print("[RaiseAStar] Server ready 🌟  (" .. #Players:GetPlayers() .. " players)")

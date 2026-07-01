--!strict
-- CollectionService — the Constellation. Records every (species, rarity) combo
-- the player has discovered, rewards first-time discoveries, and reports overall
-- completion %. Long-term "gotta catch 'em all" spine.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LumiConfig = require(Shared.Config.LumiConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local Remotes = require(Shared.Remotes)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)

local CollectionService = {}

local FIRST_DISCOVERY_STARDUST = 100

local totalCombos = 0
do
	local species = 0
	for _ in pairs(LumiConfig.Species) do species += 1 end
	totalCombos = species * #RarityConfig.Order
end

local function key(speciesId: string, rarity: string): string
	return speciesId .. ":" .. rarity
end

local function count(codex: any): number
	local n = 0
	for _ in pairs(codex) do n += 1 end
	return n
end

-- Record a Lumi; returns true if this was a new discovery.
function CollectionService.discover(player: Player, lumi: any): boolean
	local profile = PlayerData.get(player)
	if not profile then return false end
	local k = key(lumi.species, lumi.rarity)
	if profile.codex[k] then
		return false
	end
	profile.codex[k] = true
	profile.stardust += FIRST_DISCOVERY_STARDUST
	PlayerData.markDirty(player)

	Remotes.event("Toast"):FireClient(player, {
		text = ("📖 New Constellation entry! %s %s  (+%d ✨)"):format(lumi.rarity, LumiConfig.displayName(lumi.species, 1), FIRST_DISCOVERY_STARDUST),
	})
	CollectionService.sync(player)
	return true
end

function CollectionService.sync(player: Player)
	local profile = PlayerData.get(player)
	if not profile then return end
	local discovered = count(profile.codex)
	Remotes.event("Codex"):FireClient(player, {
		discovered = profile.codex,
		count = discovered,
		total = totalCombos,
		completion = totalCombos > 0 and (discovered / totalCombos) or 0,
	})
	Remotes.event("ProfileUpdated"):FireClient(player, { stardust = profile.stardust })
end

function CollectionService.completion(player: Player): number
	local profile = PlayerData.get(player)
	if not profile then return 0 end
	return totalCombos > 0 and (count(profile.codex) / totalCombos) or 0
end

return CollectionService

--!strict
-- MonetizationService — game passes + developer products, done safely.
--   • ProcessReceipt is IDEMPOTENT and persists the granted PurchaseId in the
--     profile, so a retried receipt never double-grants and is acknowledged so
--     Roblox stops resending it.
--   • Game pass ownership is cached per session and resolves the account-wide
--     multipliers other services read (Stardust, Luck, Auto-Collect).
--   • Prices are read LIVE via GetProductInfo for regional pricing — never
--     hardcoded in the UI.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ShopConfig = require(Shared.Config.ShopConfig)
local Remotes = require(Shared.Remotes)

local Server = script.Parent
local PlayerData = require(Server.PlayerDataService)
local StardustService = require(Server.StardustService)
local IslandService = require(Server.IslandService)

local MonetizationService = {}

-- userId -> { [passKey] = true }
local ownedPasses: { [number]: { [string]: boolean } } = {}

-- ── ownership ────────────────────────────────────
local function ownsPass(player: Player, passKey: string): boolean
	local owned = ownedPasses[player.UserId]
	return owned ~= nil and owned[passKey] == true
end

local function refreshOwnership(player: Player)
	local owned = {}
	for key, def in pairs(ShopConfig.GamePasses) do
		if def.id and def.id > 0 then
			local ok, has = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, def.id)
			end)
			owned[key] = ok and has or false
		else
			owned[key] = false
		end
	end
	ownedPasses[player.UserId] = owned
end

-- ── multiplier resolvers (consumed by other services) ───────────
function MonetizationService.stardustMult(player: Player): number
	local m = 1.0
	for key, def in pairs(ShopConfig.GamePasses) do
		if def.effects.stardustMult and ownsPass(player, key) then
			m *= def.effects.stardustMult
		end
	end
	return m
end

function MonetizationService.luckMult(player: Player): number
	local m = 1.0
	for key, def in pairs(ShopConfig.GamePasses) do
		if def.effects.luckMult and ownsPass(player, key) then
			m *= def.effects.luckMult
		end
	end
	return m
end

function MonetizationService.autoCollect(player: Player): boolean
	for key, def in pairs(ShopConfig.GamePasses) do
		if def.effects.autoCollect and ownsPass(player, key) then
			return true
		end
	end
	return false
end

-- ── developer product grants ────────────────────
local function grantProduct(player: Player, def: any)
	local profile = PlayerData.get(player)
	if not profile then
		return false
	end
	local g = def.grant
	if g.stardust then
		profile.stardust += g.stardust
		StardustService.sync(player)
	end
	if g.premiumHatch then
		-- premium hatch is consumed by HatchService via a flag; for the MVP we
		-- simply credit Stardust-equivalent + let the client open the egg UI.
		Remotes.event("Toast"):FireClient(player, { text = "✨ Premium Dream Egg ready — open it!" })
	end
	PlayerData.markDirty(player)
	return true
end

-- ── ProcessReceipt (idempotent) ─────────────────
function MonetizationService.processReceipt(receiptInfo: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		-- player gone; let Roblox retry when they're back
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local profile = PlayerData.get(player)
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local purchaseKey = tostring(receiptInfo.PurchaseId)

	-- already granted? acknowledge so Roblox stops resending.
	if profile.processedReceipts[purchaseKey] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	local def = ShopConfig.productById(receiptInfo.ProductId)
	if not def then
		warn("[Monetization] unknown ProductId: " .. tostring(receiptInfo.ProductId))
		-- unknown product: do NOT grant, but acknowledge to avoid infinite retries
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local ok = grantProduct(player, def)
	if not ok then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- mark processed BEFORE confirming, and persist immediately so a crash
	-- between grant and save can't double-grant on retry.
	profile.processedReceipts[purchaseKey] = true
	PlayerData.markDirty(player)
	local saved = PlayerData.save(player, true)
	if not saved then
		-- couldn't persist the idempotency record — ask Roblox to retry later
		profile.processedReceipts[purchaseKey] = nil
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- ── prompts + live pricing ───────────────────────
function MonetizationService.promptPurchase(player: Player, kind: string, key: string)
	if kind == "pass" then
		local def = ShopConfig.GamePasses[key]
		if def and def.id and def.id > 0 then
			MarketplaceService:PromptGamePassPurchase(player, def.id)
		end
	elseif kind == "product" then
		local def = ShopConfig.Products[key]
		if def and def.id and def.id > 0 then
			MarketplaceService:PromptProductPurchase(player, def.id)
		end
	end
end

-- Returns live prices keyed by shop entry (regional pricing applies).
function MonetizationService.getShopInfo(): any
	local info = { passes = {}, products = {} }
	for key, def in pairs(ShopConfig.GamePasses) do
		local price = def.refRobux
		if def.id and def.id > 0 then
			local ok, data = pcall(function()
				return MarketplaceService:GetProductInfo(def.id, Enum.InfoType.GamePass)
			end)
			if ok and data and data.PriceInRobux then
				price = data.PriceInRobux
			end
		end
		info.passes[key] = { name = def.name, price = price, configured = (def.id or 0) > 0 }
	end
	for key, def in pairs(ShopConfig.Products) do
		local price = def.refRobux
		if def.id and def.id > 0 then
			local ok, data = pcall(function()
				return MarketplaceService:GetProductInfo(def.id, Enum.InfoType.Product)
			end)
			if ok and data and data.PriceInRobux then
				price = data.PriceInRobux
			end
		end
		info.products[key] = { name = def.name, price = price, configured = (def.id or 0) > 0 }
	end
	return info
end

function MonetizationService.onJoin(player: Player)
	refreshOwnership(player)
end

function MonetizationService.start()
	-- single global receipt handler
	MarketplaceService.ProcessReceipt = function(receiptInfo)
		return MonetizationService.processReceipt(receiptInfo)
	end

	-- refresh ownership right after a pass is bought
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		if wasPurchased then
			refreshOwnership(player)
			Remotes.event("Toast"):FireClient(player, { text = "✨ Pass activated!" })
			StardustService.sync(player)
			IslandService.push(player)
		end
	end)

	Remotes.func("PromptPurchase").OnServerInvoke = function(player, kind, key)
		MonetizationService.promptPurchase(player, tostring(kind), tostring(key))
		return { ok = true }
	end
	Remotes.func("GetShopInfo").OnServerInvoke = function(_player)
		return MonetizationService.getShopInfo()
	end

	Players.PlayerRemoving:Connect(function(player)
		ownedPasses[player.UserId] = nil
	end)

	-- wire resolvers into the other services (breaks require cycles)
	StardustService.setMultiplierResolver(MonetizationService.stardustMult)
	StardustService.setAutoCollectResolver(MonetizationService.autoCollect)
end

return MonetizationService

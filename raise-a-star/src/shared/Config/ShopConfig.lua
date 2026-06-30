--!strict
-- ShopConfig — game passes (permanent) and developer products (consumable).
--
-- IMPORTANT: replace every `id = 0` with the real asset id from your Creator
-- Dashboard once you've created the pass/product in Roblox. Prices are read
-- LIVE via MarketplaceService:GetProductInfo (regional pricing) — never hardcode
-- the Robux amount in the UI. The `r` field below is only a design reference.

local ShopConfig = {}

-- ───────────────────────────────────────────────
-- GAME PASSES (permanent — the LTV layer)
-- effects are applied account-wide by MonetizationService.
-- ───────────────────────────────────────────────
ShopConfig.GamePasses = {
	DreamerVIP = {
		key = "DreamerVIP",
		id = 0, -- TODO: real Game Pass id
		name = "Dreamer's Pass (VIP)",
		refRobux = 499,
		effects = { stardustMult = 1.25, dailyBonusEgg = true, vipTag = true },
	},
	DoubleStardust = {
		key = "DoubleStardust",
		id = 0, -- TODO
		name = "x2 Stardust",
		refRobux = 199,
		effects = { stardustMult = 2.0 },
	},
	LuckyHatch = {
		key = "LuckyHatch",
		id = 0, -- TODO
		name = "Lucky Hatch",
		refRobux = 299,
		effects = { luckMult = 2.0 }, -- boosts rare+ odds (transparent, shown in UI)
	},
	AutoCollect = {
		key = "AutoCollect",
		id = 0, -- TODO
		name = "Auto-Collect",
		refRobux = 149,
		effects = { autoCollect = true },
	},
}

-- ───────────────────────────────────────────────
-- DEVELOPER PRODUCTS (consumable — tiered, repeat purchase)
-- Granted in MonetizationService.ProcessReceipt (idempotent).
-- ───────────────────────────────────────────────
ShopConfig.Products = {
	StardustS = {
		key = "StardustS",
		id = 0, -- TODO: real Developer Product id
		name = "Stardust Pouch",
		refRobux = 100,
		grant = { stardust = 1000 },
	},
	StardustM = {
		key = "StardustM",
		id = 0, -- TODO
		name = "Stardust Bag (+10%)",
		refRobux = 400,
		grant = { stardust = 4400 },
	},
	StardustL = {
		key = "StardustL",
		id = 0, -- TODO
		name = "Stardust Chest (+25%)",
		refRobux = 800,
		grant = { stardust = 10000 },
	},
	PremiumEgg = {
		key = "PremiumEgg",
		id = 0, -- TODO
		name = "Premium Dream Egg",
		refRobux = 75,
		grant = { premiumHatch = 1 }, -- better odds, shown in UI
	},
}

-- Reverse lookup: productId -> product def (built at runtime since ids start at 0)
function ShopConfig.productById(productId: number)
	for _, p in pairs(ShopConfig.Products) do
		if p.id == productId then
			return p
		end
	end
	return nil
end

return ShopConfig

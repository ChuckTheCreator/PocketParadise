local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ShopConfig = require(ReplicatedStorage.Shared.CustomizationShopConfig)
local EventConfig = require(ReplicatedStorage.Shared.EventConfig)

local CustomizationService = {}

local function isEventActive(eventId)
	local ev = EventConfig.ActiveEvent
	if not ev or ev.Id ~= eventId then return false end
	local now = os.time()
	return now >= (ev.StartsAtUnix or 0) and now <= (ev.EndsAtUnix or 0)
end

function CustomizationService:Ensure(playerData)
	playerData.Cosmetics = playerData.Cosmetics or {}
	playerData.Cosmetics.OwnedSkus = playerData.Cosmetics.OwnedSkus or {
		banner_sunrise = true,
		tile_spring = true,
		deco_pack_garden = true,
	}
	playerData.Cosmetics.OwnedBuildUnlocks = playerData.Cosmetics.OwnedBuildUnlocks or {
		SoilPlot = true,
		BarnSmall = true,
		CoopSmall = true,
		MillSmall = true,
		MachineSlot = true,
		FenceWood = true,
		TreeMaple = true,
		LanternStone = true,
		Scarecrow = true,
		TileSpringGrass = true,
	}
	playerData.Cosmetics.OwnedBundles = playerData.Cosmetics.OwnedBundles or {}
	playerData.Cosmetics.Selected = playerData.Cosmetics.Selected or {
		BannerSku = "banner_sunrise",
		TileStyleSku = "tile_spring",
		AnimalSkins = {},
	}
	playerData.PremiumGems = playerData.PremiumGems or 0
end

function CustomizationService:OwnsSKU(playerData, sku)
	self:Ensure(playerData)
	return playerData.Cosmetics.OwnedSkus[sku] == true
end

function CustomizationService:OwnsBuildUnlock(playerData, objectType)
	self:Ensure(playerData)
	return playerData.Cosmetics.OwnedBuildUnlocks[objectType] == true
end

local function grantSku(playerData, skuId)
	local sku = ShopConfig.SKUs[skuId]
	if not sku then return false, "Unknown SKU" end
	playerData.Cosmetics.OwnedSkus[skuId] = true
	for _, unlock in ipairs(sku.Grants or {}) do
		playerData.Cosmetics.OwnedBuildUnlocks[unlock] = true
	end
	return true
end

local function canAccessSku(sku)
	if sku.EventExclusive and not isEventActive(sku.EventExclusive) then
		return false, "Event not active"
	end
	return true
end

local function tryPay(playerData, currencyService, price, currency)
	if price <= 0 then return true end
	if currency == "Coins" then
		return currencyService:SpendCoins(playerData, price)
	elseif currency == "PremiumGems" then
		if (playerData.PremiumGems or 0) < price then return false, "Insufficient premium gems" end
		playerData.PremiumGems -= price
		return true
	end
	return false, "Unsupported currency"
end

function CustomizationService:BuySKU(playerData, currencyService, skuId)
	self:Ensure(playerData)
	local sku = ShopConfig.SKUs[skuId]
	if not sku then return false, "Unknown SKU" end
	if self:OwnsSKU(playerData, skuId) then return false, "Already owned" end
	local allowed, reason = canAccessSku(sku)
	if not allowed then return false, reason end

	local paid, err = tryPay(playerData, currencyService, sku.Price or 0, sku.Currency or "Coins")
	if not paid then return false, err end
	grantSku(playerData, skuId)
	return true, { SKU = skuId }
end

function CustomizationService:BuyBundle(playerData, currencyService, bundleId)
	self:Ensure(playerData)
	local bundle = ShopConfig.Bundles[bundleId]
	if not bundle then return false, "Unknown bundle" end
	if playerData.Cosmetics.OwnedBundles[bundleId] then return false, "Already owned" end

	local paid, err = tryPay(playerData, currencyService, bundle.Price or 0, bundle.Currency or "Coins")
	if not paid then return false, err end

	for _, skuId in ipairs(bundle.SKUs or {}) do
		local sku = ShopConfig.SKUs[skuId]
		if sku then
			local allowed = canAccessSku(sku)
			if allowed then grantSku(playerData, skuId) end
		end
	end
	playerData.Cosmetics.OwnedBundles[bundleId] = true
	return true, { Bundle = bundleId }
end

function CustomizationService:GetClientState(playerData)
	self:Ensure(playerData)
	return {
		Catalog = ShopConfig.SKUs,
		Bundles = ShopConfig.Bundles,
		OwnedSkus = playerData.Cosmetics.OwnedSkus,
		OwnedBundles = playerData.Cosmetics.OwnedBundles,
		OwnedBuildUnlocks = playerData.Cosmetics.OwnedBuildUnlocks,
		Selected = playerData.Cosmetics.Selected,
		PremiumGems = playerData.PremiumGems,
	}
end

return CustomizationService

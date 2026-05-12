local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CropConfig = require(ReplicatedStorage.Shared.CropConfig)
local BalanceConfig = require(ReplicatedStorage.Shared.BalanceConfig)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local FarmingService = {}
FarmingService.__index = FarmingService

local ACTION_COOLDOWN = 0.25
local MAX_SELL_STACK = 500
local HARVEST_LOCK_SECONDS = 1.0

local function getAnimalBonuses(playerData)
	local owned = playerData.Animals and playerData.Animals.Owned or {}
	local chickens = owned.Chickens or 0
	local cows = owned.Cows or 0
	return {
		GrowthSpeed = math.min(0.45, chickens * 0.01),
		SellMult = 1 + (cows * 0.02),
	}
end

local function now()
	return workspace:GetServerTimeNow()
end

local function validateCooldown(playerData, stampKey)
	local t = now()
	local last = playerData.Session[stampKey] or 0
	if t - last < ACTION_COOLDOWN then
		return false, "Too fast"
	end
	playerData.Session[stampKey] = t
	return true
end

local function getOwnedSoilPlot(playerData, plotId)
	if type(plotId) ~= "string" or #plotId > 64 then
		return nil, "Invalid plot id"
	end

	local build = playerData.Build
	if type(build) ~= "table" or type(build.Layout) ~= "table" then
		return nil, "Build data missing"
	end

	local obj = build.Layout[plotId]
	if not obj or obj.Type ~= "SoilPlot" then
		return nil, "Not an owned soil plot"
	end

	local ownedTiles = build.OwnedTiles or {}
	local tileKey = string.format("%d:%d", obj.X, obj.Z)
	if not ownedTiles[tileKey] then
		return nil, "Tile not owned"
	end

	return obj, nil
end

function FarmingService:Plant(_player, playerData, currencyService, plotId, cropName)
	local ok, reason = validateCooldown(playerData, "LastPlantAt")
	if not ok then return false, reason end

	local plotObj, plotErr = getOwnedSoilPlot(playerData, plotId)
	if not plotObj then return false, plotErr end

	local crop = CropConfig[cropName]
	if not crop then return false, "Invalid crop" end
	if (playerData.Coins or 0) < crop.UnlockCoins then return false, "Crop not unlocked" end
	if playerData.FarmPlots[plotId] ~= nil then return false, "Plot occupied" end

	local spendOk, spendErr = currencyService:SpendCoins(playerData, crop.SeedCost)
	if not spendOk then return false, spendErr end

	local bonuses = getAnimalBonuses(playerData)
	local growthMult = 1 - (0.04 * playerData.Upgrades.GrowthLevel) - bonuses.GrowthSpeed
	local growthSeconds = math.max(4, math.floor(crop.GrowthSeconds * math.max(0.4, growthMult)))
	local isFirstPlant = not playerData.Progress.FirstPlantDone
	if isFirstPlant then
		growthSeconds = math.min(growthSeconds, GameConfig.FirstPlantFastGrowthSeconds)
		playerData.Progress.FirstPlantDone = true
		playerData.Progress.OnboardingCompleted = true
	end

	local plantedAt = now()
	playerData.FarmPlots[plotId] = {
		Crop = cropName,
		PlantedAt = plantedAt,
		GrowthSeconds = growthSeconds,
		ReadyAt = plantedAt + growthSeconds,
		PlotX = plotObj.X,
		PlotZ = plotObj.Z,
	}

	return true, {
		PlotState = playerData.FarmPlots[plotId],
		IsFirstPlant = isFirstPlant,
	}
end

function FarmingService:Harvest(_player, playerData, _currencyService, plotId)
	local ok, reason = validateCooldown(playerData, "LastHarvestAt")
	if not ok then return false, reason end

	local _, plotErr = getOwnedSoilPlot(playerData, plotId)
	if plotErr then return false, plotErr end

	playerData.Session.HarvestLocks = playerData.Session.HarvestLocks or {}
	local lockUntil = playerData.Session.HarvestLocks[plotId] or 0
	local tNow = now()
	if tNow < lockUntil then
		return false, "Harvest in progress"
	end
	playerData.Session.HarvestLocks[plotId] = tNow + HARVEST_LOCK_SECONDS

	local plotData = playerData.FarmPlots[plotId]
	if not plotData then
		playerData.Session.HarvestLocks[plotId] = nil
		return false, "Nothing planted"
	end
	if tNow < (plotData.ReadyAt or 0) then
		playerData.Session.HarvestLocks[plotId] = nil
		return false, "Not ready"
	end

	local cropName = plotData.Crop
	local crop = CropConfig[cropName]
	if not crop then
		playerData.Session.HarvestLocks[plotId] = nil
		return false, "Corrupt crop"
	end

	-- Remove first to avoid double-harvest dupes under race/retry conditions.
	playerData.FarmPlots[plotId] = nil
	playerData.Inventory[cropName] = (playerData.Inventory[cropName] or 0) + 1
	playerData.Stats.TotalHarvests += 1
	playerData.Session.HarvestLocks[plotId] = nil

	local bonus = 0
	if not playerData.Progress.FirstHarvestBonusGranted then
		playerData.Progress.FirstHarvestBonusGranted = true
		bonus = GameConfig.FirstHarvestBonus
	end

	return true, { Crop = cropName, Amount = 1, FirstHarvestBonus = bonus }
end

function FarmingService:Sell(_player, playerData, currencyService, cropName, amount)
	local ok, reason = validateCooldown(playerData, "LastSellAt")
	if not ok then return false, reason end
	if type(cropName) ~= "string" then return false, "Invalid crop" end

	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 or amount > MAX_SELL_STACK then return false, "Invalid amount" end

	local owned = playerData.Inventory[cropName] or 0
	if owned < amount then return false, "Not enough inventory" end

	local crop = CropConfig[cropName]
	if not crop then return false, "Invalid crop" end

	local eachBase = BalanceConfig.GetSellValue(crop.BaseSell, playerData.Upgrades.YieldLevel, playerData.Stats.TotalHarvests)
	local bonuses = getAnimalBonuses(playerData)
	local each = math.floor(eachBase * bonuses.SellMult)
	local totalCoins = each * amount
	playerData.Inventory[cropName] = owned - amount
	playerData.Stats.TotalSold += amount
	playerData.Stats.TotalCoinsEarned = (playerData.Stats.TotalCoinsEarned or 0) + totalCoins
	currencyService:AddCoins(playerData, totalCoins)

	return true, {
		Each = each,
		Amount = amount,
		Total = totalCoins,
		Coins = playerData.Coins,
	}
end

function FarmingService:SellAll(_player, playerData, currencyService)
	local ok, reason = validateCooldown(playerData, "LastSellAt")
	if not ok then return false, reason end

	local grandTotal = 0
	local soldCount = 0

	local bonuses = getAnimalBonuses(playerData)
	for cropName, amount in pairs(playerData.Inventory) do
		if amount > 0 then
			local crop = CropConfig[cropName]
			if crop then
				local eachBase = BalanceConfig.GetSellValue(crop.BaseSell, playerData.Upgrades.YieldLevel, playerData.Stats.TotalHarvests)
				local each = math.floor(eachBase * bonuses.SellMult)
				grandTotal += each * amount
				soldCount += amount
				playerData.Inventory[cropName] = 0
			end
		end
	end

	if grandTotal <= 0 then return false, "Nothing to sell" end

	playerData.Stats.TotalSold += soldCount
	playerData.Stats.TotalCoinsEarned = (playerData.Stats.TotalCoinsEarned or 0) + grandTotal
	currencyService:AddCoins(playerData, grandTotal)
	return true, { Total = grandTotal, Amount = soldCount, Coins = playerData.Coins }
end

return FarmingService

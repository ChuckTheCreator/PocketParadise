local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AnimalConfig = require(ReplicatedStorage.Shared.AnimalConfig)

local AnimalService = {}

function AnimalService:Ensure(playerData)
	playerData.Animals = playerData.Animals or {}
	playerData.Animals.Owned = playerData.Animals.Owned or {
		Cows = 0,
		Chickens = 0,
		Pigs = 0,
	}
end

function AnimalService:GetAnimalCost(playerData, animalType)
	self:Ensure(playerData)
	local cfg = AnimalConfig[animalType]
	if not cfg then return nil end
	local owned = playerData.Animals.Owned[animalType] or 0
	return math.floor(cfg.BaseCost * ((cfg.CostExponent or 1.2) ^ owned))
end

function AnimalService:GetPigMilestoneMultiplier(playerData)
	self:Ensure(playerData)
	local cfg = AnimalConfig.Pigs
	local pigs = playerData.Animals.Owned.Pigs or 0
	if pigs <= 0 then return 1 end

	local linearPortion = math.min(5, pigs) * cfg.BonusPerAnimal
	local tailCount = math.max(0, pigs - 5)
	local diminishing = 0
	for i = 1, tailCount do
		diminishing += cfg.BonusPerAnimal * math.exp(-cfg.MilestoneFalloff * i)
	end

	local raw = 1 + linearPortion + diminishing
	return math.min(cfg.MilestoneCap or 1.35, raw)
end

function AnimalService:GetTotalBonus(playerData)
	self:Ensure(playerData)
	local out = {
		SellMultiplier = 1,
		GrowthSpeed = 0,
		MilestoneBoost = self:GetPigMilestoneMultiplier(playerData),
	}

	for animalType, count in pairs(playerData.Animals.Owned) do
		local cfg = AnimalConfig[animalType]
		if cfg and count > 0 then
			if cfg.BonusType == "SellMultiplier" then
				out.SellMultiplier += cfg.BonusPerAnimal * count
			elseif cfg.BonusType == "GrowthSpeed" then
				out.GrowthSpeed += cfg.BonusPerAnimal * count
			end
		end
	end

	return out
end

function AnimalService:GetShopView(playerData)
	self:Ensure(playerData)
	local level = (playerData.Progression and playerData.Progression.Level) or 1
	local out = {}
	for animalType, cfg in pairs(AnimalConfig) do
		local owned = playerData.Animals.Owned[animalType] or 0
		table.insert(out, {
			AnimalType = animalType,
			DisplayName = cfg.DisplayName,
			Rarity = cfg.Rarity,
			UnlockLevel = cfg.UnlockLevel,
			Unlocked = level >= cfg.UnlockLevel,
			Owned = owned,
			MaxOwned = cfg.MaxOwned,
			BonusType = cfg.BonusType,
			BonusPerAnimal = cfg.BonusPerAnimal,
			NextCost = math.floor(cfg.BaseCost * ((cfg.CostExponent or 1.2) ^ owned)),
		})
	end
	table.sort(out, function(a, b) return a.UnlockLevel < b.UnlockLevel end)
	return out
end

function AnimalService:TryBuy(playerData, currencyService, animalType)
	self:Ensure(playerData)
	local cfg = AnimalConfig[animalType]
	if not cfg then return false, "Invalid animal" end
	local level = (playerData.Progression and playerData.Progression.Level) or 1
	if level < cfg.UnlockLevel then return false, "Animal locked" end

	local owned = playerData.Animals.Owned[animalType] or 0
	if owned >= cfg.MaxOwned then return false, "At cap" end
	local cost = self:GetAnimalCost(playerData, animalType)

	local ok, err = currencyService:SpendCoins(playerData, cost)
	if not ok then return false, err end
	playerData.Animals.Owned[animalType] = owned + 1
	return true, { Cost = cost, Count = playerData.Animals.Owned[animalType] }
end

return AnimalService

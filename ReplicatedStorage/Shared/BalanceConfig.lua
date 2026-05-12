local BalanceConfig = {}

-- B + C hybrid model:
-- B = stable base economy from crop stats (seed/sell/growth)
-- C = gentle compounding curve from activity + upgrades
BalanceConfig.Progression = {
	HarvestExponent = 1.04,
	HarvestStep = 18,
	YieldPerLevel = 0.07,
	GrowthPerLevel = 0.04,
	UpgradeCostExponent = 1.5,
}

function BalanceConfig.GetSellValue(cropBaseSell, yieldLevel, totalHarvests)
	local growthChunk = math.floor(totalHarvests / BalanceConfig.Progression.HarvestStep)
	local expMult = BalanceConfig.Progression.HarvestExponent ^ growthChunk
	local yieldMult = 1 + (BalanceConfig.Progression.YieldPerLevel * yieldLevel)
	return math.floor(cropBaseSell * expMult * yieldMult)
end

function BalanceConfig.GetUpgradeCost(baseCost, level)
	return math.floor(baseCost * (BalanceConfig.Progression.UpgradeCostExponent ^ level))
end

return BalanceConfig

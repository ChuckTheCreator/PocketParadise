local Config = {}

Config.Season = {
	Id = "season_001",
	Name = "Harvest Pass: Founders Season",
	DurationDays = 35,
	StartsAtUnix = 1760000000,
	EndsAtUnix = 1763024000,
	TierCount = 40,
	BaseXPPerTier = 120,
	TierGrowth = 1.06,
}

Config.XPSources = {
	Harvest = 3,
	SellAmountDiv = 10,
	QuestClaim = 24,
	AnimalBuy = 12,
	EventComplete = 32,
}

-- Cosmetic + convenience only (no permanent coin multipliers).
Config.RewardKinds = {
	CosmeticSKU = "CosmeticSKU",
	Title = "Title",
	BuildUnlock = "BuildUnlock",
	LimitedDecor = "LimitedDecor",
	SoftCoins = "SoftCoins",
}

local function freeReward(t)
	if t % 5 == 0 then
		return { Kind = "SoftCoins", Amount = 180 + (t * 8) }
	elseif t % 7 == 0 then
		return { Kind = "Title", Value = "Season Sprout " .. tostring(t) }
	else
		return { Kind = "SoftCoins", Amount = 90 + (t * 5) }
	end
end

local premiumCycle = {
	{ Kind = "CosmeticSKU", Value = "banner_neon_night" },
	{ Kind = "CosmeticSKU", Value = "tile_moon" },
	{ Kind = "CosmeticSKU", Value = "skin_cow_strawberry" },
	{ Kind = "CosmeticSKU", Value = "skin_chicken_gold" },
	{ Kind = "BuildUnlock", Value = "StatueFox" },
	{ Kind = "LimitedDecor", Value = "deco_royal_statue" },
}

Config.Tiers = {}
for tier = 1, Config.Season.TierCount do
	local p = premiumCycle[((tier - 1) % #premiumCycle) + 1]
	Config.Tiers[tier] = {
		Free = freeReward(tier),
		Premium = p,
	}
end

return Config

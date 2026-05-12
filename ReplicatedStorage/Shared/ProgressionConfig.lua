local ProgressionConfig = {}

ProgressionConfig.Leveling = {
	BaseXP = 80,
	Growth = 1.18,
	MaxSoftDisplay = 9999,
}

ProgressionConfig.Titles = {
	{ Name = "Sprout", MinLevel = 1 },
	{ Name = "Gardener", MinLevel = 5 },
	{ Name = "Harvester", MinLevel = 12 },
	{ Name = "Ranch Keeper", MinLevel = 20 },
	{ Name = "Paradise Builder", MinLevel = 35 },
	{ Name = "Tycoon of Cozy", MinLevel = 60 },
}

ProgressionConfig.Milestones = {
	FirstSale = { Type = "TotalSold", Target = 1, RewardCoins = 35, Title = "First Seller" },
	Seller25 = { Type = "TotalSold", Target = 25, RewardCoins = 120 },
	Seller100 = { Type = "TotalSold", Target = 100, RewardCoins = 400, Title = "Market Regular" },
	Harvest50 = { Type = "TotalHarvests", Target = 50, RewardCoins = 180 },
	Harvest250 = { Type = "TotalHarvests", Target = 250, RewardCoins = 850, Title = "Field Master" },
	Land10 = { Type = "OwnedTiles", Target = 10, RewardCoins = 250 },
	RaidStop3 = { Type = "RaidPrevented", Target = 3, RewardCoins = 220, Title = "Watchful Keeper" },
	Protect24h = { Type = "ProtectHours", Target = 24, RewardCoins = 320 },
}

return ProgressionConfig

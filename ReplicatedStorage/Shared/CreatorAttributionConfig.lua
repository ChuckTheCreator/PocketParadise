local Config = {}

Config.AllowedCreatorCodes = {
	COZYKAI = { CreatorId = "cozykai" },
	FARMLILY = { CreatorId = "farmlily" },
	SIMJAY = { CreatorId = "simjay" },
}

-- Soft-launch estimate values; replace with real net revenue mapping later.
Config.RevenueUSD = {
	SeasonPassPremium = 4.99,
}

return Config

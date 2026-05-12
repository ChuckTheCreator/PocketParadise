local Config = {}

Config.Salt = "pp_v1_launch_salt" -- rotate between major releases
Config.RetentionDays = { 1, 3, 7 }
Config.MaxBufferedEvents = 200
Config.MaxDailyBuckets = 21
Config.SummaryIntervalSeconds = 600

Config.AllowedClientEvents = {
	StoreOpen = true,
	PurchaseAttempt = true,
	PurchaseAbandon = true,
	ShopTabOpen = true,
}

return Config

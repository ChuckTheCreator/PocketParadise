local EventConfig = {}

EventConfig.ActiveEvent = {
	Id = "launch_welcome",
	Name = "Pocket Paradise Launch Week",
	StartsAtUnix = 1760000000,
	EndsAtUnix = 1760604800,
	Bonuses = {
		CoinMultiplier = 1.10,
		XPMultiplier = 1.15,
	},
	MilestoneTrack = {
		{ Id = "ev_harvest_30", Metric = "Harvest", Target = 30, RewardCoins = 300 },
		{ Id = "ev_harvest_100", Metric = "Harvest", Target = 100, RewardCoins = 950, RewardTitle = "Launch Farmer" },
	},
}

return EventConfig

local QuestConfig = {}

QuestConfig.Daily = {
	ResetHours = 24,
	PickCount = 3,
	Pools = {
		Farming = {
			{ Id = "dq_farm_harvest_25", Metric = "Harvest", Target = 25, RewardCoins = 220, RewardXP = 55 },
			{ Id = "dq_farm_sell_40", Metric = "SellAmount", Target = 40, RewardCoins = 260, RewardXP = 60 },
		},
		Building = {
			{ Id = "dq_build_place_4", Metric = "BuildPlace", Target = 4, RewardCoins = 180, RewardXP = 45 },
			{ Id = "dq_build_buytile_2", Metric = "BuyTile", Target = 2, RewardCoins = 170, RewardXP = 40 },
		},
		Animals = {
			{ Id = "dq_animals_buy_1", Metric = "AnimalBuy", Target = 1, RewardCoins = 150, RewardXP = 45 },
		},
		Social = {
			{ Id = "dq_social_visit_1", Metric = "SocialVisit", Target = 1, RewardCoins = 120, RewardXP = 30 },
			{ Id = "dq_defense_stop_3", Metric = "RaidPrevented", Target = 3, RewardCoins = 180, RewardXP = 45 },
			{ Id = "dq_guard_24h", Metric = "ProtectHours", Target = 24, RewardCoins = 240, RewardXP = 55 },
		},
	},
	Streak = {
		BonusCoinPerDay = 25,
		BonusXPPerDay = 8,
		MaxMultiplierDays = 7,
	},
}

QuestConfig.WeeklyStoryChain = {
	ResetHours = 24 * 7,
	Steps = {
		{ Id = "wq_step1_seedling", Metric = "Harvest", Target = 20, RewardCoins = 220, RewardXP = 50 },
		{ Id = "wq_step2_builder", Metric = "BuildPlace", Target = 6, RewardCoins = 260, RewardXP = 60 },
		{ Id = "wq_step3_seller", Metric = "SellAmount", Target = 60, RewardCoins = 340, RewardXP = 70 },
		{ Id = "wq_step4_ranch", Metric = "AnimalBuy", Target = 2, RewardCoins = 420, RewardXP = 80 },
		{ Id = "wq_step5_social", Metric = "SocialVisit", Target = 2, RewardCoins = 500, RewardXP = 95 },
		{ Id = "wq_step6_expansion", Metric = "OwnedTiles", Target = 12, RewardCoins = 700, RewardXP = 130 },
		{ Id = "wq_step7_master", Metric = "Harvest", Target = 120, RewardCoins = 1200, RewardXP = 220, RewardTitle = "Harvest Chronicler" },
	},
}

return QuestConfig

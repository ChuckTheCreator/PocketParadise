local PlayerDataModel = {}

PlayerDataModel.DEFAULT = {
	Version = 11,
	Coins = 0,
	Inventory = {
		Carrot = 0,
		Berry = 0,
		Pumpkin = 0,
	},
	FarmPlots = {},
	Upgrades = {
		GrowthLevel = 0,
		YieldLevel = 0,
	},
	Stats = {
		TotalHarvests = 0,
		TotalSold = 0,
		TotalCoinsEarned = 0,
	},
	Progress = {
		FirstHarvestBonusGranted = false,
		OnboardingCompleted = false,
		FirstPlantDone = false,
	},
	Build = {
		OwnedTiles = {},
		Layout = {},
		TileStyles = {},
		NextObjectId = 1,
		TilesBought = 0,
		Identity = {
			FarmName = "My Pocket Paradise",
			EntranceBanner = "Welcome!",
			OwnerTitleDisplay = "Sprout",
		},
	},
	Progression = {
		Level = 1,
		XP = 0,
		TotalXPEarned = 0,
		CurrentTitle = "Sprout",
		UnlockedTitles = { Sprout = true },
		Milestones = {},
	},
	Animals = {
		Owned = {
			Cows = 0,
			Chickens = 0,
			Pigs = 0,
		},
	},
	Quests = {
		Daily = { GeneratedAt = 0, Quests = {} },
		WeeklyStory = { GeneratedAt = 0, StepIndex = 1, Active = nil },
		Streak = { ConsecutiveDays = 1, LastRotationDay = 0 },
		Stats = { Harvest = 0, SellAmount = 0, BuildPlace = 0, BuyTile = 0, OwnedTiles = 0, AnimalBuy = 0, SocialVisit = 0, RaidPrevented = 0, ProtectHours = 0 },
	},
	Social = {
		Showcase = { Featured = true, Tagline = "Welcome to my cozy farm!" },
		VisitStats = { VisitsReceived = 0 },
	},
	Events = {
		Track = {},
	},
	PremiumGems = 0,
	Cosmetics = {
		OwnedSkus = {
			banner_sunrise = true,
			tile_spring = true,
			deco_pack_garden = true,
		},
		OwnedBuildUnlocks = {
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
		},
		OwnedBundles = {},
		Selected = {
			BannerSku = "banner_sunrise",
			TileStyleSku = "tile_spring",
			AnimalSkins = {},
		},
	},
	SeasonPass = {
		SeasonId = "season_001",
		Tier = 1,
		XP = 0,
		TotalXP = 0,
		PremiumOwned = false,
		Claimed = { Free = {}, Premium = {} },
		LastUpdatedAt = 0,
	},
	Monetization = {
		Receipts = {},
		PendingReceipts = {},
		PassEntitlements = { SeasonPassPremium = false },
	},
	Analytics = {
		FirstSeenDay = "0",
		LastSeenDay = "0",
		Daily = {},
		Sessions = {},
	},
	Attribution = {
		FirstTouch = nil,
		SessionStartAt = 0,
		HarvestDone = false,
		SellDone = false,
		Activated = false,
		ActivatedAt = 0,
		Retention = { D1 = false, D7 = false },
		RevenueUSD = 0,
	},
	Session = {
		LastPlantAt = 0,
		LastHarvestAt = 0,
		LastSellAt = 0,
	},
}

local function deepCopy(tbl)
	local out = {}
	for k, v in pairs(tbl) do
		if type(v) == "table" then
			out[k] = deepCopy(v)
		else
			out[k] = v
		end
	end
	return out
end

function PlayerDataModel.new()
	return deepCopy(PlayerDataModel.DEFAULT)
end

function PlayerDataModel.reconcile(target, defaults)
	for k, defaultValue in pairs(defaults) do
		if target[k] == nil then
			target[k] = type(defaultValue) == "table" and deepCopy(defaultValue) or defaultValue
		elseif type(defaultValue) == "table" and type(target[k]) == "table" then
			PlayerDataModel.reconcile(target[k], defaultValue)
		end
	end
	return target
end

return PlayerDataModel

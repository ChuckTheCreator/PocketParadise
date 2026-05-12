local Config = {}

Config.Currencies = {
	SoftCoins = "Coins",
	PremiumGems = "PremiumGems", -- placeholder currency for future billing provider
}

Config.SKUs = {
	-- BANNERS
	banner_sunrise = { Category = "Banners", Name = "Sunrise Banner", Price = 0, Currency = "Coins", Premium = false, Type = "Banner" },
	banner_neon_night = { Category = "Banners", Name = "Neon Night Banner", Price = 120, Currency = "PremiumGems", Premium = true, Type = "Banner" },

	-- THEMED TILES
	tile_spring = { Category = "Tiles", Name = "Spring Grass Theme", Price = 0, Currency = "Coins", Premium = false, Type = "TileStyle", Grants = { "TileSpringGrass" } },
	tile_autumn = { Category = "Tiles", Name = "Autumn Dirt Theme", Price = 60, Currency = "Coins", Premium = false, Type = "TileStyle", Grants = { "TileAutumnDirt" } },
	tile_moon = { Category = "Tiles", Name = "Moon Stone Theme", Price = 140, Currency = "PremiumGems", Premium = true, Type = "TileStyle", Grants = { "TileMoonStone" } },

	-- ANIMAL SKINS
	skin_cow_strawberry = { Category = "AnimalSkins", Name = "Strawberry Cow Skin", Price = 90, Currency = "PremiumGems", Premium = true, Type = "AnimalSkin", Animal = "Cows" },
	skin_chicken_gold = { Category = "AnimalSkins", Name = "Golden Chicken Skin", Price = 130, Currency = "PremiumGems", Premium = true, Type = "AnimalSkin", Animal = "Chickens" },

	-- DECORATIVE STRUCTURES
	deco_pack_garden = { Category = "DecorativeStructures", Name = "Garden Decor Pack", Price = 110, Currency = "Coins", Premium = false, Type = "Bundle", Grants = { "FenceWood", "TreeMaple", "LanternStone" } },
	deco_statue_fox = { Category = "DecorativeStructures", Name = "Fox Statue", Price = 80, Currency = "Coins", Premium = false, Type = "Structure", Grants = { "StatueFox" } },
	deco_royal_statue = { Category = "DecorativeStructures", Name = "Royal Statue", Price = 180, Currency = "PremiumGems", Premium = true, Type = "Structure", Grants = { "StatueFox" } },

	-- EVENT EXCLUSIVE READY
	event_launch_banner = { Category = "Banners", Name = "Launch Week Banner", Price = 0, Currency = "Coins", Premium = false, Type = "Banner", EventExclusive = "launch_welcome" },
}

Config.Bundles = {
	starter_cosmetic_bundle = {
		Name = "Starter Cosmetic Bundle",
		Price = 180,
		Currency = "Coins",
		Premium = false,
		SKUs = { "banner_sunrise", "tile_autumn", "deco_pack_garden" },
	},
	premium_farm_identity_bundle = {
		Name = "Premium Farm Identity Bundle",
		Price = 260,
		Currency = "PremiumGems",
		Premium = true,
		SKUs = { "banner_neon_night", "tile_moon", "skin_cow_strawberry" },
	},
}

return Config

local BuildConfig = {}

BuildConfig.GridSize = 6
BuildConfig.MaxRadius = 7
BuildConfig.DefaultOwnedTiles = {
	{ x = 0, z = 0 },
	{ x = 1, z = 0 },
	{ x = -1, z = 0 },
	{ x = 0, z = 1 },
	{ x = 0, z = -1 },
}

BuildConfig.TileExpansion = {
	BaseCost = 30,
	Exponent = 1.22,
}

BuildConfig.Categories = {
	Functional = "Functional Structures",
	Decorative = "Decorative Objects",
	ThemedTile = "Themed Tiles",
}

-- Cosmetic-first economy: decorative + themed tile breadth is monetizable,
-- while functional items remain utility-neutral for fair progression.
BuildConfig.Catalog = {
	-- Functional Structures
	SoilPlot = {
		Category = "Functional",
		Cost = 12,
		Footprint = { x = 1, z = 1 },
		Color = Color3.fromRGB(102, 72, 49),
		OccupiesSpace = true,
		GameplayPower = "none",
	},
	BarnSmall = {
		Category = "Functional",
		Cost = 140,
		Footprint = { x = 2, z = 2 },
		Color = Color3.fromRGB(142, 87, 70),
		OccupiesSpace = true,
		GameplayPower = "none",
	},
	CoopSmall = {
		Category = "Functional",
		Cost = 130,
		Footprint = { x = 2, z = 1 },
		Color = Color3.fromRGB(178, 127, 73),
		OccupiesSpace = true,
		GameplayPower = "none",
	},
	MillSmall = {
		Category = "Functional",
		Cost = 170,
		Footprint = { x = 2, z = 2 },
		Color = Color3.fromRGB(134, 139, 146),
		OccupiesSpace = true,
		GameplayPower = "none",
	},
	MachineSlot = {
		Category = "Functional",
		Cost = 70,
		Footprint = { x = 2, z = 1 },
		Color = Color3.fromRGB(126, 136, 147),
		OccupiesSpace = true,
		GameplayPower = "future-hook",
	},

	-- Decorative Objects
	FenceWood = {
		Category = "Decorative",
		Cost = 8,
		Footprint = { x = 1, z = 1 },
		Color = Color3.fromRGB(158, 119, 84),
		OccupiesSpace = true,
		GameplayPower = "none",
	},
	TreeMaple = {
		Category = "Decorative",
		Cost = 26,
		Footprint = { x = 1, z = 1 },
		Color = Color3.fromRGB(86, 151, 89),
		OccupiesSpace = true,
		GameplayPower = "none",
	},
	LanternStone = {
		Category = "Decorative",
		Cost = 22,
		Footprint = { x = 1, z = 1 },
		Color = Color3.fromRGB(206, 189, 129),
		OccupiesSpace = true,
		GameplayPower = "none",
	},
	Scarecrow = {
		Category = "Decorative",
		Cost = 30,
		Footprint = { x = 1, z = 1 },
		Color = Color3.fromRGB(176, 141, 88),
		OccupiesSpace = true,
		GameplayPower = "defense-light",
	},
	StatueFox = {
		Category = "Decorative",
		Cost = 45,
		Footprint = { x = 1, z = 1 },
		Color = Color3.fromRGB(184, 176, 168),
		OccupiesSpace = true,
		GameplayPower = "none",
	},

	-- Themed Tiles (cosmetic layer, non-blocking)
	TileSpringGrass = {
		Category = "ThemedTile",
		Cost = 6,
		Footprint = { x = 1, z = 1 },
		Color = Color3.fromRGB(122, 189, 114),
		OccupiesSpace = false,
		Layer = "TileStyle",
		GameplayPower = "none",
	},
	TileAutumnDirt = {
		Category = "ThemedTile",
		Cost = 6,
		Footprint = { x = 1, z = 1 },
		Color = Color3.fromRGB(158, 121, 87),
		OccupiesSpace = false,
		Layer = "TileStyle",
		GameplayPower = "none",
	},
	TileMoonStone = {
		Category = "ThemedTile",
		Cost = 10,
		Footprint = { x = 1, z = 1 },
		Color = Color3.fromRGB(113, 126, 150),
		OccupiesSpace = false,
		Layer = "TileStyle",
		GameplayPower = "none",
	},
}

-- Backwards compatibility for existing clients expecting BuildState.Objects
BuildConfig.Objects = BuildConfig.Catalog

function BuildConfig.TileKey(x, z)
	return string.format("%d:%d", x, z)
end

return BuildConfig

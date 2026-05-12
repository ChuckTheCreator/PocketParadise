local Config = {}

Config.V1 = {
	Raiders = {
		{ Id = "Fox", Weight = 0.6, MinPct = 0.03, MaxPct = 0.06 },
		{ Id = "Raccoon", Weight = 0.4, MinPct = 0.04, MaxPct = 0.08 },
	},
	TriggerChance = 0.12,
	MinSecondsBetweenRaids = 360,
	SessionLossCapUnits = 12,
	MinInventoryForRaid = 6,
	ProtectionHourTarget = 24,
}

Config.Defense = {
	ScarecrowFlat = 0.20,
	FenceEach = 0.03,
	BarnEach = 0.06,
	LanternEach = 0.01,
	StatueEach = 0.015,
	MaxBlockChance = 0.75,
}

return Config

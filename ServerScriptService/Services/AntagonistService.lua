local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AntagonistConfig = require(ReplicatedStorage.Shared.AntagonistConfig)

local Service = {}

local function now()
	return os.time()
end

local function weightedPick(entries)
	local total = 0
	for _, e in ipairs(entries) do total += (e.Weight or 1) end
	local r = math.random() * total
	local acc = 0
	for _, e in ipairs(entries) do
		acc += (e.Weight or 1)
		if r <= acc then return e end
	end
	return entries[1]
end

local function totalInventory(playerData)
	local n = 0
	for _, amount in pairs(playerData.Inventory or {}) do n += math.max(0, amount) end
	return n
end

local function computeDefense(playerData)
	local d = AntagonistConfig.Defense
	local layout = playerData.Build and playerData.Build.Layout or {}
	local score = 0
	for _, obj in pairs(layout) do
		if obj.Type == "Scarecrow" then score += d.ScarecrowFlat end
		if obj.Type == "FenceWood" then score += d.FenceEach end
		if obj.Type == "BarnSmall" then score += d.BarnEach end
		if obj.Type == "LanternStone" then score += d.LanternEach end
		if obj.Type == "StatueFox" then score += d.StatueEach end
	end
	return math.clamp(score, 0, d.MaxBlockChance)
end

local function stealFromInventory(playerData, pct, capLeft)
	local lost = {}
	local totalLost = 0
	for crop, amount in pairs(playerData.Inventory or {}) do
		if capLeft <= 0 then break end
		local take = math.floor(amount * pct)
		take = math.min(take, capLeft)
		if take > 0 then
			playerData.Inventory[crop] = math.max(0, amount - take)
			lost[crop] = take
			totalLost += take
			capLeft -= take
		end
	end
	return lost, totalLost
end

function Service:Ensure(playerData)
	playerData.Antagonist = playerData.Antagonist or {
		RaidsTriggered = 0,
		RaidsPrevented = 0,
		SessionLossUnits = 0,
		LastRaidAt = 0,
		LastSafeAt = now(),
		ProtectedHours = 0,
	}
	playerData.Session.Antagonist = playerData.Session.Antagonist or {
		SessionStart = now(),
	}
end

function Service:TryTriggerRaid(playerData)
	self:Ensure(playerData)
	local cfg = AntagonistConfig.V1
	local invTotal = totalInventory(playerData)
	if invTotal < cfg.MinInventoryForRaid then return nil end

	local t = now()
	if (t - (playerData.Antagonist.LastRaidAt or 0)) < cfg.MinSecondsBetweenRaids then return nil end
	if math.random() > cfg.TriggerChance then return nil end

	local defenseChance = computeDefense(playerData)
	if math.random() < defenseChance then
		playerData.Antagonist.RaidsPrevented += 1
		return { Prevented = true, Raider = weightedPick(cfg.Raiders).Id, DefenseChance = defenseChance }
	end

	local raider = weightedPick(cfg.Raiders)
	local pct = raider.MinPct + (math.random() * (raider.MaxPct - raider.MinPct))
	local capLeft = math.max(0, cfg.SessionLossCapUnits - (playerData.Antagonist.SessionLossUnits or 0))
	if capLeft <= 0 then
		return { Prevented = true, Raider = raider.Id, Capped = true }
	end

	local lostMap, totalLost = stealFromInventory(playerData, pct, capLeft)
	if totalLost <= 0 then return nil end

	playerData.Antagonist.RaidsTriggered += 1
	playerData.Antagonist.LastRaidAt = t
	playerData.Antagonist.SessionLossUnits = (playerData.Antagonist.SessionLossUnits or 0) + totalLost
	playerData.Antagonist.LastSafeAt = t

	return {
		Prevented = false,
		Raider = raider.Id,
		Lost = totalLost,
		LostMap = lostMap,
		Pct = pct,
		SessionLossCap = cfg.SessionLossCapUnits,
	}
end

function Service:UpdateProtectionClock(playerData)
	self:Ensure(playerData)
	local t = now()
	local lastSafe = playerData.Antagonist.LastSafeAt or t
	local deltaHours = math.floor((t - lastSafe) / 3600)
	if deltaHours > 0 then
		playerData.Antagonist.ProtectedHours = math.min(AntagonistConfig.V1.ProtectionHourTarget, (playerData.Antagonist.ProtectedHours or 0) + deltaHours)
		playerData.Antagonist.LastSafeAt = t
		return deltaHours
	end
	return 0
end

return Service

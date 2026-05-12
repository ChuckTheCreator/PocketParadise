local HttpService = game:GetService("HttpService")
local AnalyticsConfig = require(game:GetService("ReplicatedStorage").Shared.AnalyticsConfig)

local AnalyticsService = {}

local GLOBAL = {
	counters = {},
	dailyUsers = {},
	sessionLengths = {},
}

local function now()
	return os.time()
end

local function dayKey(ts)
	return tostring(math.floor((ts or now()) / 86400))
end

local function hashUserId(userId)
	local s = tostring(userId) .. "|" .. AnalyticsConfig.Salt
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = (h * 16777619) % 4294967296
	end
	return string.format("u_%08x", h)
end

local function bump(tbl, key, amount)
	tbl[key] = (tbl[key] or 0) + (amount or 1)
end

local function ensureDailyBucket(playerData)
	playerData.Analytics = playerData.Analytics or {}
	playerData.Analytics.Daily = playerData.Analytics.Daily or {}
	playerData.Analytics.Sessions = playerData.Analytics.Sessions or {}
	playerData.Analytics.FirstSeenDay = playerData.Analytics.FirstSeenDay or dayKey()
	playerData.Analytics.LastSeenDay = playerData.Analytics.LastSeenDay or dayKey()

	local d = dayKey()
	playerData.Analytics.Daily[d] = playerData.Analytics.Daily[d] or {
		Sessions = 0,
		SessionSeconds = 0,
		QuestsClaimed = 0,
		SeasonPassTierUps = 0,
		AnimalBuys = 0,
		BuildPlacements = 0,
		StoreOpens = 0,
		PurchaseAttempts = 0,
		PurchasesSuccess = 0,
		PurchasesAbandon = 0,
		CoinsGenerated = 0,
		CoinsSunk = 0,
		AvgBalanceSamples = 0,
		BalanceTotal = 0,
	}

	-- rotate old buckets
	local keys = {}
	for k in pairs(playerData.Analytics.Daily) do table.insert(keys, k) end
	table.sort(keys)
	while #keys > AnalyticsConfig.MaxDailyBuckets do
		playerData.Analytics.Daily[keys[1]] = nil
		table.remove(keys, 1)
	end
	return playerData.Analytics.Daily[d], d
end

function AnalyticsService:Ensure(playerData)
	ensureDailyBucket(playerData)
end

function AnalyticsService:StartSession(player, playerData)
	self:Ensure(playerData)
	local d, key = ensureDailyBucket(playerData)
	d.Sessions += 1
	playerData.Analytics.LastSeenDay = key
	playerData.Analytics.Sessions.Current = {
		StartedAt = now(),
		Day = key,
	}
	GLOBAL.dailyUsers[key] = GLOBAL.dailyUsers[key] or {}
	GLOBAL.dailyUsers[key][hashUserId(player.UserId)] = true

	bump(GLOBAL.counters, "SessionStart", 1)
	self:LogEvent(player.UserId, "session_start", { day = key })
end

function AnalyticsService:EndSession(player, playerData)
	if not playerData.Analytics or not playerData.Analytics.Sessions or not playerData.Analytics.Sessions.Current then return end
	local sess = playerData.Analytics.Sessions.Current
	local seconds = math.max(0, now() - (sess.StartedAt or now()))
	local d = playerData.Analytics.Daily[sess.Day]
	if d then d.SessionSeconds += seconds end
	table.insert(GLOBAL.sessionLengths, seconds)
	playerData.Analytics.Sessions.Current = nil
	bump(GLOBAL.counters, "SessionEnd", 1)
	self:LogEvent(player.UserId, "session_end", { seconds = seconds })
end

function AnalyticsService:Track(player, playerData, metric, value)
	self:Ensure(playerData)
	value = math.floor(tonumber(value) or 0)
	local d = ensureDailyBucket(playerData)

	if metric == "QuestClaimed" then d.QuestsClaimed += value end
	if metric == "SeasonPassTierUp" then d.SeasonPassTierUps += value end
	if metric == "AnimalBuy" then d.AnimalBuys += value end
	if metric == "BuildPlacement" then d.BuildPlacements += value end
	if metric == "StoreOpen" then d.StoreOpens += value end
	if metric == "PurchaseAttempt" then d.PurchaseAttempts += value end
	if metric == "PurchaseSuccess" then d.PurchasesSuccess += value end
	if metric == "PurchaseAbandon" then d.PurchasesAbandon += value end
	if metric == "CoinsGenerated" then d.CoinsGenerated += value end
	if metric == "CoinsSunk" then d.CoinsSunk += value end

	if metric == "BalanceSample" then
		d.AvgBalanceSamples += 1
		d.BalanceTotal += value
		bump(GLOBAL.counters, "BalanceSampleCount", 1)
	end

	bump(GLOBAL.counters, metric, value)
end

function AnalyticsService:TrackRetention(player, playerData)
	self:Ensure(playerData)
	local firstDay = tonumber(playerData.Analytics.FirstSeenDay) or tonumber(dayKey())
	local today = tonumber(dayKey())
	local delta = today - firstDay
	for _, r in ipairs(AnalyticsConfig.RetentionDays) do
		if delta == r then
			bump(GLOBAL.counters, "RetentionDay" .. tostring(r), 1)
			self:LogEvent(player.UserId, "retention_hit", { day = r })
		end
	end
end

function AnalyticsService:TrackClientEvent(player, playerData, eventName, payload)
	if not AnalyticsConfig.AllowedClientEvents[eventName] then return false end
	self:Track(player, playerData, eventName, 1)
	self:LogEvent(player.UserId, "client_event", { event = eventName, payload = payload })
	return true
end

function AnalyticsService:LogEvent(userId, eventName, payload)
	local row = {
		ts = now(),
		uid = hashUserId(userId),
		event = eventName,
		payload = payload or {},
	}
	print("[ANALYTICS] " .. HttpService:JSONEncode(row))
end

function AnalyticsService:GetSummary()
	local avgSession = 0
	if #GLOBAL.sessionLengths > 0 then
		local total = 0
		for _, s in ipairs(GLOBAL.sessionLengths) do total += s end
		avgSession = math.floor(total / #GLOBAL.sessionLengths)
	end

	local dau = 0
	local today = dayKey()
	for _ in pairs(GLOBAL.dailyUsers[today] or {}) do dau += 1 end

	return {
		At = now(),
		DAU = dau,
		AvgSessionSeconds = avgSession,
		Counters = GLOBAL.counters,
	}
end

return AnalyticsService

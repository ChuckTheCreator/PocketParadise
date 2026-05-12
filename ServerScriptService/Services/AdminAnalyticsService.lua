local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdminCfg = require(ReplicatedStorage.Shared.AdminAnalyticsConfig)

local Service = {}

local function inList(userId, list)
	for _, id in ipairs(list or {}) do
		if tonumber(id) == tonumber(userId) then return true end
	end
	return false
end

function Service:IsAuthorized(player)
	return inList(player.UserId, AdminCfg.OwnerUserIds) or inList(player.UserId, AdminCfg.WhitelistedUserIds)
end

local function safeDiv(a, b)
	if not b or b == 0 then return 0 end
	return a / b
end

function Service:BuildDashboard(analyticsService, getData)
	local s = analyticsService:GetSummary()
	local c = s.Counters or {}
	local dau = math.max(1, s.DAU or 1)

	local storeOpens = c.StoreOpen or 0
	local purchaseAttempts = c.PurchaseAttempt or 0
	local purchaseSuccess = c.PurchaseSuccess or 0
	local passUpgrades = c.PassUpgrade or 0

	local retention = {
		D1 = c.RetentionDay1 or 0,
		D3 = c.RetentionDay3 or 0,
		D7 = c.RetentionDay7 or 0,
	}

	local economy = {
		CoinIn = c.CoinsGenerated or 0,
		CoinOut = c.CoinsSunk or 0,
		Net = (c.CoinsGenerated or 0) - (c.CoinsSunk or 0),
		InflationRatio = safeDiv((c.CoinsGenerated or 0), math.max(1, c.CoinsSunk or 0)),
		AvgBalance = c.BalanceSample and safeDiv(c.BalanceSample, math.max(1, c.BalanceSampleCount or 1)) or 0,
	}

	local tierTotal, onlineCount = 0, 0
	local questClaimed = c.QuestClaimed or 0
	for _, p in ipairs(Players:GetPlayers()) do
		local d = getData(p)
		if d and d.SeasonPass then
			tierTotal += (d.SeasonPass.Tier or 1)
			onlineCount += 1
		end
	end

	local progression = {
		AvgTierReached = safeDiv(tierTotal, math.max(1, onlineCount)),
		QuestCompletionRate = safeDiv(questClaimed, math.max(1, c.QuestOffered or questClaimed + 1)),
		DropOffHint = (safeDiv(tierTotal, math.max(1, onlineCount)) < 6) and "Early tier drop-off" or "Mid-game drop-off",
	}

	local funnel = {
		StoreToPurchaseRate = safeDiv(purchaseSuccess, math.max(1, storeOpens)),
		AttemptToPurchaseRate = safeDiv(purchaseSuccess, math.max(1, purchaseAttempts)),
		AbandonRate = safeDiv((c.PurchaseAbandon or 0), math.max(1, purchaseAttempts)),
		PassUpgradeRate = safeDiv(passUpgrades, math.max(1, dau)),
	}

	local kpi = {
		AvgSessionSeconds = s.AvgSessionSeconds or 0,
		SessionsPerDay = safeDiv(c.SessionStart or 0, math.max(1, dau)),
		ConversionRate = funnel.StoreToPurchaseRate,
		ARPDAUEstimateUSD = safeDiv(purchaseSuccess * (AdminCfg.ARPDAUEstimateUSDPerPurchase or 0.35), dau),
	}

	return {
		At = s.At,
		Retention = retention,
		KPI = kpi,
		Economy = economy,
		Progression = progression,
		Funnel = funnel,
		RawCounters = c,
	}
end

function Service:ToCSV(dashboard)
	local rows = {
		"section,metric,value",
		("retention,D1,%s"):format(dashboard.Retention.D1),
		("retention,D3,%s"):format(dashboard.Retention.D3),
		("retention,D7,%s"):format(dashboard.Retention.D7),
		("kpi,avg_session_seconds,%s"):format(dashboard.KPI.AvgSessionSeconds),
		("kpi,sessions_per_day,%s"):format(dashboard.KPI.SessionsPerDay),
		("kpi,arpdau_estimate,%s"):format(dashboard.KPI.ARPDAUEstimateUSD),
		("economy,coin_in,%s"):format(dashboard.Economy.CoinIn),
		("economy,coin_out,%s"):format(dashboard.Economy.CoinOut),
		("economy,inflation_ratio,%s"):format(dashboard.Economy.InflationRatio),
		("progression,avg_tier,%s"):format(dashboard.Progression.AvgTierReached),
		("funnel,store_to_purchase,%s"):format(dashboard.Funnel.StoreToPurchaseRate),
		("funnel,abandon_rate,%s"):format(dashboard.Funnel.AbandonRate),
	}
	return table.concat(rows, "\n")
end

return Service

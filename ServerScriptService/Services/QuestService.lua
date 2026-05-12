local ReplicatedStorage = game:GetService("ReplicatedStorage")
local QuestConfig = require(ReplicatedStorage.Shared.QuestConfig)

local QuestService = {}

local function nowUnix() return os.time() end
local function dayNumber(ts) return math.floor(ts / 86400) end

local function copyQuest(def)
	return {
		Id = def.Id,
		Metric = def.Metric,
		Target = def.Target,
		Progress = 0,
		RewardCoins = def.RewardCoins or 0,
		RewardXP = def.RewardXP or 0,
		RewardTitle = def.RewardTitle,
		Claimed = false,
		Completed = false,
	}
end

local function randomPickOne(list, used)
	local candidates = {}
	for _, q in ipairs(list or {}) do
		if not used[q.Id] then table.insert(candidates, q) end
	end
	if #candidates == 0 then return nil end
	local idx = math.random(1, #candidates)
	return candidates[idx]
end

local function generateDailyQuests()
	local picks = {}
	local used = {}
	for _, pool in pairs(QuestConfig.Daily.Pools) do
		local picked = randomPickOne(pool, used)
		if picked then
			used[picked.Id] = true
			table.insert(picks, copyQuest(picked))
		end
	end
	while #picks > QuestConfig.Daily.PickCount do
		table.remove(picks, math.random(1, #picks))
	end
	return picks
end

local function ensureDaily(bucket)
	bucket = bucket or {}
	bucket.GeneratedAt = bucket.GeneratedAt or 0
	bucket.Quests = bucket.Quests or {}
	if #bucket.Quests == 0 then
		bucket.GeneratedAt = nowUnix()
		bucket.Quests = generateDailyQuests()
	end
	return bucket
end

local function ensureWeeklyStory(weekly)
	weekly = weekly or {}
	weekly.GeneratedAt = weekly.GeneratedAt or 0
	weekly.StepIndex = weekly.StepIndex or 1
	weekly.Active = weekly.Active or copyQuest(QuestConfig.WeeklyStoryChain.Steps[1])
	if weekly.GeneratedAt == 0 then weekly.GeneratedAt = nowUnix() end
	return weekly
end

function QuestService:Ensure(playerData)
	playerData.Quests = playerData.Quests or {}
	playerData.Quests.Daily = ensureDaily(playerData.Quests.Daily)
	playerData.Quests.WeeklyStory = ensureWeeklyStory(playerData.Quests.WeeklyStory)
	playerData.Quests.Streak = playerData.Quests.Streak or {
		ConsecutiveDays = 1,
		LastRotationDay = dayNumber(nowUnix()),
	}
	playerData.Quests.Stats = playerData.Quests.Stats or {
		Harvest = 0,
		SellAmount = 0,
		BuildPlace = 0,
		BuyTile = 0,
		OwnedTiles = 0,
		AnimalBuy = 0,
		SocialVisit = 0,
		RaidPrevented = 0,
		ProtectHours = 0,
	}
end

local function resetWeeklyStory(weekly)
	weekly.GeneratedAt = nowUnix()
	weekly.StepIndex = 1
	weekly.Active = copyQuest(QuestConfig.WeeklyStoryChain.Steps[1])
end

function QuestService:MaybeRotate(playerData)
	self:Ensure(playerData)
	local t = nowUnix()
	local today = dayNumber(t)
	local streak = playerData.Quests.Streak

	local daily = playerData.Quests.Daily
	if (t - (daily.GeneratedAt or 0)) >= QuestConfig.Daily.ResetHours * 3600 then
		daily.GeneratedAt = t
		daily.Quests = generateDailyQuests()
		local delta = today - (streak.LastRotationDay or today)
		if delta == 1 then
			streak.ConsecutiveDays = math.max(1, (streak.ConsecutiveDays or 1) + 1)
		elseif delta > 1 then
			streak.ConsecutiveDays = 1
		end
		streak.LastRotationDay = today
	end

	local weekly = playerData.Quests.WeeklyStory
	if (t - (weekly.GeneratedAt or 0)) >= QuestConfig.WeeklyStoryChain.ResetHours * 3600 then
		resetWeeklyStory(weekly)
	end
end

local function markCompletion(q)
	q.Completed = (q.Progress or 0) >= (q.Target or 0)
end

function QuestService:Track(playerData, metric, value)
	self:MaybeRotate(playerData)
	value = math.max(0, math.floor(tonumber(value) or 0))
	if value <= 0 then return {} end
	playerData.Quests.Stats[metric] = (playerData.Quests.Stats[metric] or 0) + value

	local completions = {}
	for _, q in ipairs(playerData.Quests.Daily.Quests) do
		if q.Metric == metric and not q.Claimed then
			q.Progress = math.min(q.Target, (q.Progress or 0) + value)
			markCompletion(q)
			if q.Completed then table.insert(completions, q) end
		end
	end

	local active = playerData.Quests.WeeklyStory.Active
	if active and active.Metric == metric and not active.Claimed then
		active.Progress = math.min(active.Target, (active.Progress or 0) + value)
		markCompletion(active)
		if active.Completed then table.insert(completions, active) end
	end

	return completions
end

local function streakMultiplier(streakDays)
	local maxDays = QuestConfig.Daily.Streak.MaxMultiplierDays
	local clamped = math.min(maxDays, math.max(1, streakDays or 1))
	return 1 + ((clamped - 1) * 0.08)
end

function QuestService:ClaimCompleted(playerData, currencyService, levelService, titleService)
	self:MaybeRotate(playerData)
	local grants = {}
	local streakDays = (playerData.Quests.Streak and playerData.Quests.Streak.ConsecutiveDays) or 1
	local mult = streakMultiplier(streakDays)

	for _, q in ipairs(playerData.Quests.Daily.Quests) do
		if q.Completed and not q.Claimed then
			q.Claimed = true
			local coins = math.floor((q.RewardCoins or 0) * mult) + (QuestConfig.Daily.Streak.BonusCoinPerDay * math.min(7, streakDays))
			local xp = math.floor((q.RewardXP or 0) * mult) + (QuestConfig.Daily.Streak.BonusXPPerDay * math.min(7, streakDays))
			if coins > 0 then currencyService:AddCoins(playerData, coins) end
			if xp > 0 then levelService:AddXP(playerData, xp) end
			if q.RewardTitle then titleService:UnlockExplicit(playerData, q.RewardTitle) end
			table.insert(grants, { Id = q.Id, Coins = coins, XP = xp, StreakDays = streakDays, StreakMultiplier = mult })
		end
	end

	local ws = playerData.Quests.WeeklyStory
	local active = ws.Active
	if active and active.Completed and not active.Claimed then
		active.Claimed = true
		if (active.RewardCoins or 0) > 0 then currencyService:AddCoins(playerData, active.RewardCoins) end
		if (active.RewardXP or 0) > 0 then levelService:AddXP(playerData, active.RewardXP) end
		if active.RewardTitle then titleService:UnlockExplicit(playerData, active.RewardTitle) end
		table.insert(grants, { Id = active.Id, Coins = active.RewardCoins or 0, XP = active.RewardXP or 0, StoryStep = ws.StepIndex })

		if ws.StepIndex < #QuestConfig.WeeklyStoryChain.Steps then
			ws.StepIndex += 1
			ws.Active = copyQuest(QuestConfig.WeeklyStoryChain.Steps[ws.StepIndex])
		else
			resetWeeklyStory(ws)
		end
	end

	return grants
end

function QuestService:GetClientState(playerData)
	self:MaybeRotate(playerData)
	return {
		Daily = playerData.Quests.Daily,
		WeeklyStory = playerData.Quests.WeeklyStory,
		Streak = playerData.Quests.Streak,
	}
end

return QuestService

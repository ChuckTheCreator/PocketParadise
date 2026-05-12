local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EventConfig = require(ReplicatedStorage.Shared.EventConfig)

local EventService = {}

local function now() return os.time() end

function EventService:Ensure(playerData)
	playerData.Events = playerData.Events or {}
	playerData.Events.Track = playerData.Events.Track or {}
end

function EventService:GetActiveEvent()
	local ev = EventConfig.ActiveEvent
	if not ev then return nil end
	local t = now()
	if t < ev.StartsAtUnix or t > ev.EndsAtUnix then return nil end
	return ev
end

function EventService:GetMultipliers(playerData)
	self:Ensure(playerData)
	local ev = self:GetActiveEvent()
	if not ev then return { CoinMultiplier = 1, XPMultiplier = 1 } end
	return {
		CoinMultiplier = ev.Bonuses.CoinMultiplier or 1,
		XPMultiplier = ev.Bonuses.XPMultiplier or 1,
	}
end

function EventService:Track(playerData, metric, value)
	self:Ensure(playerData)
	local ev = self:GetActiveEvent()
	if not ev then return {} end

	local completed = {}
	for _, step in ipairs(ev.MilestoneTrack or {}) do
		local key = ev.Id .. ":" .. step.Id
		local cur = playerData.Events.Track[key] or { Progress = 0, Claimed = false }
		if not cur.Claimed and step.Metric == metric then
			cur.Progress = math.min(step.Target, cur.Progress + value)
			if cur.Progress >= step.Target then
				cur.Claimed = true
				table.insert(completed, { Id = step.Id, RewardCoins = step.RewardCoins or 0, RewardTitle = step.RewardTitle })
			end
		end
		playerData.Events.Track[key] = cur
	end

	return completed
end

function EventService:GetClientState(playerData)
	self:Ensure(playerData)
	return {
		Active = self:GetActiveEvent(),
		Track = playerData.Events.Track,
	}
end

return EventService

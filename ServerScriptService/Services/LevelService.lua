local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProgressionConfig = require(ReplicatedStorage.Shared.ProgressionConfig)

local LevelService = {}

local function xpForLevel(level)
	local cfg = ProgressionConfig.Leveling
	return math.floor(cfg.BaseXP * (cfg.Growth ^ math.max(0, level - 1)))
end

function LevelService:Ensure(playerData)
	playerData.Progression = playerData.Progression or {}
	playerData.Progression.Level = playerData.Progression.Level or 1
	playerData.Progression.XP = playerData.Progression.XP or 0
	playerData.Progression.TotalXPEarned = playerData.Progression.TotalXPEarned or 0
	playerData.Progression.CurrentTitle = playerData.Progression.CurrentTitle or "Sprout"
	playerData.Progression.UnlockedTitles = playerData.Progression.UnlockedTitles or { Sprout = true }
end

function LevelService:AddXP(playerData, xp)
	self:Ensure(playerData)
	xp = math.floor(tonumber(xp) or 0)
	if xp <= 0 then return false, 0 end

	playerData.Progression.XP += xp
	playerData.Progression.TotalXPEarned += xp

	local levelsGained = 0
	while true do
		local needed = xpForLevel(playerData.Progression.Level)
		if playerData.Progression.XP < needed then break end
		playerData.Progression.XP -= needed
		playerData.Progression.Level += 1
		levelsGained += 1
	end

	return true, levelsGained
end

function LevelService:GetXPNeeded(playerData)
	self:Ensure(playerData)
	return xpForLevel(playerData.Progression.Level)
end

return LevelService

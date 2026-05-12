local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProgressionConfig = require(ReplicatedStorage.Shared.ProgressionConfig)

local TitleService = {}

function TitleService:Ensure(playerData)
	playerData.Progression = playerData.Progression or {}
	playerData.Progression.CurrentTitle = playerData.Progression.CurrentTitle or "Sprout"
	playerData.Progression.UnlockedTitles = playerData.Progression.UnlockedTitles or { Sprout = true }
end

function TitleService:Evaluate(playerData)
	self:Ensure(playerData)
	local level = playerData.Progression.Level or 1
	local best = playerData.Progression.CurrentTitle

	for _, t in ipairs(ProgressionConfig.Titles) do
		if level >= t.MinLevel then
			best = t.Name
			playerData.Progression.UnlockedTitles[t.Name] = true
		end
	end

	playerData.Progression.CurrentTitle = best
	return best
end

function TitleService:UnlockExplicit(playerData, titleName)
	self:Ensure(playerData)
	if not titleName or titleName == "" then return end
	playerData.Progression.UnlockedTitles[titleName] = true
	playerData.Progression.CurrentTitle = titleName
end

return TitleService

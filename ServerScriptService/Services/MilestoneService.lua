local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProgressionConfig = require(ReplicatedStorage.Shared.ProgressionConfig)

local MilestoneService = {}

function MilestoneService:Ensure(playerData)
	playerData.Progression = playerData.Progression or {}
	playerData.Progression.Milestones = playerData.Progression.Milestones or {}
end

local function readMetric(playerData, metric)
	if metric == "TotalSold" then return (playerData.Stats and playerData.Stats.TotalSold) or 0 end
	if metric == "TotalHarvests" then return (playerData.Stats and playerData.Stats.TotalHarvests) or 0 end
	if metric == "OwnedTiles" then
		local owned = 0
		local tiles = playerData.Build and playerData.Build.OwnedTiles or {}
		for _, isOwned in pairs(tiles) do if isOwned then owned += 1 end end
		return owned
	end
	if metric == "RaidPrevented" then
		return (playerData.Antagonist and playerData.Antagonist.RaidsPrevented) or 0
	end
	if metric == "ProtectHours" then
		return (playerData.Antagonist and playerData.Antagonist.ProtectedHours) or 0
	end
	return 0
end

function MilestoneService:Evaluate(playerData, currencyService, titleService, animalService)
	self:Ensure(playerData)
	local grants = {}
	local milestoneMult = 1
	if animalService then
		milestoneMult = animalService:GetPigMilestoneMultiplier(playerData)
	end

	for id, def in pairs(ProgressionConfig.Milestones) do
		if not playerData.Progression.Milestones[id] then
			local value = readMetric(playerData, def.Type)
			if value >= def.Target then
				playerData.Progression.Milestones[id] = true

				local baseCoins = def.RewardCoins or 0
				local finalCoins = math.floor(baseCoins * milestoneMult)
				if finalCoins > 0 then
					currencyService:AddCoins(playerData, finalCoins)
					playerData.Stats.TotalCoinsEarned = (playerData.Stats.TotalCoinsEarned or 0) + finalCoins
				end

				if def.Title then
					titleService:UnlockExplicit(playerData, def.Title)
				end

				table.insert(grants, {
					Id = id,
					RewardCoins = finalCoins,
					BaseCoins = baseCoins,
					MilestoneMultiplier = milestoneMult,
					Title = def.Title,
				})
			end
		end
	end

	return grants
end

return MilestoneService

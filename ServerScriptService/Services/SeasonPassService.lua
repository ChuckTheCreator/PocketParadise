local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SeasonPassConfig = require(ReplicatedStorage.Shared.SeasonPassConfig)

local SeasonPassService = {}

local function xpForTier(tier)
	local base = SeasonPassConfig.Season.BaseXPPerTier
	local growth = SeasonPassConfig.Season.TierGrowth
	return math.floor(base * (growth ^ math.max(0, tier - 1)))
end

local function now() return os.time() end

function SeasonPassService:Ensure(playerData)
	playerData.SeasonPass = playerData.SeasonPass or {}
	playerData.SeasonPass.SeasonId = playerData.SeasonPass.SeasonId or SeasonPassConfig.Season.Id
	playerData.SeasonPass.XP = playerData.SeasonPass.XP or 0
	playerData.SeasonPass.Tier = playerData.SeasonPass.Tier or 1
	playerData.SeasonPass.TotalXP = playerData.SeasonPass.TotalXP or 0
	playerData.SeasonPass.PremiumOwned = playerData.SeasonPass.PremiumOwned or false
	playerData.SeasonPass.Claimed = playerData.SeasonPass.Claimed or { Free = {}, Premium = {} }
	playerData.SeasonPass.LastUpdatedAt = playerData.SeasonPass.LastUpdatedAt or now()
end

function SeasonPassService:AddXP(playerData, amount, source, eventService)
	self:Ensure(playerData)
	amount = math.max(0, math.floor(tonumber(amount) or 0))
	if amount <= 0 then return 0 end

	local mult = 1
	if eventService then
		local eventMult = eventService:GetMultipliers(playerData)
		mult = eventMult.XPMultiplier or 1
	end
	amount = math.floor(amount * mult)

	playerData.SeasonPass.XP += amount
	playerData.SeasonPass.TotalXP += amount

	local tiersGained = 0
	while playerData.SeasonPass.Tier < SeasonPassConfig.Season.TierCount do
		local needed = xpForTier(playerData.SeasonPass.Tier)
		if playerData.SeasonPass.XP < needed then break end
		playerData.SeasonPass.XP -= needed
		playerData.SeasonPass.Tier += 1
		tiersGained += 1
	end

	return tiersGained
end

local function grantReward(playerData, reward, currencyService, customizationService, titleService)
	if not reward then return false, "No reward" end
	if reward.Kind == "SoftCoins" then
		return currencyService:AddCoins(playerData, reward.Amount or 0)
	elseif reward.Kind == "CosmeticSKU" then
		playerData.Cosmetics.OwnedSkus[reward.Value] = true
		local sku = customizationService and customizationService:GetClientState(playerData).Catalog[reward.Value]
		if sku and sku.Grants then
			for _, unlock in ipairs(sku.Grants) do playerData.Cosmetics.OwnedBuildUnlocks[unlock] = true end
		end
		return true
	elseif reward.Kind == "Title" then
		titleService:UnlockExplicit(playerData, reward.Value)
		return true
	elseif reward.Kind == "BuildUnlock" or reward.Kind == "LimitedDecor" then
		playerData.Cosmetics.OwnedBuildUnlocks[reward.Value] = true
		return true
	end
	return false, "Unknown reward"
end

function SeasonPassService:Claim(playerData, track, tier, currencyService, customizationService, titleService)
	self:Ensure(playerData)
	track = tostring(track or "")
	tier = math.floor(tonumber(tier) or 0)
	if tier <= 0 or tier > SeasonPassConfig.Season.TierCount then return false, "Invalid tier" end
	if tier > playerData.SeasonPass.Tier then return false, "Tier locked" end

	if track == "Premium" and not playerData.SeasonPass.PremiumOwned then
		return false, "Premium track locked"
	end

	if playerData.SeasonPass.Claimed[track] and playerData.SeasonPass.Claimed[track][tier] then
		return false, "Already claimed"
	end

	local tierDef = SeasonPassConfig.Tiers[tier]
	local reward = track == "Premium" and tierDef.Premium or tierDef.Free
	local ok, err = grantReward(playerData, reward, currencyService, customizationService, titleService)
	if not ok then return false, err end

	playerData.SeasonPass.Claimed[track] = playerData.SeasonPass.Claimed[track] or {}
	playerData.SeasonPass.Claimed[track][tier] = true
	return true, reward
end

function SeasonPassService:GetClientState(playerData)
	self:Ensure(playerData)
	local nextTier = math.min(playerData.SeasonPass.Tier, SeasonPassConfig.Season.TierCount)
	return {
		Season = SeasonPassConfig.Season,
		Tier = playerData.SeasonPass.Tier,
		XP = playerData.SeasonPass.XP,
		XPNeeded = xpForTier(nextTier),
		PremiumOwned = playerData.SeasonPass.PremiumOwned,
		Claimed = playerData.SeasonPass.Claimed,
		Tiers = SeasonPassConfig.Tiers,
	}
end

return SeasonPassService

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local DataStoreService = require(script.Services.DataStoreService)
local CurrencyService = require(script.Services.CurrencyService)
local FarmingService = require(script.Services.FarmingService)
local BuildService = require(script.Services.BuildService)
local LevelService = require(script.Services.LevelService)
local TitleService = require(script.Services.TitleService)
local MilestoneService = require(script.Services.MilestoneService)
local AnimalService = require(script.Services.AnimalService)
local QuestService = require(script.Services.QuestService)
local FarmVisitService = require(script.Services.FarmVisitService)
local EventService = require(script.Services.EventService)
local CustomizationService = require(script.Services.CustomizationService)
local AntagonistService = require(script.Services.AntagonistService)
local SeasonPassService = require(script.Services.SeasonPassService)
local MonetizationBridgeService = require(script.Services.MonetizationBridgeService)
local AnalyticsService = require(script.Services.AnalyticsService)
local AdminAnalyticsService = require(script.Services.AdminAnalyticsService)
local CreatorAttributionService = require(script.Services.CreatorAttributionService)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local MonetizationConfig = require(ReplicatedStorage.Shared.MonetizationConfig)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local plantRequest = remotes:WaitForChild("PlantRequest")
local harvestRequest = remotes:WaitForChild("HarvestRequest")
local sellRequest = remotes:WaitForChild("SellRequest")
local stateUpdate = remotes:WaitForChild("StateUpdate")
local actionFeedback = remotes:WaitForChild("ActionFeedback")

local buildPlaceRequest = remotes:WaitForChild("BuildPlaceRequest")
local buildBuyTileRequest = remotes:WaitForChild("BuildBuyTileRequest")
local buildStateUpdate = remotes:WaitForChild("BuildStateUpdate")
local buildFeedback = remotes:WaitForChild("BuildFeedback")

local animalBuyRequest = remotes:WaitForChild("AnimalBuyRequest")
local showcaseListRequest = remotes:WaitForChild("ShowcaseListRequest")
local showcaseVisitRequest = remotes:WaitForChild("ShowcaseVisitRequest")
local showcaseUpdateRequest = remotes:WaitForChild("ShowcaseUpdateRequest")
local farmIdentityUpdateRequest = remotes:WaitForChild("FarmIdentityUpdateRequest")
local customizationBuySkuRequest = remotes:WaitForChild("CustomizationBuySkuRequest")
local customizationBuyBundleRequest = remotes:WaitForChild("CustomizationBuyBundleRequest")
local customizationSelectRequest = remotes:WaitForChild("CustomizationSelectRequest")
local seasonPassClaimRequest = remotes:WaitForChild("SeasonPassClaimRequest")
local seasonPassUpgradeRequest = remotes:WaitForChild("SeasonPassUpgradeRequest")
local monetizationReceiptRequest = remotes:WaitForChild("MonetizationReceiptRequest")
local analyticsClientEventRequest = remotes:WaitForChild("AnalyticsClientEventRequest")
local analyticsSummaryRequest = remotes:WaitForChild("AnalyticsSummaryRequest")
local adminAnalyticsRequest = remotes:WaitForChild("AdminAnalyticsRequest")
local adminAnalyticsExportRequest = remotes:WaitForChild("AdminAnalyticsExportRequest")
local adminCreatorSummaryRequest = remotes:WaitForChild("AdminCreatorSummaryRequest")
local questClaimRequest = remotes:WaitForChild("QuestClaimRequest")

local function ensureLeaderstats(player)
	local folder = player:FindFirstChild("leaderstats") or Instance.new("Folder")
	folder.Name = "leaderstats"
	folder.Parent = player

	local function ensureValue(name, className)
		local v = folder:FindFirstChild(name) or Instance.new(className)
		v.Name = name
		v.Parent = folder
		return v
	end

	ensureValue("Coins", "IntValue")
	ensureValue("Level", "IntValue")
	ensureValue("Title", "StringValue")
	ensureValue("Harvests", "IntValue")
	ensureValue("Land", "IntValue")
end

local function applyLeaderstats(player, playerData)
	ensureLeaderstats(player)
	local ls = player.leaderstats
	ls.Coins.Value = math.floor(playerData.Coins or 0)
	ls.Level.Value = (playerData.Progression and playerData.Progression.Level) or 1
	ls.Title.Value = (playerData.Progression and playerData.Progression.CurrentTitle) or "Sprout"
	ls.Harvests.Value = (playerData.Stats and playerData.Stats.TotalHarvests) or 0

	local land = 0
	for _, owned in pairs((playerData.Build and playerData.Build.OwnedTiles) or {}) do if owned then land += 1 end end
	ls.Land.Value = land
end

local function getData(player)
	local d = DataStoreService:GetData(player)
	LevelService:Ensure(d)
	TitleService:Ensure(d)
	MilestoneService:Ensure(d)
	AnimalService:Ensure(d)
	QuestService:Ensure(d)
	FarmVisitService:Ensure(d)
	EventService:Ensure(d)
	CustomizationService:Ensure(d)
	AntagonistService:Ensure(d)
	SeasonPassService:Ensure(d)
	MonetizationBridgeService:Ensure(d)
	AnalyticsService:Ensure(d)
	CreatorAttributionService:Ensure(d)
	return d
end

local function shallowCopy(tbl)
	local out = {}
	for k, v in pairs(tbl or {}) do out[k] = v end
	return out
end

local function buildState(player, playerData)
	return {
		Coins = playerData.Coins,
		Inventory = shallowCopy(playerData.Inventory),
		FarmPlots = shallowCopy(playerData.FarmPlots),
		Stats = shallowCopy(playerData.Stats),
		Progress = {
			FirstHarvestBonusGranted = playerData.Progress.FirstHarvestBonusGranted,
			OnboardingCompleted = playerData.Progress.OnboardingCompleted,
			FirstPlantDone = playerData.Progress.FirstPlantDone,
			FirstUpgradeTargetCoins = GameConfig.FirstUpgradeTargetCoins,
			SecondPlotUnlockCoins = GameConfig.SecondPlotUnlockCoins,
			UnlockedPlots = ((playerData.Coins or 0) >= GameConfig.SecondPlotUnlockCoins) and 2 or 1,
		},
		Progression = {
			Level = playerData.Progression.Level,
			XP = playerData.Progression.XP,
			Title = playerData.Progression.CurrentTitle,
			Milestones = shallowCopy(playerData.Progression.Milestones),
		},
		Animals = shallowCopy(playerData.Animals.Owned),
		AnimalShop = AnimalService:GetShopView(playerData),
		Quests = QuestService:GetClientState(playerData),
		Event = EventService:GetClientState(playerData),
		Showcase = playerData.Social.Showcase,
		VisitMode = playerData.Social.VisitMode,
		FarmIdentity = playerData.Build and playerData.Build.Identity or {},
		Customization = CustomizationService:GetClientState(playerData),
		Antagonist = shallowCopy(playerData.Antagonist),
		SeasonPass = SeasonPassService:GetClientState(playerData),
		Entitlements = shallowCopy(playerData.Monetization and playerData.Monetization.PassEntitlements or {}),
		Attribution = shallowCopy(playerData.Attribution),
	}
end

local function trackMetaProgress(playerData, metric, value)
	local questCompletions = QuestService:Track(playerData, metric, value)
	local eventCompletions = EventService:Track(playerData, metric, value)
	return questCompletions, eventCompletions
end

local function addPassXP(player, playerData, amount, source)
	local tiers = SeasonPassService:AddXP(playerData, amount, source, EventService)
	if tiers > 0 then
		AnalyticsService:Track(player, playerData, "SeasonPassTierUp", tiers)
		actionFeedback:FireClient(player, { Type = "SeasonPassTierUp", Tiers = tiers, Tier = playerData.SeasonPass.Tier })
	end
end

local function evaluateProgression(player, playerData)
	TitleService:Evaluate(playerData)
	local milestones = MilestoneService:Evaluate(playerData, CurrencyService, TitleService, AnimalService)
	for _, m in ipairs(milestones) do
		actionFeedback:FireClient(player, { Type = "Milestone", MilestoneId = m.Id, Coins = m.RewardCoins, BaseCoins = m.BaseCoins, Multiplier = m.MilestoneMultiplier, Title = m.Title })
	end
end

local function maybeRunAntagonist(player, playerData)
	local protectedHours = AntagonistService:UpdateProtectionClock(playerData)
	if protectedHours > 0 then
		trackMetaProgress(playerData, "ProtectHours", protectedHours)
	end

	local result = AntagonistService:TryTriggerRaid(playerData)
	if not result then return end

	if result.Prevented then
		trackMetaProgress(playerData, "RaidPrevented", 1)
		actionFeedback:FireClient(player, {
			Type = "RaidPrevented",
			Raider = result.Raider,
			Message = "Threat spotted, defenses held!",
		})
	else
		actionFeedback:FireClient(player, {
			Type = "RaidTriggered",
			Raider = result.Raider,
			Lost = result.Lost,
			LostMap = result.LostMap,
			Message = "A raider stole a few crops. Build Scarecrow/Fences to reduce raids.",
		})
	end
end

local function pushState(player)
	local data = getData(player)
	BuildService:UpdateCropVisuals(player, data)
	evaluateProgression(player, data)
	applyLeaderstats(player, data)
	stateUpdate:FireClient(player, buildState(player, data))
	buildStateUpdate:FireClient(player, BuildService:GetBuildState(player, data))
end

local function fail(player, message)
	actionFeedback:FireClient(player, { Type = "Error", Message = message })
end

local function failBuild(player, message)
	buildFeedback:FireClient(player, { Type = "Error", Message = message })
end

local function entitlementForProductId(productId)
	for entitlement, id in pairs(MonetizationConfig.DevProducts or {}) do
		if tonumber(id) == tonumber(productId) and tonumber(id) > 0 then
			return entitlement
		end
	end
	return nil
end

MarketplaceService.ProcessReceipt = function(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local data = getData(player)
	local receiptId = tostring(receiptInfo.PurchaseId)
	local entitlement = entitlementForProductId(receiptInfo.ProductId)
	if not entitlement then
		warn("[Monetization] Unknown ProductId in receipt: " .. tostring(receiptInfo.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	MonetizationBridgeService:QueuePendingReceipt(data, receiptId)
	local ok, err = MonetizationBridgeService:ValidateAndRecordReceipt(data, receiptId)
	if not ok then
		if err == "Duplicate receipt" then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		warn("[Monetization] Receipt validation failed: " .. tostring(err))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	MonetizationBridgeService:GrantEntitlement(data, entitlement)
	if entitlement == "SeasonPassPremium" then
		data.SeasonPass.PremiumOwned = true
		CreatorAttributionService:AddRevenue(data, "SeasonPassPremium")
		AnalyticsService:Track(player, data, "PassUpgrade", 1)
	end
	AnalyticsService:Track(player, data, "PurchaseSuccess", 1)
	pushState(player)
	DataStoreService:SaveData(player)

	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local legacyFarm = workspace:FindFirstChild("FarmPlots")
if legacyFarm then legacyFarm:Destroy() end

Players.PlayerAdded:Connect(function(player)
	local data = getData(player)
	CreatorAttributionService:CaptureFirstTouch(player, data)
	CreatorAttributionService:TrackRetention(data)
	BuildService:RebuildFarmModel(player, data)
	AnalyticsService:StartSession(player, data)
	AnalyticsService:TrackRetention(player, data)
	pushState(player)
end)

Players.PlayerRemoving:Connect(function(player)
	local data = getData(player)
	AnalyticsService:EndSession(player, data)
	local root = workspace:FindFirstChild("PlayerFarms")
	if root then
		local farm = root:FindFirstChild(tostring(player.UserId))
		if farm then farm:Destroy() end
	end
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		local data = getData(player)
		AnalyticsService:EndSession(player, data)
		DataStoreService:SaveData(player)
	end
end)

plantRequest.OnServerEvent:Connect(function(player, plotId, cropName)
	local data = getData(player)
	local ok, result = FarmingService:Plant(player, data, CurrencyService, plotId, cropName)
	if not ok then return fail(player, tostring(result)) end
	actionFeedback:FireClient(player, { Type = "Plant", PlotId = plotId, Crop = cropName, IsFirstPlant = result.IsFirstPlant })
	pushState(player)
end)

harvestRequest.OnServerEvent:Connect(function(player, plotId)
	local data = getData(player)
	local ok, result = FarmingService:Harvest(player, data, CurrencyService, plotId)
	if not ok then return fail(player, tostring(result)) end

	if (result.FirstHarvestBonus or 0) > 0 then
		CurrencyService:AddCoins(data, result.FirstHarvestBonus)
		actionFeedback:FireClient(player, { Type = "FirstHarvestBonus", Coins = result.FirstHarvestBonus })
	end

	local eventMult = EventService:GetMultipliers(data)
	LevelService:AddXP(data, math.floor(8 * eventMult.XPMultiplier))
	addPassXP(player, data, 3, "Harvest")
	local q, e = trackMetaProgress(data, "Harvest", 1)
	for _, quest in ipairs(q) do actionFeedback:FireClient(player, { Type = "QuestComplete", QuestId = quest.Id }) end
	for _, ev in ipairs(e) do
		if ev.RewardCoins > 0 then CurrencyService:AddCoins(data, ev.RewardCoins) end
		if ev.RewardTitle then TitleService:UnlockExplicit(data, ev.RewardTitle) end
		addPassXP(player, data, 32, "EventComplete")
		actionFeedback:FireClient(player, { Type = "EventComplete", EventStep = ev.Id, Coins = ev.RewardCoins })
	end

	CreatorAttributionService:MarkHarvest(data)
	CreatorAttributionService:TryActivate(data)
	actionFeedback:FireClient(player, { Type = "Harvest", PlotId = plotId, Crop = result.Crop })
	maybeRunAntagonist(player, data)
	pushState(player)
end)

sellRequest.OnServerEvent:Connect(function(player, payload)
	local data = getData(player)
	if type(payload) ~= "table" then return fail(player, "Invalid sell payload") end

	local ok, result
	if payload.Mode == "All" then ok, result = FarmingService:SellAll(player, data, CurrencyService) else ok, result = FarmingService:Sell(player, data, CurrencyService, payload.CropName, payload.Amount) end
	if not ok then return fail(player, tostring(result)) end

	local eventMult = EventService:GetMultipliers(data)
	local xpEarn = math.max(1, math.floor(((result.Total or 0) / 6) * eventMult.XPMultiplier))
	addPassXP(player, data, math.max(1, math.floor((result.Total or 0) / 10)), "Sell")
	local _, levels = LevelService:AddXP(data, xpEarn)
	TitleService:Evaluate(data)

	trackMetaProgress(data, "SellAmount", result.Amount or 0)
	AnalyticsService:Track(player, data, "CoinsGenerated", result.Total or 0)
	AnalyticsService:Track(player, data, "BalanceSample", data.Coins or 0)
	CreatorAttributionService:MarkSell(data)
	CreatorAttributionService:TryActivate(data)
	actionFeedback:FireClient(player, { Type = "Coins", Coins = result.Total or 0 })
	if levels > 0 then actionFeedback:FireClient(player, { Type = "LevelUp", Levels = levels, NewLevel = data.Progression.Level, Title = data.Progression.CurrentTitle }) end
	maybeRunAntagonist(player, data)
	pushState(player)
end)

buildBuyTileRequest.OnServerEvent:Connect(function(player, payload)
	if type(payload) ~= "table" then return failBuild(player, "Invalid payload") end
	local data = getData(player)
	local ok, result = BuildService:BuyTile(player, data, CurrencyService, payload.X, payload.Z)
	if not ok then return failBuild(player, tostring(result)) end
	BuildService:RebuildFarmModel(player, data)
	trackMetaProgress(data, "BuyTile", 1)
	local ownedTiles = 0
	for _, owned in pairs(data.Build.OwnedTiles) do if owned then ownedTiles += 1 end end
	trackMetaProgress(data, "OwnedTiles", ownedTiles)
	AnalyticsService:Track(player, data, "CoinsSunk", result.Cost or 0)
	buildFeedback:FireClient(player, { Type = "TilePurchased", Cost = result.Cost })
	maybeRunAntagonist(player, data)
	pushState(player)
end)

buildPlaceRequest.OnServerEvent:Connect(function(player, payload)
	if type(payload) ~= "table" then return failBuild(player, "Invalid payload") end
	local data = getData(player)
	if not CustomizationService:OwnsBuildUnlock(data, payload.ObjectType) then
		return failBuild(player, "Cosmetic not owned")
	end
	local ok, result = BuildService:PlaceObject(player, data, CurrencyService, payload.ObjectType, payload.X, payload.Z)
	if not ok then return failBuild(player, tostring(result)) end
	BuildService:RebuildFarmModel(player, data)
	trackMetaProgress(data, "BuildPlace", 1)
	AnalyticsService:Track(player, data, "BuildPlacement", 1)
	AnalyticsService:Track(player, data, "CoinsSunk", result.Cost or 0)
	buildFeedback:FireClient(player, { Type = "Placed", ObjectType = payload.ObjectType, Cost = result.Cost })
	maybeRunAntagonist(player, data)
	pushState(player)
end)

animalBuyRequest.OnServerEvent:Connect(function(player, animalType)
	local data = getData(player)
	local ok, result = AnimalService:TryBuy(data, CurrencyService, animalType)
	if not ok then return fail(player, tostring(result)) end
	trackMetaProgress(data, "AnimalBuy", 1)
	AnalyticsService:Track(player, data, "AnimalBuy", 1)
	AnalyticsService:Track(player, data, "CoinsSunk", result.Cost or 0)
	addPassXP(player, data, 12, "AnimalBuy")
	actionFeedback:FireClient(player, { Type = "AnimalBought", AnimalType = animalType, Cost = result.Cost, Count = result.Count })
	pushState(player)
end)

questClaimRequest.OnServerEvent:Connect(function(player)
	local data = getData(player)
	local grants = QuestService:ClaimCompleted(data, CurrencyService, LevelService, TitleService)
	for _, q in ipairs(grants) do
		addPassXP(player, data, 24, "QuestClaim")
		AnalyticsService:Track(player, data, "QuestClaimed", 1)
		AnalyticsService:Track(player, data, "CoinsGenerated", q.Coins or q.RewardCoins or 0)
		actionFeedback:FireClient(player, { Type = "QuestClaimed", QuestId = q.Id, Coins = q.Coins or q.RewardCoins, XP = q.XP or q.RewardXP, StreakDays = q.StreakDays, StreakMultiplier = q.StreakMultiplier, StoryStep = q.StoryStep })
	end
	pushState(player)
end)

showcaseUpdateRequest.OnServerEvent:Connect(function(player, payload)
	if type(payload) ~= "table" then return fail(player, "Invalid showcase payload") end
	local data = getData(player)
	if payload.Tagline ~= nil then FarmVisitService:SetTagline(data, payload.Tagline) end
	if payload.Featured ~= nil then data.Social.Showcase.Featured = payload.Featured and true or false end
	if payload.OwnerTitleDisplay ~= nil then
		BuildService:UpdateIdentity(data, { OwnerTitleDisplay = payload.OwnerTitleDisplay })
		BuildService:RebuildFarmModel(player, data)
	end
	pushState(player)
end)

farmIdentityUpdateRequest.OnServerEvent:Connect(function(player, payload)
	if type(payload) ~= "table" then return fail(player, "Invalid farm identity payload") end
	local data = getData(player)
	local ok, err = BuildService:UpdateIdentity(data, payload)
	if not ok then return fail(player, tostring(err)) end
	BuildService:RebuildFarmModel(player, data)
	pushState(player)
end)

customizationBuySkuRequest.OnServerEvent:Connect(function(player, skuId)
	local data = getData(player)
	AnalyticsService:Track(player, data, "PurchaseAttempt", 1)
	local ok, result = CustomizationService:BuySKU(data, CurrencyService, tostring(skuId or ""))
	if not ok then
		AnalyticsService:Track(player, data, "PurchaseAbandon", 1)
		return fail(player, tostring(result))
	end
	AnalyticsService:Track(player, data, "PurchaseSuccess", 1)
	actionFeedback:FireClient(player, { Type = "CustomizationBought", SKU = result.SKU })
	pushState(player)
end)

customizationBuyBundleRequest.OnServerEvent:Connect(function(player, bundleId)
	local data = getData(player)
	AnalyticsService:Track(player, data, "PurchaseAttempt", 1)
	local ok, result = CustomizationService:BuyBundle(data, CurrencyService, tostring(bundleId or ""))
	if not ok then
		AnalyticsService:Track(player, data, "PurchaseAbandon", 1)
		return fail(player, tostring(result))
	end
	AnalyticsService:Track(player, data, "PurchaseSuccess", 1)
	actionFeedback:FireClient(player, { Type = "CustomizationBundleBought", Bundle = result.Bundle })
	pushState(player)
end)

customizationSelectRequest.OnServerEvent:Connect(function(player, payload)
	if type(payload) ~= "table" then return fail(player, "Invalid customization selection") end
	local data = getData(player)
	CustomizationService:Ensure(data)
	for k, skuId in pairs(payload) do
		if type(skuId) == "string" and CustomizationService:OwnsSKU(data, skuId) then
			data.Cosmetics.Selected[k] = skuId
		end
	end
	pushState(player)
end)

seasonPassUpgradeRequest.OnServerEvent:Connect(function(player)
	local data = getData(player)
	AnalyticsService:Track(player, data, "PurchaseAttempt", 1)
	if MonetizationBridgeService:HasEntitlement(data, "SeasonPassPremium") then
		data.SeasonPass.PremiumOwned = true
		return pushState(player)
	end

	local productId = tonumber(MonetizationConfig.DevProducts and MonetizationConfig.DevProducts.SeasonPassPremium or 0)
	if not productId or productId <= 0 then
		AnalyticsService:Track(player, data, "PurchaseAbandon", 1)
		return fail(player, "Season pass product not configured")
	end

	-- Client should prompt Roblox purchase UI; entitlement is granted only by ProcessReceipt.
	actionFeedback:FireClient(player, { Type = "PromptSeasonPassPurchase", ProductId = productId })
end)

monetizationReceiptRequest.OnServerEvent:Connect(function(player)
	-- Legacy/testing path disabled for production safety.
	if not AdminAnalyticsService:IsAuthorized(player) then
		return fail(player, "Receipt grant disabled; uses Roblox ProcessReceipt")
	end
	return fail(player, "Manual receipt endpoint disabled")
end)

seasonPassClaimRequest.OnServerEvent:Connect(function(player, payload)
	if type(payload) ~= "table" then return fail(player, "Invalid pass claim payload") end
	local data = getData(player)
	local ok, reward = SeasonPassService:Claim(data, payload.Track, payload.Tier, CurrencyService, CustomizationService, TitleService)
	if not ok then return fail(player, tostring(reward)) end
	actionFeedback:FireClient(player, { Type = "SeasonPassClaimed", Track = payload.Track, Tier = payload.Tier, Reward = reward })
	pushState(player)
end)

showcaseListRequest.OnServerEvent:Connect(function(player)
	local directory = FarmVisitService:GetShowcaseDirectory(Players:GetPlayers(), getData, BuildService)
	actionFeedback:FireClient(player, { Type = "ShowcaseDirectory", Entries = directory })
end)

analyticsClientEventRequest.OnServerEvent:Connect(function(player, payload)
	local data = getData(player)
	if type(payload) ~= "table" then return end
	local eventName = tostring(payload.Event or "")
	AnalyticsService:TrackClientEvent(player, data, eventName, payload.Meta)
end)

analyticsSummaryRequest.OnServerEvent:Connect(function(player)
	if not AdminAnalyticsService:IsAuthorized(player) then return fail(player, "Unauthorized") end
	local summary = AnalyticsService:GetSummary()
	actionFeedback:FireClient(player, { Type = "AnalyticsSummary", Summary = summary })
end)

adminAnalyticsRequest.OnServerEvent:Connect(function(player)
	if not AdminAnalyticsService:IsAuthorized(player) then return fail(player, "Unauthorized") end
	local dashboard = AdminAnalyticsService:BuildDashboard(AnalyticsService, getData)
	actionFeedback:FireClient(player, { Type = "AdminAnalyticsDashboard", Dashboard = dashboard })
end)

adminAnalyticsExportRequest.OnServerEvent:Connect(function(player, payload)
	if not AdminAnalyticsService:IsAuthorized(player) then return fail(player, "Unauthorized") end
	payload = payload or {}
	local format = tostring(payload.Format or "json")
	local dashboard = AdminAnalyticsService:BuildDashboard(AnalyticsService, getData)
	if format == "csv" then
		actionFeedback:FireClient(player, { Type = "AdminAnalyticsExport", Format = "csv", Data = AdminAnalyticsService:ToCSV(dashboard) })
	else
		actionFeedback:FireClient(player, { Type = "AdminAnalyticsExport", Format = "json", Data = dashboard })
	end
end)

adminCreatorSummaryRequest.OnServerEvent:Connect(function(player)
	if not AdminAnalyticsService:IsAuthorized(player) then return fail(player, "Unauthorized") end
	local summary = CreatorAttributionService:BuildAdminSummary(Players:GetPlayers(), getData)
	actionFeedback:FireClient(player, { Type = "AdminCreatorSummary", Summary = summary })
end)

showcaseVisitRequest.OnServerEvent:Connect(function(player, hostUserId)
	hostUserId = tonumber(hostUserId)
	if not hostUserId then return fail(player, "Invalid host") end
	local host = Players:GetPlayerByUserId(hostUserId)
	if not host then return fail(player, "Host offline") end

	local hostData = getData(host)
	FarmVisitService:RecordVisit(hostData)
	local hostFarmRoot = workspace:FindFirstChild("PlayerFarms")
	if hostFarmRoot then
		local farm = hostFarmRoot:FindFirstChild(tostring(hostUserId))
		if farm then
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp then
				local placed = farm:FindFirstChild("Placed")
				local targetPart = placed and placed:FindFirstChildWhichIsA("BasePart")
				if targetPart then hrp.CFrame = targetPart.CFrame + Vector3.new(0, 6, 0) end
			end
		end
	end
	trackMetaProgress(getData(player), "SocialVisit", 1)
	pushState(host)
	pushState(player)
end)

local summaryTicker = 0
while true do
	task.wait(60)
	summaryTicker += 60
	for _, player in ipairs(Players:GetPlayers()) do
		local data = getData(player)
		AnalyticsService:Track(player, data, "BalanceSample", data.Coins or 0)
		DataStoreService:SaveData(player)
	end
	if summaryTicker >= 600 then
		summaryTicker = 0
		local summary = AnalyticsService:GetSummary()
		print("[ANALYTICS_SUMMARY] DAU=" .. tostring(summary.DAU) .. " AvgSessionSeconds=" .. tostring(summary.AvgSessionSeconds))
	end
end

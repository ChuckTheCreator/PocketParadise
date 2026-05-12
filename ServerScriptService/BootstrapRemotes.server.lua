local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function getOrCreate(parent, className, name)
	local obj = parent:FindFirstChild(name)
	if obj and obj.ClassName == className then return obj end
	obj = Instance.new(className)
	obj.Name = name
	obj.Parent = parent
	return obj
end

local remotesFolder = getOrCreate(ReplicatedStorage, "Folder", "Remotes")
getOrCreate(remotesFolder, "RemoteEvent", "PlantRequest")
getOrCreate(remotesFolder, "RemoteEvent", "HarvestRequest")
getOrCreate(remotesFolder, "RemoteEvent", "SellRequest")
getOrCreate(remotesFolder, "RemoteEvent", "StateUpdate")
getOrCreate(remotesFolder, "RemoteEvent", "ActionFeedback")
getOrCreate(remotesFolder, "RemoteEvent", "BuildPlaceRequest")
getOrCreate(remotesFolder, "RemoteEvent", "BuildBuyTileRequest")
getOrCreate(remotesFolder, "RemoteEvent", "BuildStateUpdate")
getOrCreate(remotesFolder, "RemoteEvent", "BuildFeedback")
getOrCreate(remotesFolder, "RemoteEvent", "AnimalBuyRequest")
getOrCreate(remotesFolder, "RemoteEvent", "QuestClaimRequest")
getOrCreate(remotesFolder, "RemoteEvent", "ShowcaseListRequest")
getOrCreate(remotesFolder, "RemoteEvent", "ShowcaseVisitRequest")
getOrCreate(remotesFolder, "RemoteEvent", "ShowcaseUpdateRequest")
getOrCreate(remotesFolder, "RemoteEvent", "FarmIdentityUpdateRequest")
getOrCreate(remotesFolder, "RemoteEvent", "CustomizationBuySkuRequest")
getOrCreate(remotesFolder, "RemoteEvent", "CustomizationBuyBundleRequest")
getOrCreate(remotesFolder, "RemoteEvent", "CustomizationSelectRequest")
getOrCreate(remotesFolder, "RemoteEvent", "SeasonPassClaimRequest")
getOrCreate(remotesFolder, "RemoteEvent", "SeasonPassUpgradeRequest")
getOrCreate(remotesFolder, "RemoteEvent", "MonetizationReceiptRequest")
-- SeasonPassStateRequest removed (unused)
getOrCreate(remotesFolder, "RemoteEvent", "AnalyticsClientEventRequest")
getOrCreate(remotesFolder, "RemoteEvent", "AnalyticsSummaryRequest")
getOrCreate(remotesFolder, "RemoteEvent", "AdminAnalyticsRequest")
getOrCreate(remotesFolder, "RemoteEvent", "AdminAnalyticsExportRequest")
getOrCreate(remotesFolder, "RemoteEvent", "AdminCreatorSummaryRequest")

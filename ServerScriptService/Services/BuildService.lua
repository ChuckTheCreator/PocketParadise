local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BuildConfig = require(ReplicatedStorage.Shared.BuildConfig)

local BuildService = {}
BuildService.__index = BuildService

local FARMS_ROOT = Workspace:FindFirstChild("PlayerFarms") or Instance.new("Folder")
FARMS_ROOT.Name = "PlayerFarms"
FARMS_ROOT.Parent = Workspace

local function now()
	return workspace:GetServerTimeNow()
end

local function getFarmOrigin(player)
	local spacing = 140
	local lane = (player.UserId % 40)
	return Vector3.new(lane * spacing, 0, 0)
end

local function ensureBuildData(playerData)
	playerData.Build = playerData.Build or {}
	playerData.Build.OwnedTiles = playerData.Build.OwnedTiles or {}
	playerData.Build.Layout = playerData.Build.Layout or {}
	playerData.Build.TileStyles = playerData.Build.TileStyles or {}
	playerData.Build.NextObjectId = playerData.Build.NextObjectId or 1
	playerData.Build.TilesBought = playerData.Build.TilesBought or 0
	playerData.Build.Identity = playerData.Build.Identity or {}
	playerData.Build.Identity.FarmName = playerData.Build.Identity.FarmName or "My Pocket Paradise"
	playerData.Build.Identity.EntranceBanner = playerData.Build.Identity.EntranceBanner or "Welcome!"
	playerData.Build.Identity.OwnerTitleDisplay = playerData.Build.Identity.OwnerTitleDisplay or "Sprout"

	if next(playerData.Build.OwnedTiles) == nil then
		for _, t in ipairs(BuildConfig.DefaultOwnedTiles) do
			playerData.Build.OwnedTiles[BuildConfig.TileKey(t.x, t.z)] = true
		end
	end
end

local function tileToWorld(origin, tx, tz)
	return Vector3.new(origin.X + tx * BuildConfig.GridSize, 1.5, origin.Z + tz * BuildConfig.GridSize)
end

local function computeOccupied(layout)
	local occupied = {}
	for objectId, obj in pairs(layout) do
		local cfg = BuildConfig.Catalog[obj.Type]
		if cfg and cfg.OccupiesSpace ~= false then
			for dx = 0, cfg.Footprint.x - 1 do
				for dz = 0, cfg.Footprint.z - 1 do
					occupied[BuildConfig.TileKey(obj.X + dx, obj.Z + dz)] = objectId
				end
			end
		end
	end
	return occupied
end

local function ownsTiles(ownedTiles, x, z, footprint)
	for dx = 0, footprint.x - 1 do
		for dz = 0, footprint.z - 1 do
			if not ownedTiles[BuildConfig.TileKey(x + dx, z + dz)] then
				return false
			end
		end
	end
	return true
end

local function createObjectPart(origin, ownerUserId, objectId, obj)
	local cfg = BuildConfig.Catalog[obj.Type]
	if not cfg then return nil end
	local p = Instance.new("Part")
	p.Name = objectId
	p.Anchored = true
	p.Color = cfg.Color
	p.Material = Enum.Material.SmoothPlastic
	local height = 4
	if cfg.Category == "Decorative" then height = 3 end
	if obj.Type == "SoilPlot" then height = 1 end
	if cfg.Category == "ThemedTile" then height = 0.3 end
	p.Size = Vector3.new(cfg.Footprint.x * BuildConfig.GridSize - 0.35, height, cfg.Footprint.z * BuildConfig.GridSize - 0.35)
	local pos = tileToWorld(origin, obj.X + (cfg.Footprint.x - 1) / 2, obj.Z + (cfg.Footprint.z - 1) / 2)
	p.Position = Vector3.new(pos.X, p.Size.Y / 2, pos.Z)
	p:SetAttribute("OwnerUserId", ownerUserId)
	p:SetAttribute("BuildObjectId", objectId)
	p:SetAttribute("ObjectType", obj.Type)
	p:SetAttribute("Category", cfg.Category)
	p:SetAttribute("TileX", obj.X)
	p:SetAttribute("TileZ", obj.Z)
	return p
end

local function createOwnedTilePart(origin, tx, tz, styleColor)
	local tile = Instance.new("Part")
	tile.Name = "Tile_" .. BuildConfig.TileKey(tx, tz)
	tile.Anchored = true
	tile.Material = Enum.Material.Grass
	tile.Color = styleColor or Color3.fromRGB(106, 162, 92)
	tile.Size = Vector3.new(BuildConfig.GridSize, 1, BuildConfig.GridSize)
	local pos = tileToWorld(origin, tx, tz)
	tile.Position = Vector3.new(pos.X, 0.5, pos.Z)
	return tile
end

local function sanitizeText(s, maxLen, fallback)
	s = tostring(s or fallback or "")
	if #s > maxLen then s = string.sub(s, 1, maxLen) end
	if s == "" then s = fallback or "" end
	return s
end

local function createEntranceBanner(farmFolder, origin, ownerName, identity)
	local bannerPart = Instance.new("Part")
	bannerPart.Name = "EntranceBanner"
	bannerPart.Anchored = true
	bannerPart.Size = Vector3.new(8, 1, 1)
	bannerPart.Color = Color3.fromRGB(135, 97, 77)
	bannerPart.Position = Vector3.new(origin.X, 4.5, origin.Z - (BuildConfig.MaxRadius + 1) * BuildConfig.GridSize)
	bannerPart.Parent = farmFolder

	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromOffset(260, 90)
	sign.StudsOffset = Vector3.new(0, 3, 0)
	sign.AlwaysOnTop = true
	sign.Adornee = bannerPart
	sign.Parent = bannerPart

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(32, 44, 39)
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.fromRGB(236, 250, 233)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = string.format("%s\n%s • %s", identity.FarmName, ownerName, identity.OwnerTitleDisplay)
	label.Parent = sign
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = label

	local subtitle = Instance.new("TextLabel")
	subtitle.Size = UDim2.fromScale(1, 0.38)
	subtitle.Position = UDim2.fromScale(0, 0.62)
	subtitle.BackgroundTransparency = 1
	subtitle.TextColor3 = Color3.fromRGB(255, 228, 186)
	subtitle.Font = Enum.Font.Gotham
	subtitle.TextScaled = true
	subtitle.Text = identity.EntranceBanner
	subtitle.Parent = label
end

function BuildService:GetExpansionCost(playerData)
	ensureBuildData(playerData)
	local base = BuildConfig.TileExpansion.BaseCost
	local exp = BuildConfig.TileExpansion.Exponent
	return math.floor(base * (exp ^ playerData.Build.TilesBought))
end

function BuildService:GetBuildState(player, playerData)
	ensureBuildData(playerData)
	return {
		GridSize = BuildConfig.GridSize,
		MaxRadius = BuildConfig.MaxRadius,
		Origin = getFarmOrigin(player),
		OwnedTiles = playerData.Build.OwnedTiles,
		Layout = playerData.Build.Layout,
		TileStyles = playerData.Build.TileStyles,
		TilesBought = playerData.Build.TilesBought,
		NextExpansionCost = self:GetExpansionCost(playerData),
		Objects = BuildConfig.Catalog,
		Categories = BuildConfig.Categories,
		Identity = playerData.Build.Identity,
	}
end

function BuildService:BuyTile(_player, playerData, currencyService, x, z)
	ensureBuildData(playerData)
	x = math.floor(tonumber(x) or 999)
	z = math.floor(tonumber(z) or 999)
	if math.abs(x) > BuildConfig.MaxRadius or math.abs(z) > BuildConfig.MaxRadius then return false, "Out of bounds" end

	local key = BuildConfig.TileKey(x, z)
	if playerData.Build.OwnedTiles[key] then return false, "Already owned" end

	local adjacent = false
	for _, d in ipairs({ {1,0},{-1,0},{0,1},{0,-1} }) do
		if playerData.Build.OwnedTiles[BuildConfig.TileKey(x + d[1], z + d[2])] then adjacent = true break end
	end
	if not adjacent then return false, "Tile must connect to owned land" end

	local cost = self:GetExpansionCost(playerData)
	local ok, err = currencyService:SpendCoins(playerData, cost)
	if not ok then return false, err end
	playerData.Build.OwnedTiles[key] = true
	playerData.Build.TilesBought += 1
	return true, { Cost = cost }
end

function BuildService:PlaceObject(_player, playerData, currencyService, objectType, x, z)
	ensureBuildData(playerData)
	local cfg = BuildConfig.Catalog[objectType]
	if not cfg then return false, "Unknown object" end

	x = math.floor(tonumber(x) or 999)
	z = math.floor(tonumber(z) or 999)
	if math.abs(x) > BuildConfig.MaxRadius or math.abs(z) > BuildConfig.MaxRadius then return false, "Out of bounds" end
	if not ownsTiles(playerData.Build.OwnedTiles, x, z, cfg.Footprint) then return false, "You do not own required tiles" end

	if cfg.Category == "ThemedTile" then
		local tileKey = BuildConfig.TileKey(x, z)
		playerData.Build.TileStyles[tileKey] = objectType
		local ok, err = currencyService:SpendCoins(playerData, cfg.Cost)
		if not ok then return false, err end
		return true, { Id = tileKey, Cost = cfg.Cost, IsTileStyle = true }
	end

	local occupied = computeOccupied(playerData.Build.Layout)
	for dx = 0, cfg.Footprint.x - 1 do
		for dz = 0, cfg.Footprint.z - 1 do
			if occupied[BuildConfig.TileKey(x + dx, z + dz)] then return false, "Overlaps with another object" end
		end
	end

	local ok, err = currencyService:SpendCoins(playerData, cfg.Cost)
	if not ok then return false, err end

	local id = "obj_" .. tostring(playerData.Build.NextObjectId)
	playerData.Build.NextObjectId += 1
	playerData.Build.Layout[id] = { Type = objectType, X = x, Z = z, PlacedAt = now() }
	return true, { Id = id, Cost = cfg.Cost }
end

function BuildService:UpdateIdentity(playerData, payload)
	ensureBuildData(playerData)
	if type(payload) ~= "table" then return false, "Invalid identity payload" end
	if payload.FarmName ~= nil then
		playerData.Build.Identity.FarmName = sanitizeText(payload.FarmName, 28, "My Pocket Paradise")
	end
	if payload.EntranceBanner ~= nil then
		playerData.Build.Identity.EntranceBanner = sanitizeText(payload.EntranceBanner, 42, "Welcome!")
	end
	if payload.OwnerTitleDisplay ~= nil then
		playerData.Build.Identity.OwnerTitleDisplay = sanitizeText(payload.OwnerTitleDisplay, 24, "Sprout")
	end
	return true
end

function BuildService:GetShowcaseSnapshot(player, playerData)
	ensureBuildData(playerData)
	local placedCount = 0
	for _ in pairs(playerData.Build.Layout) do placedCount += 1 end
	return {
		UserId = player.UserId,
		Name = player.Name,
		FarmName = playerData.Build.Identity.FarmName,
		Banner = playerData.Build.Identity.EntranceBanner,
		OwnerTitle = playerData.Build.Identity.OwnerTitleDisplay,
		PlacedCount = placedCount,
		TilesOwned = playerData.Build.TilesBought + #BuildConfig.DefaultOwnedTiles,
	}
end

function BuildService:GetPlayerFarmFolders(player)
	local farmFolder = FARMS_ROOT:FindFirstChild(tostring(player.UserId))
	if not farmFolder then return nil, nil end
	return farmFolder, farmFolder:FindFirstChild("Placed")
end

function BuildService:UpdateCropVisuals(player, playerData)
	local _, placed = self:GetPlayerFarmFolders(player)
	if not placed then return end
	for _, part in ipairs(placed:GetChildren()) do
		if part:IsA("BasePart") and part:GetAttribute("ObjectType") == "SoilPlot" then
			local plotId = part:GetAttribute("BuildObjectId")
			local planted = plotId and playerData.FarmPlots and playerData.FarmPlots[plotId]
			part.Color = planted and Color3.fromRGB(88, 146, 74) or BuildConfig.Catalog.SoilPlot.Color
		end
	end
end

function BuildService:RebuildFarmModel(player, playerData)
	ensureBuildData(playerData)
	local farmFolder = FARMS_ROOT:FindFirstChild(tostring(player.UserId))
	if farmFolder then farmFolder:Destroy() end
	farmFolder = Instance.new("Folder")
	farmFolder.Name = tostring(player.UserId)
	farmFolder.Parent = FARMS_ROOT

	local origin = getFarmOrigin(player)
	local landFolder = Instance.new("Folder")
	landFolder.Name = "Land"
	landFolder.Parent = farmFolder
	for key, owned in pairs(playerData.Build.OwnedTiles) do
		if owned then
			local sx, sz = string.match(key, "(-?%d+):(-?%d+)")
			local styleObjType = playerData.Build.TileStyles[key]
			local styleColor = styleObjType and BuildConfig.Catalog[styleObjType] and BuildConfig.Catalog[styleObjType].Color or nil
			local tile = createOwnedTilePart(origin, tonumber(sx), tonumber(sz), styleColor)
			tile.Parent = landFolder
		end
	end

	local placedFolder = Instance.new("Folder")
	placedFolder.Name = "Placed"
	placedFolder.Parent = farmFolder
	for objectId, obj in pairs(playerData.Build.Layout) do
		local part = createObjectPart(origin, player.UserId, objectId, obj)
		if part then part.Parent = placedFolder end
	end

	createEntranceBanner(farmFolder, origin, player.Name, playerData.Build.Identity)
	self:UpdateCropVisuals(player, playerData)
end

return BuildService

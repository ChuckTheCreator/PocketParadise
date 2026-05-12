local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local buildPlaceRequest = remotes:WaitForChild("BuildPlaceRequest")
local buildBuyTileRequest = remotes:WaitForChild("BuildBuyTileRequest")
local buildStateUpdate = remotes:WaitForChild("BuildStateUpdate")
local buildFeedback = remotes:WaitForChild("BuildFeedback")
local farmIdentityUpdateRequest = remotes:WaitForChild("FarmIdentityUpdateRequest")

local buildState = nil
local buildMode = false
local selectedObjectType = "SoilPlot"
local currentTile = { X = 0, Z = 0 }
local previewPart

local refs = {}

local function makePreview()
	if previewPart then return end
	previewPart = Instance.new("Part")
	previewPart.Name = "BuildPreview"
	previewPart.Anchored = true
	previewPart.CanCollide = false
	previewPart.Transparency = 0.45
	previewPart.Material = Enum.Material.ForceField
	previewPart.Color = Color3.fromRGB(168, 249, 170)
	previewPart.Parent = workspace
end

local function destroyPreview()
	if previewPart then previewPart:Destroy() previewPart = nil end
end

local function tileKey(x, z)
	return string.format("%d:%d", x, z)
end

local function getMouseTile()
	if not buildState then return 0, 0 end
	local mousePos = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mousePos.X, mousePos.Y)
	local t = (0.5 - ray.Origin.Y) / ray.Direction.Y
	local hit = ray.Origin + ray.Direction * math.max(0, t)
	local origin = buildState.Origin
	local gx = math.floor(((hit.X - origin.X) / buildState.GridSize) + 0.5)
	local gz = math.floor(((hit.Z - origin.Z) / buildState.GridSize) + 0.5)
	return gx, gz
end

local function ownsTile(x, z)
	if not buildState then return false end
	return buildState.OwnedTiles[tileKey(x, z)] == true
end

local function updatePreviewAt(x, z)
	if not buildMode or not buildState then return end
	local objCfg = buildState.Objects[selectedObjectType]
	if not objCfg then return end
	makePreview()
	local ox, oz = objCfg.Footprint.x, objCfg.Footprint.z
	previewPart.Size = Vector3.new(ox * buildState.GridSize - 0.35, 3.2, oz * buildState.GridSize - 0.35)
	previewPart.Position = Vector3.new(
		buildState.Origin.X + (x + (ox - 1) / 2) * buildState.GridSize,
		previewPart.Size.Y / 2,
		buildState.Origin.Z + (z + (oz - 1) / 2) * buildState.GridSize
	)

	local valid = true
	for dx = 0, ox - 1 do
		for dz = 0, oz - 1 do
			if not ownsTile(x + dx, z + dz) then
				valid = false
			end
		end
	end
	previewPart.Color = valid and Color3.fromRGB(168, 249, 170) or Color3.fromRGB(255, 150, 150)
end

local function toast(msg, bad)
	if not refs.Status then return end
	refs.Status.Text = msg
	local baseColor = bad and Color3.fromRGB(255, 175, 175) or Color3.fromRGB(221, 246, 221)
	refs.Status.TextColor3 = baseColor
	TweenService:Create(refs.Status, TweenInfo.new(0.18), { TextTransparency = 0 }):Play()
end

local function makeUi()
	local screen = Instance.new("ScreenGui")
	screen.Name = "PocketParadiseBuildUI"
	screen.ResetOnSpawn = false
	screen.Parent = playerGui

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(0.28, 0.26)
	panel.Position = UDim2.fromScale(0.7, 0.03)
	panel.BackgroundColor3 = Color3.fromRGB(35, 48, 41)
	panel.BackgroundTransparency = 0.12
	panel.Parent = screen
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = panel

	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 0.16)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(238, 255, 228)
	title.Text = "Farm Builder"
	title.Parent = panel

	local toggle = Instance.new("TextButton")
	toggle.Size = UDim2.fromScale(0.92, 0.18)
	toggle.Position = UDim2.fromScale(0.04, 0.2)
	toggle.Text = "Enter Build Mode"
	toggle.Font = Enum.Font.GothamSemibold
	toggle.TextScaled = true
	toggle.TextColor3 = Color3.fromRGB(255, 255, 255)
	toggle.BackgroundColor3 = Color3.fromRGB(84, 152, 102)
	toggle.Parent = panel
	Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 10)

	local selector = Instance.new("TextButton")
	selector.Size = UDim2.fromScale(0.92, 0.16)
	selector.Position = UDim2.fromScale(0.04, 0.41)
	selector.Text = "Object: SoilPlot"
	selector.Font = Enum.Font.Gotham
	selector.TextScaled = true
	selector.TextColor3 = Color3.fromRGB(248, 249, 255)
	selector.BackgroundColor3 = Color3.fromRGB(82, 96, 141)
	selector.Parent = panel
	Instance.new("UICorner", selector).CornerRadius = UDim.new(0, 10)

	local actions = Instance.new("Frame")
	actions.Size = UDim2.fromScale(0.92, 0.2)
	actions.Position = UDim2.fromScale(0.04, 0.6)
	actions.BackgroundTransparency = 1
	actions.Parent = panel

	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0.03, 0)
	list.Parent = actions

	local confirm = Instance.new("TextButton")
	confirm.Size = UDim2.fromScale(0.48, 1)
	confirm.Text = "Confirm"
	confirm.TextScaled = true
	confirm.Font = Enum.Font.GothamSemibold
	confirm.TextColor3 = Color3.new(1, 1, 1)
	confirm.BackgroundColor3 = Color3.fromRGB(92, 167, 102)
	confirm.Parent = actions
	Instance.new("UICorner", confirm).CornerRadius = UDim.new(0, 10)

	local cancel = Instance.new("TextButton")
	cancel.Size = UDim2.fromScale(0.48, 1)
	cancel.Text = "Cancel"
	cancel.TextScaled = true
	cancel.Font = Enum.Font.GothamSemibold
	cancel.TextColor3 = Color3.new(1, 1, 1)
	cancel.BackgroundColor3 = Color3.fromRGB(168, 95, 95)
	cancel.Parent = actions
	Instance.new("UICorner", cancel).CornerRadius = UDim.new(0, 10)

	local buyTile = Instance.new("TextButton")
	buyTile.Size = UDim2.fromScale(0.92, 0.14)
	buyTile.Position = UDim2.fromScale(0.04, 0.82)
	buyTile.Text = "Buy Selected Tile"
	buyTile.Font = Enum.Font.Gotham
	buyTile.TextScaled = true
	buyTile.TextColor3 = Color3.fromRGB(255, 255, 255)
	buyTile.BackgroundColor3 = Color3.fromRGB(134, 116, 65)
	buyTile.Parent = panel
	Instance.new("UICorner", buyTile).CornerRadius = UDim.new(0, 10)

	local farmName = Instance.new("TextBox")
	farmName.Size = UDim2.fromScale(0.92, 0.13)
	farmName.Position = UDim2.fromScale(0.04, 0.97)
	farmName.Text = "My Pocket Paradise"
	farmName.PlaceholderText = "Farm Name"
	farmName.Font = Enum.Font.Gotham
	farmName.TextScaled = true
	farmName.TextColor3 = Color3.fromRGB(238, 245, 238)
	farmName.BackgroundColor3 = Color3.fromRGB(61, 77, 69)
	farmName.Parent = panel
	Instance.new("UICorner", farmName).CornerRadius = UDim.new(0, 10)

	local banner = Instance.new("TextBox")
	banner.Size = UDim2.fromScale(0.92, 0.13)
	banner.Position = UDim2.fromScale(0.04, 1.12)
	banner.Text = "Welcome!"
	banner.PlaceholderText = "Entrance Banner"
	banner.Font = Enum.Font.Gotham
	banner.TextScaled = true
	banner.TextColor3 = Color3.fromRGB(245, 238, 220)
	banner.BackgroundColor3 = Color3.fromRGB(78, 74, 59)
	banner.Parent = panel
	Instance.new("UICorner", banner).CornerRadius = UDim.new(0, 10)

	local applyIdentity = Instance.new("TextButton")
	applyIdentity.Size = UDim2.fromScale(0.92, 0.12)
	applyIdentity.Position = UDim2.fromScale(0.04, 1.27)
	applyIdentity.Text = "Update Farm Identity"
	applyIdentity.Font = Enum.Font.GothamSemibold
	applyIdentity.TextScaled = true
	applyIdentity.TextColor3 = Color3.new(1,1,1)
	applyIdentity.BackgroundColor3 = Color3.fromRGB(98, 127, 175)
	applyIdentity.Parent = panel
	Instance.new("UICorner", applyIdentity).CornerRadius = UDim.new(0, 10)

	local status = Instance.new("TextLabel")
	status.Size = UDim2.fromScale(0.32, 0.06)
	status.Position = UDim2.fromScale(0.66, 0.35)
	status.BackgroundTransparency = 1
	status.Font = Enum.Font.GothamSemibold
	status.TextScaled = true
	status.TextColor3 = Color3.fromRGB(221, 246, 221)
	status.Text = "Build mode off"
	status.Parent = screen

	refs = {
		Screen = screen,
		Toggle = toggle,
		Selector = selector,
		Confirm = confirm,
		Cancel = cancel,
		BuyTile = buyTile,
		Status = status,
		FarmName = farmName,
		Banner = banner,
		ApplyIdentity = applyIdentity,
	}
end

local objectOrder = { "SoilPlot", "BarnSmall", "CoopSmall", "MillSmall", "FenceWood", "TreeMaple", "LanternStone", "StatueFox", "TileSpringGrass", "TileAutumnDirt", "TileMoonStone", "MachineSlot" }
local objectIndex = 1

local function setBuildMode(enabled)
	buildMode = enabled
	refs.Toggle.Text = enabled and "Exit Build Mode" or "Enter Build Mode"
	toast(enabled and "Build mode enabled" or "Build mode off", false)
	if not enabled then destroyPreview() end
end

local function refreshMeta()
	if not buildState then return end
	local cfg = buildState.Objects[selectedObjectType]
	if not cfg then return end
	refs.Selector.Text = string.format("%s • %s ($%d)", selectedObjectType, cfg.Category or "Object", cfg.Cost)
	refs.BuyTile.Text = string.format("Buy Selected Tile ($%d)", buildState.NextExpansionCost or 0)
	if buildState.Identity then
		refs.FarmName.Text = buildState.Identity.FarmName or refs.FarmName.Text
		refs.Banner.Text = buildState.Identity.EntranceBanner or refs.Banner.Text
	end
end

makeUi()

refs.Toggle.MouseButton1Click:Connect(function()
	setBuildMode(not buildMode)
end)

refs.Selector.MouseButton1Click:Connect(function()
	objectIndex = (objectIndex % #objectOrder) + 1
	selectedObjectType = objectOrder[objectIndex]
	refreshMeta()
	updatePreviewAt(currentTile.X, currentTile.Z)
end)

refs.Cancel.MouseButton1Click:Connect(function()
	setBuildMode(false)
end)

refs.Confirm.MouseButton1Click:Connect(function()
	if not buildMode then return end
	buildPlaceRequest:FireServer({ ObjectType = selectedObjectType, X = currentTile.X, Z = currentTile.Z })
end)

refs.BuyTile.MouseButton1Click:Connect(function()
	if not buildMode then return end
	buildBuyTileRequest:FireServer({ X = currentTile.X, Z = currentTile.Z })
end)

refs.ApplyIdentity.MouseButton1Click:Connect(function()
	farmIdentityUpdateRequest:FireServer({
		FarmName = refs.FarmName.Text,
		EntranceBanner = refs.Banner.Text,
	})
	toast("Farm identity updated", false)
end)

UserInputService.InputChanged:Connect(function(input)
	if not buildMode then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		local x, z = getMouseTile()
		if x ~= currentTile.X or z ~= currentTile.Z then
			currentTile.X, currentTile.Z = x, z
			updatePreviewAt(x, z)
		end
	end
end)

buildStateUpdate.OnClientEvent:Connect(function(newState)
	buildState = newState
	refreshMeta()
	if buildMode then
		updatePreviewAt(currentTile.X, currentTile.Z)
	end
end)

buildFeedback.OnClientEvent:Connect(function(payload)
	if payload.Type == "Error" then
		toast(payload.Message, true)
		return
	end
	if payload.Type == "Placed" then
		toast(string.format("Placed %s (-%d)", payload.ObjectType, payload.Cost), false)
	elseif payload.Type == "TilePurchased" then
		toast(string.format("Land expanded (-%d)", payload.Cost), false)
	end
end)

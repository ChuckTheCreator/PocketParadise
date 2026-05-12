local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local plantRequest = remotes:WaitForChild("PlantRequest")
local harvestRequest = remotes:WaitForChild("HarvestRequest")
local sellRequest = remotes:WaitForChild("SellRequest")
local stateUpdate = remotes:WaitForChild("StateUpdate")
local actionFeedback = remotes:WaitForChild("ActionFeedback")

local state = {
	Coins = 0,
	Inventory = { Carrot = 0, Berry = 0, Pumpkin = 0 },
	FarmPlots = {},
	Progress = {
		FirstUpgradeTargetCoins = 250,
		SecondPlotUnlockCoins = 100,
		OnboardingCompleted = false,
	},
}

local selectedPlotId = nil
local selectedCrop = "Carrot"
local guiRefs = {}
local originalPartSizes = {}
local onboardingArrow
local onboardingHint
local lastProgressRatio = 0
local selectionRing
local readyPulseSeen = {}

local SOIL_COLORS = {
	Empty = Color3.fromRGB(102, 72, 49),
	Growing = Color3.fromRGB(123, 96, 58),
	Ready = Color3.fromRGB(96, 178, 88),
	Selected = Color3.fromRGB(143, 210, 126),
}

local function makeSound(name, soundId, volume)
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = soundId
	s.Volume = volume or 0.45
	s.Parent = SoundService
	return s
end

local plantSound = makeSound("PlantSound", "rbxassetid://9118823103", 0.35)
local harvestSound = makeSound("HarvestSound", "rbxassetid://6026984224", 0.45)
local clickSound = makeSound("ClickSound", "rbxassetid://6895079853", 0.28)
local celebrateSound = makeSound("CelebrateSound", "rbxassetid://3124331820", 0.48)

local function addCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius
	c.Parent = parent
	return c
end

local function getPlacedFolder()
	local root = workspace:FindFirstChild("PlayerFarms")
	if not root then return nil end
	local farm = root:FindFirstChild(tostring(player.UserId))
	if not farm then return nil end
	return farm:FindFirstChild("Placed")
end

local function ensureSelectionRing()
	if selectionRing and selectionRing.Parent then return selectionRing end
	selectionRing = Instance.new("Part")
	selectionRing.Name = "SelectedSoilRing"
	selectionRing.Anchored = true
	selectionRing.CanCollide = false
	selectionRing.Material = Enum.Material.Neon
	selectionRing.Color = Color3.fromRGB(182, 255, 169)
	selectionRing.Transparency = 0.35
	selectionRing.Size = Vector3.new(6.1, 0.15, 6.1)
	selectionRing.Parent = workspace
	return selectionRing
end

local function hideSelectionRing()
	if selectionRing then
		selectionRing.Transparency = 1
	end
end

local function getSoilPlotPart(plotId)
	local placed = getPlacedFolder()
	if not placed or not plotId then return nil end
	local p = placed:FindFirstChild(plotId)
	if p and p:IsA("BasePart") and p:GetAttribute("ObjectType") == "SoilPlot" then
		return p
	end
	return nil
end

local function getDefaultOnboardingPlot()
	local placed = getPlacedFolder()
	if not placed then return nil end
	for _, p in ipairs(placed:GetChildren()) do
		if p:IsA("BasePart") and p:GetAttribute("ObjectType") == "SoilPlot" then
			return p
		end
	end
	return nil
end

local function isSelectedPlotValid()
	return selectedPlotId ~= nil and getSoilPlotPart(selectedPlotId) ~= nil
end

local function buttonTap(btn)
	if not btn then return end
	clickSound:Play()
	local start = btn.Size
	local down = UDim2.fromScale(start.X.Scale * 0.96, start.Y.Scale * 0.96)
	TweenService:Create(btn, TweenInfo.new(0.06), { Size = down }):Play()
	task.delay(0.07, function()
		if btn.Parent then
			TweenService:Create(btn, TweenInfo.new(0.08), { Size = start }):Play()
		end
	end)
end

local function makeUi()
	local screen = Instance.new("ScreenGui")
	screen.Name = "PocketParadiseUI"
	screen.ResetOnSpawn = false
	screen.Parent = playerGui

	local top = Instance.new("Frame")
	top.BackgroundColor3 = Color3.fromRGB(43, 64, 54)
	top.BackgroundTransparency = 0.12
	top.Size = UDim2.fromScale(0.46, 0.12)
	top.Position = UDim2.fromScale(0.03, 0.03)
	top.Parent = screen
	addCorner(top, UDim.new(0, 14))

	local coins = Instance.new("TextLabel")
	coins.Size = UDim2.fromScale(1, 0.45)
	coins.BackgroundTransparency = 1
	coins.Font = Enum.Font.GothamBold
	coins.TextScaled = true
	coins.TextColor3 = Color3.fromRGB(255, 241, 189)
	coins.Text = "🪙 0"
	coins.Parent = top

	local inventory = Instance.new("TextLabel")
	inventory.Size = UDim2.fromScale(1, 0.55)
	inventory.Position = UDim2.fromScale(0, 0.45)
	inventory.BackgroundTransparency = 1
	inventory.Font = Enum.Font.Gotham
	inventory.TextScaled = true
	inventory.TextColor3 = Color3.fromRGB(227, 255, 239)
	inventory.Text = "Carrot:0 | Berry:0 | Pumpkin:0"
	inventory.Parent = top

	local panel = Instance.new("Frame")
	panel.BackgroundColor3 = Color3.fromRGB(29, 42, 36)
	panel.BackgroundTransparency = 0.08
	panel.Size = UDim2.fromScale(0.92, 0.22)
	panel.Position = UDim2.fromScale(0.04, 0.75)
	panel.Parent = screen
	addCorner(panel, UDim.new(0, 14))

	local status = Instance.new("TextLabel")
	status.Size = UDim2.fromScale(1, 0.2)
	status.BackgroundTransparency = 1
	status.Font = Enum.Font.GothamSemibold
	status.TextScaled = true
	status.TextColor3 = Color3.fromRGB(205, 238, 214)
	status.Text = "Place a Soil Plot in Build Mode"
	status.Parent = panel

	local microGoal = Instance.new("TextLabel")
	microGoal.Size = UDim2.fromScale(1, 0.16)
	microGoal.Position = UDim2.fromScale(0, 0.18)
	microGoal.BackgroundTransparency = 1
	microGoal.Font = Enum.Font.Gotham
	microGoal.TextScaled = true
	microGoal.TextColor3 = Color3.fromRGB(255, 228, 177)
	microGoal.Text = "Earn 100 coins to unlock Plot2"
	microGoal.Parent = panel

	local progressBg = Instance.new("Frame")
	progressBg.Size = UDim2.fromScale(0.92, 0.13)
	progressBg.Position = UDim2.fromScale(0.04, 0.36)
	progressBg.BackgroundColor3 = Color3.fromRGB(57, 73, 63)
	progressBg.Parent = panel
	addCorner(progressBg, UDim.new(0, 10))

	local progressFill = Instance.new("Frame")
	progressFill.Size = UDim2.fromScale(0, 1)
	progressFill.BackgroundColor3 = Color3.fromRGB(120, 228, 148)
	progressFill.Parent = progressBg
	addCorner(progressFill, UDim.new(0, 10))

	local progressLabel = Instance.new("TextLabel")
	progressLabel.Size = UDim2.fromScale(1, 1)
	progressLabel.BackgroundTransparency = 1
	progressLabel.Font = Enum.Font.Gotham
	progressLabel.TextScaled = true
	progressLabel.TextColor3 = Color3.fromRGB(237, 255, 242)
	progressLabel.Text = "Upgrade Progress"
	progressLabel.Parent = progressBg

	local btnRow = Instance.new("Frame")
	btnRow.BackgroundTransparency = 1
	btnRow.Size = UDim2.fromScale(0.96, 0.42)
	btnRow.Position = UDim2.fromScale(0.02, 0.54)
	btnRow.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0.02, 0)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = btnRow

	local function mkBtn(text, color)
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromScale(0.31, 0.92)
		b.Text = text
		b.TextScaled = true
		b.Font = Enum.Font.GothamSemibold
		b.TextColor3 = Color3.new(1, 1, 1)
		b.BackgroundColor3 = color
		addCorner(b, UDim.new(0, 10))
		b.Parent = btnRow
		return b
	end

	local plantBtn = mkBtn("Plant", Color3.fromRGB(87, 163, 93))
	local harvestBtn = mkBtn("Harvest", Color3.fromRGB(195, 142, 67))
	local sellAllBtn = mkBtn("Sell All", Color3.fromRGB(79, 140, 188))

	guiRefs = {
		Screen = screen,
		Coins = coins,
		Inventory = inventory,
		Status = status,
		MicroGoal = microGoal,
		PlantBtn = plantBtn,
		HarvestBtn = harvestBtn,
		SellAllBtn = sellAllBtn,
		ProgressFill = progressFill,
		ProgressLabel = progressLabel,
	}
end

local function popupText(text, color, sizeScale)
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.62)
	label.Size = UDim2.fromScale(0.28 * (sizeScale or 1), 0.08 * (sizeScale or 1))
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = color or Color3.fromRGB(255, 243, 127)
	label.Text = text
	label.Parent = guiRefs.Screen

	TweenService:Create(label, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.5, 0.48),
		TextTransparency = 1,
	}):Play()
	task.delay(0.95, function() if label then label:Destroy() end end)
end

local function hideOnboardingPrompt()
	if onboardingArrow then onboardingArrow.Enabled = false end
	if onboardingHint then onboardingHint.Enabled = false end
end

local function showOnboardingPrompt()
	if state.Progress.OnboardingCompleted then
		hideOnboardingPrompt()
		return
	end

	local plotPart = getDefaultOnboardingPlot()
	if not plotPart then return end

	if not onboardingArrow then
		local arrowGui = Instance.new("BillboardGui")
		arrowGui.Name = "OnboardingArrow"
		arrowGui.Size = UDim2.fromOffset(70, 70)
		arrowGui.StudsOffset = Vector3.new(0, 4.5, 0)
		arrowGui.AlwaysOnTop = true
		arrowGui.Adornee = plotPart
		arrowGui.Parent = plotPart

		local arrow = Instance.new("TextLabel")
		arrow.Size = UDim2.fromScale(1, 1)
		arrow.BackgroundTransparency = 1
		arrow.Font = Enum.Font.GothamBlack
		arrow.TextScaled = true
		arrow.TextColor3 = Color3.fromRGB(194, 255, 191)
		arrow.Text = "↓"
		arrow.Parent = arrowGui

		onboardingArrow = arrowGui
	end

	if not onboardingHint then
		local hintGui = Instance.new("BillboardGui")
		hintGui.Name = "OnboardingHint"
		hintGui.Size = UDim2.fromOffset(180, 46)
		hintGui.StudsOffset = Vector3.new(0, 3.6, 0)
		hintGui.AlwaysOnTop = true
		hintGui.Adornee = plotPart
		hintGui.Parent = plotPart

		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundColor3 = Color3.fromRGB(35, 49, 41)
		text.BackgroundTransparency = 0.16
		text.TextColor3 = Color3.fromRGB(232, 255, 225)
		text.Font = Enum.Font.GothamSemibold
		text.TextScaled = true
		text.Text = "Tap to Plant"
		text.Parent = hintGui
		addCorner(text, UDim.new(0, 10))

		onboardingHint = hintGui
	end

	onboardingArrow.Enabled = true
	onboardingHint.Enabled = true
end

local function growthAnimation(plotId, duration)
	local part = getSoilPlotPart(plotId)
	if not part then return end
	if not originalPartSizes[part] then originalPartSizes[part] = part.Size end
	part.Size = originalPartSizes[part] * Vector3.new(1, 0.5, 1)
	TweenService:Create(part, TweenInfo.new(duration, Enum.EasingStyle.Sine), { Size = originalPartSizes[part] }):Play()
end

local function harvestPop(plotId)
	local part = getSoilPlotPart(plotId)
	if not part then return end
	if not originalPartSizes[part] then originalPartSizes[part] = part.Size end
	TweenService:Create(part, TweenInfo.new(0.08), { Size = originalPartSizes[part] * Vector3.new(1.04, 1.2, 1.04) }):Play()
	task.delay(0.1, function()
		if part and part.Parent then
			TweenService:Create(part, TweenInfo.new(0.12), { Size = originalPartSizes[part] }):Play()
		end
	end)
end

local function canHarvest(plotState)
	if not plotState then return false end
	return workspace:GetServerTimeNow() >= (plotState.ReadyAt or 0)
end

local function showRaidIndicator()
	local plot = selectedPlotId and getSoilPlotPart(selectedPlotId)
	if not plot then return end
	local marker = Instance.new("Part")
	marker.Name = "RaidMarker"
	marker.Anchored = true
	marker.CanCollide = false
	marker.Material = Enum.Material.Neon
	marker.Color = Color3.fromRGB(255, 117, 117)
	marker.Size = Vector3.new(plot.Size.X + 0.4, 0.2, plot.Size.Z + 0.4)
	marker.Position = Vector3.new(plot.Position.X, plot.Position.Y + (plot.Size.Y / 2) + 0.2, plot.Position.Z)
	marker.Parent = workspace
	TweenService:Create(marker, TweenInfo.new(0.6), { Transparency = 1 }):Play()
	task.delay(0.65, function() if marker then marker:Destroy() end end)
end

local function pulseReady(part)
	if not part or not part:IsA("BasePart") then return end
	if not originalPartSizes[part] then originalPartSizes[part] = part.Size end
	local base = originalPartSizes[part]
	TweenService:Create(part, TweenInfo.new(0.14), { Size = base * Vector3.new(1.06, 1.05, 1.06) }):Play()
	task.delay(0.15, function()
		if part and part.Parent then
			TweenService:Create(part, TweenInfo.new(0.16), { Size = base }):Play()
		end
	end)
end

local function refreshSoilPlotVisuals()
	local placed = getPlacedFolder()
	if not placed then
		hideSelectionRing()
		return
	end

	for _, p in ipairs(placed:GetChildren()) do
		if p:IsA("BasePart") and p:GetAttribute("ObjectType") == "SoilPlot" then
			local plotId = p.Name
			local cropState = state.FarmPlots[plotId]
			local ready = canHarvest(cropState)
			local targetColor = SOIL_COLORS.Empty
			if cropState then
				targetColor = ready and SOIL_COLORS.Ready or SOIL_COLORS.Growing
			end
			if plotId == selectedPlotId then
				targetColor = SOIL_COLORS.Selected
			end
			p.Color = targetColor

			if cropState and ready and not readyPulseSeen[plotId] then
				readyPulseSeen[plotId] = true
				pulseReady(p)
			elseif (not cropState) or (cropState and not ready) then
				readyPulseSeen[plotId] = nil
			end
		end
	end

	if isSelectedPlotValid() then
		local ring = ensureSelectionRing()
		local plot = getSoilPlotPart(selectedPlotId)
		if plot then
			ring.CFrame = CFrame.new(plot.Position.X, plot.Position.Y + (plot.Size.Y / 2) + 0.08, plot.Position.Z)
			ring.Size = Vector3.new(plot.Size.X + 0.2, 0.15, plot.Size.Z + 0.2)
			ring.Transparency = 0.32
		else
			hideSelectionRing()
		end
	else
		hideSelectionRing()
	end
end

local function chooseNearestOwnedSoilPlot()
	local char = player.Character
	if not char then return end
	local rootPart = char:FindFirstChild("HumanoidRootPart")
	if not rootPart then return end
	local placed = getPlacedFolder()
	if not placed then return end

	local nearest, nearestDist
	for _, p in ipairs(placed:GetChildren()) do
		if p:IsA("BasePart") and p:GetAttribute("ObjectType") == "SoilPlot" then
			local dist = (p.Position - rootPart.Position).Magnitude
			if not nearestDist or dist < nearestDist then
				nearest = p
				nearestDist = dist
			end
		end
	end

	selectedPlotId = nearest and nearest.Name or nil
end

local function refreshUi(animateProgress)
	if not guiRefs.Coins then return end

	guiRefs.Coins.Text = "🪙 " .. tostring(state.Coins or 0)
	guiRefs.Inventory.Text = string.format(
		"Carrot:%d | Berry:%d | Pumpkin:%d",
		state.Inventory.Carrot or 0,
		state.Inventory.Berry or 0,
		state.Inventory.Pumpkin or 0
	)

	local target = state.Progress.FirstUpgradeTargetCoins or 250
	local ratio = math.clamp((state.Coins or 0) / target, 0, 1)
	if animateProgress and ratio > lastProgressRatio then
		TweenService:Create(guiRefs.ProgressFill, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(ratio, 1) }):Play()
	else
		guiRefs.ProgressFill.Size = UDim2.fromScale(ratio, 1)
	end
	lastProgressRatio = ratio

	guiRefs.ProgressLabel.Text = string.format("Upgrade Progress: %d/%d", math.floor(state.Coins or 0), target)
	guiRefs.MicroGoal.Text = string.format("Earn %d coins to unlock Plot2", state.Progress.SecondPlotUnlockCoins or 100)

	local validPlot = isSelectedPlotValid()
	local plotState = validPlot and state.FarmPlots[selectedPlotId] or nil
	local hasCrop = plotState ~= nil
	local ready = canHarvest(plotState)
	guiRefs.PlantBtn.Visible = validPlot and not hasCrop
	guiRefs.HarvestBtn.Visible = validPlot and hasCrop and ready
	guiRefs.SellAllBtn.Visible = true

	if validPlot then
		if hasCrop and ready then
			guiRefs.Status.Text = string.format("%s ready to harvest", selectedPlotId)
		elseif hasCrop then
			guiRefs.Status.Text = string.format("%s growing...", selectedPlotId)
		else
			guiRefs.Status.Text = string.format("%s empty - ready to plant", selectedPlotId)
		end
	else
		guiRefs.Status.Text = "No owned SoilPlot selected"
	end

	if state.Progress.OnboardingCompleted then hideOnboardingPrompt() else showOnboardingPrompt() end
	refreshSoilPlotVisuals()
end

makeUi()

guiRefs.PlantBtn.MouseButton1Click:Connect(function()
	if not isSelectedPlotValid() then return end
	buttonTap(guiRefs.PlantBtn)
	plantRequest:FireServer(selectedPlotId, selectedCrop)
end)

guiRefs.HarvestBtn.MouseButton1Click:Connect(function()
	if not isSelectedPlotValid() then return end
	buttonTap(guiRefs.HarvestBtn)
	harvestRequest:FireServer(selectedPlotId)
end)

guiRefs.SellAllBtn.MouseButton1Click:Connect(function()
	buttonTap(guiRefs.SellAllBtn)
	sellRequest:FireServer({ Mode = "All" })
end)

stateUpdate.OnClientEvent:Connect(function(serverState)
	local oldCoins = state.Coins or 0
	state = serverState
	chooseNearestOwnedSoilPlot()
	refreshUi((state.Coins or 0) > oldCoins)
end)

actionFeedback.OnClientEvent:Connect(function(payload)
	if payload.Type == "Error" then
		popupText(payload.Message, Color3.fromRGB(255, 150, 150), 0.9)
		return
	end

	if payload.Type == "Plant" then
		plantSound:Play()
		if payload.IsFirstPlant then hideOnboardingPrompt() end
		local plot = state.FarmPlots[payload.PlotId]
		if plot then growthAnimation(payload.PlotId, plot.GrowthSeconds or 1) end
	elseif payload.Type == "Harvest" then
		harvestSound:Play()
		harvestPop(payload.PlotId)
		popupText("+1 " .. tostring(payload.Crop), Color3.fromRGB(220, 255, 191), 1)
	elseif payload.Type == "Coins" then
		popupText("+" .. tostring(payload.Coins) .. " coins", Color3.fromRGB(255, 239, 166), 1)
	elseif payload.Type == "FirstHarvestBonus" then
		celebrateSound:Play()
		popupText("+" .. tostring(payload.Coins) .. " FIRST BONUS!", Color3.fromRGB(169, 255, 173), 1.2)
	elseif payload.Type == "LevelUp" then
		popupText("Level " .. tostring(payload.NewLevel) .. "!", Color3.fromRGB(172, 216, 255), 1.2)
	elseif payload.Type == "Milestone" then
		popupText("Milestone: " .. tostring(payload.MilestoneId), Color3.fromRGB(255, 230, 170), 1.05)
	elseif payload.Type == "AnimalBought" then
		popupText(payload.AnimalType .. " +1", Color3.fromRGB(217, 255, 209), 1)
	elseif payload.Type == "RaidTriggered" then
		showRaidIndicator()
		popupText("⚠ " .. tostring(payload.Raider) .. " stole " .. tostring(payload.Lost) .. " crops", Color3.fromRGB(255, 166, 166), 1.05)
	elseif payload.Type == "RaidPrevented" then
		popupText("🛡 Raid blocked by defenses", Color3.fromRGB(178, 235, 193), 1)
	end
end)

player.CharacterAdded:Connect(function()
	task.wait(0.5)
	chooseNearestOwnedSoilPlot()
	refreshUi(false)
end)

task.spawn(function()
	while task.wait(0.4) do
		chooseNearestOwnedSoilPlot()
		refreshUi(false)
	end
end)

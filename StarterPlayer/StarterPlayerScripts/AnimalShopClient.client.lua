local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local stateUpdate = remotes:WaitForChild("StateUpdate")
local actionFeedback = remotes:WaitForChild("ActionFeedback")
local animalBuyRequest = remotes:WaitForChild("AnimalBuyRequest")
local analyticsClientEventRequest = remotes:WaitForChild("AnalyticsClientEventRequest")

local refs = {}
local currentState = nil

local rarityColor = {
	Common = Color3.fromRGB(163, 206, 152),
	Rare = Color3.fromRGB(132, 179, 255),
	Epic = Color3.fromRGB(200, 150, 255),
}

local function addCorner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function clearCards()
	for _, child in ipairs(refs.List:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
end

local function bonusText(entry)
	if entry.BonusType == "GrowthSpeed" then
		return string.format("Growth +%.0f%% each", entry.BonusPerAnimal * 100)
	elseif entry.BonusType == "SellMultiplier" then
		return string.format("Sell +%.0f%% each", entry.BonusPerAnimal * 100)
	elseif entry.BonusType == "MilestoneBoost" then
		return string.format("Milestone boost +%.1f%% each", entry.BonusPerAnimal * 100)
	end
	return entry.BonusType
end

local function makeCard(entry, level, coins)
	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 0.24)
	card.BackgroundColor3 = Color3.fromRGB(42, 55, 48)
	card.BackgroundTransparency = 0.08
	card.Parent = refs.List
	addCorner(card, 12)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(0.68, 0.28)
	title.Position = UDim2.fromScale(0.03, 0.03)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Color3.fromRGB(235, 248, 232)
	title.Text = string.format("%s  (%s)", entry.DisplayName, entry.Rarity)
	title.Parent = card

	local rarity = Instance.new("Frame")
	rarity.Size = UDim2.fromScale(0.03, 0.75)
	rarity.Position = UDim2.fromScale(0.95, 0.12)
	rarity.BackgroundColor3 = rarityColor[entry.Rarity] or Color3.fromRGB(200, 200, 200)
	rarity.Parent = card
	addCorner(rarity, 8)

	local info = Instance.new("TextLabel")
	info.Size = UDim2.fromScale(0.68, 0.28)
	info.Position = UDim2.fromScale(0.03, 0.34)
	info.BackgroundTransparency = 1
	info.Font = Enum.Font.Gotham
	info.TextScaled = true
	info.TextXAlignment = Enum.TextXAlignment.Left
	info.TextColor3 = Color3.fromRGB(211, 233, 215)
	info.Text = bonusText(entry)
	info.Parent = card

	local stats = Instance.new("TextLabel")
	stats.Size = UDim2.fromScale(0.68, 0.28)
	stats.Position = UDim2.fromScale(0.03, 0.64)
	stats.BackgroundTransparency = 1
	stats.Font = Enum.Font.Gotham
	stats.TextScaled = true
	stats.TextXAlignment = Enum.TextXAlignment.Left
	stats.TextColor3 = Color3.fromRGB(241, 223, 179)
	stats.Text = string.format("Owned %d/%d  |  Next: %d", entry.Owned, entry.MaxOwned, entry.NextCost)
	stats.Parent = card

	local buy = Instance.new("TextButton")
	buy.Size = UDim2.fromScale(0.25, 0.42)
	buy.Position = UDim2.fromScale(0.69, 0.52)
	buy.Font = Enum.Font.GothamSemibold
	buy.TextScaled = true
	buy.TextColor3 = Color3.fromRGB(255, 255, 255)
	buy.Parent = card
	addCorner(buy, 10)

	if not entry.Unlocked then
		buy.Text = "Lv " .. tostring(entry.UnlockLevel)
		buy.BackgroundColor3 = Color3.fromRGB(103, 103, 103)
		buy.AutoButtonColor = false
		buy.Active = false
	elseif entry.Owned >= entry.MaxOwned then
		buy.Text = "Max"
		buy.BackgroundColor3 = Color3.fromRGB(125, 125, 125)
		buy.AutoButtonColor = false
		buy.Active = false
	elseif coins < entry.NextCost then
		buy.Text = "Need Coins"
		buy.BackgroundColor3 = Color3.fromRGB(140, 98, 98)
		buy.AutoButtonColor = false
		buy.Active = false
	else
		buy.Text = "Buy"
		buy.BackgroundColor3 = Color3.fromRGB(91, 166, 100)
		buy.MouseButton1Click:Connect(function()
			animalBuyRequest:FireServer(entry.AnimalType)
		end)
	end
end

local function render()
	if not currentState or not currentState.AnimalShop then return end
	clearCards()
	local level = (currentState.Progression and currentState.Progression.Level) or 1
	local coins = currentState.Coins or 0
	refs.Header.Text = string.format("Animal Shop  • Lv %d • Coins %d", level, coins)
	for _, entry in ipairs(currentState.AnimalShop) do
		makeCard(entry, level, coins)
	end
end

local function makeUi()
	local screen = Instance.new("ScreenGui")
	screen.Name = "PocketParadiseAnimalShopUI"
	screen.ResetOnSpawn = false
	screen.Parent = playerGui

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(0.42, 0.5)
	frame.Position = UDim2.fromScale(0.56, 0.45)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundColor3 = Color3.fromRGB(28, 40, 34)
	frame.BackgroundTransparency = 0.06
	frame.Parent = screen
	addCorner(frame, 14)

	local header = Instance.new("TextLabel")
	header.Size = UDim2.fromScale(1, 0.11)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.GothamBold
	header.TextScaled = true
	header.TextColor3 = Color3.fromRGB(236, 250, 236)
	header.Text = "Animal Shop"
	header.Parent = frame

	local listWrap = Instance.new("ScrollingFrame")
	listWrap.Size = UDim2.fromScale(0.95, 0.85)
	listWrap.Position = UDim2.fromScale(0.025, 0.12)
	listWrap.BackgroundTransparency = 1
	listWrap.BorderSizePixel = 0
	listWrap.CanvasSize = UDim2.fromScale(0, 2)
	listWrap.ScrollBarThickness = 6
	listWrap.Parent = frame

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0.02, 0)
	layout.Parent = listWrap
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		listWrap.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 12)
	end)

	local status = Instance.new("TextLabel")
	status.Size = UDim2.fromScale(0.42, 0.04)
	status.Position = UDim2.fromScale(0.35, 0.73)
	status.BackgroundTransparency = 1
	status.Font = Enum.Font.GothamSemibold
	status.TextScaled = true
	status.TextColor3 = Color3.fromRGB(221, 246, 221)
	status.Text = ""
	status.Parent = screen

	refs = { Screen = screen, Frame = frame, Header = header, List = listWrap, Status = status }
end

local function setStatus(text, bad)
	refs.Status.Text = text
	refs.Status.TextColor3 = bad and Color3.fromRGB(255, 178, 178) or Color3.fromRGB(218, 251, 213)
	refs.Status.TextTransparency = 0
	TweenService:Create(refs.Status, TweenInfo.new(0.8), { TextTransparency = 0.1 }):Play()
end

makeUi()
analyticsClientEventRequest:FireServer({ Event = "StoreOpen", Meta = { Store = "AnimalShop" } })

stateUpdate.OnClientEvent:Connect(function(s)
	currentState = s
	local level = (s.Progression and s.Progression.Level) or 1
	refs.Screen.Enabled = level >= 4
	if refs.Screen.Enabled then render() end
end)

actionFeedback.OnClientEvent:Connect(function(payload)
	if payload.Type == "AnimalBought" then
		setStatus(string.format("Bought %s (x%d)", payload.AnimalType, payload.Count), false)
	elseif payload.Type == "Error" and string.find(string.lower(payload.Message or ""), "animal") then
		setStatus(payload.Message, true)
	end
end)

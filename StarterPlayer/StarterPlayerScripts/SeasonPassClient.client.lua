local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local stateUpdate = remotes:WaitForChild("StateUpdate")
local actionFeedback = remotes:WaitForChild("ActionFeedback")
local seasonPassClaimRequest = remotes:WaitForChild("SeasonPassClaimRequest")
local seasonPassUpgradeRequest = remotes:WaitForChild("SeasonPassUpgradeRequest")
local analyticsClientEventRequest = remotes:WaitForChild("AnalyticsClientEventRequest")

local refs = {}
local current

local function addCorner(parent, px)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

local function clearList()
	for _, c in ipairs(refs.List:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
end

local function rewardText(r)
	if not r then return "-" end
	if r.Kind == "SoftCoins" then return "+" .. tostring(r.Amount) .. " coins" end
	return tostring(r.Value or r.Kind)
end

local function makeTierRow(tier, data)
	local row = Instance.new("Frame")
	row.Size = UDim2.fromScale(1, 0.16)
	row.BackgroundColor3 = Color3.fromRGB(42, 45, 52)
	row.BackgroundTransparency = 0.08
	row.Parent = refs.List
	addCorner(row, 8)

	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(0.16, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(232, 241, 253)
	t.Text = "T" .. tostring(tier)
	t.Parent = row

	local free = Instance.new("TextButton")
	free.Size = UDim2.fromScale(0.36, 0.84)
	free.Position = UDim2.fromScale(0.18, 0.08)
	free.TextScaled = true
	free.Font = Enum.Font.Gotham
	free.TextColor3 = Color3.fromRGB(225, 245, 220)
	free.Text = "Free: " .. rewardText(data.Free)
	free.BackgroundColor3 = Color3.fromRGB(73, 124, 88)
	free.Parent = row
	addCorner(free, 8)

	local prem = Instance.new("TextButton")
	prem.Size = UDim2.fromScale(0.36, 0.84)
	prem.Position = UDim2.fromScale(0.56, 0.08)
	prem.TextScaled = true
	prem.Font = Enum.Font.Gotham
	prem.TextColor3 = Color3.fromRGB(248, 236, 208)
	prem.Text = "Premium: " .. rewardText(data.Premium)
	prem.BackgroundColor3 = Color3.fromRGB(124, 94, 62)
	prem.Parent = row
	addCorner(prem, 8)

	local unlocked = current.SeasonPass.Tier >= tier
	local claimedFree = current.SeasonPass.Claimed.Free[tier]
	local claimedPrem = current.SeasonPass.Claimed.Premium[tier]

	if unlocked and not claimedFree then
		free.MouseButton1Click:Connect(function()
			seasonPassClaimRequest:FireServer({ Track = "Free", Tier = tier })
		end)
	elseif claimedFree then
		free.Text = "Free: Claimed"
		free.AutoButtonColor = false
	end

	if unlocked and current.SeasonPass.PremiumOwned and not claimedPrem then
		prem.MouseButton1Click:Connect(function()
			seasonPassClaimRequest:FireServer({ Track = "Premium", Tier = tier })
		end)
	elseif claimedPrem then
		prem.Text = "Premium: Claimed"
		prem.AutoButtonColor = false
	elseif not current.SeasonPass.PremiumOwned then
		prem.Text = "Premium: Unlock"
	end
end

local function render()
	if not current or not current.SeasonPass then return end
	local pass = current.SeasonPass
	refs.Header.Text = string.format("%s • Tier %d", pass.Season.Name, pass.Tier)
	refs.Sub.Text = string.format("XP %d/%d", pass.XP, pass.XPNeeded)

	local nextTier = math.min(pass.Season.TierCount, pass.Tier)
	local tierDef = pass.Tiers[nextTier]
	refs.NextReward.Text = "Next Reward: " .. rewardText(tierDef and tierDef.Free)

	clearList()
	for tier = 1, math.min(pass.Season.TierCount, 15) do
		makeTierRow(tier, pass.Tiers[tier])
	end

	refs.Upsell.Visible = not pass.PremiumOwned
end

local function makeUi()
	local screen = Instance.new("ScreenGui")
	screen.Name = "PocketParadiseSeasonPass"
	screen.ResetOnSpawn = false
	screen.Parent = gui

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(0.4, 0.52)
	panel.Position = UDim2.fromScale(0.02, 0.42)
	panel.BackgroundColor3 = Color3.fromRGB(28, 35, 43)
	panel.BackgroundTransparency = 0.08
	panel.Parent = screen
	addCorner(panel, 12)

	local header = Instance.new("TextLabel")
	header.Size = UDim2.fromScale(1, 0.11)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.GothamBold
	header.TextScaled = true
	header.TextColor3 = Color3.fromRGB(236, 243, 255)
	header.Text = "Harvest Pass"
	header.Parent = panel

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.fromScale(1, 0.07)
	sub.Position = UDim2.fromScale(0, 0.1)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.Gotham
	sub.TextScaled = true
	sub.TextColor3 = Color3.fromRGB(198, 220, 248)
	sub.Text = "XP"
	sub.Parent = panel

	local nextReward = Instance.new("TextLabel")
	nextReward.Size = UDim2.fromScale(1, 0.07)
	nextReward.Position = UDim2.fromScale(0, 0.16)
	nextReward.BackgroundTransparency = 1
	nextReward.Font = Enum.Font.GothamSemibold
	nextReward.TextScaled = true
	nextReward.TextColor3 = Color3.fromRGB(255, 232, 190)
	nextReward.Text = "Next Reward"
	nextReward.Parent = panel

	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.fromScale(0.96, 0.62)
	list.Position = UDim2.fromScale(0.02, 0.25)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.fromOffset(0, 800)
	list.ScrollBarThickness = 6
	list.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0.02, 0)
	layout.Parent = list
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		list.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 12)
	end)

	local upsell = Instance.new("TextButton")
	upsell.Size = UDim2.fromScale(0.96, 0.1)
	upsell.Position = UDim2.fromScale(0.02, 0.88)
	upsell.Text = "Unlock Premium Track"
	upsell.Font = Enum.Font.GothamSemibold
	upsell.TextScaled = true
	upsell.TextColor3 = Color3.fromRGB(255,255,255)
	upsell.BackgroundColor3 = Color3.fromRGB(117, 97, 69)
	upsell.Parent = panel
	addCorner(upsell, 9)

	upsell.MouseButton1Click:Connect(function()
		analyticsClientEventRequest:FireServer({ Event = "PurchaseAttempt", Meta = { Store = "SeasonPass" } })
		seasonPassUpgradeRequest:FireServer()
	end)

	refs = { Screen = screen, Header = header, Sub = sub, NextReward = nextReward, List = list, Upsell = upsell }
end

makeUi()
analyticsClientEventRequest:FireServer({ Event = "StoreOpen", Meta = { Store = "SeasonPass" } })

stateUpdate.OnClientEvent:Connect(function(s)
	current = s
	local level = (s.Progression and s.Progression.Level) or 1
	refs.Screen.Enabled = level >= 5
	if refs.Screen.Enabled then render() end
end)

actionFeedback.OnClientEvent:Connect(function(payload)
	if payload.Type == "SeasonPassPremiumUnlocked" then
		refs.Upsell.Visible = false
	elseif payload.Type == "PromptSeasonPassPurchase" then
		local productId = tonumber(payload.ProductId)
		if productId and productId > 0 then
			MarketplaceService:PromptProductPurchase(player, productId)
		end
	end
end)

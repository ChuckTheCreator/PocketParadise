local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local actionFeedback = remotes:WaitForChild("ActionFeedback")
local adminAnalyticsRequest = remotes:WaitForChild("AdminAnalyticsRequest")
local adminAnalyticsExportRequest = remotes:WaitForChild("AdminAnalyticsExportRequest")

local refs = {}
local LOCAL_ADMIN_IDS = { [6501605350] = true }
if not LOCAL_ADMIN_IDS[player.UserId] then
	return
end

local function addCorner(parent, px)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

local function fmt(n)
	if type(n) ~= "number" then return tostring(n) end
	return string.format("%.3f", n)
end

local function makeUi()
	local screen = Instance.new("ScreenGui")
	screen.Name = "PocketParadiseAdminAnalytics"
	screen.ResetOnSpawn = false
	screen.Parent = player:WaitForChild("PlayerGui")

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(0.46, 0.62)
	panel.Position = UDim2.fromScale(0.52, 0.5)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.BackgroundColor3 = Color3.fromRGB(24, 31, 38)
	panel.BackgroundTransparency = 0.08
	panel.Parent = screen
	addCorner(panel, 12)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 0.08)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(233, 242, 255)
	title.Text = "Admin Analytics"
	title.Parent = panel

	local refresh = Instance.new("TextButton")
	refresh.Size = UDim2.fromScale(0.28, 0.08)
	refresh.Position = UDim2.fromScale(0.03, 0.1)
	refresh.Text = "Refresh"
	refresh.Font = Enum.Font.GothamSemibold
	refresh.TextScaled = true
	refresh.TextColor3 = Color3.new(1,1,1)
	refresh.BackgroundColor3 = Color3.fromRGB(70, 122, 175)
	refresh.Parent = panel
	addCorner(refresh, 8)

	local exportJson = Instance.new("TextButton")
	exportJson.Size = UDim2.fromScale(0.28, 0.08)
	exportJson.Position = UDim2.fromScale(0.35, 0.1)
	exportJson.Text = "Export JSON"
	exportJson.Font = Enum.Font.GothamSemibold
	exportJson.TextScaled = true
	exportJson.TextColor3 = Color3.new(1,1,1)
	exportJson.BackgroundColor3 = Color3.fromRGB(87, 143, 101)
	exportJson.Parent = panel
	addCorner(exportJson, 8)

	local exportCsv = Instance.new("TextButton")
	exportCsv.Size = UDim2.fromScale(0.28, 0.08)
	exportCsv.Position = UDim2.fromScale(0.67, 0.1)
	exportCsv.Text = "Export CSV"
	exportCsv.Font = Enum.Font.GothamSemibold
	exportCsv.TextScaled = true
	exportCsv.TextColor3 = Color3.new(1,1,1)
	exportCsv.BackgroundColor3 = Color3.fromRGB(101, 110, 158)
	exportCsv.Parent = panel
	addCorner(exportCsv, 8)

	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(0.94, 0.76)
	text.Position = UDim2.fromScale(0.03, 0.2)
	text.BackgroundTransparency = 1
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextYAlignment = Enum.TextYAlignment.Top
	text.TextWrapped = true
	text.Font = Enum.Font.Code
	text.TextScaled = false
	text.TextSize = 16
	text.TextColor3 = Color3.fromRGB(215, 233, 214)
	text.Text = "Waiting for dashboard..."
	text.Parent = panel

	refs = { Screen = screen, Refresh = refresh, ExportJson = exportJson, ExportCsv = exportCsv, Text = text }
end

local function renderDashboard(d)
	if not d then return end
	refs.Text.Text = table.concat({
		"KPI",
		" D1/D3/D7: " .. tostring(d.Retention.D1) .. "/" .. tostring(d.Retention.D3) .. "/" .. tostring(d.Retention.D7),
		" Avg Session (s): " .. fmt(d.KPI.AvgSessionSeconds),
		" Sessions/Day: " .. fmt(d.KPI.SessionsPerDay),
		" ARPDAU Est: $" .. fmt(d.KPI.ARPDAUEstimateUSD),
		" Conversion: " .. fmt(d.KPI.ConversionRate * 100) .. "%",
		" Pass Upgrade Rate: " .. fmt(d.Funnel.PassUpgradeRate * 100) .. "%",
		"",
		"ECONOMY",
		" Coin In/Out: " .. tostring(d.Economy.CoinIn) .. " / " .. tostring(d.Economy.CoinOut),
		" Net: " .. tostring(d.Economy.Net),
		" Inflation Ratio: " .. fmt(d.Economy.InflationRatio),
		" Avg Balance: " .. fmt(d.Economy.AvgBalance),
		"",
		"PROGRESSION",
		" Avg Tier: " .. fmt(d.Progression.AvgTierReached),
		" Quest Completion %: " .. fmt(d.Progression.QuestCompletionRate * 100) .. "%",
		" Drop-off: " .. tostring(d.Progression.DropOffHint),
		"",
		"FUNNEL",
		" Store->Purchase: " .. fmt(d.Funnel.StoreToPurchaseRate * 100) .. "%",
		" Attempt->Purchase: " .. fmt(d.Funnel.AttemptToPurchaseRate * 100) .. "%",
		" Abandon: " .. fmt(d.Funnel.AbandonRate * 100) .. "%",
	}, "\n")
end

makeUi()

refs.Refresh.MouseButton1Click:Connect(function()
	adminAnalyticsRequest:FireServer()
end)
refs.ExportJson.MouseButton1Click:Connect(function()
	adminAnalyticsExportRequest:FireServer({ Format = "json" })
end)
refs.ExportCsv.MouseButton1Click:Connect(function()
	adminAnalyticsExportRequest:FireServer({ Format = "csv" })
end)

actionFeedback.OnClientEvent:Connect(function(payload)
	if payload.Type == "AdminAnalyticsDashboard" then
		renderDashboard(payload.Dashboard)
	elseif payload.Type == "AdminAnalyticsExport" then
		if payload.Format == "csv" then
			refs.Text.Text = "CSV Export:\n" .. tostring(payload.Data)
		else
			refs.Text.Text = "JSON Export ready (see server logs or copy payload from action feedback)."
		end
	end
end)

adminAnalyticsRequest:FireServer()

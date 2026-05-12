local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local stateUpdate = remotes:WaitForChild("StateUpdate")
local actionFeedback = remotes:WaitForChild("ActionFeedback")
local questClaimRequest = remotes:WaitForChild("QuestClaimRequest")
local showcaseListRequest = remotes:WaitForChild("ShowcaseListRequest")
local showcaseVisitRequest = remotes:WaitForChild("ShowcaseVisitRequest")

local refs = {}
local currentState

local function addCorner(parent, px)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

local function makeUi()
	local screen = Instance.new("ScreenGui")
	screen.Name = "PocketParadiseSocialRetention"
	screen.ResetOnSpawn = false
	screen.Parent = gui

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(0.34, 0.28)
	panel.Position = UDim2.fromScale(0.64, 0.7)
	panel.BackgroundColor3 = Color3.fromRGB(32, 43, 39)
	panel.BackgroundTransparency = 0.12
	panel.Parent = screen
	addCorner(panel, 12)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 0.16)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(235, 249, 229)
	title.Text = "Quests + Showcase"
	title.Parent = panel

	local questText = Instance.new("TextLabel")
	questText.Size = UDim2.fromScale(0.95, 0.44)
	questText.Position = UDim2.fromScale(0.025, 0.18)
	questText.BackgroundTransparency = 1
	questText.Font = Enum.Font.Gotham
	questText.TextScaled = true
	questText.TextWrapped = true
	questText.TextXAlignment = Enum.TextXAlignment.Left
	questText.TextYAlignment = Enum.TextYAlignment.Top
	questText.TextColor3 = Color3.fromRGB(217, 235, 216)
	questText.Text = "Loading quests..."
	questText.Parent = panel

	local claimBtn = Instance.new("TextButton")
	claimBtn.Size = UDim2.fromScale(0.46, 0.2)
	claimBtn.Position = UDim2.fromScale(0.03, 0.75)
	claimBtn.Text = "Claim Quests"
	claimBtn.Font = Enum.Font.GothamSemibold
	claimBtn.TextScaled = true
	claimBtn.TextColor3 = Color3.new(1,1,1)
	claimBtn.BackgroundColor3 = Color3.fromRGB(88, 162, 96)
	claimBtn.Parent = panel
	addCorner(claimBtn, 10)

	local visitBtn = Instance.new("TextButton")
	visitBtn.Size = UDim2.fromScale(0.46, 0.2)
	visitBtn.Position = UDim2.fromScale(0.51, 0.75)
	visitBtn.Text = "Visit Top Farm"
	visitBtn.Font = Enum.Font.GothamSemibold
	visitBtn.TextScaled = true
	visitBtn.TextColor3 = Color3.new(1,1,1)
	visitBtn.BackgroundColor3 = Color3.fromRGB(99, 131, 186)
	visitBtn.Parent = panel
	addCorner(visitBtn, 10)

	refs = { Screen = screen, QuestText = questText, ClaimBtn = claimBtn, VisitBtn = visitBtn }
end

local function questSummary(bucket)
	local lines = {}
	for _, q in ipairs(bucket.Quests or {}) do
		local mark = q.Claimed and "✓" or (q.Progress >= q.Target and "★" or "•")
		table.insert(lines, string.format("%s %s %d/%d", mark, q.Id, q.Progress or 0, q.Target or 0))
	end
	return table.concat(lines, "\n")
end

local function render()
	if not currentState or not currentState.Quests then return end
	local weeklyActive = currentState.Quests.WeeklyStory and { Quests = { currentState.Quests.WeeklyStory.Active } } or { Quests = {} }
	local streak = currentState.Quests.Streak and (currentState.Quests.Streak.ConsecutiveDays or 1) or 1
	refs.QuestText.Text = "Daily:\n" .. questSummary(currentState.Quests.Daily) .. "\n\nWeekly Story:\n" .. questSummary(weeklyActive) .. "\n\nStreak: " .. tostring(streak) .. " day(s)"
end

makeUi()

refs.ClaimBtn.MouseButton1Click:Connect(function()
	questClaimRequest:FireServer()
end)

refs.VisitBtn.MouseButton1Click:Connect(function()
	showcaseListRequest:FireServer()
end)

stateUpdate.OnClientEvent:Connect(function(s)
	currentState = s
	local level = (s.Progression and s.Progression.Level) or 1
	refs.Screen.Enabled = level >= 3
	if refs.Screen.Enabled then render() end
end)

actionFeedback.OnClientEvent:Connect(function(payload)
	if payload.Type == "ShowcaseDirectory" then
		local top = payload.Entries and payload.Entries[1]
		if top and top.UserId ~= player.UserId then
			showcaseVisitRequest:FireServer(top.UserId)
		end
	end
end)

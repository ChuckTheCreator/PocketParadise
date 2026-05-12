local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local PlayerDataModel = require(script.Parent.Parent.Modules.PlayerDataModel)

local DataStoreSvc = {}
DataStoreSvc.__index = DataStoreSvc

local STORE = DataStoreService:GetDataStore("PocketParadise_PlayerData_v11")
local SESSION_CACHE = {}

local function keyFor(userId)
	return ("player_%d"):format(userId)
end

local function withRetry(fn, maxAttempts)
	maxAttempts = maxAttempts or 4
	local lastErr
	for attempt = 1, maxAttempts do
		local ok, result = pcall(fn)
		if ok then return true, result end
		lastErr = result
		task.wait(0.6 * attempt)
	end
	return false, lastErr
end

function DataStoreSvc:GetData(player)
	if SESSION_CACHE[player] then return SESSION_CACHE[player] end

	local success, result = withRetry(function()
		return STORE:GetAsync(keyFor(player.UserId))
	end)

	local data
	if success and type(result) == "table" then
		data = PlayerDataModel.reconcile(result, PlayerDataModel.DEFAULT)
	else
		data = PlayerDataModel.new()
	end

	SESSION_CACHE[player] = data
	return data
end

function DataStoreSvc:SaveData(player)
	local data = SESSION_CACHE[player]
	if not data then return true end

	local payload = table.clone(data)
	payload.Session = nil

	local success, err = withRetry(function()
		STORE:SetAsync(keyFor(player.UserId), payload)
	end)
	if not success then
		warn(("[DataStore] Save failed for %s: %s"):format(player.Name, tostring(err)))
	end
	return success
end

function DataStoreSvc:RemoveSession(player)
	SESSION_CACHE[player] = nil
end

Players.PlayerRemoving:Connect(function(player)
	DataStoreSvc:SaveData(player)
	DataStoreSvc:RemoveSession(player)
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		DataStoreSvc:SaveData(player)
	end
end)

return DataStoreSvc

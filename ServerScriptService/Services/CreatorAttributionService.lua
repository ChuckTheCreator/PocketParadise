local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.CreatorAttributionConfig)

local Service = {}

local function now() return os.time() end

local function parseLaunchData(player)
	local joinData = player:GetJoinData() or {}
	local launch = tostring(joinData.LaunchData or "")
	if launch == "" then return nil end

	local code = string.match(launch, "[?&]?creator=([%w_%-]+)") or string.match(launch, "^([%w_%-]+)$")
	if not code then return nil end
	code = string.upper(code)
	if Config.AllowedCreatorCodes[code] then return code end
	return nil
end

function Service:Ensure(playerData)
	playerData.Attribution = playerData.Attribution or {
		FirstTouch = nil,
		SessionStartAt = now(),
		HarvestDone = false,
		SellDone = false,
		Activated = false,
		ActivatedAt = 0,
		Retention = { D1 = false, D7 = false },
		RevenueUSD = 0,
	}
	playerData.Attribution.SessionStartAt = playerData.Attribution.SessionStartAt or now()
	playerData.Attribution.Retention = playerData.Attribution.Retention or { D1 = false, D7 = false }
end

function Service:CaptureFirstTouch(player, playerData)
	self:Ensure(playerData)
	if playerData.Attribution.FirstTouch then return false end
	local code = parseLaunchData(player)
	if not code then return false end
	local def = Config.AllowedCreatorCodes[code]
	playerData.Attribution.FirstTouch = {
		CreatorCode = code,
		CreatorId = def.CreatorId,
		CapturedAt = now(),
	}
	return true
end

function Service:MarkHarvest(playerData)
	self:Ensure(playerData)
	playerData.Attribution.HarvestDone = true
end

function Service:MarkSell(playerData)
	self:Ensure(playerData)
	playerData.Attribution.SellDone = true
end

function Service:TryActivate(playerData)
	self:Ensure(playerData)
	if not playerData.Attribution.FirstTouch then return false end
	if playerData.Attribution.Activated then return false end
	local elapsed = now() - (playerData.Attribution.SessionStartAt or now())
	if elapsed >= 600 and playerData.Attribution.HarvestDone and playerData.Attribution.SellDone then
		playerData.Attribution.Activated = true
		playerData.Attribution.ActivatedAt = now()
		return true
	end
	return false
end

function Service:TrackRetention(playerData)
	self:Ensure(playerData)
	local ft = playerData.Attribution.FirstTouch
	if not ft then return end
	local deltaDays = math.floor((now() - (ft.CapturedAt or now())) / 86400)
	if deltaDays >= 1 then playerData.Attribution.Retention.D1 = true end
	if deltaDays >= 7 then playerData.Attribution.Retention.D7 = true end
end

function Service:AddRevenue(playerData, entitlement)
	self:Ensure(playerData)
	if not playerData.Attribution.FirstTouch then return end
	local usd = Config.RevenueUSD[entitlement] or 0
	playerData.Attribution.RevenueUSD = (playerData.Attribution.RevenueUSD or 0) + usd
end

function Service:BuildAdminSummary(players, getData)
	local byCreator = {}
	for _, player in ipairs(players) do
		local d = getData(player)
		self:Ensure(d)
		local ft = d.Attribution.FirstTouch
		if ft then
			local key = ft.CreatorCode
			byCreator[key] = byCreator[key] or {
				CreatorCode = key,
				CreatorId = ft.CreatorId,
				AttributedPlayers = 0,
				Activated = 0,
				D1 = 0,
				D7 = 0,
				RevenueUSD = 0,
			}
			local row = byCreator[key]
			row.AttributedPlayers += 1
			if d.Attribution.Activated then row.Activated += 1 end
			if d.Attribution.Retention.D1 then row.D1 += 1 end
			if d.Attribution.Retention.D7 then row.D7 += 1 end
			row.RevenueUSD += (d.Attribution.RevenueUSD or 0)
		end
	end

	local out = {}
	for _, v in pairs(byCreator) do
		v.ActivationRate = v.AttributedPlayers > 0 and (v.Activated / v.AttributedPlayers) or 0
		v.D1Rate = v.AttributedPlayers > 0 and (v.D1 / v.AttributedPlayers) or 0
		v.D7Rate = v.AttributedPlayers > 0 and (v.D7 / v.AttributedPlayers) or 0
		table.insert(out, v)
	end
	table.sort(out, function(a,b) return a.RevenueUSD > b.RevenueUSD end)
	return { At = now(), Creators = out }
end

return Service

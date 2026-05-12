local FarmVisitService = {}

function FarmVisitService:Ensure(playerData)
	playerData.Social = playerData.Social or {}
	playerData.Social.Showcase = playerData.Social.Showcase or {
		Featured = true,
		Tagline = "Welcome to my cozy farm!",
	}
	playerData.Social.VisitStats = playerData.Social.VisitStats or {
		VisitsReceived = 0,
		Likes = 0,
	}
	playerData.Social.VisitMode = playerData.Social.VisitMode or {
		Enabled = true,
		AllowTeleport = true,
		AllowReactions = true,
	}
end

function FarmVisitService:GetShowcaseDirectory(players, dataLookup, buildService)
	local out = {}
	for _, p in ipairs(players) do
		local d = dataLookup(p)
		self:Ensure(d)
		if d.Social.Showcase.Featured then
			local identity = d.Build and d.Build.Identity or {}
			local snapshot = buildService and buildService:GetShowcaseSnapshot(p, d) or nil
			table.insert(out, {
				UserId = p.UserId,
				Name = p.Name,
				Tagline = d.Social.Showcase.Tagline,
				FarmName = identity.FarmName or "My Pocket Paradise",
				OwnerTitle = identity.OwnerTitleDisplay or ((d.Progression and d.Progression.CurrentTitle) or "Sprout"),
				Level = (d.Progression and d.Progression.Level) or 1,
				Visits = d.Social.VisitStats.VisitsReceived,
				Likes = d.Social.VisitStats.Likes,
				PlacedCount = snapshot and snapshot.PlacedCount or 0,
			})
		end
	end
	table.sort(out, function(a,b)
		if a.Likes == b.Likes then return a.Level > b.Level end
		return a.Likes > b.Likes
	end)
	return out
end

function FarmVisitService:RecordVisit(hostData)
	self:Ensure(hostData)
	hostData.Social.VisitStats.VisitsReceived += 1
end

function FarmVisitService:SetTagline(playerData, text)
	self:Ensure(playerData)
	text = tostring(text or "")
	if #text > 64 then text = string.sub(text, 1, 64) end
	playerData.Social.Showcase.Tagline = text
end

return FarmVisitService

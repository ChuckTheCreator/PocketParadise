local MonetizationBridgeService = {}

-- Stub bridge for future Roblox marketplace wiring.
-- Intended integration points:
-- 1) GamePass ownership checks
-- 2) DevProduct receipt processing
-- 3) Receipt retry + dedupe

function MonetizationBridgeService:Ensure(playerData)
	playerData.Monetization = playerData.Monetization or {}
	playerData.Monetization.Receipts = playerData.Monetization.Receipts or {}
	playerData.Monetization.PendingReceipts = playerData.Monetization.PendingReceipts or {}
	playerData.Monetization.PassEntitlements = playerData.Monetization.PassEntitlements or {
		SeasonPassPremium = false,
	}
end

function MonetizationBridgeService:HasEntitlement(playerData, entitlement)
	self:Ensure(playerData)
	return playerData.Monetization.PassEntitlements[entitlement] == true
end

function MonetizationBridgeService:GrantEntitlement(playerData, entitlement)
	self:Ensure(playerData)
	playerData.Monetization.PassEntitlements[entitlement] = true
	return true
end

function MonetizationBridgeService:ValidateAndRecordReceipt(playerData, receiptId)
	self:Ensure(playerData)
	receiptId = tostring(receiptId or "")
	if receiptId == "" then return false, "Invalid receipt" end
	if playerData.Monetization.Receipts[receiptId] then
		return false, "Duplicate receipt"
	end
	playerData.Monetization.Receipts[receiptId] = {
		ProcessedAt = os.time(),
	}
	playerData.Monetization.PendingReceipts[receiptId] = nil
	return true
end

function MonetizationBridgeService:QueuePendingReceipt(playerData, receiptId)
	self:Ensure(playerData)
	receiptId = tostring(receiptId or "")
	if receiptId == "" then return false end
	playerData.Monetization.PendingReceipts[receiptId] = os.time()
	return true
end

function MonetizationBridgeService:GetPendingReceiptIds(playerData)
	self:Ensure(playerData)
	local out = {}
	for id in pairs(playerData.Monetization.PendingReceipts) do table.insert(out, id) end
	return out
end

return MonetizationBridgeService

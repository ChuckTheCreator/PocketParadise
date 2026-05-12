local CurrencyService = {}
CurrencyService.__index = CurrencyService

local MAX_TRANSACTION = 1_000_000

function CurrencyService:AddCoins(playerData, amount)
	if type(amount) ~= "number" then return false, "Invalid amount" end
	if amount <= 0 or amount > MAX_TRANSACTION then return false, "Amount out of range" end

	playerData.Coins = math.floor((playerData.Coins or 0) + amount)
	return true
end

function CurrencyService:SpendCoins(playerData, amount)
	if type(amount) ~= "number" then return false, "Invalid amount" end
	amount = math.floor(amount)
	if amount <= 0 or amount > MAX_TRANSACTION then return false, "Amount out of range" end
	if (playerData.Coins or 0) < amount then return false, "Insufficient funds" end

	playerData.Coins -= amount
	return true
end

return CurrencyService

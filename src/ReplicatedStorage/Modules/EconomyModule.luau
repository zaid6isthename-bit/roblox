local CreatureConfig = require(script.Parent.Parent.Config.CreatureConfig)
local DataStoreModule = require(script.Parent.DataStoreModule)
local CreatureModule = require(script.Parent.CreatureModule)

local EconomyModule = {}

function EconomyModule.GetCreatureCost(eggId, purchasedSoFar)
	local eggDef = CreatureConfig.Eggs[eggId]
	if not eggDef then
		return nil
	end
	purchasedSoFar = purchasedSoFar or 0
	local exponent = purchasedSoFar
	local cost = eggDef.cost * (CreatureConfig.Economy.costGrowth ^ exponent)
	return math.floor(cost)
end

local function getIncomeTotal(player, weatherMultiplier)
	local data = DataStoreModule.GetPlayerData(player)
	if not data or not data.Creatures then
		return 0
	end
	local total = 0
	local prestigeLevel = data.PrestigeLevel or 0
	weatherMultiplier = weatherMultiplier or 1.0
	for creatureId, entry in data.Creatures do
		local incomePerCreature = CreatureModule.GetIncome(creatureId, entry.level, prestigeLevel, entry.mutation)
		total += incomePerCreature * entry.count
	end
	return total * weatherMultiplier
end

function EconomyModule.GenerateIncome(player, deltaTime, weatherMultiplier)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then
		return 0
	end
	local incomePerSecond = getIncomeTotal(player, weatherMultiplier)
	local earned = incomePerSecond * deltaTime
	if earned > 0 then
		data.Coins += earned
		data.TotalCoinsEarned = (data.TotalCoinsEarned or 0) + earned
		data.Coins = math.floor(data.Coins)
	end
	return earned
end

function EconomyModule.SpendCoins(player, amount)
	if amount <= 0 then
		return false
	end
	local data = DataStoreModule.GetPlayerData(player)
	if not data then
		return false
	end
	if data.Coins < amount then
		return false
	end
	data.Coins -= amount
	data.Coins = math.floor(data.Coins)
	return true
end

function EconomyModule.AddCoins(player, amount)
	if amount <= 0 then
		return false
	end
	local data = DataStoreModule.GetPlayerData(player)
	if not data then
		return false
	end
	data.Coins += amount
	data.TotalCoinsEarned = (data.TotalCoinsEarned or 0) + amount
	data.Coins = math.floor(data.Coins)
	return true
end

function EconomyModule.GetCoins(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then
		return 0
	end
	return math.floor(data.Coins)
end

function EconomyModule.GetTotalCoinsEarned(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then
		return 0
	end
	return math.floor(data.TotalCoinsEarned or 0)
end

return EconomyModule

local CreatureConfig = require(script.Parent.Parent.Config.CreatureConfig)
local RebirthConfig = require(script.Parent.Parent.Config.RebirthConfig)
local DataStoreModule = require(script.Parent.DataStoreModule)
local EconomyModule = require(script.Parent.EconomyModule)
local InventoryModule = require(script.Parent.InventoryModule)

local RebirthModule = {}

function RebirthModule.CanRebirth(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return false, "No data" end

	local nextTier = RebirthConfig.GetNextTier(data.RebirthCount or 0)
	if not nextTier then return false, "Max rebirths reached" end

	local totalCoins = data.TotalCoinsEarned or 0
	if totalCoins < nextTier.requiredCoinsEarned then
		return false, "Need " .. tostring(nextTier.requiredCoinsEarned) .. " total coins earned"
	end

	return true, nextTier
end

function RebirthModule.PerformRebirth(player)
	local can, nextTier = RebirthModule.CanRebirth(player)
	if not can then return false, nextTier end

	local data = DataStoreModule.GetPlayerData(player)
	if not data then return false, "No data" end

	local rebirthCount = (data.RebirthCount or 0) + 1
	data.RebirthCount = rebirthCount
	data.RebirthCurrency = (data.RebirthCurrency or 0) + nextTier.rebirthCurrencyReward

	data.Coins = 0
	data.Creatures = {}
	data.Eggs = {}
	data.ActiveHatches = {}
	data.PlacedCreatures = {}
	data.EggPurchaseCount = {}

	if not data.UnlockedEggs then data.UnlockedEggs = {} end
	for _, eggId in nextTier.unlockEggs do
		data.UnlockedEggs[eggId] = true
	end

	local slotBonus = RebirthConfig.GetCumulativeSlotBonus(rebirthCount)
	data.CreatureSlots = CreatureConfig.Slots.startingSlots + slotBonus

	print("[REBIRTH]", player.Name, "rebirthed to level", rebirthCount)
	return true, {
		rebirthCount = rebirthCount,
		currency = data.RebirthCurrency,
		unlockedEggs = nextTier.unlockEggs,
		slotBonus = slotBonus,
	}
end

function RebirthModule.GetRebirthStatus(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then
		return {
			rebirthCount = 0,
			rebirthCurrency = 0,
			unlockedEggs = {},
			totalCoinsEarned = 0,
		}
	end
	return {
		rebirthCount = data.RebirthCount or 0,
		rebirthCurrency = data.RebirthCurrency or 0,
		unlockedEggs = data.UnlockedEggs or {},
		totalCoinsEarned = math.floor(data.TotalCoinsEarned or 0),
	}
end

function RebirthModule.GetRebirthIncomeMultiplier(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return 1.0 end
	return RebirthConfig.GetCumulativeMultiplier(data.RebirthCount or 0)
end

return RebirthModule

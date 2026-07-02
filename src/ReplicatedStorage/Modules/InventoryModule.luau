local DataStoreModule = require(script.Parent.DataStoreModule)
local CreatureConfig = require(script.Parent.Parent.Config.CreatureConfig)

local InventoryModule = {}

function InventoryModule.GetCreatureCount(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data or not data.Creatures then
		return 0
	end
	local total = 0
	for _, entry in data.Creatures do
		total += entry.count
	end
	return total
end

function InventoryModule.GetCreatureSlots(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then
		return CreatureConfig.Slots.startingSlots
	end
	local slots = data.CreatureSlots
	if not slots then
		slots = CreatureConfig.Slots.startingSlots
		data.CreatureSlots = slots
	end
	return slots
end

function InventoryModule.GetAvailableSlots(player)
	local maxSlots = InventoryModule.GetCreatureSlots(player)
	local used = InventoryModule.GetCreatureCount(player)
	return maxSlots - used
end

function InventoryModule.AddCreature(player, creatureId, quantity, mutationId)
	quantity = quantity or 1
	if quantity <= 0 then
		return false
	end
	local creatureDef = CreatureConfig.Creatures[creatureId]
	if not creatureDef then
		warn("Invalid creature ID:", creatureId)
		return false
	end
	local data = DataStoreModule.GetPlayerData(player)
	if not data then
		return false
	end
	if not data.Creatures then
		data.Creatures = {}
	end
	local currentCount = InventoryModule.GetCreatureCount(player)
	if currentCount + quantity > InventoryModule.GetCreatureSlots(player) then
		return false
	end
	local entry = data.Creatures[creatureId]
	if entry then
		entry.count += quantity
		if mutationId and not entry.mutation then
			entry.level = 1
		end
	else
		data.Creatures[creatureId] = {
			level = 1,
			count = quantity,
			mutation = mutationId,
		}
	end
	return true
end

function InventoryModule.RemoveCreature(player, creatureId, quantity)
	quantity = quantity or 1
	if quantity <= 0 then
		return false
	end
	local data = DataStoreModule.GetPlayerData(player)
	if not data or not data.Creatures then
		return false
	end
	local entry = data.Creatures[creatureId]
	if not entry or entry.count < quantity then
		return false
	end
	entry.count -= quantity
	if entry.count <= 0 then
		data.Creatures[creatureId] = nil
	end
	return true
end

function InventoryModule.AddEgg(player, eggId, quantity)
	quantity = quantity or 1
	if quantity <= 0 then
		return false
	end
	local eggDef = CreatureConfig.Eggs[eggId]
	if not eggDef then
		warn("Invalid egg ID:", eggId)
		return false
	end
	local data = DataStoreModule.GetPlayerData(player)
	if not data then
		return false
	end
	if not data.Eggs then
		data.Eggs = {}
	end
	local entry = data.Eggs[eggId]
	if entry then
		entry.count += quantity
	else
		data.Eggs[eggId] = { count = quantity }
	end
	return true
end

function InventoryModule.RemoveEgg(player, eggId, quantity)
	quantity = quantity or 1
	if quantity <= 0 then
		return false
	end
	local data = DataStoreModule.GetPlayerData(player)
	if not data or not data.Eggs then
		return false
	end
	local entry = data.Eggs[eggId]
	if not entry or entry.count < quantity then
		return false
	end
	entry.count -= quantity
	if entry.count <= 0 then
		data.Eggs[eggId] = nil
	end
	return true
end

function InventoryModule.GetCreatures(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then
		return {}
	end
	return data.Creatures or {}
end

function InventoryModule.GetEggs(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then
		return {}
	end
	return data.Eggs or {}
end

function InventoryModule.ValidateOwnership(player, creatureId, quantity)
	quantity = quantity or 1
	local data = DataStoreModule.GetPlayerData(player)
	if not data or not data.Creatures then
		return false
	end
	local entry = data.Creatures[creatureId]
	if not entry or entry.count < quantity then
		return false
	end
	return true
end

function InventoryModule.ValidateEggOwnership(player, eggId, quantity)
	quantity = quantity or 1
	local data = DataStoreModule.GetPlayerData(player)
	if not data or not data.Eggs then
		return false
	end
	local entry = data.Eggs[eggId]
	if not entry or entry.count < quantity then
		return false
	end
	return true
end

-- Helper: return a flat list of creature "instances" (by creatureId) for simple trading
function InventoryModule.GetCreatureInstances(player)
	local creatures = InventoryModule.GetCreatures(player)
	local list = {}
	for cid, entry in creatures do
		for i = 1, (entry.count or 0) do
			table.insert(list, cid)
		end
	end
	return list
end

function InventoryModule.RemoveCreatureInstance(player, instId)
	if not instId then return false end
	return InventoryModule.RemoveCreature(player, instId, 1)
end

function InventoryModule.AddCreatureInstance(player, instId)
	if not instId then return false end
	return InventoryModule.AddCreature(player, instId, 1)
end

function InventoryModule.ValidateTradeOffer(playerInstances, offer)
	if not offer or type(offer) ~= "table" then return false end
	local counts = {}
	for _, id in ipairs(playerInstances or {}) do counts[id] = (counts[id] or 0) + 1 end
	for _, id in ipairs(offer) do
		if not counts[id] or counts[id] <= 0 then return false end
		counts[id] = counts[id] - 1
	end
	return true
end

return InventoryModule


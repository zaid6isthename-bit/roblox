local CreatureConfig = require(script.Parent.Parent.Config.CreatureConfig)
local InventoryModule = require(script.Parent.InventoryModule)
local MutationModule = require(script.Parent.MutationModule)

local CreatureModule = {}

function CreatureModule.GetCreatureData(creatureId)
	local def = CreatureConfig.Creatures[creatureId]
	if not def then
		return nil
	end
	return def
end

function CreatureModule.GetIncome(creatureId, level, prestigeLevel, mutationId)
	local def = CreatureConfig.Creatures[creatureId]
	if not def then
		return 0
	end
	level = level or 1
	prestigeLevel = prestigeLevel or 0
	local levelMultiplier = CreatureConfig.Economy.incomeGrowth ^ (level - 1)
	local prestigeMultiplier = 1 + 0.05 * prestigeLevel
	local mutationMultiplier = MutationModule.GetIncomeMultiplier(mutationId)
	return def.baseIncome * levelMultiplier * prestigeMultiplier * mutationMultiplier
end

function CreatureModule.SpawnCreature(player, creatureId)
	local isValid = CreatureConfig.Creatures[creatureId] ~= nil
	if not isValid then
		warn("Cannot spawn unknown creature:", creatureId)
		return false
	end
	return InventoryModule.AddCreature(player, creatureId, 1)
end

function CreatureModule.GetAllCreatures()
	local list = {}
	for id, _ in CreatureConfig.Creatures do
		table.insert(list, id)
	end
	return list
end

function CreatureModule.GetCreaturesByRarity(rarity)
	local list = {}
	for id, def in CreatureConfig.Creatures do
		if def.rarity == rarity then
			table.insert(list, id)
		end
	end
	return list
end

function CreatureModule.GetTotalIncome(player)
	local data = require(script.Parent.DataStoreModule).GetPlayerData(player)
	if not data or not data.Creatures then
		return 0
	end
	local total = 0
	local prestigeLevel = data.PrestigeLevel or 0
	for creatureId, entry in data.Creatures do
		local incomePerCreature = CreatureModule.GetIncome(creatureId, entry.level, prestigeLevel, entry.mutation)
		total += incomePerCreature * entry.count
	end
	return total
end

return CreatureModule

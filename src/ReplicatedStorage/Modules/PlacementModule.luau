local DataStoreModule = require(script.Parent.DataStoreModule)
local RanchConfig = require(script.Parent.Parent.Config.RanchConfig)

local PlacementModule = {}

function PlacementModule.GetPlacedCreatures(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return {} end
	return data.PlacedCreatures or {}
end

function PlacementModule.PlaceCreature(player, creatureId)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return false, "No player data" end
	if not data.Creatures or not data.Creatures[creatureId] then
		return false, "You don't own this creature"
	end
	if data.Creatures[creatureId].count < 1 then
		return false, "Not enough creatures"
	end

	local placed = data.PlacedCreatures or {}
	local placedCount = 0
	for _ in placed do placedCount += 1 end

	if placedCount >= RanchConfig.MaxPlacedCreatures then
		return false, "Max placed creatures reached"
	end

	local slotIndex = 1
	while placed[slotIndex] do
		slotIndex += 1
	end

	placed[slotIndex] = {
		creatureId = creatureId,
		level = data.Creatures[creatureId].level,
	}
	data.PlacedCreatures = placed

	data.Creatures[creatureId].count -= 1
	if data.Creatures[creatureId].count <= 0 then
		data.Creatures[creatureId] = nil
	end

	return true, slotIndex
end

function PlacementModule.RemoveCreature(player, slotIndex)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return false, "No player data" end

	local placed = data.PlacedCreatures or {}
	local entry = placed[slotIndex]
	if not entry then return false, "No creature at this slot" end

	if not data.Creatures then data.Creatures = {} end
	local invEntry = data.Creatures[entry.creatureId]
	if invEntry then
		invEntry.count += 1
	else
		data.Creatures[entry.creatureId] = { level = entry.level, count = 1 }
	end

	placed[slotIndex] = nil
	data.PlacedCreatures = placed

	return true
end

function PlacementModule.GetPlacedCount(player)
	local placed = PlacementModule.GetPlacedCreatures(player)
	local count = 0
	for _ in placed do count += 1 end
	return count
end

return PlacementModule

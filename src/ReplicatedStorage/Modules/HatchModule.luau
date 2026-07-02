local HttpService = game:GetService("HttpService")
local CreatureConfig = require(script.Parent.Parent.Config.CreatureConfig)
local MutationModule = require(script.Parent.MutationModule)
local DataStoreModule = require(script.Parent.DataStoreModule)
local InventoryModule = require(script.Parent.InventoryModule)
local EconomyModule = require(script.Parent.EconomyModule)

local HatchModule = {}

function HatchModule.StartHatch(player, eggId)
	local eggDef = CreatureConfig.Eggs[eggId]
	if not eggDef then
		return false, "Invalid egg type"
	end
	if not InventoryModule.ValidateEggOwnership(player, eggId, 1) then
		return false, "You don't own this egg"
	end
	if not InventoryModule.RemoveEgg(player, eggId, 1) then
		return false, "Failed to remove egg"
	end
	local possible = eggDef.possibleCreatures
	local chosenCreature = possible[math.random(1, #possible)]
	local creatureDef = CreatureConfig.Creatures[chosenCreature]
	local mutationId = nil
	if creatureDef then
		mutationId = MutationModule.RollMutation(creatureDef.rarity)
	end
	local hatchId = HttpService:GenerateGUID(false)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then
		return false, "Data error"
	end
	if not data.ActiveHatches then
		data.ActiveHatches = {}
	end
	data.ActiveHatches[hatchId] = {
		eggId = eggId,
		startTime = os.time(),
		hatchTime = eggDef.hatchTime,
		creatureId = chosenCreature,
		mutation = mutationId,
	}
	return true, hatchId
end

function HatchModule.GetActiveHatches(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then
		return {}
	end
	return data.ActiveHatches or {}
end

function HatchModule.GetInProgressHatches(player)
	local all = HatchModule.GetActiveHatches(player)
	local inProgress = {}
	for id, info in all do
		local elapsed = os.time() - info.startTime
		if elapsed < info.hatchTime then
			inProgress[id] = info
		end
	end
	return inProgress
end

function HatchModule.GetCompletedHatches(player)
	local all = HatchModule.GetActiveHatches(player)
	local completed = {}
	for id, info in all do
		local elapsed = os.time() - info.startTime
		if elapsed >= info.hatchTime then
			completed[id] = info
		end
	end
	return completed
end

function HatchModule.CompleteHatch(player, hatchId)
	local data = DataStoreModule.GetPlayerData(player)
	if not data or not data.ActiveHatches then
		return nil, "No active hatches"
	end
	local hatchInfo = data.ActiveHatches[hatchId]
	if not hatchInfo then
		return nil, "Hatch not found"
	end
	local elapsed = os.time() - hatchInfo.startTime
	if elapsed < hatchInfo.hatchTime then
		return nil, "Hatch still in progress"
	end
	data.ActiveHatches[hatchId] = nil
	local success = InventoryModule.AddCreature(player, hatchInfo.creatureId, 1, hatchInfo.mutation)
	if not success then
		return nil, "Inventory full"
	end
	return hatchInfo.creatureId, nil, hatchInfo.mutation
end

function HatchModule.CompleteAllFinished(player)
	local completed = HatchModule.GetCompletedHatches(player)
	local results = {}
	for hatchId, _ in completed do
		local creatureId, err = HatchModule.CompleteHatch(player, hatchId)
		if creatureId then
			table.insert(results, creatureId)
		else
			warn("Failed to auto-complete hatch for", player.UserId, ":", err)
		end
	end
	return results
end

function HatchModule.GetRemainingTime(player, hatchId)
	local data = DataStoreModule.GetPlayerData(player)
	if not data or not data.ActiveHatches then
		return nil
	end
	local hatchInfo = data.ActiveHatches[hatchId]
	if not hatchInfo then
		return nil
	end
	local elapsed = os.time() - hatchInfo.startTime
	local remaining = hatchInfo.hatchTime - elapsed
	return math.max(0, remaining)
end

return HatchModule

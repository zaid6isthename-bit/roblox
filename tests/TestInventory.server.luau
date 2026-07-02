-- TestInventory.server.luau
-- Place this script in TestService in Roblox Studio and run.
-- Tests InventoryModule add/remove/validation logic.

local TestService = game:GetService("TestService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)
local DataStoreModule = require(ReplicatedStorage.Modules.DataStoreModule)
local InventoryModule = require(ReplicatedStorage.Modules.InventoryModule)

local testsPassed = 0
local testsFailed = 0

local function expect(actual, expected, description)
	if actual == expected then
		testsPassed += 1
		print("PASS: " .. description)
	else
		testsFailed += 1
		warn(string.format("FAIL: %s - expected %s, got %s", description, tostring(expected), tostring(actual)))
	end
end

local function expectTableSize(tbl, expectedSize, description)
	local count = 0
	for _ in tbl do
		count += 1
	end
	expect(count, expectedSize, description)
end

-- Create a mock player
local mockPlayer = {
	UserId = 999999001,
	Name = "TestPlayer",
	DisplayName = "TestPlayer",
}

DataStoreModule.LoadPlayerData(mockPlayer)

-- Test 1: Fresh inventory starts empty
local initialCreatures = InventoryModule.GetCreatures(mockPlayer)
expectTableSize(initialCreatures, 0, "Fresh player has no creatures")

local initialEggs = InventoryModule.GetEggs(mockPlayer)
expectTableSize(initialEggs, 0, "Fresh player has no eggs")

-- Test 2: GetCreatureSlots returns starting slots
local slots = InventoryModule.GetCreatureSlots(mockPlayer)
expect(slots, CreatureConfig.Slots.startingSlots, "Creature slots should match config")

-- Test 3: GetCreatureCount starts at 0
local count = InventoryModule.GetCreatureCount(mockPlayer)
expect(count, 0, "Creature count starts at 0")

-- Test 4: AddCreature with valid ID succeeds
local added = InventoryModule.AddCreature(mockPlayer, "basic_slime", 1)
expect(added, true, "Add basic_slime should succeed")

-- Test 5: Creature count increases after add
count = InventoryModule.GetCreatureCount(mockPlayer)
expect(count, 1, "Creature count should be 1 after adding one")

-- Test 6: AddCreature with invalid ID fails
local invalid = InventoryModule.AddCreature(mockPlayer, "fake_creature", 1)
expect(invalid, false, "Add with invalid creature ID should fail")

-- Test 7: ValidateOwnership returns true for owned creature
local owned = InventoryModule.ValidateOwnership(mockPlayer, "basic_slime", 1)
expect(owned, true, "ValidateOwnership should be true for owned creature")

-- Test 8: ValidateOwnership returns false for unowned creature
local unowned = InventoryModule.ValidateOwnership(mockPlayer, "fire_fox", 1)
expect(unowned, false, "ValidateOwnership should be false for unowned creature")

-- Test 9: AddCreature with quantity > 1
local addedMore = InventoryModule.AddCreature(mockPlayer, "basic_slime", 3)
expect(addedMore, true, "Add 3 more basic_slimes should succeed")

count = InventoryModule.GetCreatureCount(mockPlayer)
expect(count, 4, "Creature count should be 4 after adding 3 more")

-- Test 10: RemoveCreature with sufficient quantity succeeds
local removed = InventoryModule.RemoveCreature(mockPlayer, "basic_slime", 2)
expect(removed, true, "Remove 2 basic_slimes should succeed")

count = InventoryModule.GetCreatureCount(mockPlayer)
expect(count, 2, "Creature count should be 2 after removing 2")

-- Test 11: RemoveCreature with insufficient quantity fails
local removeTooMany = InventoryModule.RemoveCreature(mockPlayer, "basic_slime", 5)
expect(removeTooMany, false, "Remove more than owned should fail")

-- Test 12: RemoveCreature with exact remaining quantity removes entry
local removeLast = InventoryModule.RemoveCreature(mockPlayer, "basic_slime", 2)
expect(removeLast, true, "Remove exact remaining quantity should succeed")

count = InventoryModule.GetCreatureCount(mockPlayer)
expect(count, 0, "Creature count should be 0 after removing all")

local creaturesAfter = InventoryModule.GetCreatures(mockPlayer)
expectTableSize(creaturesAfter, 0, "Creature entry should be removed from table when count hits 0")

-- Test 13: AddEgg valid ID succeeds
local eggAdded = InventoryModule.AddEgg(mockPlayer, "basic_egg", 1)
expect(eggAdded, true, "Add basic_egg should succeed")

local eggs = InventoryModule.GetEggs(mockPlayer)
expect(eggs["basic_egg"] ~= nil, true, "basic_egg should exist in eggs")
expect(eggs["basic_egg"].count, 1, "basic_egg count should be 1")

-- Test 14: AddEgg invalid ID fails
local invalidEgg = InventoryModule.AddEgg(mockPlayer, "fake_egg", 1)
expect(invalidEgg, false, "Add with invalid egg ID should fail")

-- Test 15: RemoveEgg valid ID succeeds
local eggRemoved = InventoryModule.RemoveEgg(mockPlayer, "basic_egg", 1)
expect(eggRemoved, true, "Remove basic_egg should succeed")

-- Test 16: ValidateEggOwnership works
InventoryModule.AddEgg(mockPlayer, "basic_egg", 2)
local hasEgg = InventoryModule.ValidateEggOwnership(mockPlayer, "basic_egg", 1)
expect(hasEgg, true, "ValidateEggOwnership true when egg exists")

local hasEggMore = InventoryModule.ValidateEggOwnership(mockPlayer, "basic_egg", 3)
expect(hasEggMore, false, "ValidateEggOwnership false when requesting more than owned")

-- Cleanup
InventoryModule.RemoveEgg(mockPlayer, "basic_egg", 2)
DataStoreModule.ClearCache(mockPlayer)

-- Summary
print(string.format("\n=== InventoryModule Tests: %d passed, %d failed ===", testsPassed, testsFailed))
if testsFailed > 0 then
	TestService:Error(string.format("%d test(s) failed in InventoryModule", testsFailed))
end

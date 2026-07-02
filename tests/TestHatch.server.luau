-- TestHatch.server.luau
-- Place this script in TestService in Roblox Studio and run.
-- Tests HatchModule start, complete, and auto-complete logic.

local TestService = game:GetService("TestService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)
local DataStoreModule = require(ReplicatedStorage.Modules.DataStoreModule)
local InventoryModule = require(ReplicatedStorage.Modules.InventoryModule)
local EconomyModule = require(ReplicatedStorage.Modules.EconomyModule)
local HatchModule = require(ReplicatedStorage.Modules.HatchModule)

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

-- Create and load mock player
local mockPlayer = {
	UserId = 999999003,
	Name = "HatchTestPlayer",
	DisplayName = "HatchTestPlayer",
}

DataStoreModule.LoadPlayerData(mockPlayer)

-- Pre-populate eggs for testing
InventoryModule.AddEgg(mockPlayer, "basic_egg", 3)
InventoryModule.AddEgg(mockPlayer, "uncommon_egg", 1)

-- Test 1: StartHatch fails without owning the egg
local noEggSuccess, noEggResult = HatchModule.StartHatch(mockPlayer, "rare_egg")
expect(noEggSuccess, false, "StartHatch should fail without owning the egg")

-- Test 2: StartHatch succeeds with valid owned egg
local success, hatchId = HatchModule.StartHatch(mockPlayer, "basic_egg")
expect(success, true, "StartHatch with owned basic_egg should succeed")
expect(typeof(hatchId), "string", "Hatch ID should be a string")

-- Test 3: Egg is removed from inventory after start
local hasEgg = InventoryModule.ValidateEggOwnership(mockPlayer, "basic_egg", 3)
expect(hasEgg, false, "Egg count should decrease after starting hatch")
local hasTwoEggs = InventoryModule.ValidateEggOwnership(mockPlayer, "basic_egg", 2)
expect(hasTwoEggs, true, "Should have 2 basic_eggs remaining (started with 3, used 1)")

-- Test 4: ActiveHatches contains the new hatch
local active = HatchModule.GetActiveHatches(mockPlayer)
expect(active[hatchId] ~= nil, true, "Active hatch should exist in player data")
expect(active[hatchId].eggId, "basic_egg", "Active hatch eggId should match")
expect(active[hatchId].hatchTime, CreatureConfig.Eggs["basic_egg"].hatchTime, "Active hatch time should match config")

-- Test 5: GetInProgressHatches returns hatches that aren't done
local inProgress = HatchModule.GetInProgressHatches(mockPlayer)
expect(inProgress[hatchId] ~= nil, true, "Freshly started hatch should be in-progress")

-- Test 6: CompleteHatch fails before timer expires
local creatureId, err = HatchModule.CompleteHatch(mockPlayer, hatchId)
expect(creatureId, nil, "CompleteHatch should fail before timer expires")
expect(err ~= nil, true, "Should return error message for premature completion")

-- Test 7: Start and complete another hatch by simulating elapsed time
InventoryModule.AddEgg(mockPlayer, "basic_egg", 1) -- restore one egg
local success2, hatchId2 = HatchModule.StartHatch(mockPlayer, "basic_egg")
expect(success2, true, "Start second hatch should succeed")

-- Manually set startTime in the past to simulate timer completion
local data = DataStoreModule.GetPlayerData(mockPlayer)
data.ActiveHatches[hatchId2].startTime = os.time() - CreatureConfig.Eggs["basic_egg"].hatchTime - 5

-- Test 8: GetCompletedHatches finds the pre-dated hatch
local completed = HatchModule.GetCompletedHatches(mockPlayer)
expect(completed[hatchId2] ~= nil, true, "Pre-dated hatch should be in completed list")

-- Test 9: CompleteHatch succeeds after timer expires
local creatureId2, err2 = HatchModule.CompleteHatch(mockPlayer, hatchId2)
expect(creatureId2 ~= nil, true, "CompleteHatch should succeed after timer expiry")
expect(err2, nil, "No error on successful completion")

-- Test 10: Hatched creature is added to inventory
local hasHatched = InventoryModule.ValidateOwnership(mockPlayer, creatureId2, 1)
expect(hasHatched, true, "Hatched creature should be in inventory")

-- Test 11: Hatch is removed from active after completion
local activeAfter = HatchModule.GetActiveHatches(mockPlayer)
expect(activeAfter[hatchId2], nil, "Completed hatch should be removed from active list")

-- Test 12: GetRemainingTime returns correct value for in-progress hatch
local remaining = HatchModule.GetRemainingTime(mockPlayer, hatchId)
expect(typeof(remaining), "number", "Remaining time should be a number")
expect(remaining > 0, true, "Remaining time should be > 0 for in-progress hatch")

-- Test 13: GetRemainingTime returns nil for completed hatch
local remainingDone = HatchModule.GetRemainingTime(mockPlayer, hatchId2)
expect(remainingDone, nil, "Remaining time for completed hatch should be nil")

-- Test 14: StartHatch fails with invalid egg ID
local invalidSuccess, invalidResult = HatchModule.StartHatch(mockPlayer, "fake_egg")
expect(invalidSuccess, false, "StartHatch with invalid egg ID should fail")

-- Test 15: StartHatch with uncommon egg
InventoryModule.AddEgg(mockPlayer, "uncommon_egg", 0) -- we have 1 already from setup
local uncommonSuccess, uncommonHatchId = HatchModule.StartHatch(mockPlayer, "uncommon_egg")
expect(uncommonSuccess, true, "StartHatch with uncommon_egg should succeed")

-- Verify the pre-rolled creature is from the uncommon egg pool
local hatchData = DataStoreModule.GetPlayerData(mockPlayer)
local rolledCreature = hatchData.ActiveHatches[uncommonHatchId].creatureId
local eggDef = CreatureConfig.Eggs["uncommon_egg"]
local isValidCreature = false
for _, possibleId in eggDef.possibleCreatures do
	if possibleId == rolledCreature then
		isValidCreature = true
		break
	end
end
expect(isValidCreature, true, "Pre-rolled creature should be from egg's possible pool")

-- Test 16: CompleteAllFinished works
local results = HatchModule.CompleteAllFinished(mockPlayer)
expect(typeof(results), "table", "CompleteAllFinished returns a table")
for _, creatureId in results do
	local isValid = CreatureConfig.Creatures[creatureId] ~= nil
	expect(isValid, true, "Auto-completed creature should be valid")
end

-- Cleanup
DataStoreModule.ClearCache(mockPlayer)

-- Summary
print(string.format("\n=== HatchModule Tests: %d passed, %d failed ===", testsPassed, testsFailed))
if testsFailed > 0 then
	TestService:Error(string.format("%d test(s) failed in HatchModule", testsFailed))
end

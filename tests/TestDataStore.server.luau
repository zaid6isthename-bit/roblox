-- TestDataStore.server.luau
-- Place this script in TestService in Roblox Studio and run.
-- Tests DataStoreModule loading defaults, caching, and data integrity.

local TestService = game:GetService("TestService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataStoreModule = require(ReplicatedStorage.Modules.DataStoreModule)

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

local function expectTableHasKey(tbl, key, description)
	if tbl[key] ~= nil then
		testsPassed += 1
		print("PASS: " .. description)
	else
		testsFailed += 1
		warn(string.format("FAIL: %s - key '%s' not found in table", description, tostring(key)))
	end
end

-- Create mock players for testing
local playerA = {
	UserId = 999999100,
	Name = "DataTestA",
	DisplayName = "DataTestA",
}

local playerB = {
	UserId = 999999101,
	Name = "DataTestB",
	DisplayName = "DataTestB",
}

-- Test 1: LoadPlayerData returns default data for new player
local dataA = DataStoreModule.LoadPlayerData(playerA)
expect(dataA ~= nil, true, "LoadPlayerData should return a table")
expect(dataA.Coins, 0, "Default Coins should be 0")
expect(dataA.PrestigeLevel, 0, "Default PrestigeLevel should be 0")
expect(dataA.TotalCoinsEarned, 0, "Default TotalCoinsEarned should be 0")
expectTableHasKey(dataA, "Creatures", "Default data has Creatures field")
expectTableHasKey(dataA, "Eggs", "Default data has Eggs field")
expectTableHasKey(dataA, "ActiveHatches", "Default data has ActiveHatches field")
expect(dataA.LastOnline > 0, true, "LastOnline should be a valid timestamp")
expect(dataA.JoinDate > 0, true, "JoinDate should be a valid timestamp")
expect(dataA.RebirthCount, 0, "Default RebirthCount should be 0")
expect(dataA.RebirthCurrency, 0, "Default RebirthCurrency should be 0")
expectTableHasKey(dataA, "UnlockedEggs", "Default data has UnlockedEggs field")
expectTableHasKey(dataA, "EventParticipation", "Default data has EventParticipation field")

-- Test 2: Subsequent LoadPlayerData returns cached data (same reference)
local dataACached = DataStoreModule.LoadPlayerData(playerA)
expect(dataA == dataACached, true, "Repeated Load returns same cached reference")

-- Test 3: GetPlayerData returns cached data
local dataAGet = DataStoreModule.GetPlayerData(playerA)
expect(dataA == dataAGet, true, "GetPlayerData returns same cached reference")

-- Test 4: UpdatePlayerData modifies the cached data
DataStoreModule.UpdatePlayerData(playerA, "Coins", 1000)
expect(dataA.Coins, 1000, "UpdatePlayerData should modify Coins in-place")
expect(DataStoreModule.GetPlayerData(playerA).Coins, 1000, "GetPlayerData should reflect changes")

-- Test 5: Different players have separate data
local dataB = DataStoreModule.LoadPlayerData(playerB)
expect(dataB.Coins, 0, "Player B should have fresh data (0 coins)")
expect(dataA ~= dataB, true, "Players A and B should have different data references")

-- Test 6: SavePlayerData returns true (no DataStore access in mock, but call should not error)
local saved = DataStoreModule.SavePlayerData(playerA)
expect(saved == true or saved == false, true, "SavePlayerData should return boolean")

-- Test 7: ClearCache removes player from cache
DataStoreModule.ClearCache(playerA)
local hasData = DataStoreModule.HasData(playerA)
expect(hasData, false, "HasData should be false after ClearCache")

-- Test 8: After clear, LoadPlayerData returns fresh data (re-loads from DataStore or creates new defaults)
local dataAFresh = DataStoreModule.LoadPlayerData(playerA)
expect(dataAFresh ~= nil, true, "LoadPlayerData after clear should return data")
expect(dataAFresh.Coins, 0, "After clear, fresh load should reset to defaults")
expect(dataAFresh ~= dataA, true, "After clear, new data should be different reference from old")

-- Test 9: HasData returns true after Load
local hasLoaded = DataStoreModule.HasData(playerA)
expect(hasLoaded, true, "HasData should be true after Load")

-- Test 10: SaveAllPlayers returns counts
local successCount, failCount = DataStoreModule.SaveAllPlayers()
expect(typeof(successCount), "number", "SaveAllPlayers successCount should be a number")
expect(typeof(failCount), "number", "SaveAllPlayers failCount should be a number")

-- Cleanup
DataStoreModule.ClearCache(playerA)
DataStoreModule.ClearCache(playerB)

-- Summary
print(string.format("\n=== DataStoreModule Tests: %d passed, %d failed ===", testsPassed, testsFailed))
if testsFailed > 0 then
	TestService:Error(string.format("%d test(s) failed in DataStoreModule", testsFailed))
end

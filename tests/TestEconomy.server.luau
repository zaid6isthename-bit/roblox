-- TestEconomy.server.luau
-- Place this script in TestService in Roblox Studio and run.
-- Tests EconomyModule cost formulas, income generation, and coin management.

local TestService = game:GetService("TestService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)
local DataStoreModule = require(ReplicatedStorage.Modules.DataStoreModule)
local InventoryModule = require(ReplicatedStorage.Modules.InventoryModule)
local EconomyModule = require(ReplicatedStorage.Modules.EconomyModule)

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

local function expectApprox(actual, expected, tolerance, description)
	local diff = math.abs(actual - expected)
	if diff <= (tolerance or 0.001) then
		testsPassed += 1
		print("PASS: " .. description)
	else
		testsFailed += 1
		warn(string.format("FAIL: %s - expected ~%s, got %s (diff %s)", description, tostring(expected), tostring(actual), tostring(diff)))
	end
end

-- Create and load mock player
local mockPlayer = {
	UserId = 999999002,
	Name = "EconTestPlayer",
	DisplayName = "EconTestPlayer",
}

DataStoreModule.LoadPlayerData(mockPlayer)

-- Inject a creature to test income
InventoryModule.AddCreature(mockPlayer, "basic_slime", 1)

-- Test 1: GetCreatureCost for first purchase
local firstCost = EconomyModule.GetCreatureCost("basic_egg", 0)
local expectedFirst = CreatureConfig.Eggs["basic_egg"].cost * (CreatureConfig.Economy.costGrowth ^ 0)
expect(math.floor(firstCost), math.floor(expectedFirst), "First basic_egg cost")

-- Test 2: GetCreatureCost for 10th purchase
local tenthCost = EconomyModule.GetCreatureCost("basic_egg", 10)
local expectedTenth = CreatureConfig.Eggs["basic_egg"].cost * (CreatureConfig.Economy.costGrowth ^ 10)
expect(math.floor(tenthCost), math.floor(expectedTenth), "10th basic_egg cost scales exponentially")

-- Test 3: GetCreatureCost returns nil for invalid egg
local invalidCost = EconomyModule.GetCreatureCost("fake_egg", 0)
expect(invalidCost, nil, "GetCreatureCost for invalid egg returns nil")

-- Test 4: GetCoins starts at 0
local coins = EconomyModule.GetCoins(mockPlayer)
expect(coins, 0, "Fresh player coins should be 0")

-- Test 5: AddCoins increases balance
EconomyModule.AddCoins(mockPlayer, 500)
coins = EconomyModule.GetCoins(mockPlayer)
expect(coins, 500, "After adding 500 coins")

-- Test 6: SpendCoins with sufficient balance succeeds
local spent = EconomyModule.SpendCoins(mockPlayer, 300)
expect(spent, true, "Spend 300 coins should succeed")
coins = EconomyModule.GetCoins(mockPlayer)
expect(coins, 200, "Balance should be 200 after spending 300")

-- Test 7: SpendCoins with insufficient balance fails
local overSpent = EconomyModule.SpendCoins(mockPlayer, 5000)
expect(overSpent, false, "Spend more than balance should fail")
coins = EconomyModule.GetCoins(mockPlayer)
expect(coins, 200, "Balance should remain 200 after failed spend")

-- Test 8: SpendCoins with zero/negative amount fails
local zeroSpend = EconomyModule.SpendCoins(mockPlayer, 0)
expect(zeroSpend, false, "Spend 0 coins should fail")

-- Test 9: AddCoins with zero/negative fails
local zeroAdd = EconomyModule.AddCoins(mockPlayer, 0)
expect(zeroAdd, false, "Add 0 coins should fail")

-- Test 10: GenerateIncome with 1 basic_slime at level 1, 0 prestige
local earned = EconomyModule.GenerateIncome(mockPlayer, 10)
local expectedIncome = 1 * (CreatureConfig.Economy.incomeGrowth ^ 0) * 10
expectApprox(earned, expectedIncome, 0.01, "Income from 1 slime over 10 seconds")

coins = EconomyModule.GetCoins(mockPlayer)
expectApprox(coins, 200 + expectedIncome, 0.01, "Balance after income generation")

-- Test 11: GenerateIncome with multiple creatures
InventoryModule.AddCreature(mockPlayer, "fire_fox", 1)
local earnedMultiple = EconomyModule.GenerateIncome(mockPlayer, 5)
local slimeIncome = 1 * (CreatureConfig.Economy.incomeGrowth ^ 0)
local foxIncome = 3 * (CreatureConfig.Economy.incomeGrowth ^ 0)
local expectedMultiple = (slimeIncome + foxIncome) * 5
expectApprox(earnedMultiple, expectedMultiple, 0.01, "Income from multiple creatures over 5 seconds")

-- Test 12: GetTotalCoinsEarned tracks lifetime earnings
local totalEarned = EconomyModule.GetTotalCoinsEarned(mockPlayer)
local expectedLifetime = expectedIncome + expectedMultiple
expectApprox(totalEarned, expectedLifetime, 0.01, "TotalCoinsEarned matches sum of all income")

-- Test 13: Verify no negative coins
local negativeAdded = EconomyModule.AddCoins(mockPlayer, -100)
expect(negativeAdded, false, "AddCoins with negative amount should fail")

-- Cleanup
DataStoreModule.ClearCache(mockPlayer)

-- Summary
print(string.format("\n=== EconomyModule Tests: %d passed, %d failed ===", testsPassed, testsFailed))
if testsFailed > 0 then
	TestService:Error(string.format("%d test(s) failed in EconomyModule", testsFailed))
end

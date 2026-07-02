-- TestCreature.server.luau
-- Place this script in TestService in Roblox Studio and run.
-- Tests CreatureModule income calculations and data lookups.

local TestService = game:GetService("TestService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)
local CreatureModule = require(ReplicatedStorage.Modules.CreatureModule)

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

local function expectTableSize(tbl, expectedSize, description)
	local count = 0
	for _ in tbl do
		count += 1
	end
	expect(count, expectedSize, description)
end

-- Test 1: GetCreatureData returns valid data for known creature
local slimeData = CreatureModule.GetCreatureData("basic_slime")
expect(slimeData ~= nil, true, "GetCreatureData('basic_slime') should exist")
expect(slimeData.name, "Basic Slime", "basic_slime name")
expect(slimeData.rarity, "Common", "basic_slime rarity")
expect(slimeData.baseIncome, 1, "basic_slime baseIncome")

-- Test 2: GetCreatureData returns nil for unknown creature
local unknown = CreatureModule.GetCreatureData("unknown_monster")
expect(unknown, nil, "GetCreatureData('unknown_monster') should be nil")

-- Test 3: GetIncome at level 1, no prestige returns base income
local incomeL1 = CreatureModule.GetIncome("basic_slime", 1, 0)
expect(incomeL1, 1, "basic_slime income at level 1, prestige 0")

-- Test 4: GetIncome scales with level (level 5: 1 * 1.2^4 = 2.0736)
local incomeL5 = CreatureModule.GetIncome("basic_slime", 5, 0)
local expectedL5 = 1 * (CreatureConfig.Economy.incomeGrowth ^ 4)
expectApprox(incomeL5, expectedL5, 0.01, "basic_slime income at level 5")

-- Test 5: GetIncome scales with prestige (+5% per prestige level)
local incomePrestige = CreatureModule.GetIncome("basic_slime", 1, 3)
expectApprox(incomePrestige, 1 * (1 + 0.05 * 3), 0.01, "basic_slime income with 3 prestige levels")

-- Test 6: GetIncome at higher level + prestige
local incomeHigh = CreatureModule.GetIncome("fire_fox", 10, 5)
local expectedHigh = 3 * (CreatureConfig.Economy.incomeGrowth ^ 9) * (1 + 0.05 * 5)
expectApprox(incomeHigh, expectedHigh, 0.01, "fire_fox income at level 10, prestige 5")

-- Test 7: GetAllCreatures returns all creature IDs
local allCreatures = CreatureModule.GetAllCreatures()
local expectedCount = 0
for _ in CreatureConfig.Creatures do
	expectedCount += 1
end
expectTableSize(allCreatures, expectedCount, "GetAllCreatures count matches config")

-- Test 8: GetCreaturesByRarity returns correct count
local commonCreatures = CreatureModule.GetCreaturesByRarity("Common")
local expectedCommon = 0
for _, def in CreatureConfig.Creatures do
	if def.rarity == "Common" then
		expectedCommon += 1
	end
end
expectTableSize(commonCreatures, expectedCommon, "Common creature count")

-- Test 9: Verify each rarity tier has increasing base income
local function getMinIncome(rarity)
	local min = math.huge
	for _, id in CreatureModule.GetCreaturesByRarity(rarity) do
		local d = CreatureModule.GetCreatureData(id)
		if d and d.baseIncome < min then
			min = d.baseIncome
		end
	end
	return min
end

local commonMin = getMinIncome("Common")
local rareMin = getMinIncome("Rare")
expect(rareMin > commonMin, true, "Rare min income should exceed Common min income")

-- Summary
print(string.format("\n=== CreatureModule Tests: %d passed, %d failed ===", testsPassed, testsFailed))
if testsFailed > 0 then
	TestService:Error(string.format("%d test(s) failed in CreatureModule", testsFailed))
end

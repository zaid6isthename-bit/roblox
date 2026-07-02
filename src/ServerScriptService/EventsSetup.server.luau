--[[
	EventsSetup.server.luau
	Creates all RemoteFunctions and RemoteEvents for client-server communication.
	Boot diagnostics: prints [BOOT] markers to help diagnose startup failures.
	Fault-tolerant: creates the remote folder FIRST so the UI never deadlocks.
]]--

print("[BOOT] EventsSetup started")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

--====================================================================
-- STEP 1: Create MutantRanchRemotes folder FIRST.
-- This guarantees the UI's WaitForChild("MutantRanchRemotes") will resolve
-- even if a required module crashes later.
--====================================================================
local remoteFolder = ReplicatedStorage:FindFirstChild("MutantRanchRemotes")
if not remoteFolder then
	remoteFolder = Instance.new("Folder")
	remoteFolder.Name = "MutantRanchRemotes"
	remoteFolder.Parent = ReplicatedStorage
	print("[BOOT] MutantRanchRemotes folder created")
else
	print("[BOOT] MutantRanchRemotes folder already exists")
end

--====================================================================
-- STEP 2: Require all modules with pcall diagnostics.
-- If any module fails, we log the error but keep the server running.
-- The remote folder already exists so the UI won't deadlock.
--====================================================================

local moduleLoads = {}

do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.Config.CreatureConfig)
	end)
	if ok then
		moduleLoads.CreatureConfig = mod
		print("[BOOT] CreatureConfig loaded")
	else
		warn("[BOOT] CreatureConfig FAILED:", mod)
	end
end

do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.Modules.DataStoreModule)
	end)
	if ok then
		moduleLoads.DataStoreModule = mod
		print("[BOOT] DataStoreModule loaded")
	else
		warn("[BOOT] DataStoreModule FAILED:", mod)
	end
end

do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.Modules.InventoryModule)
	end)
	if ok then
		moduleLoads.InventoryModule = mod
		print("[BOOT] InventoryModule loaded")
	else
		warn("[BOOT] InventoryModule FAILED:", mod)
	end
end

do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.Modules.CreatureModule)
	end)
	if ok then
		moduleLoads.CreatureModule = mod
		print("[BOOT] CreatureModule loaded")
	else
		warn("[BOOT] CreatureModule FAILED:", mod)
	end
end

do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.Modules.EconomyModule)
	end)
	if ok then
		moduleLoads.EconomyModule = mod
		print("[BOOT] EconomyModule loaded")
	else
		warn("[BOOT] EconomyModule FAILED:", mod)
	end
end

do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.Modules.HatchModule)
	end)
	if ok then
		moduleLoads.HatchModule = mod
		print("[BOOT] HatchModule loaded")
	else
		warn("[BOOT] HatchModule FAILED:", mod)
	end
end

do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.Config.RetentionConfig)
	end)
	if ok then
		moduleLoads.RetentionConfig = mod
		print("[BOOT] RetentionConfig loaded")
	else
		warn("[BOOT] RetentionConfig FAILED:", mod)
	end
end

do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.Modules.RetentionModule)
	end)
	if ok then
		moduleLoads.RetentionModule = mod
		print("[BOOT] RetentionModule loaded")
	else
		warn("[BOOT] RetentionModule FAILED:", mod)
	end
end

do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.Modules.RebirthModule)
	end)
	if ok then
		moduleLoads.RebirthModule = mod
		print("[BOOT] RebirthModule loaded")
	else
		warn("[BOOT] RebirthModule FAILED:", mod)
	end
end

--====================================================================
-- STEP 3: Verify all modules loaded.
-- If any are missing, the remote folder still exists but we skip handler
-- creation to avoid nil-indexing errors.
--====================================================================

local CreatureConfig  = moduleLoads.CreatureConfig
local DataStoreModule = moduleLoads.DataStoreModule
local InventoryModule = moduleLoads.InventoryModule
local CreatureModule = moduleLoads.CreatureModule
local EconomyModule   = moduleLoads.EconomyModule
local HatchModule     = moduleLoads.HatchModule
local RebirthModule   = moduleLoads.RebirthModule

if not CreatureConfig or not DataStoreModule or not InventoryModule
	or not CreatureModule or not EconomyModule or not HatchModule
then
	warn("[BOOT] One or more modules failed to load. Remotes folder created but will be empty.")
	return -- EventsSetup stops here; server can still run basic services
end

--====================================================================
-- STEP 4: Create RemoteFunctions and RemoteEvents inside the folder.
--====================================================================

local function createRF(name)
	local existing = remoteFolder:FindFirstChild(name)
	if existing and existing:IsA("RemoteFunction") then
		return existing
	end
	local rf = Instance.new("RemoteFunction")
	rf.Name = name
	rf.Parent = remoteFolder
	return rf
end

local function createRE(name)
	local existing = remoteFolder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	local re = Instance.new("RemoteEvent")
	re.Name = name
	re.Parent = remoteFolder
	return re
end

local purchaseEggRF       = createRF("PurchaseEgg")
local completeHatchRF     = createRF("CompleteHatch")
local requestInventoryRF  = createRF("RequestInventory")
local requestDataRF       = createRF("RequestPlayerData")

local collectOfflineRE       = createRE("CollectOfflineIncome")
local offlineIncomeResultRE  = createRE("OfflineIncomeResult")
local coinUpdateRE           = createRE("CoinUpdate")
local hatchCompleteRE        = createRE("HatchComplete")

-- Ranch system remotes
local claimPlotRF             = createRF("ClaimPlot")
local placeCreatureRF         = createRF("PlaceCreature")
local removeCreatureRF        = createRF("RemoveCreature")
local getPlacedCreaturesRF    = createRF("GetPlacedCreatures")
local placedCreatureUpdateRE  = createRE("PlacedCreatureUpdate")
local coinPopupRE             = createRE("CoinPopup")
local plotUpdateRE            = createRE("PlotUpdate")

-- Retention system remotes
local claimDailyRF            = createRF("ClaimDailyReward")
local getDailyStatusRF        = createRF("GetDailyStatus")
local claimQuestRF            = createRF("ClaimQuest")
local getQuestsRF             = createRF("GetQuests")
local getAchievementsRF       = createRF("GetAchievements")
local claimMilestoneRF        = createRF("ClaimPlaytimeMilestone")
local retentionUpdateRE       = createRE("RetentionUpdate")

-- Phase 4: Rebirth
local performRebirthRF        = createRF("PerformRebirth")
local getRebirthStatusRF      = createRF("GetRebirthStatus")

-- Phase 4: Weather + Event
local weatherUpdateRE         = createRE("WeatherUpdate")
local eventUpdateRE           = createRE("EventUpdate")

-- Trading
local sendTradeRequestRF      = createRF("SendTradeRequest")
local acceptTradeRequestRF    = createRF("AcceptTradeRequest")
local updateTradeOfferRE      = createRE("UpdateTradeOffer")
local confirmTradeRF          = createRF("ConfirmTrade")
local cancelTradeRE           = createRE("CancelTrade")

print("[BOOT] All RemoteFunctions and RemoteEvents created")

--====================================================================
-- STEP 5: Handler helpers
--====================================================================

local function sendCoinUpdate(player)
	local coins = EconomyModule.GetCoins(player)
	pcall(function() coinUpdateRE:FireClient(player, coins) end)
end

local function getPurchaseCount(player, eggId)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return 0 end
	if not data.EggPurchaseCount then
		data.EggPurchaseCount = {}
	end
	return data.EggPurchaseCount[eggId] or 0
end

local function incrementPurchaseCount(player, eggId)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return end
	if not data.EggPurchaseCount then
		data.EggPurchaseCount = {}
	end
	data.EggPurchaseCount[eggId] = (data.EggPurchaseCount[eggId] or 0) + 1
end

--====================================================================
-- STEP 6: RemoteFunction handlers
--====================================================================

local lockedEggs = { cosmic_egg = true, nebula_egg = true, singularity_egg = true }

purchaseEggRF.OnServerInvoke = function(player, eggId)
	if typeof(eggId) ~= "string" then
		return { success = false, error = "Invalid egg ID" }
	end
	local eggDef = CreatureConfig.Eggs[eggId]
	if not eggDef then
		return { success = false, error = "Unknown egg type" }
	end
	if lockedEggs[eggId] then
		local data = DataStoreModule.GetPlayerData(player)
		if not data or not data.UnlockedEggs or not data.UnlockedEggs[eggId] then
			return { success = false, error = "Egg locked — complete a rebirth to unlock" }
		end
	end
	local purchasedCount = getPurchaseCount(player, eggId)
	local cost = EconomyModule.GetCreatureCost(eggId, purchasedCount)
	if not EconomyModule.SpendCoins(player, cost) then
		return { success = false, error = "Not enough coins" }
	end
	incrementPurchaseCount(player, eggId)
	local ok, hatchId = HatchModule.StartHatch(player, eggId)
	if not ok then
		EconomyModule.AddCoins(player, cost)
		return { success = false, error = hatchId }
	end
	sendCoinUpdate(player)
	return { success = true, hatchId = hatchId, eggId = eggId }
end

completeHatchRF.OnServerInvoke = function(player, hatchId)
	if typeof(hatchId) ~= "string" then
		return { success = false, error = "Invalid hatch ID" }
	end
	local creatureId, err, mutationId = HatchModule.CompleteHatch(player, hatchId)
	if not creatureId then
		return { success = false, error = err }
	end
	local creatureDef = CreatureConfig.Creatures[creatureId]
	pcall(function() hatchCompleteRE:FireClient(player, {
		creatureId = creatureId,
		creatureName = creatureDef and creatureDef.name or creatureId,
		rarity = creatureDef and creatureDef.rarity or "Unknown",
		mutationId = mutationId,
	}) end)
	return { success = true, creatureId = creatureId, mutationId = mutationId }
end

requestInventoryRF.OnServerInvoke = function(player)
	local creatures = InventoryModule.GetCreatures(player)
	local eggs = InventoryModule.GetEggs(player)
	local creatureSlots = InventoryModule.GetCreatureSlots(player)
	local creatureCount = InventoryModule.GetCreatureCount(player)
	return {
		creatures = creatures,
		eggs = eggs,
		creatureSlots = creatureSlots,
		creatureCount = creatureCount,
	}
end

requestDataRF.OnServerInvoke = function(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return nil end
	return {
		coins = math.floor(data.Coins),
		totalCoinsEarned = math.floor(data.TotalCoinsEarned or 0),
		prestigeLevel = data.PrestigeLevel or 0,
		activeHatches = data.ActiveHatches or {},
		creatureSlots = data.CreatureSlots or CreatureConfig.Slots.startingSlots,
		eggPurchaseCount = data.EggPurchaseCount or {},
		unlockedEggs = data.UnlockedEggs or {},
		rebirthCount = data.RebirthCount or 0,
		rebirthCurrency = data.RebirthCurrency or 0,
	}
end

collectOfflineRE.OnServerEvent:Connect(function(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return end
	local now = os.time()
	local lastOnline = data.LastOnline or now
	local offlineDelta = now - lastOnline
	if offlineDelta <= 0 then return end
	local cappedDelta = math.min(offlineDelta, CreatureConfig.Economy.offlineCap)
	local earned = EconomyModule.GenerateIncome(player, cappedDelta)
	local autoCompleted = HatchModule.CompleteAllFinished(player)
	data.LastOnline = now
	sendCoinUpdate(player)
	pcall(function() offlineIncomeResultRE:FireClient(player, {
		earned = math.floor(earned),
		secondsAway = offlineDelta,
		cappedSeconds = cappedDelta,
		autoCompletedCount = #autoCompleted,
	}) end)
end)

--====================================================================
-- STEP 7: Phase 4 — Rebirth handlers
--====================================================================
performRebirthRF.OnServerInvoke = function(player)
	if not RebirthModule then
		return { success = false, error = "Rebirth system not loaded" }
	end
	local can, msg = RebirthModule.CanRebirth(player)
	if not can then
		return { success = false, error = msg }
	end
	local ok, result = RebirthModule.PerformRebirth(player)
	if not ok then
		return { success = false, error = result }
	end
	sendCoinUpdate(player)
	print("[REBIRTH]", player.Name, "rebirthed — count:", result.rebirthCount)
	return { success = true, rebirthCount = result.rebirthCount, currency = result.currency }
end

getRebirthStatusRF.OnServerInvoke = function(player)
	if not RebirthModule then
		return { rebirthCount = 0, rebirthCurrency = 0, unlockedEggs = {}, totalCoinsEarned = 0 }
	end
	return RebirthModule.GetRebirthStatus(player)
end

print("[BOOT] EventsSetup ready — all remote handlers registered")

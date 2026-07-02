--[[
	GameServer.server.luau
	Main server loop: handles player join/leave, heartbeat income, auto-save.
]]--

print("[BOOT] GameServer started")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

--====================================================================
-- Require modules with pcall diagnostics (same pattern as EventsSetup)
--====================================================================

local moduleLoads = {}

do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.Config.CreatureConfig)
	end)
	if ok then
		moduleLoads.CreatureConfig = mod
		print("[BOOT] GameServer: CreatureConfig loaded")
	else
		warn("[BOOT] GameServer: CreatureConfig FAILED:", mod)
	end
end

do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.Modules.DataStoreModule)
	end)
	if ok then
		moduleLoads.DataStoreModule = mod
		print("[BOOT] GameServer: DataStoreModule loaded")
	else
		warn("[BOOT] GameServer: DataStoreModule FAILED:", mod)
	end
end

do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.Modules.InventoryModule)
	end)
	if ok then
		moduleLoads.InventoryModule = mod
		print("[BOOT] GameServer: InventoryModule loaded")
	else
		warn("[BOOT] GameServer: InventoryModule FAILED:", mod)
	end
end

do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.Modules.EconomyModule)
	end)
	if ok then
		moduleLoads.EconomyModule = mod
		print("[BOOT] GameServer: EconomyModule loaded")
	else
		warn("[BOOT] GameServer: EconomyModule FAILED:", mod)
	end
end

do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.Modules.HatchModule)
	end)
	if ok then
		moduleLoads.HatchModule = mod
		print("[BOOT] GameServer: HatchModule loaded")
	else
		warn("[BOOT] GameServer: HatchModule FAILED:", mod)
	end
end

--====================================================================
-- Unpack loaded modules
--====================================================================

local CreatureConfig  = moduleLoads.CreatureConfig
local DataStoreModule = moduleLoads.DataStoreModule
local InventoryModule = moduleLoads.InventoryModule
local EconomyModule   = moduleLoads.EconomyModule
local HatchModule     = moduleLoads.HatchModule

if not CreatureConfig or not DataStoreModule or not InventoryModule
	or not EconomyModule or not HatchModule
then
	warn("[BOOT] GameServer: CRITICAL — missing modules, server loop disabled")
	return
end

--====================================================================
-- Constants
--====================================================================

local AUTOSAVE_INTERVAL = 60
local timeSinceLastSave = 0

--====================================================================
-- Player lifecycle
--====================================================================

local function handlePlayerJoin(player)
	local data = DataStoreModule.LoadPlayerData(player)
	if not data then
		player:Kick("Failed to load data. Please rejoin.")
		return
	end

	-- Bootstrap new players: 1 Basic Slime + 500 coins
	local isNewPlayer = (data.JoinDate == data.LastOnline) and (data.Coins == 0)
	if isNewPlayer then
		local hadCreature = false
		for _ in (data.Creatures or {}) do
			hadCreature = true
			break
		end
		if not hadCreature then
			InventoryModule.AddCreature(player, "basic_slime", 1)
			EconomyModule.AddCoins(player, CreatureConfig.Economy.startingCoins)
		end
	end

	-- Offline income accumulation
	local now = os.time()
	local lastOnline = data.LastOnline or now
	local offlineDelta = now - lastOnline
	if offlineDelta > 0 then
		local cappedDelta = math.min(offlineDelta, CreatureConfig.Economy.offlineCap)
		if cappedDelta > 0 then
			EconomyModule.GenerateIncome(player, cappedDelta)
		end
		HatchModule.CompleteAllFinished(player)
	end
	data.LastOnline = now

	print("[JOIN]", player.Name, "— loaded. Coins:", math.floor(data.Coins))
end

local function handlePlayerRemoving(player)
	DataStoreModule.SavePlayerData(player)
	DataStoreModule.ClearCache(player)
	print("[LEAVE]", player.Name, "— saved")
end

local function autoSave()
	local successCount, failCount = DataStoreModule.SaveAllPlayers()
	if failCount > 0 then
		warn("[AUTOSAVE]", failCount, "failed out of", failCount + successCount)
	else
		print("[AUTOSAVE]", successCount, "players saved")
	end
end

--====================================================================
-- Connect events
--====================================================================

Players.PlayerAdded:Connect(handlePlayerJoin)
Players.PlayerRemoving:Connect(handlePlayerRemoving)

game:BindToClose(function()
	DataStoreModule.SaveAllPlayers()
	print("[BOOT] GameServer: shut down, all players saved")
end)

-- Heartbeat: income generation (weather-aware)
local weatherMultiplier = 1.0
RunService.Heartbeat:Connect(function(dt)
	if _G.WeatherManager_GetIncomeMultiplier then
		weatherMultiplier = _G.WeatherManager_GetIncomeMultiplier()
	end
	for _, player in Players:GetPlayers() do
		EconomyModule.GenerateIncome(player, dt, weatherMultiplier)
	end
end)

-- Heartbeat: auto-save timer
RunService.Heartbeat:Connect(function(dt)
	timeSinceLastSave += dt
	if timeSinceLastSave >= AUTOSAVE_INTERVAL then
		timeSinceLastSave = 0
		autoSave()
	end
end)

print("[BOOT] GameServer ready — heartbeat loop running")

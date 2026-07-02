local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local DataStoreModule = {}

local dataStore = DataStoreService:GetDataStore("MutantRanchData_v1")
local playerDataCache = {}

local function getDefaultData()
	return {
		Coins = 0,
		TotalCoinsEarned = 0,
		Creatures = {},
		Eggs = {},
		ActiveHatches = {},
		PrestigeLevel = 0,
		CreatureSlots = 20,
		EggPurchaseCount = {},
		PlacedCreatures = {},
		LastOnline = os.time(),
		JoinDate = os.time(),
		LoginData = {
			lastLoginDate = "",
			currentDay = 1,
			claimedDays = {},
			totalLogins = 0,
		},
		Quests = { active = {}, completed = {} },
		Achievements = { earned = {}, points = 0 },
		Playtime = { totalSeconds = 0, claimedMilestones = {} },
		RebirthCount = 0,
		RebirthCurrency = 0,
		UnlockedEggs = {},
		EventParticipation = {},
	}
end

local function isValidData(data)
	if typeof(data) ~= "table" then
		return false
	end
	if typeof(data.Coins) ~= "number" or data.Coins < 0 then
		return false
	end
	return true
end

local function saveToDataStore(userId, data)
	data.LastOnline = os.time()
	local key = tostring(userId)
	local success, err = pcall(function()
		dataStore:SetAsync(key, data)
	end)
	if not success then
		warn("DataStore save failed for user", userId, ":", err)
	end
	return success
end

local function loadFromDataStore(userId)
	local key = tostring(userId)
	local success, data = pcall(function()
		return dataStore:GetAsync(key)
	end)
	if success and data and isValidData(data) then
		return data
	end
	return nil
end

function DataStoreModule.LoadPlayerData(player)
	local userId = player.UserId
	if playerDataCache[userId] then
		return playerDataCache[userId]
	end
	local data = loadFromDataStore(userId)
	if data then
		if not data.Creatures then
			data.Creatures = {}
		end
		if not data.Eggs then
			data.Eggs = {}
		end
		if not data.ActiveHatches then
			data.ActiveHatches = {}
		end
		if not data.TotalCoinsEarned then
			data.TotalCoinsEarned = 0
		end
		if not data.PrestigeLevel then
			data.PrestigeLevel = 0
		end
		if not data.CreatureSlots then
			data.CreatureSlots = 20
		end
		if not data.EggPurchaseCount then
			data.EggPurchaseCount = {}
		end
		if not data.PlacedCreatures then
			data.PlacedCreatures = {}
		end
		if not data.LastOnline then
			data.LastOnline = os.time()
		end
		if not data.JoinDate then
			data.JoinDate = os.time()
		end
		if not data.LoginData then
			data.LoginData = { lastLoginDate = "", currentDay = 1, claimedDays = {}, totalLogins = 0 }
		end
		if not data.Quests then
			data.Quests = { active = {}, completed = {} }
		end
		if not data.Achievements then
			data.Achievements = { earned = {}, points = 0 }
		end
		if not data.Playtime then
			data.Playtime = { totalSeconds = 0, claimedMilestones = {} }
		end
		if not data.RebirthCount then data.RebirthCount = 0 end
		if not data.RebirthCurrency then data.RebirthCurrency = 0 end
		if not data.UnlockedEggs then data.UnlockedEggs = {} end
		if not data.EventParticipation then data.EventParticipation = {} end
		playerDataCache[userId] = data
		return data
	end
	local defaults = getDefaultData()
	playerDataCache[userId] = defaults
	return defaults
end

function DataStoreModule.SavePlayerData(player)
	local userId = player.UserId
	local data = playerDataCache[userId]
	if not data then
		return false
	end
	return saveToDataStore(userId, data)
end

function DataStoreModule.GetPlayerData(player)
	local userId = player.UserId
	local data = playerDataCache[userId]
	if data then
		return data
	end
	return DataStoreModule.LoadPlayerData(player)
end

function DataStoreModule.UpdatePlayerData(player, key, value)
	local data = DataStoreModule.GetPlayerData(player)
	if data then
		data[key] = value
	end
end

function DataStoreModule.SaveAllPlayers()
	local successCount = 0
	local failCount = 0
	for _, player in Players:GetPlayers() do
		if playerDataCache[player.UserId] then
			if DataStoreModule.SavePlayerData(player) then
				successCount += 1
			else
				failCount += 1
			end
		end
	end
	if failCount > 0 then
		warn("SaveAllPlayers:", failCount, "failed out of", failCount + successCount)
	end
	return successCount, failCount
end

function DataStoreModule.HasData(player)
	local userId = player.UserId
	return playerDataCache[userId] ~= nil
end

function DataStoreModule.ClearCache(player)
	local userId = player.UserId
	playerDataCache[userId] = nil
end

return DataStoreModule

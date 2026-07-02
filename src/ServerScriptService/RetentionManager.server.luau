print("[RETENTION] RetentionManager started")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function safeRequire(path)
	local ok, mod = pcall(function() return require(path) end)
	if not ok then
		warn("[BOOT] RetentionManager: require failed:", path, mod)
		return nil
	end
	return mod
end


local RetentionConfig = safeRequire(ReplicatedStorage.Config.RetentionConfig)
local DataStoreModule = safeRequire(ReplicatedStorage.Modules.DataStoreModule)
local RetentionModule = safeRequire(ReplicatedStorage.Modules.RetentionModule)
local InventoryModule = safeRequire(ReplicatedStorage.Modules.InventoryModule)
local EconomyModule = safeRequire(ReplicatedStorage.Modules.EconomyModule)

if not RetentionConfig or not RetentionModule then
	warn("[BOOT] RetentionManager: critical modules missing — disabling RetentionManager")
	return
end

local remotes = ReplicatedStorage:FindFirstChild("MutantRanchRemotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "MutantRanchRemotes"
	remotes.Parent = ReplicatedStorage
	print("[BOOT] MutantRanchRemotes auto-created by RetentionManager")
end

local function ensureRemote(name, isFunction)
	local r = remotes:FindFirstChild(name)
	if not r then
		if isFunction then
			r = Instance.new("RemoteFunction")
		else
			r = Instance.new("RemoteEvent")
		end
		r.Name = name
		r.Parent = remotes
		print("[BOOT] Created remote", name, "(auto)")
	end
	return r
end

local claimDailyRF          = ensureRemote("ClaimDailyReward", true)
local getDailyStatusRF      = ensureRemote("GetDailyStatus", true)
local claimQuestRF          = ensureRemote("ClaimQuest", true)
local getQuestsRF           = ensureRemote("GetQuests", true)
local getAchievementsRF     = ensureRemote("GetAchievements", true)
local claimMilestoneRF      = ensureRemote("ClaimPlaytimeMilestone", true)
local retentionUpdateRE     = ensureRemote("RetentionUpdate", false)

--====================================================================
-- Helpers
--====================================================================
local function applyRewards(player, rewards, source)
	for _, reward in rewards do
		if reward.type == "coins" then
			EconomyModule.AddCoins(player, reward.amount)
			print("[RETENTION]", player.Name, "got", reward.amount, "coins from", source)
		elseif reward.type == "egg" and reward.eggId then
			InventoryModule.AddEgg(player, reward.eggId, 1)
			print("[RETENTION]", player.Name, "got egg", reward.eggId, "from", source)
		end
	end
end

local function fireRetentionUpdate(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return end
	local loginData = data.LoginData or {}
	local questsData = {
		active = data.Quests and data.Quests.active or {},
		completed = data.Quests and data.Quests.completed or {},
	}
	local achievementsData = {
		earned = data.Achievements and data.Achievements.earned or {},
		points = data.Achievements and data.Achievements.points or 0,
	}
	local playtimeData = {
		totalSeconds = data.Playtime and data.Playtime.totalSeconds or 0,
		claimedMilestones = data.Playtime and data.Playtime.claimedMilestones or {},
	}
	pcall(function() retentionUpdateRE:FireClient(player, loginData, questsData, achievementsData, playtimeData) end)
end

--====================================================================
-- Quest Progress Triggers
--====================================================================
local function trackQuestProgress(player, eventType, amount)
	amount = amount or 1
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return end
	if not data.Quests then
		data.Quests = { active = {}, completed = {} }
	end
	RetentionModule.UpdateQuestProgress(data, eventType, amount)
	fireRetentionUpdate(player)
end

--====================================================================
-- Achievement Checks
--====================================================================
local function checkAchievements(player)
	local data = DataStoreModule.GetPlayerData(player)
	if data then
		fireRetentionUpdate(player)
	end
end

local function awardAchievement(player, achievementId)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return end
	if not data.Achievements then
		data.Achievements = { earned = {}, points = 0 }
	end
	if data.Achievements.earned[achievementId] then return end
	local config = RetentionConfig.Achievements[achievementId]
	if not config then return end
	data.Achievements.earned[achievementId] = true
	data.Achievements.points = (data.Achievements.points or 0) + config.points
	EconomyModule.AddCoins(player, config.points * 10)
	print("[RETENTION] Achievement unlocked:", achievementId, "for", player.Name)
	fireRetentionUpdate(player)
end

--====================================================================
-- Daily Login (called on join and on claim)
--====================================================================
local function processLogin(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return end
	if not data.LoginData then
		data.LoginData = {
			lastLoginDate = "",
			currentDay = 1,
			claimedDays = {},
			totalLogins = 0,
		end
	end
	RetentionModule.CheckAndUpdateLogin(data)
	fireRetentionUpdate(player)

	if data.LoginData.totalLogins >= 7 then
		awardAchievement(player, "loyal_player")
	end
end

--====================================================================
-- Remote Handlers
--====================================================================
claimDailyRF.OnServerInvoke = function(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return { success = false, error = "No data" } end
	if not data.LoginData then
		processLogin(player)
		data = DataStoreModule.GetPlayerData(player)
	end

	RetentionModule.CheckAndUpdateLogin(data)
	local can, dayOrErr = RetentionModule.CanClaimDaily(data)
	if not can then
		return { success = false, error = dayOrErr }
	end
	local claimed, day = RetentionModule.ClaimDailyReward(data)
	if not claimed then
		return { success = false, error = "Claim failed" }
	end

	local rewards = RetentionConfig.GetDayRewards(day)
	applyRewards(player, rewards, "daily_day_" .. day)
	fireRetentionUpdate(player)
	return { success = true, day = day, rewards = rewards }
end

getDailyStatusRF.OnServerInvoke = function(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return {} end
	if not data.LoginData then
		processLogin(player)
		data = DataStoreModule.GetPlayerData(player)
	end
	RetentionModule.CheckAndUpdateLogin(data)
	local can, dayOrErr = RetentionModule.CanClaimDaily(data)
	return {
		lastLoginDate = data.LoginData.lastLoginDate,
		currentDay = data.LoginData.currentDay,
		claimedDays = data.LoginData.claimedDays or {},
		totalLogins = data.LoginData.totalLogins or 0,
		canClaim = can,
	}
end

claimQuestRF.OnServerInvoke = function(player, questId)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return { success = false, error = "No data" } end
	if not data.Quests then
		data.Quests = { active = {}, completed = {} }
	end

	local can, err = RetentionModule.CanClaimQuest(data, questId)
	if not can then
		return { success = false, error = err }
	end
	local ok, rewards = RetentionModule.ClaimQuest(data, questId)
	if not ok then
		return { success = false, error = rewards }
	end
	applyRewards(player, rewards, "quest_" .. questId)
	data.Quests.completed[questId] = true

	local completedCount = 0
	for _ in data.Quests.completed do completedCount += 1 end
	if completedCount >= 1 then
		awardAchievement(player, "first_steps")
	end

	fireRetentionUpdate(player)
	return { success = true, rewards = rewards }
end

getQuestsRF.OnServerInvoke = function(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return { active = {}, completed = {} } end
	if not data.Quests then
		data.Quests = { active = {}, completed = {} }
	end
	local result = {}
	for questId, config in RetentionConfig.Quests do
		local entry = data.Quests.active[questId]
		result[questId] = {
			progress = entry and entry.progress or 0,
			target = config.target,
			claimed = entry and entry.claimed or false,
			completed = data.Quests.completed[questId] or false,
		}
	end
	return result
end

getAchievementsRF.OnServerInvoke = function(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return { earned = {}, points = 0 } end
	if not data.Achievements then
		data.Achievements = { earned = {}, points = 0 }
	end
	return {
		earned = data.Achievements.earned or {},
		points = data.Achievements.points or 0,
	}
end

claimMilestoneRF.OnServerInvoke = function(player, milestoneIndex)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return { success = false, error = "No data" } end
	if not data.Playtime then
		data.Playtime = { totalSeconds = 0, claimedMilestones = {} }
	end

	local can, err = RetentionModule.CanClaimMilestone(data, milestoneIndex)
	if not can then
		return { success = false, error = err }
	end
	local ok, rewards = RetentionModule.ClaimMilestone(data, milestoneIndex)
	if not ok then
		return { success = false, error = rewards }
	end
	applyRewards(player, rewards, "playtime_" .. milestoneIndex)
	fireRetentionUpdate(player)
	return { success = true, rewards = rewards }
end

--====================================================================
-- Playtime Tracking
--====================================================================
RunService.Heartbeat:Connect(function(dt)
	for _, player in Players:GetPlayers() do
		local data = DataStoreModule.GetPlayerData(player)
		if data and data.Playtime then
			data.Playtime.totalSeconds += dt
		end
	end
end)

--====================================================================
-- Quest/Achievement Event Hooks
--====================================================================
local purchaseEggRF = remotes:FindFirstChild("PurchaseEgg")
if purchaseEggRF then
	local origInvoke = purchaseEggRF.OnServerInvoke
	purchaseEggRF.OnServerInvoke = function(player, eggId)
		local result = origInvoke(player, eggId)
		if result and result.success then
			trackQuestProgress(player, "PurchaseEgg")
			local data = DataStoreModule.GetPlayerData(player)
			if data then
				local totalPurchased = 0
				for _, count in data.EggPurchaseCount or {} do
					totalPurchased += count
				end
				if totalPurchased >= 50 then
					awardAchievement(player, "egg_collector")
				end
			end
		end
		return result
	end
end

local completeHatchRF = remotes:FindFirstChild("CompleteHatch")
if completeHatchRF then
	local origHatch = completeHatchRF.OnServerInvoke
	completeHatchRF.OnServerInvoke = function(player, hatchId)
		local result = origHatch(player, hatchId)
		if result and result.success then
			trackQuestProgress(player, "HatchCreature")
			local data = DataStoreModule.GetPlayerData(player)
			if data and data.Creatures then
				local uniqueCount = 0
				local totalHatched = 0
				for _ in data.Creatures do uniqueCount += 1 end
				for _, entry in data.Creatures do
					totalHatched += entry.count
				end
				if uniqueCount >= 15 then
					awardAchievement(player, "creature_master")
				end
				if totalHatched >= 5 then
					awardAchievement(player, "egg_hunter")
				end
				if totalHatched >= 25 then
					awardAchievement(player, "breeder")
				end
			end
		end
		return result
	end
end

local totalCoinsCheck = coroutine.create(function()
	while task.wait(10) do
		for _, player in Players:GetPlayers() do
			local data = DataStoreModule.GetPlayerData(player)
			if data then
				local totalCoins = math.floor(data.TotalCoinsEarned or 0)
				trackQuestProgress(player, "TotalCoins", totalCoins)
				if totalCoins >= 1000000 then
					awardAchievement(player, "millionaire")
				end
			end
		end
	end
end)
coroutine.resume(totalCoinsCheck)

local uniqueCreatureCheck = coroutine.create(function()
	while task.wait(15) do
		for _, player in Players:GetPlayers() do
			local data = DataStoreModule.GetPlayerData(player)
			if data and data.Creatures then
				local creatureCount = 0
				for _ in data.Creatures do creatureCount += 1 end
				trackQuestProgress(player, "CreatureCount", creatureCount)
			end
		end
	end
end)
coroutine.resume(uniqueCreatureCheck)

local ranchPlaceRF = remotes:FindFirstChild("PlaceCreature")
if ranchPlaceRF then
	local origPlace = ranchPlaceRF.OnServerInvoke
	ranchPlaceRF.OnServerInvoke = function(player, creatureId)
		local result = origPlace(player, creatureId)
		if result and result.success then
			trackQuestProgress(player, "PlaceCreature")
			local placed = DataStoreModule.GetPlayerData(player)
			if placed and placed.PlacedCreatures then
				local placedCount = 0
				for _ in placed.PlacedCreatures do placedCount += 1 end
				if placedCount >= 10 then
					awardAchievement(player, "rancher")
				end
			end
		end
		return result
	end
end

--====================================================================
-- Player Join
--====================================================================
Players.PlayerAdded:Connect(function(player)
	player:WaitForChild("PlayerGui")
	task.wait(1)

	local data = DataStoreModule.GetPlayerData(player)
	if not data then return end

	if not data.LoginData then
		data.LoginData = {
			lastLoginDate = "",
			currentDay = 1,
			claimedDays = {},
			totalLogins = 0,
		end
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

	processLogin(player)
	task.wait(0.3)
	fireRetentionUpdate(player)

	print("[RETENTION]", player.Name, "initialized — day", data.LoginData.currentDay, "login #", data.LoginData.totalLogins)
end)

for _, player in Players:GetPlayers() do
	task.spawn(function()
		local data = DataStoreModule.GetPlayerData(player)
		if data then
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
			processLogin(player)
			task.wait(0.3)
			fireRetentionUpdate(player)
		end
	end)
end

print("[RETENTION] RetentionManager ready")

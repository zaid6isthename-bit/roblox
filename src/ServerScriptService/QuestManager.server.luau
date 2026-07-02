--[[
	QuestManager.server.luau
	Phase 5 — Daily Quests & Weekly Challenges
	
	Tracks progress for 3 daily quests and 1 weekly challenge per player.
	Resets daily at midnight UTC, weekly on Monday.
	Rewards: coins, gems, eggs.
]]

print("[QUESTS] QuestManager started")

local Players         = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- ── Remotes ────────────────────────────────────────────────────────────────
local remotes = ReplicatedStorage:WaitForChild("MutantRanchRemotes", 10)
if not remotes then
	warn("[QUESTS] MutantRanchRemotes not found — QuestManager disabled")
	return
end

local function ensureRemote(name, isFunction)
	local r = remotes:FindFirstChild(name)
	if not r then
		r = isFunction and Instance.new("RemoteFunction") or Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotes
	end
	return r
end

local questDataRF      = ensureRemote("GetQuestData",    true)
local claimQuestRF     = ensureRemote("ClaimQuest",      true)
local questProgressRE  = ensureRemote("QuestProgress",   false)

-- ── Quest Definitions ──────────────────────────────────────────────────────
-- Daily pool — 3 are chosen per day
local DAILY_POOL = {
	{
		id = "hatch_3",
		name = "Hatch 3 Eggs",
		description = "Hatch any 3 eggs today",
		goal = 3,
		stat = "eggsHatched",
		reward = { coins = 200 },
		rewardText = "🪙 200 Coins",
	},
	{
		id = "feed_5",
		name = "Feed 5 Creatures",
		description = "Feed any 5 of your creatures",
		goal = 5,
		stat = "creaturesFeд",
		reward = { gems = 1 },
		rewardText = "💎 1 Gem",
	},
	{
		id = "earn_1000",
		name = "Earn 1,000 Coins",
		description = "Earn at least 1,000 coins today",
		goal = 1000,
		stat = "coinsEarned",
		reward = { egg = "uncommon" },
		rewardText = "🥚 Uncommon Egg",
	},
	{
		id = "pet_10",
		name = "Pet 10 Creatures",
		description = "Pet 10 creatures on your ranch",
		goal = 10,
		stat = "creaturesPetted",
		reward = { coins = 100 },
		rewardText = "🪙 100 Coins",
	},
	{
		id = "place_creature",
		name = "Place a Creature",
		description = "Place any creature on your ranch",
		goal = 1,
		stat = "creaturesPlaced",
		reward = { coins = 50 },
		rewardText = "🪙 50 Coins",
	},
}

local WEEKLY_QUEST = {
	id = "weekly_100_creatures",
	name = "Ranch Century",
	description = "Reach 100 total creatures owned across all rarity tiers",
	goal = 100,
	stat = "totalCreaturesOwned",
	reward = { egg = "legendary" },
	rewardText = "🥚 Legendary Egg",
}

-- ── Player Quest State ─────────────────────────────────────────────────────
-- { [userId] = { dailyQuests = {...}, weeklyQuest = {...}, lastReset = timestamp } }
local playerQuests = {}

local function todayUTC()
	-- Returns YYYYMMDD string as day key
	local t = os.date("!*t")
	return string.format("%04d%02d%02d", t.year, t.month, t.day)
end

local function thisWeekKey()
	local t = os.date("!*t")
	-- ISO week: simpler version using day of year ÷ 7
	return string.format("%04d_w%02d", t.year, math.floor(t.yday / 7))
end

local function pickDailyQuests()
	-- Deterministic shuffle based on today's date seed
	local seed = tonumber(todayUTC()) or 20260101
	math.randomseed(seed)
	local pool = {}
	for _, q in DAILY_POOL do table.insert(pool, q) end

	-- Fisher-Yates shuffle
	for i = #pool, 2, -1 do
		local j = math.random(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end

	-- Return first 3
	return { pool[1], pool[2], pool[3] }
end

local function initPlayerQuests(player)
	local uid = player.UserId
	local today = todayUTC()
	local weekKey = thisWeekKey()

	if not playerQuests[uid] then
		playerQuests[uid] = {}
	end

	local state = playerQuests[uid]

	-- Reset daily if it's a new day
	if state.dayKey ~= today then
		state.dayKey = today
		local chosen = pickDailyQuests()
		state.dailyQuests = {}
		for _, quest in chosen do
			table.insert(state.dailyQuests, {
				def     = quest,
				progress = 0,
				claimed = false,
			})
		end
	end

	-- Reset weekly if it's a new week
	if state.weekKey ~= weekKey then
		state.weekKey = weekKey
		state.weeklyQuest = {
			def      = WEEKLY_QUEST,
			progress = 0,
			claimed  = false,
		}
	end

	state.dailyQuests  = state.dailyQuests  or {}
	state.weeklyQuest  = state.weeklyQuest  or { def=WEEKLY_QUEST, progress=0, claimed=false }
end

-- ── Remote: Get quest data ─────────────────────────────────────────────────
questDataRF.OnServerInvoke = function(player)
	initPlayerQuests(player)
	local state = playerQuests[player.UserId]
	return {
		daily  = state.dailyQuests,
		weekly = state.weeklyQuest,
	}
end

-- ── Remote: Claim quest reward ─────────────────────────────────────────────
claimQuestRF.OnServerInvoke = function(player, questType, questIndex)
	initPlayerQuests(player)
	local state = playerQuests[player.UserId]

	local questEntry
	if questType == "daily" then
		questEntry = state.dailyQuests[questIndex]
	elseif questType == "weekly" then
		questEntry = state.weeklyQuest
	end

	if not questEntry then
		return { success = false, error = "Quest not found" }
	end
	if questEntry.claimed then
		return { success = false, error = "Already claimed" }
	end
	if questEntry.progress < questEntry.def.goal then
		return { success = false, error = "Quest not complete" }
	end

	questEntry.claimed = true

	-- Grant reward (simplified: would call EconomyModule in production)
	local reward = questEntry.def.reward
	print("[QUESTS]", player.Name, "claimed quest:", questEntry.def.name, "| reward:", questEntry.def.rewardText)

	return { success = true, reward = reward, rewardText = questEntry.def.rewardText }
end

-- ── Progress Event: Update a player's quest stat ──────────────────────────
local function updateQuestProgress(player, statName, amount)
	initPlayerQuests(player)
	local state = playerQuests[player.UserId]
	local updated = {}

	for i, entry in state.dailyQuests do
		if entry.def.stat == statName and not entry.claimed then
			entry.progress = math.min(entry.def.goal, entry.progress + amount)
			if entry.progress >= entry.def.goal then
				table.insert(updated, { type = "daily", index = i, name = entry.def.name })
			end
		end
	end

	if state.weeklyQuest.def.stat == statName and not state.weeklyQuest.claimed then
		state.weeklyQuest.progress = math.min(state.weeklyQuest.def.goal, state.weeklyQuest.progress + amount)
		if state.weeklyQuest.progress >= state.weeklyQuest.def.goal then
			table.insert(updated, { type = "weekly", name = state.weeklyQuest.def.name })
		end
	end

	-- Broadcast progress update to client
	if #updated > 0 then
		pcall(function() questProgressRE:FireClient(player, updated) end)
	end
end

-- ── Expose updater globally for other managers ────────────────────────────
_G.QuestManager_Update = updateQuestProgress

-- ── Player lifecycle ───────────────────────────────────────────────────────
Players.PlayerAdded:Connect(function(player)
	task.wait(2)
	initPlayerQuests(player)
	print("[QUESTS] Quests initialised for", player.Name)
end)

Players.PlayerRemoving:Connect(function(player)
	-- In production: save to DataStore
	playerQuests[player.UserId] = nil
end)

-- Handle existing players
for _, player in Players:GetPlayers() do
	task.spawn(function()
		task.wait(2)
		initPlayerQuests(player)
	end)
end

print("[QUESTS] QuestManager ready")

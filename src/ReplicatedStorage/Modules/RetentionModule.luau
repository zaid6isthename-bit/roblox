local RetentionConfig = require(script.Parent.Parent.Config.RetentionConfig)

local RetentionModule = {}

function RetentionModule.CheckAndUpdateLogin(data)
	local today = os.date("%Y-%m-%d", os.time())
	if data.LoginData.lastLoginDate == today then
		return data.LoginData
	end

	local yesterday = os.date("%Y-%m-%d", os.time() - 86400)
	if data.LoginData.lastLoginDate == yesterday then
		data.LoginData.currentDay += 1
		if data.LoginData.currentDay > 7 then
			data.LoginData.currentDay = 1
		end
	elseif data.LoginData.lastLoginDate ~= today then
		data.LoginData.currentDay = 1
	end

	data.LoginData.lastLoginDate = today
	data.LoginData.totalLogins += 1
	return data.LoginData
end

function RetentionModule.CanClaimDaily(data)
	local today = os.date("%Y-%m-%d", os.time())
	if data.LoginData.lastLoginDate ~= today then
		return false, "Login first to claim"
	end
	if data.LoginData.claimedDays[data.LoginData.currentDay] then
		return false, "Already claimed today"
	end
	return true, data.LoginData.currentDay
end

function RetentionModule.ClaimDailyReward(data)
	local can, day = RetentionModule.CanClaimDaily(data)
	if not can then return false, day end
	data.LoginData.claimedDays[day] = true
	return true, day
end

function RetentionModule.HasQuest(data, questId)
	local config = RetentionConfig.Quests[questId]
	if not config then return false end
	if data.Quests.completed[questId] then return true end
	return false
end

function RetentionModule.GetQuestProgress(data, questId)
	local config = RetentionConfig.Quests[questId]
	if not config then return nil end
	local entry = data.Quests.active[questId]
	if not entry then
		return {
			progress = 0,
			target = config.target,
			claimed = false,
		}
	end
	return entry
end

function RetentionModule.UpdateQuestProgress(data, eventType, amount)
	for questId, config in RetentionConfig.Quests do
		if data.Quests.completed[questId] then continue end
		if config.event ~= eventType then continue end
		if not data.Quests.active[questId] then
			data.Quests.active[questId] = { progress = 0, target = config.target, claimed = false }
		end
		local entry = data.Quests.active[questId]
		entry.progress = math.min(entry.progress + amount, entry.target)
	end
end

function RetentionModule.CanClaimQuest(data, questId)
	local config = RetentionConfig.Quests[questId]
	if not config then return false, "Unknown quest" end
	if data.Quests.completed[questId] then return false, "Already completed" end
	local entry = data.Quests.active[questId]
	if not entry then return false, "Quest not started" end
	if entry.claimed then return false, "Already claimed" end
	if entry.progress < entry.target then return false, "Not yet complete" end
	return true
end

function RetentionModule.ClaimQuest(data, questId)
	local can, err = RetentionModule.CanClaimQuest(data, questId)
	if not can then return false, err end
	data.Quests.active[questId].claimed = true
	local config = RetentionConfig.Quests[questId]
	return true, config.rewards
end

function RetentionModule.CheckAchievementEarned(data, achievementId)
	local config = RetentionConfig.Achievements[achievementId]
	if not config then return false end
	if data.Achievements.earned[achievementId] then return true end
	return false
end

function RetentionModule.GetPlaytimeMilestone(milestoneIndex)
	return RetentionConfig.PlaytimeMilestones[milestoneIndex]
end

function RetentionModule.CanClaimMilestone(data, milestoneIndex)
	local milestone = RetentionConfig.PlaytimeMilestones[milestoneIndex]
	if not milestone then return false, "Unknown milestone" end
	if data.Playtime.claimedMilestones[milestoneIndex] then
		return false, "Already claimed"
	end
	if data.Playtime.totalSeconds < milestone.minutes * 60 then
		return false, "Not enough playtime"
	end
	return true
end

function RetentionModule.ClaimMilestone(data, milestoneIndex)
	local can, err = RetentionModule.CanClaimMilestone(data, milestoneIndex)
	if not can then return false, err end
	data.Playtime.claimedMilestones[milestoneIndex] = true
	local milestone = RetentionConfig.PlaytimeMilestones[milestoneIndex]
	return true, milestone.rewards
end

return RetentionModule

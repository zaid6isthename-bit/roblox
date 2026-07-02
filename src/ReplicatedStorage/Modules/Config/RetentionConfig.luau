local RetentionConfig = {}

RetentionConfig.DailyRewards = {
	{ day = 1, rewards = { { type = "coins", amount = 100 } }, label = "Day 1" },
	{ day = 2, rewards = { { type = "coins", amount = 200 }, { type = "egg", eggId = "basic_egg" } }, label = "Day 2" },
	{ day = 3, rewards = { { type = "coins", amount = 300 } }, label = "Day 3" },
	{ day = 4, rewards = { { type = "coins", amount = 400 }, { type = "egg", eggId = "uncommon_egg" } }, label = "Day 4" },
	{ day = 5, rewards = { { type = "coins", amount = 500 } }, label = "Day 5" },
	{ day = 6, rewards = { { type = "coins", amount = 750 } }, label = "Day 6" },
	{ day = 7, rewards = { { type = "coins", amount = 1000 }, { type = "egg", eggId = "rare_egg" } }, label = "Day 7" },
}

RetentionConfig.Quests = {
	first_purchase = {
		name = "First Purchase",
		description = "Buy your first egg from the shop",
		target = 1,
		event = "PurchaseEgg",
		rewards = { { type = "coins", amount = 100 } },
	},
	first_hatch = {
		name = "First Hatch",
		description = "Hatch your first creature",
		target = 1,
		event = "HatchCreature",
		rewards = { { type = "coins", amount = 200 } },
	},
	creature_collector = {
		name = "Creature Collector",
		description = "Own 3 creatures in your inventory",
		target = 3,
		event = "CreatureCount",
		rewards = { { type = "egg", eggId = "uncommon_egg" } },
	},
	coin_collector = {
		name = "Coin Collector",
		description = "Earn 500 coins total",
		target = 500,
		event = "TotalCoins",
		rewards = { { type = "coins", amount = 300 } },
	},
	ranch_hand = {
		name = "Ranch Hand",
		description = "Place 2 creatures on your ranch",
		target = 2,
		event = "PlaceCreature",
		rewards = { { type = "egg", eggId = "basic_egg" } },
	},
	making_progress = {
		name = "Making Progress",
		description = "Earn 1000 total coins",
		target = 1000,
		event = "TotalCoins",
		rewards = { { type = "coins", amount = 500 } },
	},
}

RetentionConfig.Achievements = {
	first_steps = {
		name = "First Steps",
		description = "Complete your first quest",
		icon = "1",
		points = 50,
	},
	egg_hunter = {
		name = "Egg Hunter",
		description = "Hatch 5 creatures",
		icon = "5",
		points = 50,
	},
	breeder = {
		name = "Breeder",
		description = "Hatch 25 creatures",
		icon = "25",
		points = 100,
	},
	millionaire = {
		name = "Millionaire",
		description = "Earn 1,000,000 total coins",
		icon = "1M",
		points = 200,
	},
	rancher = {
		name = "Rancher",
		description = "Place 10 creatures on your ranch",
		icon = "10",
		points = 100,
	},
	loyal_player = {
		name = "Loyal Player",
		description = "Login for 7 days total",
		icon = "7",
		points = 100,
	},
	egg_collector = {
		name = "Egg Collector",
		description = "Buy 50 eggs total",
		icon = "50",
		points = 100,
	},
	creature_master = {
		name = "Creature Master",
		description = "Own 15 unique creatures",
		icon = "15",
		points = 200,
	},
}

RetentionConfig.PlaytimeMilestones = {
	{ minutes = 10, label = "10 min", rewards = { { type = "coins", amount = 100 } } },
	{ minutes = 30, label = "30 min", rewards = { { type = "coins", amount = 200 }, { type = "egg", eggId = "basic_egg" } } },
	{ minutes = 60, label = "1 hour", rewards = { { type = "coins", amount = 500 } } },
	{ minutes = 120, label = "2 hours", rewards = { { type = "coins", amount = 1000 }, { type = "egg", eggId = "uncommon_egg" } } },
	{ minutes = 300, label = "5 hours", rewards = { { type = "coins", amount = 2500 } } },
	{ minutes = 600, label = "10 hours", rewards = { { type = "coins", amount = 5000 }, { type = "egg", eggId = "rare_egg" } } },
	{ minutes = 1440, label = "24 hours", rewards = { { type = "coins", amount = 10000 } } },
	{ minutes = 3000, label = "50 hours", rewards = { { type = "coins", amount = 25000 }, { type = "egg", eggId = "epic_egg" } } },
}

function RetentionConfig.GetDayLabel(day)
	for _, entry in RetentionConfig.DailyRewards do
		if entry.day == day then
			return entry.label
		end
	end
	return "Day " .. day
end

function RetentionConfig.GetDayRewards(day)
	for _, entry in RetentionConfig.DailyRewards do
		if entry.day == day then
			return entry.rewards
		end
	end
	return {}
end

return RetentionConfig

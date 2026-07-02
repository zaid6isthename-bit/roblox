local EventConfig = {}

EventConfig.EventTemplates = {
	double_coins = {
		name = "Double Coins",
		description = "All creatures earn 2x coins!",
		incomeMultiplier = 2.0,
		mutationMultiplier = 1.0,
		hatchSpeedMultiplier = 1.0,
		icon = "2x",
		durationHours = 24,
		color = Color3.fromRGB(255, 220, 60),
	},
	lucky_mutation = {
		name = "Lucky Mutation",
		description = "Mutation chances are doubled!",
		incomeMultiplier = 1.0,
		mutationMultiplier = 2.0,
		hatchSpeedMultiplier = 1.0,
		icon = "✦",
		durationHours = 48,
		color = Color3.fromRGB(180, 80, 255),
	},
	speed_hatch = {
		name = "Speed Hatch",
		description = "Eggs hatch 50% faster!",
		incomeMultiplier = 1.0,
		mutationMultiplier = 1.0,
		hatchSpeedMultiplier = 0.5,
		icon = "⚡",
		durationHours = 12,
		color = Color3.fromRGB(60, 200, 255),
	},
}

EventConfig.EventCreatures = {
	spooky_bat = {
		name = "Spooky Bat",
		rarity = "Rare",
		baseIncome = 12,
		description = "A ghostly bat that appears during special events.",
		icon = "rbxassetid://0",
	},
	festive_fawn = {
		name = "Festive Fawn",
		rarity = "Epic",
		baseIncome = 30,
		description = "A joyous creature that spreads celebration.",
		icon = "rbxassetid://0",
	},
}

EventConfig.EventEggs = {
	mystery_event_egg = {
		name = "Mystery Event Egg",
		description = "Contains a random event creature!",
		cost = 5000,
		hatchTime = 120,
		possibleCreatures = { "spooky_bat", "festive_fawn" },
		icon = "rbxassetid://0",
	},
}

return EventConfig

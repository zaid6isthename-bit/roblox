local CreatureConfig = {}

CreatureConfig.Creatures = {
	basic_slime = {
		name = "Basic Slime",
		description = "A wobbly blob of goo. It jiggles happily as it produces coins.",
		rarity = "Common",
		baseIncome = 1,
		icon = "rbxassetid://0",
	},
	horned_toad = {
		name = "Horned Toad",
		description = "A bumpy little creature with tiny horns. Surprisingly productive.",
		rarity = "Common",
		baseIncome = 1.2,
		icon = "rbxassetid://0",
	},
	fire_fox = {
		name = "Fire Fox",
		description = "A sleek fox with ember-lit fur. Its tail smolders with untapped energy.",
		rarity = "Uncommon",
		baseIncome = 3,
		icon = "rbxassetid://0",
	},
	crystal_beetle = {
		name = "Crystal Beetle",
		description = "A glittering insect with a gemstone shell. It chitters rhythmically as it works.",
		rarity = "Uncommon",
		baseIncome = 3.5,
		icon = "rbxassetid://0",
	},
	shadow_bat = {
		name = "Shadow Bat",
		description = "A bat that flickers in and out of sight. Its echolocation finds hidden coins.",
		rarity = "Rare",
		baseIncome = 8,
		icon = "rbxassetid://0",
	},
	thunder_wolf = {
		name = "Thunder Wolf",
		description = "A wolf crackling with static electricity. Each pawstep sparks with potential.",
		rarity = "Rare",
		baseIncome = 10,
		icon = "rbxassetid://0",
	},
	frost_dragon = {
		name = "Frost Dragon",
		description = "A miniature dragon with icy scales. Its breath freezes time, maximizing coin output.",
		rarity = "Epic",
		baseIncome = 25,
		icon = "rbxassetid://0",
	},
	void_serpent = {
		name = "Void Serpent",
		description = "A serpent that exists between dimensions. It pulls coins from alternate realities.",
		rarity = "Legendary",
		baseIncome = 60,
		icon = "rbxassetid://0",
	},
	magma_golem = {
		name = "Magma Golem",
		description = "A lumbering giant of molten rock. Its steps forge new coins.",
		rarity = "Rare",
		baseIncome = 15,
		icon = "rbxassetid://0",
	},
	crystal_phoenix = {
		name = "Crystal Phoenix",
		description = "A bird of prismatic glass that rises from its own shattered remains.",
		rarity = "Epic",
		baseIncome = 45,
		icon = "rbxassetid://0",
	},
	galactic_whale = {
		name = "Galactic Whale",
		description = "A massive creature swimming through the cosmos, dropping star-coins.",
		rarity = "Legendary",
		baseIncome = 100,
		icon = "rbxassetid://0",
	},
	-- Event creatures
	spooky_bat = {
		name = "Spooky Bat",
		description = "A ghostly bat that appears during special events.",
		rarity = "Rare",
		baseIncome = 12,
		icon = "rbxassetid://0",
	},
	festive_fawn = {
		name = "Festive Fawn",
		description = "A joyous creature that spreads celebration.",
		rarity = "Epic",
		baseIncome = 30,
		icon = "rbxassetid://0",
	},
}

CreatureConfig.Rarities = {
	Common = {
		color = Color3.fromRGB(180, 180, 180),
		displayName = "Common",
	},
	Uncommon = {
		color = Color3.fromRGB(60, 200, 80),
		displayName = "Uncommon",
	},
	Rare = {
		color = Color3.fromRGB(60, 130, 255),
		displayName = "Rare",
	},
	Epic = {
		color = Color3.fromRGB(180, 60, 255),
		displayName = "Epic",
	},
	Legendary = {
		color = Color3.fromRGB(255, 180, 30),
		displayName = "Legendary",
	},
}

CreatureConfig.RarityOrder = {
	"Common",
	"Uncommon",
	"Rare",
	"Epic",
	"Legendary",
}

CreatureConfig.Eggs = {
	basic_egg = {
		name = "Basic Egg",
		description = "A plain egg with a slight wobble. Common creatures inside.",
		cost = 100,
		hatchTime = 30,
		possibleCreatures = { "basic_slime", "horned_toad" },
		icon = "rbxassetid://0",
	},
	uncommon_egg = {
		name = "Uncommon Egg",
		description = "A vibrant egg that pulses with warmth. Uncommon creatures inside.",
		cost = 500,
		hatchTime = 60,
		possibleCreatures = { "fire_fox", "crystal_beetle" },
		icon = "rbxassetid://0",
	},
	rare_egg = {
		name = "Rare Egg",
		description = "A dark egg crackling with energy. Rare creatures inside.",
		cost = 2500,
		hatchTime = 120,
		possibleCreatures = { "shadow_bat", "thunder_wolf", "magma_golem" },
		icon = "rbxassetid://0",
	},
	epic_egg = {
		name = "Epic Egg",
		description = "A shimmering egg radiating frost. An epic creature awaits.",
		cost = 12000,
		hatchTime = 300,
		possibleCreatures = { "frost_dragon", "crystal_phoenix" },
		icon = "rbxassetid://0",
	},
	legendary_egg = {
		name = "Legendary Egg",
		description = "A swirling egg of pure darkness. Legends speak of what lies within.",
		cost = 50000,
		hatchTime = 600,
		possibleCreatures = { "void_serpent", "galactic_whale" },
		icon = "rbxassetid://0",
	},
	cosmic_egg = {
		name = "Cosmic Egg",
		description = "An egg that shimmers with the light of distant stars. Exotic creatures inside.",
		cost = 250000,
		hatchTime = 1800,
		possibleCreatures = { "frost_dragon", "void_serpent", "crystal_phoenix", "galactic_whale" },
		icon = "rbxassetid://0",
	},
	nebula_egg = {
		name = "Nebula Egg",
		description = "A swirling vortex of color made manifest. Contains beings of pure energy.",
		cost = 1000000,
		hatchTime = 3600,
		possibleCreatures = { "void_serpent", "galactic_whale" },
		icon = "rbxassetid://0",
	},
	singularity_egg = {
		name = "Singularity Egg",
		description = "An egg of impossible density. What emerges will bend reality itself.",
		cost = 5000000,
		hatchTime = 7200,
		possibleCreatures = { "void_serpent", "galactic_whale" },
		icon = "rbxassetid://0",
	},
}

CreatureConfig.Economy = {
	baseCost = 100,
	costGrowth = 1.15,
	incomeGrowth = 1.2,
	tickRate = 1,
	offlineCap = 28800,
	startingCoins = 500,
}

CreatureConfig.Slots = {
	startingSlots = 20,
	slotsPerUpgrade = 5,
}

return CreatureConfig

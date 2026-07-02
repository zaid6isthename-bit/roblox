local RanchConfig = {}

RanchConfig.SpawnPosition = Vector3.new(0, 3, -28)
RanchConfig.SpawnSize = Vector3.new(10, 1, 10)

RanchConfig.PlotPositions = {
	Vector3.new(-16, 3, -12),
	Vector3.new(-16, 3, -2),
	Vector3.new(-16, 3, 8),
	Vector3.new(-6, 3, -12),
	Vector3.new(-6, 3, -2),
	Vector3.new(-6, 3, 8),
	Vector3.new(4, 3, -12),
	Vector3.new(4, 3, -2),
}

RanchConfig.PlotSize = Vector3.new(8, 0.5, 8)
RanchConfig.CenterPath = {
	start = Vector3.new(0, 2.5, -16),
	size = Vector3.new(28, 0.5, 4),
}

RanchConfig.EggShopPosition = Vector3.new(18, 3, -7)
RanchConfig.HatchStationPosition = Vector3.new(18, 3, 3)
RanchConfig.TradingAreaPosition = Vector3.new(-16, 3, 18)

RanchConfig.MaxPlacedCreatures = 20
RanchConfig.MoveInterval = 3
RanchConfig.IncomePopupInterval = 5
RanchConfig.WanderRange = 3

RanchConfig.CreatureColors = {
	basic_slime = { body = Color3.fromRGB(60, 220, 80), eyes = Color3.fromRGB(255, 255, 255) },
	horned_toad = { body = Color3.fromRGB(100, 180, 70), eyes = Color3.fromRGB(255, 200, 100) },
	fire_fox = { body = Color3.fromRGB(255, 120, 30), accent = Color3.fromRGB(255, 60, 10) },
	crystal_beetle = { body = Color3.fromRGB(130, 200, 255), accent = Color3.fromRGB(200, 100, 255) },
	shadow_bat = { body = Color3.fromRGB(40, 40, 50), accent = Color3.fromRGB(80, 80, 100) },
	thunder_wolf = { body = Color3.fromRGB(100, 140, 255), accent = Color3.fromRGB(255, 220, 60) },
	frost_dragon = { body = Color3.fromRGB(150, 220, 255), accent = Color3.fromRGB(80, 180, 255) },
	void_serpent = { body = Color3.fromRGB(30, 10, 60), accent = Color3.fromRGB(100, 40, 180) },
	spooky_bat = { body = Color3.fromRGB(60, 20, 80), accent = Color3.fromRGB(220, 120, 40) },
	festive_fawn = { body = Color3.fromRGB(200, 80, 60), accent = Color3.fromRGB(255, 200, 60) },
}

RanchConfig.EggShopTiers = {
	{ eggId = "basic_egg", label = "Basic Egg" },
	{ eggId = "uncommon_egg", label = "Uncommon" },
	{ eggId = "rare_egg", label = "Rare Egg" },
	{ eggId = "epic_egg", label = "Epic Egg" },
	{ eggId = "legendary_egg", label = "Legendary" },
	{ eggId = "cosmic_egg", label = "Cosmic Egg", rebirthRequired = true },
	{ eggId = "nebula_egg", label = "Nebula Egg", rebirthRequired = true },
	{ eggId = "singularity_egg", label = "Singularity Egg", rebirthRequired = true },
}

return RanchConfig

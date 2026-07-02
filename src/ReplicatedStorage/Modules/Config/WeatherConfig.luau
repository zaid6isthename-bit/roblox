local WeatherConfig = {}

WeatherConfig.WeatherTypes = {
	clear = {
		name = "Clear",
		incomeMultiplier = 1.0,
		mutationMultiplier = 1.0,
		hatchSpeedMultiplier = 1.0,
		icon = "☀",
		durationMin = 300,
		durationMax = 600,
		color = Color3.fromRGB(255, 255, 200),
	},
	rainy = {
		name = "Rainy",
		incomeMultiplier = 1.2,
		mutationMultiplier = 1.0,
		hatchSpeedMultiplier = 1.0,
		icon = "🌧",
		durationMin = 240,
		durationMax = 480,
		color = Color3.fromRGB(100, 140, 200),
	},
	storm = {
		name = "Storm",
		incomeMultiplier = 1.5,
		mutationMultiplier = 1.0,
		hatchSpeedMultiplier = 0.8,
		icon = "⛈",
		durationMin = 180,
		durationMax = 360,
		color = Color3.fromRGB(80, 80, 120),
	},
	solar_flare = {
		name = "Solar Flare",
		incomeMultiplier = 1.0,
		mutationMultiplier = 1.25,
		hatchSpeedMultiplier = 1.0,
		icon = "☀",
		durationMin = 180,
		durationMax = 300,
		color = Color3.fromRGB(255, 200, 60),
	},
	lunar_eclipse = {
		name = "Lunar Eclipse",
		incomeMultiplier = 0.75,
		mutationMultiplier = 1.5,
		hatchSpeedMultiplier = 1.0,
		icon = "🌙",
		durationMin = 120,
		durationMax = 240,
		color = Color3.fromRGB(80, 60, 140),
	},
	meteor_shower = {
		name = "Meteor Shower",
		incomeMultiplier = 2.0,
		mutationMultiplier = 1.0,
		hatchSpeedMultiplier = 1.0,
		icon = "🌠",
		durationMin = 60,
		durationMax = 120,
		color = Color3.fromRGB(255, 100, 100),
	},
	aurora_borealis = {
		name = "Aurora Borealis",
		incomeMultiplier = 1.25,
		mutationMultiplier = 2.0,
		hatchSpeedMultiplier = 1.0,
		icon = "🌌",
		durationMin = 180,
		durationMax = 300,
		color = Color3.fromRGB(100, 255, 200),
	},
}

WeatherConfig.TransitionDuration = 30

WeatherConfig.RotationWeights = {
	clear = 35,
	rainy = 25,
	storm = 15,
	solar_flare = 15,
	lunar_eclipse = 10,
	meteor_shower = 5,
	aurora_borealis = 5,
}

function WeatherConfig.RollWeather()
	local totalWeight = 0
	for _, w in WeatherConfig.RotationWeights do totalWeight += w end
	local roll = math.random(1, totalWeight)
	local cumulative = 0
	for id, weight in WeatherConfig.RotationWeights do
		cumulative += weight
		if roll <= cumulative then return id end
	end
	return "clear"
end

function WeatherConfig.GetDuration(weatherId)
	local wt = WeatherConfig.WeatherTypes[weatherId]
	if not wt then return 300 end
	return math.random(wt.durationMin, wt.durationMax)
end

return WeatherConfig

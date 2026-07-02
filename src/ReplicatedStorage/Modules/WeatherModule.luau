local WeatherConfig = require(script.Parent.Parent.Config.WeatherConfig)

local WeatherModule = {}

function WeatherModule.GetIncomeMultiplier(weatherId)
	local wt = WeatherConfig.WeatherTypes[weatherId]
	if not wt then return 1.0 end
	return wt.incomeMultiplier
end

function WeatherModule.GetMutationMultiplier(weatherId)
	local wt = WeatherConfig.WeatherTypes[weatherId]
	if not wt then return 1.0 end
	return wt.mutationMultiplier
end

function WeatherModule.GetHatchSpeedMultiplier(weatherId)
	local wt = WeatherConfig.WeatherTypes[weatherId]
	if not wt then return 1.0 end
	return wt.hatchSpeedMultiplier
end

function WeatherModule.GetDisplayData(weatherId)
	if not weatherId then
		return { name = "Clear", icon = "☀", color = Color3.fromRGB(255, 255, 200) }
	end
	local wt = WeatherConfig.WeatherTypes[weatherId]
	if not wt then
		return { name = "Clear", icon = "☀", color = Color3.fromRGB(255, 255, 200) }
	end
	return { name = wt.name, icon = wt.icon, color = wt.color }
end

return WeatherModule

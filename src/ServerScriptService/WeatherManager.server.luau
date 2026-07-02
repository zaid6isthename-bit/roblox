print("[WEATHER] WeatherManager started")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local function safeRequire(path)
	local ok, mod = pcall(function() return require(path) end)
	if not ok then
		warn("[BOOT] WeatherManager: require failed:", path, mod)
		return nil
	end
	return mod
end

local WeatherConfig = safeRequire(ReplicatedStorage.Config.WeatherConfig)
local WeatherModule = safeRequire(ReplicatedStorage.Modules.WeatherModule)
local MutationModule = safeRequire(ReplicatedStorage.Modules.MutationModule)

if not WeatherConfig or not WeatherModule then
	warn("[BOOT] WeatherManager: critical modules missing — disabling WeatherManager")
	return
end

local remotes = ReplicatedStorage:FindFirstChild("MutantRanchRemotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "MutantRanchRemotes"
	remotes.Parent = ReplicatedStorage
	print("[BOOT] MutantRanchRemotes auto-created by WeatherManager")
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

local weatherUpdateRE = ensureRemote("WeatherUpdate", false)

local currentWeather = "clear"
local weatherTimer = 0
local weatherDuration = WeatherConfig.GetDuration(currentWeather)

local function broadcastWeather()
	local display = WeatherModule.GetDisplayData(currentWeather)
	pcall(function() weatherUpdateRE:FireAllClients(currentWeather, display.name, display.icon, tostring(display.color)) end)
	print("[WEATHER] Broadcast:", currentWeather)
end

local function rollNextWeather()
	local weights = {}
	for id, weight in WeatherConfig.RotationWeights do
		if id ~= currentWeather then
			table.insert(weights, { id = id, weight = weight })
		end
	end

	local totalWeight = 0
	for _, entry in weights do totalWeight += entry.weight end
	local roll = math.random(1, totalWeight)
	local cumulative = 0
	for _, entry in weights do
		cumulative += entry.weight
		if roll <= cumulative then
			currentWeather = entry.id
			break
		end
	end

	weatherDuration = WeatherConfig.GetDuration(currentWeather)
	weatherTimer = 0
	broadcastWeather()
	print("[WEATHER] New weather:", currentWeather, "for", weatherDuration, "seconds")
end

function WeatherManager_GetCurrentWeather()
	return currentWeather
end

function WeatherManager_GetIncomeMultiplier()
	return WeatherModule.GetIncomeMultiplier(currentWeather)
end

function WeatherManager_GetMutationMultiplier()
	return WeatherModule.GetMutationMultiplier(currentWeather)
end

function WeatherManager_GetHatchSpeedMultiplier()
	return WeatherModule.GetHatchSpeedMultiplier(currentWeather)
end

broadcastWeather()

while true do
	task.wait(1)
	weatherTimer += 1
	if weatherTimer >= weatherDuration then
		rollNextWeather()
	end
end

print("[EVENT] EventManager started")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local function safeRequire(path)
	local ok, mod = pcall(function() return require(path) end)
	if not ok then
		warn("[BOOT] EventManager: require failed:", path, mod)
		return nil
	end
	return mod
end

local EventConfig = safeRequire(ReplicatedStorage.Config.EventConfig)
local EventModule = safeRequire(ReplicatedStorage.Modules.EventModule)
local DataStoreModule = safeRequire(ReplicatedStorage.Modules.DataStoreModule)
local EconomyModule = safeRequire(ReplicatedStorage.Modules.EconomyModule)
local InventoryModule = safeRequire(ReplicatedStorage.Modules.InventoryModule)

if not EventConfig or not EventModule then
	warn("[BOOT] EventManager: critical modules missing — disabling EventManager")
	return
end

local remotes = ReplicatedStorage:FindFirstChild("MutantRanchRemotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "MutantRanchRemotes"
	remotes.Parent = ReplicatedStorage
	print("[BOOT] MutantRanchRemotes auto-created by EventManager")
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

local eventUpdateRE = ensureRemote("EventUpdate", false)

local activeEvent = nil
local eventEndTime = 0
local previousEvents = {}

local function broadcastEvent()
	local display = nil
	if activeEvent then
		display = EventModule.GetDisplayData(activeEvent)
	end
	pcall(function() eventUpdateRE:FireAllClients(activeEvent, display) end)
	print("[EVENT] Broadcast:", activeEvent or "none")
end

function EventManager_StartEvent(eventId, durationHours)
	if activeEvent then
		warn("[EVENT] Cannot start", eventId, "- event already active:", activeEvent)
		return false
	end

	local tmpl = EventConfig.EventTemplates[eventId]
	if not tmpl then
		warn("[EVENT] Unknown event template:", eventId)
		return false
	end

	activeEvent = eventId
	eventEndTime = os.time() + (durationHours or tmpl.durationHours) * 3600
	broadcastEvent()
	print("[EVENT] Started:", eventId, "ends at", os.date("!%c", eventEndTime))
	return true
end

function EventManager_StopEvent()
	if not activeEvent then return end
	print("[EVENT] Ended:", activeEvent)
	table.insert(previousEvents, { id = activeEvent, endedAt = os.time() })
	activeEvent = nil
	eventEndTime = 0
	broadcastEvent()
end

function EventManager_GetActiveEvent()
	return activeEvent
end

function EventManager_GetIncomeMultiplier()
	return EventModule.GetIncomeMultiplier(activeEvent)
end

function EventManager_GetMutationMultiplier()
	return EventModule.GetMutationMultiplier(activeEvent)
end

function EventManager_GetHatchSpeedMultiplier()
	return EventModule.GetHatchSpeedMultiplier(activeEvent)
end

while true do
	task.wait(30)
	if activeEvent and os.time() >= eventEndTime then
		EventManager_StopEvent()
	end
end

local function grantEventParticipationReward(player)
	local data = DataStoreModule.GetPlayerData(player)
	if not data then return end
	if not data.EventParticipation then
		data.EventParticipation = {}
	end
	if not data.EventParticipation[activeEvent] then
		data.EventParticipation[activeEvent] = {
			count = 0,
			rewardsClaimed = {},
		}
	end
end

print("[EVENT] EventManager ready")

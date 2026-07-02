--[[
	LiveEventManager.server.luau
	Phase 5 — Live Events System
	
	Manages timed live events: Toxic Rain, Crystal Night, Void Storm, Golden Hour.
	Broadcasts events to all clients via RemoteEvent.
	Integrates with WeatherManager income/mutation multipliers.
	Events fire on a randomised schedule and last 2-4 hours.
]]

print("[EVENTS] LiveEventManager started")

local Players         = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting        = game:GetService("Lighting")
local TweenService    = game:GetService("TweenService")

-- ── Remotes ────────────────────────────────────────────────────────────────
local remotes = ReplicatedStorage:WaitForChild("MutantRanchRemotes", 10)
if not remotes then
	warn("[EVENTS] MutantRanchRemotes not found — LiveEventManager disabled")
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

local liveEventStartRE  = ensureRemote("LiveEventStart",  false)
local liveEventEndRE    = ensureRemote("LiveEventEnd",    false)
local liveEventQueryRF  = ensureRemote("LiveEventQuery",  true)

-- ── Event Definitions ──────────────────────────────────────────────────────
local EVENTS = {
	toxic_rain = {
		name            = "☣ Toxic Rain",
		description     = "All income +25%! Toxic mutations 3× more likely!",
		duration        = 60 * 60 * 2,  -- 2 hours
		color           = Color3.fromHex("#39FF14"),
		skyColor        = Color3.fromHex("#0A2A0A"),
		incomeMulti     = 1.25,
		mutationMulti   = { toxic = 3.0 },
	},
	crystal_night = {
		name            = "💎 Crystal Night",
		description     = "Crystal Eggs cost 50% less for 1 hour!",
		duration        = 60 * 60 * 1,
		color           = Color3.fromHex("#22D3EE"),
		skyColor        = Color3.fromHex("#0A0A2A"),
		incomeMulti     = 1.0,
		eggDiscount     = { crystal = 0.5 },
	},
	void_storm = {
		name            = "🌀 Void Storm",
		description     = "Void creatures appear as wild NPCs — catch with a trap!",
		duration        = 60 * 60 * 3,
		color           = Color3.fromHex("#6B21A8"),
		skyColor        = Color3.fromHex("#0A000F"),
		incomeMulti     = 1.0,
		spawnVoidNPCs   = true,
	},
	golden_hour = {
		name            = "✨ Golden Hour",
		description     = "Hatched creatures have 10× chance of Golden mutation!",
		duration        = 60 * 60 * 1,
		color           = Color3.fromHex("#F59E0B"),
		skyColor        = Color3.fromHex("#2A1800"),
		incomeMulti     = 1.0,
		mutationMulti   = { golden = 10.0 },
	},
}

-- ── State ──────────────────────────────────────────────────────────────────
local activeEvent    = nil  -- { def, endTime }
local eventSchedule  = {}

-- ── Lighting Integration ──────────────────────────────────────────────────
local function applyEventLighting(eventDef)
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if not cc then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Parent = Lighting
	end
	if eventDef then
		TweenService:Create(cc, TweenInfo.new(3), {
			TintColor = eventDef.skyColor,
			Saturation = 0.15,
		}):Play()
		TweenService:Create(Lighting, TweenInfo.new(3), {
			Ambient = eventDef.skyColor,
		}):Play()
	else
		-- Restore
		TweenService:Create(cc, TweenInfo.new(3), {
			TintColor = Color3.new(1,1,1),
			Saturation = 0,
		}):Play()
		TweenService:Create(Lighting, TweenInfo.new(3), {
			Ambient = Color3.fromHex("#1A1209"),
		}):Play()
	end
end

-- ── Broadcast helpers ─────────────────────────────────────────────────────
local function broadcastEventStart(eventId, eventDef, endTime)
	pcall(function()
		liveEventStartRE:FireAllClients({
			id          = eventId,
			name        = eventDef.name,
			description = eventDef.description,
			color       = eventDef.color,
			endTime     = endTime,
		})
	end)
end

local function broadcastEventEnd(eventId)
	pcall(function()
		liveEventEndRE:FireAllClients(eventId)
	end)
end

-- ── Event Start / End ─────────────────────────────────────────────────────
local function startEvent(eventId)
	local def = EVENTS[eventId]
	if not def then return end

	local endTime = os.time() + def.duration
	activeEvent = { id = eventId, def = def, endTime = endTime }

	applyEventLighting(def)
	broadcastEventStart(eventId, def, endTime)

	-- Expose multiplier globally for RanchManager and WeatherManager to read
	_G.LiveEvent_IncomeMultiplier  = def.incomeMulti or 1.0
	_G.LiveEvent_MutationMulti    = def.mutationMulti or {}

	print("[EVENTS] Started event:", def.name, "— ends in", def.duration / 60, "minutes")
end

local function endEvent()
	if not activeEvent then return end
	local prevId = activeEvent.id
	activeEvent = nil
	_G.LiveEvent_IncomeMultiplier = 1.0
	_G.LiveEvent_MutationMulti   = {}

	applyEventLighting(nil)
	broadcastEventEnd(prevId)
	print("[EVENTS] Event ended:", prevId)
end

-- ── RemoteFunction: let clients query current event ───────────────────────
liveEventQueryRF.OnServerInvoke = function()
	if not activeEvent then return nil end
	return {
		id          = activeEvent.id,
		name        = activeEvent.def.name,
		description = activeEvent.def.description,
		color       = activeEvent.def.color,
		endTime     = activeEvent.endTime,
		timeLeft    = math.max(0, activeEvent.endTime - os.time()),
	}
end

-- ── New player gets event data ─────────────────────────────────────────────
Players.PlayerAdded:Connect(function(player)
	if not activeEvent then return end
	task.wait(3)
	pcall(function()
		liveEventStartRE:FireClient(player, {
			id          = activeEvent.id,
			name        = activeEvent.def.name,
			description = activeEvent.def.description,
			color       = activeEvent.def.color,
			endTime     = activeEvent.endTime,
		})
	end)
end)

-- ── Scheduler: randomise events every 2-6 hours ──────────────────────────
local function pickRandomEvent()
	local ids = {}
	for k in EVENTS do table.insert(ids, k) end
	-- Don't repeat the same event twice in a row
	if activeEvent then
		for i = #ids, 1, -1 do
			if ids[i] == activeEvent.id then table.remove(ids, i) end
		end
	end
	return ids[math.random(1, #ids)]
end

local function scheduleNext()
	-- Wait 2-6 hours between events (shortened to 30-60 min for testing)
	local gap = math.random(30, 60) * 60
	task.delay(gap, function()
		local eventId = pickRandomEvent()
		startEvent(eventId)

		-- Wait for duration then end
		local def = EVENTS[eventId]
		task.delay(def.duration, function()
			if activeEvent and activeEvent.id == eventId then
				endEvent()
				scheduleNext()
			end
		end)
	end)
end

-- Initialise globals
_G.LiveEvent_IncomeMultiplier = 1.0
_G.LiveEvent_MutationMulti   = {}

-- Kick off first event after 10 minutes
task.delay(600, function()
	scheduleNext()
end)

print("[EVENTS] LiveEventManager ready — first event in ~10 minutes")

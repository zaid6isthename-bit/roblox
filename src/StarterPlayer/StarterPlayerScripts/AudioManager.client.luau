local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AudioManager = {}

-- Zone background music tracks (using placeholders, replace with actual Roblox Sound IDs)
local ZoneTracks = {
	StarterPasture = "rbxassetid://0", -- Upbeat, warm, acoustic
	MutationMarsh = "rbxassetid://0",  -- Mysterious, low drone
	CrystalCavern = "rbxassetid://0",  -- Ethereal, reverb-heavy
	VoidRift = "rbxassetid://0",       -- Dark ambient, heavy bass
}

-- SFX
local SFX = {
	CoinCollect = "rbxassetid://0",
	EggHatchCommon = "rbxassetid://0",
	EggHatchLegendary = "rbxassetid://0",
	CreaturePet = "rbxassetid://0",
	CreatureIncomeTick = "rbxassetid://0",
	ButtonClick = "rbxassetid://0",
	PanelOpen = "rbxassetid://0",
	PanelClose = "rbxassetid://0",
	RebirthConfirm = "rbxassetid://0",
	WeatherStart = "rbxassetid://0",
}

local currentZoneTrack = nil
local audioGroup = Instance.new("SoundGroup")
audioGroup.Name = "BGM"
audioGroup.Parent = SoundService

local function createSound(id, isLooping, parent)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Looped = isLooping
	sound.Parent = parent
	return sound
end

local loadedTracks = {}
for zoneName, id in pairs(ZoneTracks) do
	local snd = createSound(id, true, audioGroup)
	snd.Volume = 0
	loadedTracks[zoneName] = snd
end

function AudioManager.PlayZoneMusic(zoneName)
	if not loadedTracks[zoneName] then return end
	
	if currentZoneTrack == loadedTracks[zoneName] then return end
	
	-- Crossfade
	if currentZoneTrack then
		TweenService:Create(currentZoneTrack, TweenInfo.new(2), {Volume = 0}):Play()
		task.delay(2, function()
			if currentZoneTrack ~= loadedTracks[zoneName] then
				currentZoneTrack:Pause()
			end
		end)
	end
	
	currentZoneTrack = loadedTracks[zoneName]
	currentZoneTrack.Volume = 0
	currentZoneTrack:Play()
	TweenService:Create(currentZoneTrack, TweenInfo.new(2), {Volume = 0.5}):Play()
end

function AudioManager.PlaySFX(sfxName)
	if not SFX[sfxName] then return end
	
	local sound = Instance.new("Sound")
	sound.SoundId = SFX[sfxName]
	sound.Parent = SoundService
	sound:Play()
	
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
end

return AudioManager

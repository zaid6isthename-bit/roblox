local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ThemeConfig = require(ReplicatedStorage.Config.ThemeConfig)

local WorldBuilder = {}

local function createZoneBase(name, size, position, color, material)
	local part = Instance.new("Part")
	part.Name = name .. "_Base"
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.Parent = Workspace
	return part
end

function WorldBuilder.BuildStarterPasture()
	-- Size: 50x50, Warm amber soil
	local base = createZoneBase("StarterPasture", Vector3.new(50, 1, 50), Vector3.new(0, 0, 0), ThemeConfig.Colors.RanchSoil, Enum.Material.Grass)
	
	-- Gate to next zone
	local gate = Instance.new("Part")
	gate.Name = "Gate_Marsh"
	gate.Size = Vector3.new(10, 5, 2)
	gate.Position = Vector3.new(0, 3, 25)
	gate.Color = ThemeConfig.Colors.MutantGlow
	gate.Material = Enum.Material.Neon
	gate.Anchored = true
	gate.Parent = Workspace
	
	local bg = Instance.new("BillboardGui")
	bg.Size = UDim2.new(0, 200, 0, 50)
	bg.StudsOffset = Vector3.new(0, 3, 0)
	bg.Parent = gate
	
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.new(1, 0, 1, 0)
	tl.BackgroundTransparency = 1
	tl.Text = "🔒 Mutation Marsh\n(Rebirth 1 or 500 Coins)"
	tl.TextColor3 = ThemeConfig.Colors.ShinyWhite
	tl.Font = ThemeConfig.Fonts.Display
	tl.TextScaled = true
	tl.Parent = bg
end

function WorldBuilder.BuildMutationMarsh()
	-- Size: 80x60, Teal swamp
	local base = createZoneBase("MutationMarsh", Vector3.new(80, 1, 60), Vector3.new(0, 0, 80), Color3.fromRGB(10, 50, 50), Enum.Material.Mud)
	
	local water = createZoneBase("MarshWater", Vector3.new(70, 0.5, 50), Vector3.new(0, 0.5, 80), ThemeConfig.Colors.MutantGlow, Enum.Material.Glass)
	water.Transparency = 0.5
	
	-- Particles
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(ThemeConfig.Colors.MutantGlow)
	pe.Size = NumberSequence.new(0.5, 1)
	pe.Speed = NumberRange.new(1, 2)
	pe.Lifetime = NumberRange.new(3, 5)
	pe.Rate = 20
	pe.Parent = water
end

function WorldBuilder.BuildCrystalCavern()
	-- Size: 70x70, Icy blue floor
	local base = createZoneBase("CrystalCavern", Vector3.new(70, 1, 70), Vector3.new(100, 0, 80), ThemeConfig.Colors.CrystalBlue, Enum.Material.Ice)
	
	-- Crystal Spire
	for i = 1, 5 do
		local spire = createZoneBase("Spire", Vector3.new(4, 15, 4), Vector3.new(80 + i*10, 7.5, 60 + i*5), ThemeConfig.Colors.CrystalBlue, Enum.Material.Glass)
		local pl = Instance.new("PointLight")
		pl.Color = ThemeConfig.Colors.CrystalBlue
		pl.Parent = spire
	end
end

function WorldBuilder.BuildVoidRift()
	-- Size: 100x80, Cracked black ground
	local base = createZoneBase("VoidRift", Vector3.new(100, 1, 80), Vector3.new(100, 5, 0), ThemeConfig.Colors.VoidPurple, Enum.Material.CrackedLava)
	
	local rift = createZoneBase("RiftGlow", Vector3.new(20, 0.2, 20), Vector3.new(100, 5.2, 0), ThemeConfig.Colors.VoidPurple, Enum.Material.Neon)
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(ThemeConfig.Colors.VoidPurple)
	pe.Rate = 50
	pe.Parent = rift
end

local function spawnAmbientNPC(zoneName, position, creatureName)
	local ServerStorage = game:GetService("ServerStorage")
	local creaturesFolder = ServerStorage:FindFirstChild("Creatures")
	if creaturesFolder then
		local template = creaturesFolder:FindFirstChild(creatureName)
		if template then
			local npc = template:Clone()
			npc.Parent = Workspace
			if npc.PrimaryPart then
				npc:SetPrimaryPartCFrame(CFrame.new(position))
			end
			local CollectionService = game:GetService("CollectionService")
			CollectionService:AddTag(npc, "Creature")
			-- Tag as ambient so it doesn't drop coins
			CollectionService:AddTag(npc, "AmbientNPC")
		end
	end
end

function WorldBuilder.BuildWorld()
	WorldBuilder.BuildStarterPasture()
	WorldBuilder.BuildMutationMarsh()
	WorldBuilder.BuildCrystalCavern()
	WorldBuilder.BuildVoidRift()
	
	-- Spawn Ambient NPCs
	task.delay(2, function()
		spawnAmbientNPC("StarterPasture", Vector3.new(10, 2, 10), "blobkin")
		spawnAmbientNPC("StarterPasture", Vector3.new(-10, 2, -10), "spikemaw")
		spawnAmbientNPC("MutationMarsh", Vector3.new(10, 2, 90), "blobkin")
	end)
end

WorldBuilder.BuildWorld()

return WorldBuilder

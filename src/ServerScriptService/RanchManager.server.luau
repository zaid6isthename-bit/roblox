print("[RANCH] RanchManager started")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local function safeRequire(path)
	local ok, mod = pcall(function() return require(path) end)
	if not ok then
		warn("[BOOT] RanchManager: require failed:", path, mod)
		return nil
	end
	return mod
end


local RanchConfig = safeRequire(ReplicatedStorage.Config.RanchConfig)
local CreatureConfig = safeRequire(ReplicatedStorage.Config.CreatureConfig)
local MutationModule = safeRequire(ReplicatedStorage.Modules.MutationModule)
local DataStoreModule = safeRequire(ReplicatedStorage.Modules.DataStoreModule)
local PlacementModule = safeRequire(ReplicatedStorage.Modules.PlacementModule)
local EconomyModule = safeRequire(ReplicatedStorage.Modules.EconomyModule)

if not RanchConfig or not CreatureConfig then
	warn("[BOOT] RanchManager: critical configs missing — disabling RanchManager")
	return
end

local remotes = ReplicatedStorage:FindFirstChild("MutantRanchRemotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "MutantRanchRemotes"
	remotes.Parent = ReplicatedStorage
	print("[BOOT] MutantRanchRemotes auto-created by RanchManager")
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

local claimPlotRF = ensureRemote("ClaimPlot", true)
local placeCreatureRF = ensureRemote("PlaceCreature", true)
local removeCreatureRF = ensureRemote("RemoveCreature", true)
local getPlacedCreaturesRF = ensureRemote("GetPlacedCreatures", true)
local placedCreatureUpdateRE = ensureRemote("PlacedCreatureUpdate", false)
local coinPopupRE = ensureRemote("CoinPopup", false)
local plotUpdateRE = ensureRemote("PlotUpdate", false)

--====================================================================
-- Plot ownership (session-only, not DataStore persisted)
--====================================================================
local plotOwnership = {}
local plotCreatureModels = {}

local function getPlotCenter(plotIndex)
	local pos = RanchConfig.PlotPositions[plotIndex]
	if not pos then return Vector3.new(0, 0, 0) end
	return pos
end

local function getPlotBounds(plotIndex)
	local center = getPlotCenter(plotIndex)
	local half = RanchConfig.PlotSize / 2
	return {
		minX = center.X - half.X,
		maxX = center.X + half.X,
		minZ = center.Z - half.Z,
		maxZ = center.Z + half.Z,
		y = center.Y + 1,
	}
end

local function randomPointInPlot(plotIndex)
	local bounds = getPlotBounds(plotIndex)
	return Vector3.new(
		math.random() * (bounds.maxX - bounds.minX - 2) + bounds.minX + 1,
		bounds.y,
		math.random() * (bounds.maxZ - bounds.minZ - 2) + bounds.minZ + 1
	)
end

--====================================================================
-- Map Builder
--====================================================================
local ranchFolder = Instance.new("Folder")
ranchFolder.Name = "RanchMap"
ranchFolder.Parent = Workspace

local function buildMap()
	local function newPart(name, size, pos, color, trans)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Position = pos
		p.Color = color
		p.Transparency = trans or 0
		p.Material = Enum.Material.Grass
		p.Anchored = true
		p.CanCollide = true
		p.Parent = ranchFolder
		return p
	end

	newPart("Ground", Vector3.new(60, 1, 60), Vector3.new(0, 2, 0), Color3.fromRGB(50, 120, 50))

	local pathPart = newPart("CenterPath", RanchConfig.CenterPath.size, RanchConfig.CenterPath.start, Color3.fromRGB(160, 140, 100), 0)
	pathPart.Material = Enum.Material.Slate

	local spawnPad = newPart("SpawnPad", RanchConfig.SpawnSize, RanchConfig.SpawnPosition, Color3.fromRGB(60, 180, 220), 0)
	spawnPad.Material = Enum.Material.Neon

	local spawnSign = Instance.new("Part")
	spawnSign.Name = "SpawnSign"
	spawnSign.Size = Vector3.new(3, 2, 0.5)
	spawnSign.Position = RanchConfig.SpawnPosition + Vector3.new(0, 2.5, -5)
	spawnSign.Color = Color3.fromRGB(60, 60, 80)
	spawnSign.Anchored = true
	spawnSign.CanCollide = false
	spawnSign.Parent = ranchFolder

	local spawnSignSurface = Instance.new("SurfaceGui")
	spawnSignSurface.Face = Enum.NormalId.Front
	spawnSignSurface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	spawnSignSurface.PixelsPerStud = 50
	spawnSignSurface.Parent = spawnSign

	local spawnLabel = Instance.new("TextLabel")
	spawnLabel.Size = UDim2.new(1, 0, 1, 0)
	spawnLabel.BackgroundTransparency = 1
	spawnLabel.Text = "SPAWN"
	spawnLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	spawnLabel.TextSize = 18
	spawnLabel.Font = Enum.Font.SourceSansBold
	spawnLabel.TextScaled = true
	spawnLabel.Parent = spawnSignSurface

	for i = 1, 8 do
		local pos = RanchConfig.PlotPositions[i]
		local plotFloor = newPart("Plot_" .. i, RanchConfig.PlotSize, pos, Color3.fromRGB(140, 110, 70), 0)
		plotFloor.Material = Enum.Material.WoodPlanks

		local border1 = newPart("Border_" .. i .. "_a", Vector3.new(RanchConfig.PlotSize.X + 0.5, 0.5, 0.5), pos + Vector3.new(0, 0.25, -RanchConfig.PlotSize.Z / 2), Color3.fromRGB(100, 80, 50), 0)
		local border2 = newPart("Border_" .. i .. "_b", Vector3.new(RanchConfig.PlotSize.X + 0.5, 0.5, 0.5), pos + Vector3.new(0, 0.25, RanchConfig.PlotSize.Z / 2), Color3.fromRGB(100, 80, 50), 0)
		local border3 = newPart("Border_" .. i .. "_c", Vector3.new(0.5, 0.5, RanchConfig.PlotSize.Z - 0.5), pos + Vector3.new(-RanchConfig.PlotSize.X / 2, 0.25, 0), Color3.fromRGB(100, 80, 50), 0)
		local border4 = newPart("Border_" .. i .. "_d", Vector3.new(0.5, 0.5, RanchConfig.PlotSize.Z - 0.5), pos + Vector3.new(RanchConfig.PlotSize.X / 2, 0.25, 0), Color3.fromRGB(100, 80, 50), 0)

		local sign = Instance.new("Part")
		sign.Name = "PlotSign_" .. i
		sign.Size = Vector3.new(2, 1.5, 0.3)
		sign.Position = pos + Vector3.new(0, 1.5, -RanchConfig.PlotSize.Z / 2 - 1)
		sign.Color = Color3.fromRGB(70, 60, 40)
		sign.Anchored = true
		sign.CanCollide = false
		sign.Parent = ranchFolder

		local surfaceGui = Instance.new("SurfaceGui")
		surfaceGui.Face = Enum.NormalId.Front
		surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surfaceGui.PixelsPerStud = 50
		surfaceGui.Parent = sign

		local plotLabel = Instance.new("TextLabel")
		plotLabel.Name = "OwnerLabel"
		plotLabel.Size = UDim2.new(1, 0, 1, 0)
		plotLabel.BackgroundTransparency = 1
		plotLabel.Text = "Plot " .. i .. "\n(Empty)"
		plotLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
		plotLabel.TextSize = 14
		plotLabel.Font = Enum.Font.SourceSansBold
		plotLabel.TextScaled = true
		plotLabel.Parent = surfaceGui
	end

	local eggShop = newPart("EggShop_Floor", Vector3.new(8, 0.5, 6), RanchConfig.EggShopPosition, Color3.fromRGB(120, 80, 160), 0)
	eggShop.Material = Enum.Material.Stone
	local eggShopWall1 = newPart("EggShop_Wall1", Vector3.new(0.5, 3, 6), RanchConfig.EggShopPosition + Vector3.new(-4, 1.5, 0), Color3.fromRGB(100, 60, 140), 0)
	local eggShopWall2 = newPart("EggShop_Wall2", Vector3.new(8, 3, 0.5), RanchConfig.EggShopPosition + Vector3.new(0, 1.5, -3), Color3.fromRGB(100, 60, 140), 0)
	local eggShopSign = newPart("EggShop_Sign", Vector3.new(3, 1.5, 0.3), RanchConfig.EggShopPosition + Vector3.new(0, 3.5, -3.5), Color3.fromRGB(180, 120, 220), 0)
	local eggShopRoof = newPart("EggShop_Roof", Vector3.new(9, 0.3, 7), RanchConfig.EggShopPosition + Vector3.new(0, 3.5, 0), Color3.fromRGB(160, 100, 200), 0)
	eggShopRoof.Material = Enum.Material.WoodPlanks

	local hatchStation = newPart("HatchStation_Floor", Vector3.new(6, 0.5, 6), RanchConfig.HatchStationPosition, Color3.fromRGB(60, 140, 200), 0)
	hatchStation.Material = Enum.Material.Stone
	local hatchPad = newPart("HatchPad", Vector3.new(4, 0.3, 4), RanchConfig.HatchStationPosition + Vector3.new(0, 0.5, 0), Color3.fromRGB(80, 200, 255), 0)
	hatchPad.Material = Enum.Material.Neon
	local hatchSign = newPart("HatchStation_Sign", Vector3.new(2, 1, 0.3), RanchConfig.HatchStationPosition + Vector3.new(0, 1.5, -3.5), Color3.fromRGB(60, 140, 200), 0)

	local tradingArea = newPart("TradingArea_Floor", Vector3.new(8, 0.5, 6), RanchConfig.TradingAreaPosition, Color3.fromRGB(80, 80, 60), 0)
	tradingArea.Material = Enum.Material.Stone
	local tradingSign = newPart("TradingArea_Sign", Vector3.new(4, 1.5, 0.3), RanchConfig.TradingAreaPosition + Vector3.new(0, 1.5, -3.5), Color3.fromRGB(120, 100, 60), 0)

	print("[RANCH] Map built")
end

buildMap()

--====================================================================
-- Plot Claim System
--====================================================================
local function findNextFreePlot()
	for i = 1, 8 do
		if not plotOwnership[i] then
			return i
		end
	end
	return nil
end

local function updatePlotSign(plotIndex)
	local sign = ranchFolder:FindFirstChild("PlotSign_" .. plotIndex)
	if not sign then return end
	local sg = sign:FindFirstChildOfClass("SurfaceGui")
	if not sg then return end
	local label = sg:FindFirstChild("OwnerLabel")
	if not label then return end

	local owner = plotOwnership[plotIndex]
	if owner then
		label.Text = "Plot " .. plotIndex .. "\n" .. owner.Name
	else
		label.Text = "Plot " .. plotIndex .. "\n(Empty)"
	end
end

local function assignPlot(player)
	if plotOwnership[player] then
		return plotOwnership[player]
	end
	local plotIndex = findNextFreePlot()
	if not plotIndex then return nil end
	plotOwnership[plotIndex] = player
	plotOwnership[player] = plotIndex
	updatePlotSign(plotIndex)
	pcall(function() plotUpdateRE:FireAllClients(plotIndex, player.Name) end)
	return plotIndex
end

claimPlotRF.OnServerInvoke = function(player)
	local plotIndex = assignPlot(player)
	if not plotIndex then
		return { success = false, error = "All plots are taken" }
	end
	print("[RANCH]", player.Name, "claimed plot", plotIndex)
	return { success = true, plotIndex = plotIndex }
end

local function handlePlayerLeave(player)
	local plotIndex = plotOwnership[player]
	if plotIndex then
		plotOwnership[plotIndex] = nil
		plotOwnership[player] = nil
		updatePlotSign(plotIndex)
		pcall(function() plotUpdateRE:FireAllClients(plotIndex, nil) end)

		for slotIndex, model in plotCreatureModels do
			if model:GetAttribute("OwnerId") == player.UserId then
				model:Destroy()
				plotCreatureModels[slotIndex] = nil
			end
		end

		print("[RANCH]", player.Name, "released plot", plotIndex)
	end
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(function()
		task.wait(0.5)
		local plotIndex = assignPlot(player)
		if plotIndex then
			print("[RANCH]", player.Name, "auto-claimed plot", plotIndex)
		end
	end)
end)

Players.PlayerRemoving:Connect(handlePlayerLeave)

for _, player in Players:GetPlayers() do
	task.spawn(function()
		task.wait(0.5)
		local plotIndex = assignPlot(player)
		if plotIndex then
			print("[RANCH]", player.Name, "auto-claimed plot", plotIndex)
		end
	end)
end

--====================================================================
-- Creature Builder
--====================================================================
local function buildCreatureModel(creatureId, level, mutationId)
	local colors = RanchConfig.CreatureColors[creatureId]
	if not colors then return nil end

	local mutationColor = MutationModule.GetMutationColor(mutationId)

	local model = Instance.new("Model")
	model.Name = creatureId

	local primary: BasePart

	if creatureId == "basic_slime" then
		primary = Instance.new("Part")
		primary.Size = Vector3.new(1.8, 1.2, 1.8)
		primary.Shape = Enum.PartType.Ball
		primary.Color = colors.body
		primary.Parent = model

		local eye1 = Instance.new("Part")
		eye1.Size = Vector3.new(0.25, 0.25, 0.25)
		eye1.Shape = Enum.PartType.Ball
		eye1.Color = colors.eyes
		eye1.Position = Vector3.new(-0.4, 0.3, 0.8)
		eye1.Parent = model

		local eye2 = Instance.new("Part")
		eye2.Size = Vector3.new(0.25, 0.25, 0.25)
		eye2.Shape = Enum.PartType.Ball
		eye2.Color = colors.eyes
		eye2.Position = Vector3.new(0.4, 0.3, 0.8)
		eye2.Parent = model

	elseif creatureId == "horned_toad" then
		primary = Instance.new("Part")
		primary.Size = Vector3.new(1.4, 0.6, 1.8)
		primary.Color = colors.body
		primary.Parent = model

		local head = Instance.new("Part")
		head.Size = Vector3.new(0.6, 0.5, 0.6)
		head.Shape = Enum.PartType.Ball
		head.Color = colors.body
		head.Position = Vector3.new(0, 0.3, 1)
		head.Parent = model

		local horn1 = Instance.new("Part")
		horn1.Size = Vector3.new(0.15, 0.3, 0.15)
		horn1.Color = Color3.fromRGB(180, 150, 100)
		horn1.Position = Vector3.new(-0.25, 0.6, 1)
		horn1.Parent = model

		local horn2 = Instance.new("Part")
		horn2.Size = Vector3.new(0.15, 0.3, 0.15)
		horn2.Color = Color3.fromRGB(180, 150, 100)
		horn2.Position = Vector3.new(0.25, 0.6, 1)
		horn2.Parent = model

		local eye1 = Instance.new("Part")
		eye1.Size = Vector3.new(0.2, 0.2, 0.2)
		eye1.Shape = Enum.PartType.Ball
		eye1.Color = colors.eyes
		eye1.Position = Vector3.new(-0.2, 0.3, 1.3)
		eye1.Parent = model

		local eye2 = Instance.new("Part")
		eye2.Size = Vector3.new(0.2, 0.2, 0.2)
		eye2.Shape = Enum.PartType.Ball
		eye2.Color = colors.eyes
		eye2.Position = Vector3.new(0.2, 0.3, 1.3)
		eye2.Parent = model

	elseif creatureId == "fire_fox" then
		primary = Instance.new("Part")
		primary.Size = Vector3.new(1.8, 1.2, 1.8)
		primary.Shape = Enum.PartType.Ball
		primary.Color = colors.body
		primary.Parent = model

		local eye1 = Instance.new("Part")
		eye1.Size = Vector3.new(0.25, 0.25, 0.25)
		eye1.Shape = Enum.PartType.Ball
		eye1.Color = colors.eyes
		eye1.Position = Vector3.new(-0.4, 0.3, 0.8)
		eye1.Parent = model

		local eye2 = Instance.new("Part")
		eye2.Size = Vector3.new(0.25, 0.25, 0.25)
		eye2.Shape = Enum.PartType.Ball
		eye2.Color = colors.eyes
		eye2.Position = Vector3.new(0.4, 0.3, 0.8)
		eye2.Parent = model

	elseif creatureId == "fire_fox" then
		primary = Instance.new("Part")
		primary.Size = Vector3.new(1.2, 0.8, 1.8)
		primary.Color = colors.body
		primary.Parent = model

		local head = Instance.new("Part")
		head.Size = Vector3.new(0.8, 0.8, 0.8)
		head.Shape = Enum.PartType.Ball
		head.Color = colors.body
		head.Position = Vector3.new(0, 0.6, 0.9)
		head.Parent = model
		head:SetAttribute("IsHead", true)

		local tail = Instance.new("Part")
		tail.Size = Vector3.new(0.3, 0.3, 0.8)
		tail.Color = colors.accent
		tail.Position = Vector3.new(0, 0.2, -1)
		tail.Parent = model

		local ear1 = Instance.new("Part")
		ear1.Size = Vector3.new(0.2, 0.4, 0.2)
		ear1.Color = colors.accent
		ear1.Position = Vector3.new(-0.3, 0.9, 0.9)
		ear1.Parent = model

		local ear2 = Instance.new("Part")
		ear2.Size = Vector3.new(0.2, 0.4, 0.2)
		ear2.Color = colors.accent
		ear2.Position = Vector3.new(0.3, 0.9, 0.9)
		ear2.Parent = model

	elseif creatureId == "crystal_beetle" then
		primary = Instance.new("Part")
		primary.Size = Vector3.new(0.8, 0.8, 1)
		primary.Shape = Enum.PartType.Ball
		primary.Color = colors.body
		primary.Parent = model

		local ear1 = Instance.new("Part")
		ear1.Size = Vector3.new(0.2, 0.8, 0.2)
		ear1.Color = colors.accent
		ear1.Position = Vector3.new(-0.3, 0.9, 0)
		ear1.Parent = model

		local ear2 = Instance.new("Part")
		ear2.Size = Vector3.new(0.2, 0.8, 0.2)
		ear2.Color = colors.accent
		ear2.Position = Vector3.new(0.3, 0.9, 0)
		ear2.Parent = model

		local eye1 = Instance.new("Part")
		eye1.Size = Vector3.new(0.15, 0.15, 0.15)
		eye1.Shape = Enum.PartType.Ball
		eye1.Color = Color3.fromRGB(255, 255, 255)
		eye1.Position = Vector3.new(-0.25, 0.3, 0.5)
		eye1.Parent = model

		local eye2 = Instance.new("Part")
		eye2.Size = Vector3.new(0.15, 0.15, 0.15)
		eye2.Shape = Enum.PartType.Ball
		eye2.Color = Color3.fromRGB(255, 255, 255)
		eye2.Position = Vector3.new(0.25, 0.3, 0.5)
		eye2.Parent = model

	elseif creatureId == "shadow_bat" then
		primary = Instance.new("Part")
		primary.Size = Vector3.new(1, 0.7, 1.8)
		primary.Color = colors.body
		primary.Parent = model

		local head = Instance.new("Part")
		head.Size = Vector3.new(0.8, 0.8, 0.7)
		head.Color = colors.body
		head.Position = Vector3.new(0, 0.6, 1)
		head.Parent = model

		local ear1 = Instance.new("Part")
		ear1.Size = Vector3.new(0.2, 0.5, 0.2)
		ear1.Color = colors.accent
		ear1.Position = Vector3.new(-0.3, 1, 1)
		ear1.Parent = model

		local ear2 = Instance.new("Part")
		ear2.Size = Vector3.new(0.2, 0.5, 0.2)
		ear2.Color = colors.accent
		ear2.Position = Vector3.new(0.3, 1, 1)
		ear2.Parent = model

		local eye1 = Instance.new("Part")
		eye1.Size = Vector3.new(0.2, 0.2, 0.2)
		eye1.Shape = Enum.PartType.Ball
		eye1.Color = Color3.fromRGB(255, 200, 50)
		eye1.Position = Vector3.new(-0.25, 0.6, 1.3)
		eye1.Parent = model

		local eye2 = Instance.new("Part")
		eye2.Size = Vector3.new(0.2, 0.2, 0.2)
		eye2.Shape = Enum.PartType.Ball
		eye2.Color = Color3.fromRGB(255, 200, 50)
		eye2.Position = Vector3.new(0.25, 0.6, 1.3)
		eye2.Parent = model

	elseif creatureId == "thunder_wolf" then
		primary = Instance.new("Part")
		primary.Size = Vector3.new(1.2, 0.8, 2)
		primary.Color = colors.body
		primary.Parent = model

		local head = Instance.new("Part")
		head.Size = Vector3.new(0.8, 0.7, 0.8)
		head.Shape = Enum.PartType.Ball
		head.Color = colors.body
		head.Position = Vector3.new(0, 0.6, 1.2)
		head.Parent = model

		local tail = Instance.new("Part")
		tail.Size = Vector3.new(0.3, 0.3, 0.6)
		tail.Color = colors.accent
		tail.Position = Vector3.new(0, 0.3, -1.2)
		tail.Parent = model

		local wing1 = Instance.new("Part")
		wing1.Size = Vector3.new(1.2, 0.1, 0.6)
		wing1.Color = colors.accent
		wing1.Position = Vector3.new(-0.8, 0.6, 0.2)
		wing1.Parent = model

		local wing2 = Instance.new("Part")
		wing2.Size = Vector3.new(1.2, 0.1, 0.6)
		wing2.Color = colors.accent
		wing2.Position = Vector3.new(0.8, 0.6, 0.2)
		wing2.Parent = model

	elseif creatureId == "frost_dragon" then
		primary = Instance.new("Part")
		primary.Size = Vector3.new(1, 0.6, 1.5)
		primary.Shape = Enum.PartType.Ball
		primary.Color = colors.body
		primary.Parent = model

		local tail1 = Instance.new("Part")
		tail1.Size = Vector3.new(0.2, 0.2, 0.8)
		tail1.Color = colors.accent
		tail1.Position = Vector3.new(-0.3, 0.2, -1)
		tail1.Parent = model

		local tail2 = Instance.new("Part")
		tail2.Size = Vector3.new(0.2, 0.2, 0.8)
		tail2.Color = colors.accent
		tail2.Position = Vector3.new(0.3, 0.2, -1)
		tail2.Parent = model

		local wing1 = Instance.new("Part")
		wing1.Size = Vector3.new(1, 0.1, 0.5)
		wing1.Color = colors.accent
		wing1.Position = Vector3.new(-0.7, 0.5, 0.1)
		wing1.Parent = model

		local wing2 = Instance.new("Part")
		wing2.Size = Vector3.new(1, 0.1, 0.5)
		wing2.Color = colors.accent
		wing2.Position = Vector3.new(0.7, 0.5, 0.1)
		wing2.Parent = model

	elseif creatureId == "void_serpent" then
		primary = Instance.new("Part")
		primary.Size = Vector3.new(1.5, 1, 2.5)
		primary.Color = colors.body
		primary.Parent = model

		local head = Instance.new("Part")
		head.Size = Vector3.new(1, 0.8, 0.8)
		head.Shape = Enum.PartType.Ball
		head.Color = colors.body
		head.Position = Vector3.new(0, 0.5, 1.5)
		head.Parent = model

		local eye1 = Instance.new("Part")
		eye1.Size = Vector3.new(0.25, 0.25, 0.25)
		eye1.Shape = Enum.PartType.Ball
		eye1.Color = Color3.fromRGB(180, 60, 255)
		eye1.Position = Vector3.new(-0.3, 0.5, 1.8)
		eye1.Parent = model

		local eye2 = Instance.new("Part")
		eye2.Size = Vector3.new(0.25, 0.25, 0.25)
		eye2.Shape = Enum.PartType.Ball
		eye2.Color = Color3.fromRGB(180, 60, 255)
		eye2.Position = Vector3.new(0.3, 0.5, 1.8)
		eye2.Parent = model

		local horn1 = Instance.new("Part")
		horn1.Size = Vector3.new(0.2, 0.5, 0.2)
		horn1.Color = colors.accent
		horn1.Position = Vector3.new(-0.3, 1, 1.5)
		horn1.Parent = model

		local horn2 = Instance.new("Part")
		horn2.Size = Vector3.new(0.2, 0.5, 0.2)
		horn2.Color = colors.accent
		horn2.Position = Vector3.new(0.3, 1, 1.5)
		horn2.Parent = model

	elseif creatureId == "spooky_bat" then
		primary = Instance.new("Part")
		primary.Size = Vector3.new(1, 0.6, 1.2)
		primary.Shape = Enum.PartType.Ball
		primary.Color = colors.body
		primary.Parent = model

		local leftWing = Instance.new("Part")
		leftWing.Size = Vector3.new(1.2, 0.1, 0.5)
		leftWing.Color = colors.accent
		leftWing.Position = Vector3.new(-0.8, 0.3, 0)
		leftWing.Parent = model

		local rightWing = Instance.new("Part")
		rightWing.Size = Vector3.new(1.2, 0.1, 0.5)
		rightWing.Color = colors.accent
		rightWing.Position = Vector3.new(0.8, 0.3, 0)
		rightWing.Parent = model

		local eye1 = Instance.new("Part")
		eye1.Size = Vector3.new(0.2, 0.2, 0.2)
		eye1.Shape = Enum.PartType.Ball
		eye1.Color = Color3.fromRGB(255, 200, 50)
		eye1.Position = Vector3.new(-0.25, 0.3, 0.6)
		eye1.Parent = model

		local eye2 = Instance.new("Part")
		eye2.Size = Vector3.new(0.2, 0.2, 0.2)
		eye2.Shape = Enum.PartType.Ball
		eye2.Color = Color3.fromRGB(255, 200, 50)
		eye2.Position = Vector3.new(0.25, 0.3, 0.6)
		eye2.Parent = model

	elseif creatureId == "festive_fawn" then
		primary = Instance.new("Part")
		primary.Size = Vector3.new(1.2, 0.7, 1.6)
		primary.Color = colors.body
		primary.Parent = model

		local head = Instance.new("Part")
		head.Size = Vector3.new(0.7, 0.6, 0.7)
		head.Shape = Enum.PartType.Ball
		head.Color = colors.body
		head.Position = Vector3.new(0, 0.5, 1)
		head.Parent = model

		local antler1 = Instance.new("Part")
		antler1.Size = Vector3.new(0.15, 0.5, 0.15)
		antler1.Color = Color3.fromRGB(180, 150, 100)
		antler1.Position = Vector3.new(-0.3, 0.9, 1)
		antler1.Parent = model

		local antler2 = Instance.new("Part")
		antler2.Size = Vector3.new(0.15, 0.5, 0.15)
		antler2.Color = Color3.fromRGB(180, 150, 100)
		antler2.Position = Vector3.new(0.3, 0.9, 1)
		antler2.Parent = model

		local nose = Instance.new("Part")
		nose.Size = Vector3.new(0.15, 0.15, 0.15)
		nose.Shape = Enum.PartType.Ball
		nose.Color = Color3.fromRGB(60, 40, 30)
		nose.Position = Vector3.new(0, 0.4, 1.3)
		nose.Parent = model

	else
		return nil
	end

	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.Material = Enum.Material.SmoothPlastic
		end
	end

	if primary then
		primary.Anchored = false
		primary.CanCollide = true
		model.PrimaryPart = primary

		if mutationColor then
			local glow = Instance.new("Part")
			glow.Name = "MutationGlow"
			glow.Size = primary.Size * 1.15
			glow.Shape = Enum.PartType.Ball
			glow.Color = mutationColor
			glow.Transparency = 0.4
			glow.Material = Enum.Material.Neon
			glow.Anchored = false
			glow.CanCollide = false
			glow.Parent = model

			local glowWeld = Instance.new("WeldConstraint")
			glowWeld.Part0 = primary
			glowWeld.Part1 = glow
			glowWeld.Parent = glow
		end
	end

	model:SetAttribute("CreatureId", creatureId)
	model:SetAttribute("Level", level)
	model:SetAttribute("MutationId", mutationId)

	return model
end

--====================================================================
-- Creature Spawning & Removal
--====================================================================
local function spawnCreatureModel(player, slotIndex, entry)
	local plotIndex = plotOwnership[player]
	if not plotIndex then return nil end

	local model = buildCreatureModel(entry.creatureId, entry.level, entry.mutation)
	if not model then return nil end

	local pos = randomPointInPlot(plotIndex)
	model:SetPrimaryPartCFrame(CFrame.new(pos))
	model.Parent = Workspace
	model:SetAttribute("OwnerId", player.UserId)
	model:SetAttribute("PlotIndex", plotIndex)
	model:SetAttribute("SlotIndex", slotIndex)

	Debris:AddItem(model, 1209600)

	plotCreatureModels[slotIndex] = model
	return model
end

local function despawnCreatureModel(slotIndex)
	local model = plotCreatureModels[slotIndex]
	if model and model.Parent then
		model:Destroy()
	end
	plotCreatureModels[slotIndex] = nil
end

local function syncPlacedCreatures(player)
	for slotIndex, model in plotCreatureModels do
		if model:GetAttribute("OwnerId") == player.UserId then
			model:Destroy()
			plotCreatureModels[slotIndex] = nil
		end
	end

	local placed = PlacementModule.GetPlacedCreatures(player)
	for slotIndex, entry in placed do
		local model = spawnCreatureModel(player, slotIndex, entry)
	end
end

--====================================================================
-- Remote Handlers
--====================================================================
placeCreatureRF.OnServerInvoke = function(player, creatureId)
	local plotIndex = plotOwnership[player]
	if not plotIndex then
		return { success = false, error = "Claim a plot first" }
	end

	local success, slotIndexOrErr = PlacementModule.PlaceCreature(player, creatureId)
	if not success then
		return { success = false, error = slotIndexOrErr }
	end

	local entry = PlacementModule.GetPlacedCreatures(player)[slotIndexOrErr]
	local model = spawnCreatureModel(player, slotIndexOrErr, entry)

	pcall(function() placedCreatureUpdateRE:FireClient(player, slotIndexOrErr, creatureId, true) end)
	print("[RANCH]", player.Name, "placed", creatureId, "at slot", slotIndexOrErr)
	return { success = true, slotIndex = slotIndexOrErr }
end

removeCreatureRF.OnServerInvoke = function(player, slotIndex)
	local success = PlacementModule.RemoveCreature(player, slotIndex)
	if not success then
		return { success = false }
	end

	despawnCreatureModel(slotIndex)
	pcall(function() placedCreatureUpdateRE:FireClient(player, slotIndex, nil, false) end)
	print("[RANCH]", player.Name, "removed creature from slot", slotIndex)
	return { success = true }
end

getPlacedCreaturesRF.OnServerInvoke = function(player)
	return PlacementModule.GetPlacedCreatures(player)
end

--====================================================================
-- Creature Movement System
--====================================================================
local moveTimers = {}
local moveAccum = 0

RunService.Heartbeat:Connect(function(dt)
	moveAccum += dt
	if moveAccum < RanchConfig.MoveInterval then return end
	moveAccum = 0

	for slotIndex, model in plotCreatureModels do
		if not model or not model.PrimaryPart then continue end

		local plotIndex = model:GetAttribute("PlotIndex")
		if not plotIndex then continue end

		local target = randomPointInPlot(plotIndex)
		local tween = TweenService:Create(model.PrimaryPart, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Position = target })
		tween:Play()

		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part ~= model.PrimaryPart then
				local offset = part.Position - model.PrimaryPart.Position
				local partTween = TweenService:Create(part, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Position = target + offset })
				partTween:Play()
			end
		end
	end
end)

--====================================================================
-- Coin Popup System
--====================================================================
local popupAccum = 0

RunService.Heartbeat:Connect(function(dt)
	popupAccum += dt
	if popupAccum < RanchConfig.IncomePopupInterval then return end
	popupAccum = 0

	for _, player in Players:GetPlayers() do
		local plotIndex = plotOwnership[player]
		if not plotIndex then continue end

		local weatherMult = 1.0
		if _G.WeatherManager_GetIncomeMultiplier then
			weatherMult = _G.WeatherManager_GetIncomeMultiplier()
		end
		local earned = EconomyModule.GenerateIncome(player, RanchConfig.IncomePopupInterval, weatherMult)
		if earned > 0 then
			pcall(function() coinPopupRE:FireClient(player, math.floor(earned)) end)

			for slotIndex, model in plotCreatureModels do
				if model:GetAttribute("OwnerId") == player.UserId and model.PrimaryPart then
					local pos = model.PrimaryPart.Position
					pcall(function() coinPopupRE:FireClient(player, math.floor(earned), pos) end)
				end
			end
		end
	end
end)

--====================================================================
-- Player join/leave sync
--====================================================================
local existingJoin = Players.PlayerAdded:Connect(function(player)
	task.wait(1)
	syncPlacedCreatures(player)
end)

local existingLeave = Players.PlayerRemoving:Connect(function(player)
	for slotIndex, model in plotCreatureModels do
		if model:GetAttribute("OwnerId") == player.UserId then
			model:Destroy()
			plotCreatureModels[slotIndex] = nil
		end
	end
end)

for _, player in Players:GetPlayers() do
	task.spawn(function()
		task.wait(1)
		syncPlacedCreatures(player)
	end)
end

print("[RANCH] RanchManager ready")

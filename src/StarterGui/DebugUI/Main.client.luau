local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

--====================================================================
-- LOAD SHARED MODULES (safe)
--====================================================================
local function safeRequire(path)
	local ok, mod = pcall(function() return require(path) end)
	if not ok then warn("[UI] require failed:", path, mod) end
	return mod
end

local CreatureConfig = safeRequire(ReplicatedStorage.Config.CreatureConfig)
local RetentionConfig = safeRequire(ReplicatedStorage.Config.RetentionConfig)
local MutationConfig = safeRequire(ReplicatedStorage.Config.MutationConfig)
local RebirthConfig = safeRequire(ReplicatedStorage.Config.RebirthConfig)
local WeatherConfig = safeRequire(ReplicatedStorage.Config.WeatherConfig)
local EventConfig = safeRequire(ReplicatedStorage.Config.EventConfig)
local MutationModule = safeRequire(ReplicatedStorage.Modules.MutationModule)
local WeatherModule = safeRequire(ReplicatedStorage.Modules.WeatherModule)
local EventModule = safeRequire(ReplicatedStorage.Modules.EventModule)
local Theme = safeRequire(ReplicatedStorage.UI.Theme)
local Components = safeRequire(ReplicatedStorage.UI.Components)
local Panels = safeRequire(ReplicatedStorage.UI.Panels)
local Popups = safeRequire(ReplicatedStorage.UI.Popups)
local HatchFX = safeRequire(ReplicatedStorage.UI.HatchFX)

if not CreatureConfig or not Theme or not Components or not Panels then
	warn("[UI] Core modules missing — aborting")
	return
end

--====================================================================
-- SCREEN GUI
--====================================================================
local gui = Instance.new("ScreenGui")
gui.Name = "MutantRanchUI"
gui.ResetOnSpawn = false
gui.Parent = playerGui
print("[UI] Production UI starting")

--====================================================================
-- LOADING OVERLAY
--====================================================================
local loadingOverlay = Components.New("Frame", {
	Parent = gui,
	Name = "LoadingOverlay",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = Theme.Colors.Background,
	BorderSizePixel = 0,
})
local loadingText = Components.New("TextLabel", {
	Parent = loadingOverlay,
	Size = UDim2.new(0, 320, 0, 80),
	Position = UDim2.new(0.5, -160, 0.5, -40),
	BackgroundTransparency = 1,
	Text = "Connecting to server...",
	TextSize = 22,
	TextColor3 = Theme.Colors.TextDim,
	Font = Theme.Font.Bold,
})

--====================================================================
-- FIND REMOTES
--====================================================================
local function waitForChildTimeout(parent, name, timeout)
	local child = parent:FindFirstChild(name)
	if child then return child end
	local start = os.clock()
	while os.clock() - start < timeout do
		child = parent:FindFirstChild(name)
		if child then return child end
		task.wait(0.2)
	end
	return nil
end

local remotes = waitForChildTimeout(ReplicatedStorage, "MutantRanchRemotes", 10)

if not remotes then
	loadingText.Text = "Server not ready. Check [BOOT] logs.\nRestart the game."
	loadingText.TextColor3 = Color3.fromRGB(220, 100, 100)
	loadingText.TextSize = 16
	return
end

local function getRemote(name)
	local child = remotes:FindFirstChild(name)
	if not child then warn("[UI] Missing remote:", name) end
	return child
end

local remote = {
	purchaseEggRF       = getRemote("PurchaseEgg"),
	completeHatchRF     = getRemote("CompleteHatch"),
	requestInventoryRF  = getRemote("RequestInventory"),
	requestDataRF       = getRemote("RequestPlayerData"),
	collectOfflineRE       = getRemote("CollectOfflineIncome"),
	offlineIncomeResultRE  = getRemote("OfflineIncomeResult"),
	coinUpdateRE           = getRemote("CoinUpdate"),
	hatchCompleteRE        = getRemote("HatchComplete"),
	claimPlotRF            = getRemote("ClaimPlot"),
	placeCreatureRF        = getRemote("PlaceCreature"),
	removeCreatureRF       = getRemote("RemoveCreature"),
	getPlacedCreaturesRF   = getRemote("GetPlacedCreatures"),
	placedCreatureUpdateRE = getRemote("PlacedCreatureUpdate"),
	coinPopupRE            = getRemote("CoinPopup"),
	plotUpdateRE           = getRemote("PlotUpdate"),
	claimDailyRF           = getRemote("ClaimDailyReward"),
	getDailyStatusRF       = getRemote("GetDailyStatus"),
	claimQuestRF           = getRemote("ClaimQuest"),
	getQuestsRF            = getRemote("GetQuests"),
	getAchievementsRF      = getRemote("GetAchievements"),
	claimMilestoneRF       = getRemote("ClaimPlaytimeMilestone"),
	retentionUpdateRE      = getRemote("RetentionUpdate"),
	performRebirthRF       = getRemote("PerformRebirth"),
	getRebirthStatusRF     = getRemote("GetRebirthStatus"),
	weatherUpdateRE        = getRemote("WeatherUpdate"),
	eventUpdateRE          = getRemote("EventUpdate"),
}

for name, r in pairs(remote) do
	if not r then
		warn("[UI] Missing remote:", name)
		loadingText.Text = "Server misconfigured.\nMissing remotes."
		loadingText.TextColor3 = Color3.fromRGB(220, 100, 100)
		return
	end
end

print("[UI] All remotes found")

--====================================================================
-- DATA STATE
--====================================================================
local data = {
	coins = 0,
	creatures = {},
	creatureCount = 0,
	creatureSlots = 20,
	eggs = {},
	hatches = {},
	eggPurchaseCount = {},
	placedCreatures = {},
	plotIndex = 0,
	loginData = {},
	quests = {},
	achievements = {},
	playtime = {},
	rebirthData = {},
	unlockedEggs = {},
	currentWeather = "clear",
	currentEvent = nil,
	totalIncome = 0,
}
--====================================================================
-- MAIN UI CONTAINER
--====================================================================

local renderPanel
local refreshAll
local updateTopBar
local showSnackbar

--====================================================================
-- MAIN UI CONTAINER
--====================================================================
local TB_H = Theme.Size.TopBar
local NB_H = Theme.Size.BottomNav
local mainContainer = Components.New("Frame", {
	Parent = gui,
	Name = "MainContainer",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = Theme.Colors.Background,
	BorderSizePixel = 0,
	Visible = false,
})

--====================================================================
-- TOP BAR
--====================================================================
local topBar = Components.New("Frame", {
	Parent = mainContainer,
	Name = "TopBar",
	Size = UDim2.new(1, 0, 0, TB_H),
	BackgroundColor3 = Theme.Colors.SurfaceDark,
	BorderSizePixel = 0,
	ZIndex = 10,
})

-- Coin section (left)
local coinSection = Components.New("Frame", {
	Parent = topBar,
	Name = "CoinSection",
	Size = UDim2.new(0.35, 0, 1, 0),
	BackgroundTransparency = 1,
})
local coinIcon = Components.MakeLabel(coinSection, Theme.Format.Coin, {
	Size = UDim2.new(0, 28, 1, 0),
	Position = UDim2.new(0, 6, 0, 0),
	TextSize = 22,
	TextYAlignment = Enum.TextYAlignment.Center,
	TextXAlignment = Enum.TextXAlignment.Center,
})
local coinAmount = Components.MakeLabel(coinSection, "0", {
	Size = UDim2.new(1, -80, 0, 24),
	Position = UDim2.new(0, 36, 0, 4),
	TextSize = 20,
	Font = Theme.Font.Bold,
	TextColor3 = Theme.Colors.Primary,
})
local incomeLabel = Components.MakeLabel(coinSection, "+0/s", {
	Size = UDim2.new(1, -80, 0, 16),
	Position = UDim2.new(0, 36, 0, 30),
	TextSize = 12,
	TextColor3 = Theme.Colors.Success,
})

-- Weather section (center)
local weatherSection = Components.New("Frame", {
	Parent = topBar,
	Name = "WeatherSection",
	Size = UDim2.new(0.3, 0, 1, 0),
	Position = UDim2.new(0.35, 0, 0, 0),
	BackgroundTransparency = 1,
})
local weatherIcon = Components.MakeLabel(weatherSection, "☀", {
	Size = UDim2.new(1, 0, 0, 22),
	Position = UDim2.new(0, 0, 0, 6),
	TextSize = 18,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextColor3 = Color3.fromRGB(255, 255, 200),
})
local weatherName = Components.MakeLabel(weatherSection, "Clear", {
	Size = UDim2.new(1, 0, 0, 16),
	Position = UDim2.new(0, 0, 0, 30),
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextColor3 = Theme.Colors.TextDim,
})

-- Right section (rebirth + event)
local rightSection = Components.New("Frame", {
	Parent = topBar,
	Name = "RightSection",
	Size = UDim2.new(0.35, 0, 1, 0),
	Position = UDim2.new(0.65, 0, 0, 0),
	BackgroundTransparency = 1,
})
local rebirthLabel = Components.MakeLabel(rightSection, Theme.Format.Rebirth .. " Lv.0", {
	Size = UDim2.new(1, 0, 0, 18),
	Position = UDim2.new(0, 0, 0, 4),
	TextSize = 13,
	Font = Theme.Font.Semibold,
	TextColor3 = Color3.fromRGB(200, 160, 255),
	TextXAlignment = Enum.TextXAlignment.Center,
})
local eventLabel = Components.MakeLabel(rightSection, "", {
	Size = UDim2.new(1, 0, 0, 18),
	Position = UDim2.new(0, 0, 0, 24),
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextColor3 = Theme.Colors.Primary,
})

--====================================================================
-- CONTENT AREA (panel container)
--====================================================================
local content = Components.New("Frame", {
	Parent = mainContainer,
	Name = "Content",
	Size = UDim2.new(1, 0, 1, -(TB_H + NB_H)),
	Position = UDim2.new(0, 0, 0, TB_H),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
})

--====================================================================
-- BOTTOM NAV
--====================================================================
local bottomNav = Components.New("Frame", {
	Parent = mainContainer,
	Name = "BottomNav",
	Size = UDim2.new(1, 0, 0, NB_H),
	Position = UDim2.new(0, 0, 1, -NB_H),
	BackgroundColor3 = Theme.Colors.SurfaceDark,
	BorderSizePixel = 0,
	ZIndex = 10,
})

local navItems = {
	{ id = "Inventory", icon = "📦", label = "Inventory" },
	{ id = "Eggs",      icon = "🥚", label = "Eggs" },
	{ id = "Ranch",     icon = "🏠", label = "Ranch" },
	{ id = "Quests",    icon = "📋", label = "Quests" },
	{ id = "Shop",      icon = "🛒", label = "Shop" },
	{ id = "Rebirth",   icon = Theme.Format.Rebirth, label = "Rebirth" },
}

local navButtons = {}
local currentTab = "Inventory"
local navCount = #navItems
local navW = 1 / navCount

for i, item in ipairs(navItems) do
	local btn = Components.New("TextButton", {
		Parent = bottomNav,
		Name = "Nav_" .. item.id,
		Size = UDim2.new(navW, 0, 1, 0),
		Position = UDim2.new((i - 1) * navW, 0, 0, 0),
		BackgroundColor3 = Theme.Colors.SurfaceDark,
		Text = "",
		BorderSizePixel = 0,
		AutoButtonColor = false,
		ZIndex = 11,
	})

	local iconLbl = Components.MakeLabel(btn, item.icon, {
		Size = UDim2.new(1, 0, 0, 28),
		Position = UDim2.new(0, 0, 0, 6),
		TextSize = Theme.Size.NavIconSize,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = item.id == currentTab and Theme.Colors.NavActive or Theme.Colors.NavInactive,
	})

	local labelLbl = Components.MakeLabel(btn, item.label, {
		Size = UDim2.new(1, 0, 0, 16),
		Position = UDim2.new(0, 0, 0, 38),
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = item.id == currentTab and Theme.Colors.NavActive or Theme.Colors.NavInactive,
		Font = Theme.Font.Semibold,
	})

	-- Active indicator bar
	local activeBar = Components.New("Frame", {
		Parent = btn,
		Name = "ActiveBar",
		Size = UDim2.new(0.6, 0, 0, 3),
		Position = UDim2.new(0.2, 0, 0, 0),
		BackgroundColor3 = Theme.Colors.NavActive,
		BorderSizePixel = 0,
		Visible = item.id == currentTab,
	})
	Components.New("UICorner", { Parent = activeBar, CornerRadius = UDim.new(0, 1.5) })

	navButtons[item.id] = {
		btn = btn,
		icon = iconLbl,
		label = labelLbl,
		activeBar = activeBar,
	}

	btn.MouseButton1Click:Connect(function()
		if item.id == currentTab then return end
		currentTab = item.id
		for _, nav in pairs(navButtons) do
			nav.icon.TextColor3 = Theme.Colors.NavInactive
			nav.label.TextColor3 = Theme.Colors.NavInactive
			nav.activeBar.Visible = false
		end
		local n = navButtons[item.id]
		n.icon.TextColor3 = Theme.Colors.NavActive
		n.label.TextColor3 = Theme.Colors.NavActive
		n.activeBar.Visible = true
		renderPanel()
	end)

	-- Hover effects
	btn.MouseEnter:Connect(function()
		if item.id ~= currentTab then
			iconLbl.TextColor3 = Theme.Colors.Text
		end
	end)
	btn.MouseLeave:Connect(function()
		if item.id ~= currentTab then
			iconLbl.TextColor3 = Theme.Colors.NavInactive
		end
	end)
end

--====================================================================
-- RENDER PANEL
--====================================================================
local panelContainer = Components.New("Frame", {
	Parent = content,
	Name = "PanelContainer",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
})

renderPanel = function()
	Components.Clear(panelContainer)

	local ctx = {
		data = data,
		remotes = remote,
		CreatureConfig = CreatureConfig,
		RetentionConfig = RetentionConfig,
		MutationConfig = MutationConfig,
		RebirthConfig = RebirthConfig,
		MutationModule = MutationModule,
		onRefresh = function() refreshAll() end,
		showSnackbar = function(text, duration, color)
			showSnackbar(text, duration, color)
		end,
		showPopup = function(popupType, popupData)
			Popups.Show(gui, popupType, popupData)
		end,
		onHatchAnimation = function(hatchData)
			HatchFX.Play(gui, hatchData)
		end,
	}

	if currentTab == "Inventory" then
		Panels.BuildInventory(panelContainer, ctx)
	elseif currentTab == "Eggs" then
		Panels.BuildEggs(panelContainer, ctx)
	elseif currentTab == "Ranch" then
		Panels.BuildRanch(panelContainer, ctx)
	elseif currentTab == "Quests" then
		Panels.BuildQuests(panelContainer, ctx)
	elseif currentTab == "Shop" then
		Panels.BuildShop(panelContainer, ctx)
	elseif currentTab == "Rebirth" then
		Panels.BuildRebirth(panelContainer, ctx)
	end

	-- Fade in
	local fadeTween = TweenService:Create(panelContainer, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0,
	})
	fadeTween:Play()
end

--====================================================================
-- SNACKBAR
--====================================================================
local activeSnackbar = nil

showSnackbar = function(text, duration, bgColor)
	duration = duration or 3
	bgColor = bgColor or Theme.Colors.SurfaceLight

	if activeSnackbar and activeSnackbar.Parent then
		activeSnackbar:Destroy()
	end

	local bar = Components.New("Frame", {
		Parent = gui,
		Name = "Snackbar",
		Size = UDim2.new(0, 320, 0, 40),
		Position = UDim2.new(0.5, -160, 1, 100),
		BackgroundColor3 = bgColor,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 150,
	})
	Components.New("UICorner", { Parent = bar, CornerRadius = UDim.new(0, 8) })

	local barText = Components.MakeLabel(bar, text, {
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.new(0, 8, 0, 0),
		TextSize = 14,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextYAlignment = Enum.TextYAlignment.Center,
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	activeSnackbar = bar

	local slideIn = TweenService:Create(bar, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, -160, 1, -(NB_H + 60)),
	})
	slideIn:Play()

	local slideOut = TweenService:Create(bar, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = UDim2.new(0.5, -160, 1, 100),
	})

	task.delay(duration, function()
		if bar and bar.Parent then
			slideOut:Play()
			slideOut.Completed:Connect(function()
				bar:Destroy()
				if activeSnackbar == bar then activeSnackbar = nil end
			end)
		end
	end)
end

--====================================================================
-- COIN POPUP (3D world space)
--====================================================================
remote.coinPopupRE.OnClientEvent:Connect(function(amount, worldPos)
	if worldPos then
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.new(0, 80, 0, 30)
		billboard.StudsOffset = Vector3.new(0, 2.5, 0)
		billboard.AlwaysOnTop = true
		billboard.Parent = gui

		local label = Components.New("TextLabel", {
			Parent = billboard,
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Text = "+" .. tostring(amount) .. " " .. Theme.Format.Coin,
			TextColor3 = Theme.Colors.Primary,
			TextSize = 18,
			Font = Theme.Font.Bold,
			TextStrokeTransparency = 0.3,
		})

		local adornee = Instance.new("Part")
		adornee.Size = Vector3.new(0.1, 0.1, 0.1)
		adornee.Transparency = 1
		adornee.CanCollide = false
		adornee.Anchored = true
		adornee.Position = Vector3.new(worldPos.X, worldPos.Y + 1, worldPos.Z)
		adornee.Parent = workspace
		billboard.Adornee = adornee

		task.delay(2, function()
			if billboard then
				adornee:Destroy()
				billboard:Destroy()
			end
		end)
	end
end)

--====================================================================
-- REFRESH FUNCTION
--====================================================================
local refreshing = false

refreshAll = function()
	if refreshing then return end
	refreshing = true

	local ok1, invResult = pcall(function()
		return remote.requestInventoryRF:InvokeServer()
	end)
	local ok2, dataResult = pcall(function()
		return remote.requestDataRF:InvokeServer()
	end)

	if ok1 and invResult then
		data.creatures = invResult.creatures or {}
		data.creatureCount = invResult.creatureCount or 0
		data.creatureSlots = invResult.creatureSlots or 20
		data.eggs = invResult.eggs or {}
	end

	if ok2 and dataResult then
		data.coins = dataResult.coins or 0
		data.hatches = dataResult.activeHatches or {}
		data.eggPurchaseCount = dataResult.eggPurchaseCount or {}
		data.unlockedEggs = dataResult.unlockedEggs or {}
	end

	local ok3, placedResult = pcall(function()
		return remote.getPlacedCreaturesRF:InvokeServer()
	end)
	if ok3 and placedResult then
		data.placedCreatures = placedResult
	end

	local ok4, dailyResult = pcall(function()
		return remote.getDailyStatusRF:InvokeServer()
	end)
	if ok4 and dailyResult then
		data.loginData = dailyResult
	end

	local ok5, questResult = pcall(function()
		return remote.getQuestsRF:InvokeServer()
	end)
	if ok5 and questResult then
		data.quests = questResult
	end

	local ok6, achResult = pcall(function()
		return remote.getAchievementsRF:InvokeServer()
	end)
	if ok6 and achResult then
		data.achievements = achResult
	end

	local ok7, rbResult = pcall(function()
		return remote.getRebirthStatusRF:InvokeServer()
	end)
	if ok7 and rbResult then
		data.rebirthData = rbResult
	end

	-- Compute total income
	local totalInc = 0
	for cid, entry in pairs(data.creatures) do
		local def = CreatureConfig.Creatures[cid]
		if def then
			local mutMult = MutationModule and MutationModule.GetIncomeMultiplier(entry.mutation) or 1
			local lvlMult = 1.2 ^ ((entry.level or 1) - 1)
			totalInc += def.baseIncome * lvlMult * mutMult * entry.count
		end
	end
	data.totalIncome = totalInc

	-- Update top bar
	updateTopBar()

	-- Render the current panel
	renderPanel()

	refreshing = false
end

--====================================================================
-- TOP BAR UPDATE
--====================================================================
updateTopBar = function()
	coinAmount.Text = Theme.FormatNumber(data.coins)
	incomeLabel.Text = "+" .. Theme.FormatNumber(data.totalIncome) .. "/s"

	local rbData = data.rebirthData
	rebirthLabel.Text = Theme.Format.Rebirth .. " Lv." .. tostring(rbData.rebirthCount or 0)

	-- Weather
	local wDisplay = WeatherModule and WeatherModule.GetDisplayData(data.currentWeather)
	if wDisplay then
		weatherIcon.Text = wDisplay.icon
		weatherName.Text = wDisplay.name
		weatherIcon.TextColor3 = wDisplay.color
	end

	-- Event
	if data.currentEvent then
		local eDisplay = EventModule and EventModule.GetDisplayData(data.currentEvent)
		if eDisplay then
			eventLabel.Text = Theme.Format.Event .. " " .. eDisplay.name
			eventLabel.TextColor3 = eDisplay.color
		else
			eventLabel.Text = ""
		end
	else
		eventLabel.Text = ""
	end
end

--====================================================================
-- EVENT HANDLERS
--====================================================================
remote.coinUpdateRE.OnClientEvent:Connect(function(coins)
	data.coins = coins
	coinAmount.Text = Theme.FormatNumber(coins)
end)

remote.hatchCompleteRE.OnClientEvent:Connect(function(msg)
	HatchFX.Play(gui, {
		creatureName = msg.creatureName or "???",
		rarity = msg.rarity or "Unknown",
		mutationId = msg.mutationId,
		creatureId = msg.creatureId,
	})
	task.delay(0.3, function()
		showSnackbar("Hatched: " .. (msg.creatureName or "???") .. "!", 4, Theme.Colors.Success)
	end)
	refreshAll()
end)

remote.offlineIncomeResultRE.OnClientEvent:Connect(function(msg)
	if msg.earned and msg.earned > 0 then
		showSnackbar("Welcome back! +" .. Theme.FormatNumber(msg.earned) .. " coins earned offline.", 5, Theme.Colors.Secondary)
	end
	if msg.autoCompletedCount and msg.autoCompletedCount > 0 then
		showSnackbar(tostring(msg.autoCompletedCount) .. " hatch(es) completed while away!", 4, Theme.Colors.Success)
	end
	refreshAll()
end)

remote.placedCreatureUpdateRE.OnClientEvent:Connect(function(slotIndex, creatureId, placed)
	if placed then
		data.placedCreatures[slotIndex] = { creatureId = creatureId }
	else
		data.placedCreatures[slotIndex] = nil
	end
	if currentTab == "Ranch" then
		renderPanel()
	end
end)

remote.plotUpdateRE.OnClientEvent:Connect(function(plotIndex, ownerName)
	if ownerName == player.Name then
		data.plotIndex = plotIndex
		showSnackbar("Plot #" .. tostring(plotIndex) .. " claimed!", 3, Theme.Colors.Secondary)
	end
	refreshAll()
end)

remote.retentionUpdateRE.OnClientEvent:Connect(function(loginData, questsData, achievementsData, playtimeData)
	if loginData then data.loginData = loginData end
	if achievementsData then data.achievements = achievementsData end
	if playtimeData then data.playtime = playtimeData end
	if currentTab == "Quests" then
		refreshAll()
	end
end)

remote.weatherUpdateRE.OnClientEvent:Connect(function(weatherId, name, icon, colorStr)
	data.currentWeather = weatherId
	if name then
		weatherIcon.Text = icon or "☀"
		weatherName.Text = name
		showSnackbar("Weather changed to " .. name .. "!", 3.5, Color3.fromRGB(100, 140, 200))
		Popups.Show(gui, "weather", { weatherName = name })
	else
		local wd = WeatherModule and WeatherModule.GetDisplayData(weatherId)
		if wd then
			weatherIcon.Text = wd.icon
			weatherName.Text = wd.name
			weatherIcon.TextColor3 = wd.color
		end
	end
end)

remote.eventUpdateRE.OnClientEvent:Connect(function(eventId, displayData)
	if eventId and displayData then
		data.currentEvent = eventId
		eventLabel.Text = Theme.Format.Event .. " " .. displayData.name
		eventLabel.TextColor3 = displayData.color
		showSnackbar("Event: " .. displayData.name .. "!", 5, Theme.Colors.Primary)
		Popups.Show(gui, "event", { eventName = displayData.name })
	else
		data.currentEvent = nil
		eventLabel.Text = ""
		showSnackbar("Event ended", 3, Color3.fromRGB(150, 100, 50))
	end
end)

--====================================================================
-- AUTO-REFRESH
--====================================================================
local autoRefreshTimer = 0

RunService.Heartbeat:Connect(function(dt)
	autoRefreshTimer += dt
	if autoRefreshTimer >= 10 then
		autoRefreshTimer = 0
		task.spawn(function()
			local ok, dr = pcall(function()
				return remote.requestDataRF:InvokeServer()
			end)
			if ok and dr then
				data.coins = dr.coins or 0
				data.hatches = dr.activeHatches or {}
				coinAmount.Text = Theme.FormatNumber(data.coins)
			end
		end)
	end
end)

--====================================================================
-- INIT
--====================================================================
loadingText.Text = "Loading data..."
task.wait(0.5)

local ok, err = pcall(function()
	remote.collectOfflineRE:FireServer()
end)
if not ok then
	warn("[UI] Failed to fire CollectOfflineIncome:", err)
end

local plotOk, plotResult = pcall(function()
	return remote.claimPlotRF:InvokeServer()
end)
if plotOk and plotResult and plotResult.success then
	data.plotIndex = plotResult.plotIndex
	print("[UI] Claimed plot", data.plotIndex)
end

task.wait(0.3)
refreshAll()

-- Show UI
loadingOverlay.Visible = false
loadingOverlay:Destroy()
mainContainer.Visible = true
print("[UI] Production UI ready")

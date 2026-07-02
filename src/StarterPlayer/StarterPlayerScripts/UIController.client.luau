--[[
	MutantRanchUI.client.luau
	Phase 4 — Full Biopunk Ranch UI System
	Implements: HUD, Hatch Panel, Inventory, Creature Info, Shop,
	            Creature Book, Rebirth Panel, Toast Notifications
]]

local Players         = game:GetService("Players")
local RunService      = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService    = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player      = Players.LocalPlayer
local playerGui   = player:WaitForChild("PlayerGui")

-- ════════════════════════════════════════════
-- THEME
-- ════════════════════════════════════════════
local TC = {
	RanchSoil       = Color3.fromHex("#1A1209"),
	MutantGlow      = Color3.fromHex("#39FF14"),
	VoidPurple      = Color3.fromHex("#6B21A8"),
	ToxicAmber      = Color3.fromHex("#F59E0B"),
	FleshPink       = Color3.fromHex("#FF6B9D"),
	CrystalBlue     = Color3.fromHex("#22D3EE"),
	ShinyWhite      = Color3.fromHex("#F0FFF4"),
	CorruptionRed   = Color3.fromHex("#DC2626"),
	UISurface       = Color3.fromHex("#1E1B14"),
	UIBorder        = Color3.fromHex("#3D3520"),
	UIBottom        = Color3.fromHex("#12100B"),
	Text            = Color3.fromHex("#F0FFF4"),
	TextMuted       = Color3.fromHex("#8B7D5A"),
}

local RarityColors = {
	Common    = Color3.fromHex("#FFFFFF"),
	Uncommon  = Color3.fromHex("#4ADE80"),
	Rare      = Color3.fromHex("#22D3EE"),
	Epic      = Color3.fromHex("#A855F7"),
	Legendary = Color3.fromHex("#F59E0B"),
	Mythic    = Color3.fromHex("#FF6B9D"),
	Void      = Color3.fromHex("#6B21A8"),
}

-- ════════════════════════════════════════════
-- REMOTE WAIT
-- ════════════════════════════════════════════
local remotes = ReplicatedStorage:WaitForChild("MutantRanchRemotes", 15)
if not remotes then warn("[UI] MutantRanchRemotes missing") return end

local function getR(name) return remotes:FindFirstChild(name) end
local function safeInvoke(rf, ...)
	if not rf then return false, nil end
	local ok, res = pcall(rf.InvokeServer, rf, ...)
	return ok, res
end
local function safeEvent(re, ...)
	if re then pcall(re.FireServer, re, ...) end
end

local RF_Data      = getR("RequestPlayerData")
local RF_Inventory = getR("RequestInventory")
local RF_PurchaseEgg = getR("PurchaseEgg")
local RF_Hatch     = getR("CompleteHatch")
local RF_PerformRebirth = getR("PerformRebirth")
local RF_GetRebirthStatus = getR("GetRebirthStatus")
local RE_CoinUpdate = getR("CoinUpdate")
local RE_HatchComplete = getR("HatchComplete")
local RE_OfflineIncome = getR("OfflineIncomeResult")
local RE_CollectOffline = getR("CollectOfflineIncome")
local RE_CoinPopup  = getR("CoinPopup")

local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)

-- ════════════════════════════════════════════
-- HELPERS
-- ════════════════════════════════════════════
local function fmt(n)
	n = math.floor(n or 0)
	if n >= 1e9 then return string.format("%.1fB", n/1e9)
	elseif n >= 1e6 then return string.format("%.1fM", n/1e6)
	elseif n >= 1e3 then return string.format("%s,%03d", fmt(math.floor(n/1e3)), n%1e3)
	end
	return tostring(n)
end

local function addCorner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 16)
	c.Parent = parent
	return c
end

local function addStroke(parent, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color or TC.UIBorder
	s.Thickness = thickness or 1.5
	s.Parent = parent
	return s
end

local function addGradient(parent, top, bottom)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top or TC.UISurface),
		ColorSequenceKeypoint.new(1, bottom or TC.UIBottom),
	})
	g.Rotation = 90
	g.Parent = parent
	return g
end

local function newLabel(props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.TextColor3 = TC.Text
	l.Font = Enum.Font.GothamBold
	l.TextScaled = false
	for k,v in props do l[k] = v end
	return l
end

local function newButton(props)
	local b = Instance.new("TextButton")
	b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamBold
	b.TextColor3 = TC.Text
	b.AutoButtonColor = false
	for k,v in props do b[k] = v end
	addCorner(b, 12)
	-- Hover effect
	local baseColor = b.BackgroundColor3
	b.MouseEnter:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.15), {
			BackgroundColor3 = baseColor:Lerp(Color3.new(0,0,0), 0.15)
		}):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.15), {BackgroundColor3 = baseColor}):Play()
	end)
	return b
end

local function pulseMutation(frame, rarityColor)
	-- 2.5s breathing glow on UIStroke
	local stroke = frame:FindFirstChildOfClass("UIStroke")
	if not stroke then stroke = addStroke(frame, rarityColor) end
	task.spawn(function()
		while frame and frame.Parent do
			TweenService:Create(stroke, TweenInfo.new(1.25, Enum.EasingStyle.Sine), {Transparency = 0.2}):Play()
			task.wait(1.25)
			TweenService:Create(stroke, TweenInfo.new(1.25, Enum.EasingStyle.Sine), {Transparency = 0.85}):Play()
			task.wait(1.25)
		end
	end)
end

local function slideIn(frame, fromUDim2, toUDim2)
	frame.Position = fromUDim2
	frame.Visible = true
	TweenService:Create(frame, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = toUDim2}):Play()
end

local function slideOut(frame, toUDim2, onDone)
	TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = toUDim2}):Play()
	task.delay(0.35, function()
		frame.Visible = false
		if onDone then onDone() end
	end)
end

-- ════════════════════════════════════════════
-- ROOT SCREENGUI
-- ════════════════════════════════════════════
local sg = Instance.new("ScreenGui")
sg.Name = "MutantRanchUI"
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.Parent = playerGui

-- Dim overlay (reused for modals)
local dimOverlay = Instance.new("Frame")
dimOverlay.Name = "DimOverlay"
dimOverlay.Size = UDim2.new(1,0,1,0)
dimOverlay.BackgroundColor3 = Color3.new(0,0,0)
dimOverlay.BackgroundTransparency = 0.5
dimOverlay.ZIndex = 50
dimOverlay.Visible = false
dimOverlay.Parent = sg

-- ════════════════════════════════════════════
-- TOAST NOTIFICATION SYSTEM
-- ════════════════════════════════════════════
local toastStack = {}
local TOAST_WIDTH  = 300
local TOAST_HEIGHT = 64
local TOAST_PAD    = 8

local toastContainer = Instance.new("Frame")
toastContainer.Name = "ToastContainer"
toastContainer.Size = UDim2.new(0, TOAST_WIDTH, 1, 0)
toastContainer.Position = UDim2.new(1, -(TOAST_WIDTH + 12), 0, 80)
toastContainer.BackgroundTransparency = 1
toastContainer.ZIndex = 100
toastContainer.Parent = sg

local function showToast(icon, title, subtitle, borderColor, duration)
	if #toastStack >= 3 then
		local oldest = table.remove(toastStack, 1)
		if oldest and oldest.Parent then oldest:Destroy() end
	end
	duration = duration or 4

	local toast = Instance.new("Frame")
	toast.Size = UDim2.new(1, 0, 0, TOAST_HEIGHT)
	toast.Position = UDim2.new(1, 10, 0, (#toastStack) * (TOAST_HEIGHT + TOAST_PAD))
	toast.BackgroundColor3 = TC.UISurface
	toast.BorderSizePixel = 0
	toast.ZIndex = 100
	toast.Parent = toastContainer
	addCorner(toast, 10)
	addGradient(toast)

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(0, 4, 1, 0)
	bar.BackgroundColor3 = borderColor or TC.MutantGlow
	bar.BorderSizePixel = 0
	bar.ZIndex = 101
	bar.Parent = toast
	addCorner(bar, 4)

	local ico = newLabel({
		Parent = toast, ZIndex = 101,
		Size = UDim2.new(0,32,0,32),
		Position = UDim2.new(0,12,0.5,-16),
		Text = icon or "🔔", TextSize = 22,
	})

	local tTitle = newLabel({
		Parent = toast, ZIndex = 101,
		Size = UDim2.new(1,-60,0,22),
		Position = UDim2.new(0,52,0,10),
		Text = title or "", TextSize = 14,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local tSub = newLabel({
		Parent = toast, ZIndex = 101,
		Size = UDim2.new(1,-60,0,18),
		Position = UDim2.new(0,52,0,32),
		Text = subtitle or "", TextSize = 12,
		TextColor3 = TC.TextMuted,
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	table.insert(toastStack, toast)

	-- Slide in
	TweenService:Create(toast, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{Position = UDim2.new(0, 0, 0, (#toastStack-1) * (TOAST_HEIGHT + TOAST_PAD))}):Play()

	task.delay(duration, function()
		if not toast or not toast.Parent then return end
		TweenService:Create(toast, TweenInfo.new(0.25, Enum.EasingStyle.Quad),
			{Position = UDim2.new(1, 10, 0, toast.Position.Y.Offset)}):Play()
		task.delay(0.3, function()
			if toast and toast.Parent then toast:Destroy() end
			-- Remove from stack
			for i, t in toastStack do
				if t == toast then table.remove(toastStack, i) break end
			end
		end)
	end)
end

-- ════════════════════════════════════════════
-- HUD — TOP LEFT: CURRENCY BLOCK
-- ════════════════════════════════════════════
local currencyBlock = Instance.new("Frame")
currencyBlock.Name = "CurrencyBlock"
currencyBlock.Size = UDim2.new(0, 200, 0, 72)
currencyBlock.Position = UDim2.new(0, 12, 0, 12)
currencyBlock.BackgroundColor3 = TC.UISurface
currencyBlock.BorderSizePixel = 0
currencyBlock.Parent = sg
addCorner(currencyBlock, 16)
addStroke(currencyBlock, TC.UIBorder)
addGradient(currencyBlock)

-- Coin row
local coinRow = Instance.new("Frame")
coinRow.Size = UDim2.new(1,-16,0,30)
coinRow.Position = UDim2.new(0,8,0,6)
coinRow.BackgroundTransparency = 1
coinRow.Parent = currencyBlock

local coinIcon = newLabel({Parent=coinRow, Size=UDim2.new(0,24,1,0), Text="🪙", TextSize=18, Font=Enum.Font.GothamBold})

local coinAmountLabel = newLabel({
	Parent=coinRow, Size=UDim2.new(1,-28,1,0), Position=UDim2.new(0,28,0,0),
	Text="0", TextSize=18, Font=Enum.Font.GothamBold,
	TextColor3=TC.ToxicAmber, TextXAlignment=Enum.TextXAlignment.Left,
})

-- Gem row
local gemRow = Instance.new("Frame")
gemRow.Size = UDim2.new(1,-16,0,28)
gemRow.Position = UDim2.new(0,8,0,38)
gemRow.BackgroundTransparency = 1
gemRow.Parent = currencyBlock

local gemIcon = newLabel({Parent=gemRow, Size=UDim2.new(0,24,1,0), Text="💎", TextSize=16, Font=Enum.Font.GothamBold})

local gemAmountLabel = newLabel({
	Parent=gemRow, Size=UDim2.new(1,-28,1,0), Position=UDim2.new(0,28,0,0),
	Text="0", TextSize=16, Font=Enum.Font.Gotham,
	TextColor3=TC.CrystalBlue, TextXAlignment=Enum.TextXAlignment.Left,
})

-- Bounce animation on currency change
local function bounceCurrency(label, isGain)
	local baseColor = isGain and Color3.fromHex("#4ADE80") or Color3.fromHex("#DC2626")
	local origColor = label.TextColor3
	label.TextColor3 = baseColor
	TweenService:Create(label, TweenInfo.new(0.1, Enum.EasingStyle.Quad), {TextSize = label.TextSize * 1.25}):Play()
	task.delay(0.1, function()
		TweenService:Create(label, TweenInfo.new(0.1, Enum.EasingStyle.Quad), {TextSize = label.TextSize / 1.25}):Play()
	end)
	task.delay(0.8, function()
		if label and label.Parent then label.TextColor3 = origColor end
	end)
end

-- ════════════════════════════════════════════
-- HUD — TOP RIGHT: PLAYER INFO BLOCK
-- ════════════════════════════════════════════
local playerBlock = Instance.new("Frame")
playerBlock.Name = "PlayerBlock"
playerBlock.Size = UDim2.new(0, 200, 0, 60)
playerBlock.Position = UDim2.new(1,-212,0,12)
playerBlock.BackgroundColor3 = TC.UISurface
playerBlock.BorderSizePixel = 0
playerBlock.Parent = sg
addCorner(playerBlock, 16)
addStroke(playerBlock, TC.UIBorder)
addGradient(playerBlock)

local playerAvatar = Instance.new("ImageLabel")
playerAvatar.Size = UDim2.new(0,44,0,44)
playerAvatar.Position = UDim2.new(0,8,0.5,-22)
playerAvatar.BackgroundColor3 = TC.UIBorder
playerAvatar.BorderSizePixel = 0
playerAvatar.Parent = playerBlock
addCorner(playerAvatar, 22)
addStroke(playerAvatar, TC.MutantGlow)
task.spawn(function()
	local ok, img = pcall(function()
		return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
	end)
	if ok then playerAvatar.Image = img end
end)

local playerNameLabel = newLabel({
	Parent=playerBlock, Size=UDim2.new(1,-62,0,22),
	Position=UDim2.new(0,58,0,8),
	Text=player.DisplayName, TextSize=14,
	Font=Enum.Font.GothamBold,
	TextXAlignment=Enum.TextXAlignment.Left,
})

local playerSubLabel = newLabel({
	Parent=playerBlock, Size=UDim2.new(1,-62,0,18),
	Position=UDim2.new(0,58,0,30),
	Text="⭐ Lv 1   🔁 Rebirth 0", TextSize=11,
	Font=Enum.Font.Gotham, TextColor3=TC.TextMuted,
	TextXAlignment=Enum.TextXAlignment.Left,
})

-- ════════════════════════════════════════════
-- HUD — EVENT BANNER (top-center, conditional)
-- ════════════════════════════════════════════
local eventBanner = Instance.new("Frame")
eventBanner.Name = "EventBanner"
eventBanner.Size = UDim2.new(0.6, 0, 0, 38)
eventBanner.Position = UDim2.new(0.2, 0, 0, -44)
eventBanner.BackgroundColor3 = TC.VoidPurple
eventBanner.BorderSizePixel = 0
eventBanner.Visible = false
eventBanner.ZIndex = 10
eventBanner.Parent = sg
addCorner(eventBanner, 10)

local eventLabel = newLabel({
	Parent=eventBanner, ZIndex=11,
	Size=UDim2.new(1,-12,1,0),
	Position=UDim2.new(0,12,0,0),
	Text="⚡ Event Active!", TextSize=14,
	Font=Enum.Font.GothamBold,
	TextXAlignment=Enum.TextXAlignment.Left,
})

local function showEventBanner(text, color)
	eventBanner.BackgroundColor3 = color or TC.VoidPurple
	eventLabel.Text = text
	eventBanner.Visible = true
	slideIn(eventBanner, UDim2.new(0.2,0,0,-44), UDim2.new(0.2,0,0,80))
end
local function hideEventBanner()
	slideOut(eventBanner, UDim2.new(0.2,0,0,-44))
end

-- ════════════════════════════════════════════
-- HUD — BOTTOM ACTION BAR
-- ════════════════════════════════════════════
local actionBar = Instance.new("Frame")
actionBar.Name = "ActionBar"
actionBar.Size = UDim2.new(0, 370, 0, 80)
actionBar.Position = UDim2.new(0.5,-185,1, 100) -- starts off-screen
actionBar.BackgroundColor3 = TC.UISurface
actionBar.BorderSizePixel = 0
actionBar.Parent = sg
addCorner(actionBar, 20)
addStroke(actionBar, TC.UIBorder)
addGradient(actionBar)

local actionLayout = Instance.new("UIListLayout")
actionLayout.FillDirection = Enum.FillDirection.Horizontal
actionLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
actionLayout.VerticalAlignment = Enum.VerticalAlignment.Center
actionLayout.Padding = UDim.new(0, 6)
actionLayout.Parent = actionBar

local actionButtons = {}

local function createActionButton(icon, label, id)
	local btn = Instance.new("Frame")
	btn.Size = UDim2.new(0,64,0,64)
	btn.BackgroundColor3 = TC.UIBottom
	btn.BorderSizePixel = 0
	btn.Name = id
	btn.Parent = actionBar
	addCorner(btn, 14)

	local stroke = addStroke(btn, TC.UIBorder, 1.5)

	local ico = newLabel({
		Parent=btn, Size=UDim2.new(1,0,0,36), Position=UDim2.new(0,0,0,6),
		Text=icon, TextSize=26, Font=Enum.Font.GothamBold,
	})
	local lbl = newLabel({
		Parent=btn, Size=UDim2.new(1,0,0,16), Position=UDim2.new(0,0,0,44),
		Text=label, TextSize=10, Font=Enum.Font.Gotham, TextColor3=TC.TextMuted,
	})

	local clickable = Instance.new("TextButton")
	clickable.Size = UDim2.new(1,0,1,0)
	clickable.BackgroundTransparency = 1
	clickable.Text = ""
	clickable.ZIndex = btn.ZIndex + 1
	clickable.Parent = btn

	actionButtons[id] = {frame=btn, stroke=stroke, click=clickable}
	return clickable, btn, stroke
end

local function setActiveButton(id)
	for bid, data in actionButtons do
		if bid == id then
			TweenService:Create(data.stroke, TweenInfo.new(0.2), {Color=TC.MutantGlow, Thickness=2}):Play()
		else
			TweenService:Create(data.stroke, TweenInfo.new(0.2), {Color=TC.UIBorder, Thickness=1.5}):Play()
		end
	end
end

local hatchClick, _, _ = createActionButton("🥚","HATCH","hatch")
local bagClick, bagFrame, _   = createActionButton("🎒","BAG","bag")
local shopClick, _, _ = createActionButton("🏪","SHOP","shop")
local bookClick, _, _ = createActionButton("📖","BOOK","book")
local moreClick, _, _ = createActionButton("⚙️","MORE","more")

-- Notification badge on BAG
local bagBadge = Instance.new("Frame")
bagBadge.Size = UDim2.new(0,18,0,18)
bagBadge.Position = UDim2.new(1,-4,0,-4)
bagBadge.BackgroundColor3 = TC.CorruptionRed
bagBadge.BorderSizePixel = 0
bagBadge.Visible = false
bagBadge.ZIndex = 5
bagBadge.Parent = bagFrame
addCorner(bagBadge, 9)
local bagBadgeLabel = newLabel({Parent=bagBadge, ZIndex=6, Size=UDim2.new(1,0,1,0), Text="!", TextSize=11, Font=Enum.Font.GothamBold})

-- Staggered slide-up on load
task.spawn(function()
	task.wait(0.5)
	for i, id in {"hatch","bag","shop","book","more"} do
		task.delay((i-1)*0.08, function()
			local frame = actionButtons[id].frame
			frame.BackgroundTransparency = 1
			TweenService:Create(frame, TweenInfo.new(0.4, Enum.EasingStyle.Back), {BackgroundTransparency=0}):Play()
		end)
	end
	TweenService:Create(actionBar, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{Position = UDim2.new(0.5,-185,1,-90)}):Play()
end)

-- ════════════════════════════════════════════
-- PANEL MANAGER (max 2 open at once)
-- ════════════════════════════════════════════
local openPanels = {}

local function registerPanel(id, frame, openFn, closeFn)
	return {id=id, frame=frame, open=openFn, close=closeFn}
end

local panelRegistry = {}
local currentActivePanel = nil

local function closePanel(panel)
	if panel and panel.close then
		panel.close()
		if currentActivePanel == panel then currentActivePanel = nil end
	end
end

local function openPanel(panel)
	if currentActivePanel and currentActivePanel ~= panel then
		closePanel(currentActivePanel)
	end
	panel.open()
	currentActivePanel = panel
end

-- ════════════════════════════════════════════
-- HATCH PANEL
-- ════════════════════════════════════════════
local hatchPanel = Instance.new("Frame")
hatchPanel.Name = "HatchPanel"
hatchPanel.Size = UDim2.new(1,0,0.62,0)
hatchPanel.Position = UDim2.new(0,0,1,10) -- off-screen below
hatchPanel.BackgroundColor3 = TC.UISurface
hatchPanel.BorderSizePixel = 0
hatchPanel.ZIndex = 20
hatchPanel.Visible = false
hatchPanel.Parent = sg
addCorner(hatchPanel, 24)
addStroke(hatchPanel, TC.UIBorder)
addGradient(hatchPanel)
pulseMutation(hatchPanel, TC.MutantGlow)

-- Header
local hatchHeader = newLabel({
	Parent=hatchPanel, ZIndex=21,
	Size=UDim2.new(1,-60,0,44),
	Position=UDim2.new(0,20,0,8),
	Text="🥚 Egg Hatchery", TextSize=22,
	Font=Enum.Font.GothamBlack,
	TextXAlignment=Enum.TextXAlignment.Left,
})

local hatchClose = newButton({
	Parent=hatchPanel, ZIndex=21,
	Size=UDim2.new(0,36,0,36),
	Position=UDim2.new(1,-48,0,10),
	BackgroundColor3=TC.UIBorder, Text="✕", TextSize=18,
})

-- Egg scroll
local hatchScroll = Instance.new("ScrollingFrame")
hatchScroll.Size = UDim2.new(1,-24,1,-60)
hatchScroll.Position = UDim2.new(0,12,0,56)
hatchScroll.BackgroundTransparency = 1
hatchScroll.BorderSizePixel = 0
hatchScroll.ScrollBarThickness = 4
hatchScroll.ScrollBarImageColor3 = TC.UIBorder
hatchScroll.ZIndex = 21
hatchScroll.Parent = hatchPanel

local hatchGrid = Instance.new("UIGridLayout")
hatchGrid.CellSize = UDim2.new(0.3,-8,0,200)
hatchGrid.CellPadding = UDim2.new(0,8,0,8)
hatchGrid.Parent = hatchScroll

local EGG_DEFS = {
	{id="starter",  name="Starter Egg",  range="Common – Uncommon",  cost="50 Coins",  color=Color3.fromHex("#4ADE80"),  icon="🥚"},
	{id="mutant",   name="Mutant Egg",   range="Uncommon – Rare",    cost="500 Coins", color=Color3.fromHex("#22D3EE"),  icon="🧬"},
	{id="crystal",  name="Crystal Egg",  range="Rare – Epic",        cost="2,500 Coins",color=Color3.fromHex("#A855F7"), icon="💠"},
	{id="shadow",   name="Shadow Egg",   range="Epic – Legendary",   cost="500 💎",    color=Color3.fromHex("#F59E0B"),  icon="🌑"},
	{id="void",     name="Void Egg",     range="Mythic – Void",      cost="5,000 💎",  color=Color3.fromHex("#6B21A8"),  icon="🌀"},
	{id="golden",   name="Golden Egg",   range="Guaranteed Legendary+", cost="R$",    color=Color3.fromHex("#F59E0B"),  icon="✨"},
}

local function buildEggGrid()
	for _, child in hatchScroll:GetChildren() do
		if child:IsA("Frame") then child:Destroy() end
	end
	for _, egg in EGG_DEFS do
		local card = Instance.new("Frame")
		card.BackgroundColor3 = TC.UIBottom
		card.BorderSizePixel = 0
		card.ZIndex = 22
		card.Parent = hatchScroll
		addCorner(card, 14)
		addStroke(card, egg.color, 1)

		local eggIco = newLabel({
			Parent=card, ZIndex=23,
			Size=UDim2.new(1,0,0,70),
			Position=UDim2.new(0,0,0,8),
			Text=egg.icon, TextSize=48, Font=Enum.Font.GothamBold,
		})

		local eName = newLabel({
			Parent=card, ZIndex=23,
			Size=UDim2.new(1,-8,0,20),
			Position=UDim2.new(0,4,0,82),
			Text=egg.name, TextSize=13,
			Font=Enum.Font.GothamBold,
		})

		local eRange = newLabel({
			Parent=card, ZIndex=23,
			Size=UDim2.new(1,-8,0,16),
			Position=UDim2.new(0,4,0,102),
			Text=egg.range, TextSize=10,
			TextColor3=egg.color, Font=Enum.Font.Gotham,
		})

		local eCost = newLabel({
			Parent=card, ZIndex=23,
			Size=UDim2.new(1,-8,0,16),
			Position=UDim2.new(0,4,0,118),
			Text="🪙 " .. egg.cost, TextSize=11,
			TextColor3=TC.ToxicAmber, Font=Enum.Font.GothamBold,
		})

		local hatchBtn = newButton({
			Parent=card, ZIndex=23,
			Size=UDim2.new(1,-12,0,30),
			Position=UDim2.new(0,6,1,-38),
			BackgroundColor3=egg.color,
			Text="HATCH", TextSize=13,
			TextColor3=Color3.new(0,0,0),
		})
		hatchBtn.MouseButton1Click:Connect(function()
			local ok, res = safeInvoke(RF_PurchaseEgg, egg.id)
			if ok and res and res.success then
				showToast("🥚","Egg Hatching!", egg.name .. " incubating...", TC.MutantGlow)
				buildEggGrid()
			else
				local err = res and res.error or "Not enough currency!"
				showToast("❌","Purchase Failed", err, TC.CorruptionRed)
			end
		end)
	end
	local totalItems = #EGG_DEFS
	local rows = math.ceil(totalItems / 3)
	hatchScroll.CanvasSize = UDim2.new(0,0,0, rows * 208 + 8)
end

local HP_OPEN  = UDim2.new(0,0,0.38,0)
local HP_CLOSE = UDim2.new(0,0,1,10)

local hatchPanelObj = {
	frame = hatchPanel,
	open = function()
		buildEggGrid()
		setActiveButton("hatch")
		slideIn(hatchPanel, HP_CLOSE, HP_OPEN)
	end,
	close = function()
		slideOut(hatchPanel, HP_CLOSE)
		setActiveButton(nil)
	end,
}
hatchClose.MouseButton1Click:Connect(function() closePanel(hatchPanelObj) end)
hatchClick.MouseButton1Click:Connect(function()
	if hatchPanel.Visible and hatchPanel.Position == HP_OPEN then
		closePanel(hatchPanelObj)
	else
		openPanel(hatchPanelObj)
	end
end)

-- ════════════════════════════════════════════
-- HATCH REVEAL ANIMATION
-- ════════════════════════════════════════════
local function playHatchReveal(creatureName, rarityName)
	local rarityColor = RarityColors[rarityName] or TC.ShinyWhite

	-- Dim overlay
	dimOverlay.Visible = true
	dimOverlay.BackgroundTransparency = 1
	TweenService:Create(dimOverlay, TweenInfo.new(0.5), {BackgroundTransparency = 0.5}):Play()

	local revealFrame = Instance.new("Frame")
	revealFrame.Size = UDim2.new(0,360,0,480)
	revealFrame.Position = UDim2.new(0.5,-180,0.5,-240)
	revealFrame.BackgroundColor3 = TC.UISurface
	revealFrame.BorderSizePixel = 0
	revealFrame.ZIndex = 60
	revealFrame.Parent = sg
	addCorner(revealFrame, 20)
	addStroke(revealFrame, rarityColor, 3)
	addGradient(revealFrame)
	pulseMutation(revealFrame, rarityColor)

	-- Egg shake placeholder (ViewportFrame would need actual 3D model)
	local eggDisplay = newLabel({
		Parent=revealFrame, ZIndex=61,
		Size=UDim2.new(1,0,0,180),
		Position=UDim2.new(0,0,0,20),
		Text="🥚", TextSize=100,
	})

	-- Shake tween
	task.spawn(function()
		for i = 1, 6 do
			TweenService:Create(eggDisplay, TweenInfo.new(0.08, Enum.EasingStyle.Linear),
				{Position = UDim2.new(0, (i%2==0 and 8 or -8), 0, 20)}):Play()
			task.wait(0.09)
		end
		eggDisplay.Position = UDim2.new(0,0,0,20)

		-- Flash
		task.wait(0.3)
		local flash = Instance.new("Frame")
		flash.Size = UDim2.new(1,0,1,0)
		flash.BackgroundColor3 = Color3.new(1,1,1)
		flash.BackgroundTransparency = 0
		flash.ZIndex = 70
		flash.Parent = sg
		TweenService:Create(flash, TweenInfo.new(0.4), {BackgroundTransparency = 1}):Play()
		task.delay(0.45, function() flash:Destroy() end)

		-- Creature reveal
		task.wait(0.2)
		eggDisplay.Text = "✨"
		eggDisplay.TextSize = 80

		-- Rarity banner
		local rarityBanner = Instance.new("Frame")
		rarityBanner.Size = UDim2.new(1,0,0,48)
		rarityBanner.Position = UDim2.new(0,0,0,200)
		rarityBanner.BackgroundColor3 = rarityColor
		rarityBanner.BorderSizePixel = 0
		rarityBanner.ZIndex = 62
		rarityBanner.Parent = revealFrame
		local rarityLbl = newLabel({
			Parent=rarityBanner, ZIndex=63,
			Size=UDim2.new(1,0,1,0),
			Text=string.upper(rarityName), TextSize=24,
			Font=Enum.Font.GothamBlack,
			TextColor3=Color3.new(0,0,0),
		})
		rarityBanner.Position = UDim2.new(0,0,0,-48)
		TweenService:Create(rarityBanner, TweenInfo.new(0.4, Enum.EasingStyle.Back),
			{Position = UDim2.new(0,0,0,200)}):Play()

		local nameLbl = newLabel({
			Parent=revealFrame, ZIndex=62,
			Size=UDim2.new(1,-20,0,36),
			Position=UDim2.new(0,10,0,258),
			Text=creatureName, TextSize=26,
			Font=Enum.Font.GothamBlack,
			TextColor3=rarityColor,
		})

		-- Buttons
		local addBtn = newButton({
			Parent=revealFrame, ZIndex=62,
			Size=UDim2.new(0.47,-6,0,44),
			Position=UDim2.new(0,8,1,-56),
			BackgroundColor3=TC.MutantGlow,
			Text="🏠 Add to Ranch", TextSize=13,
			TextColor3=Color3.new(0,0,0),
		})

		local sellBtn = newButton({
			Parent=revealFrame, ZIndex=62,
			Size=UDim2.new(0.47,-6,0,44),
			Position=UDim2.new(0.53,-2,1,-56),
			BackgroundColor3=TC.UIBorder,
			Text="💸 Sell", TextSize=13,
		})

		local function closeReveal()
			TweenService:Create(dimOverlay, TweenInfo.new(0.3), {BackgroundTransparency=1}):Play()
			task.delay(0.35, function() dimOverlay.Visible = false end)
			revealFrame:Destroy()
		end

		addBtn.MouseButton1Click:Connect(function()
			showToast("🏠","Added to Ranch!", creatureName .. " placed.", TC.MutantGlow)
			closeReveal()
		end)
		sellBtn.MouseButton1Click:Connect(function()
			showToast("💸","Creature Sold!", "Earned some coins.", TC.ToxicAmber)
			closeReveal()
		end)
	end)
end

-- Wire up HatchComplete event
if RE_HatchComplete then
	RE_HatchComplete.OnClientEvent:Connect(function(data)
		if data and data.creatureName then
			playHatchReveal(data.creatureName, data.rarity or "Common")
		end
	end)
end

-- ════════════════════════════════════════════
-- INVENTORY / BAG PANEL
-- ════════════════════════════════════════════
local invPanel = Instance.new("Frame")
invPanel.Name = "InventoryPanel"
invPanel.Size = UDim2.new(0.42,0,1,-100)
invPanel.Position = UDim2.new(-0.45,0,0,0)
invPanel.BackgroundColor3 = TC.UISurface
invPanel.BorderSizePixel = 0
invPanel.ZIndex = 20
invPanel.Visible = false
invPanel.Parent = sg
addCorner(invPanel, 20)
addStroke(invPanel, TC.UIBorder)
addGradient(invPanel)

local invHeader = newLabel({
	Parent=invPanel, ZIndex=21,
	Size=UDim2.new(1,-56,0,44),
	Position=UDim2.new(0,16,0,8),
	Text="🎒 My Collection", TextSize=20,
	Font=Enum.Font.GothamBlack,
	TextXAlignment=Enum.TextXAlignment.Left,
})

local invClose = newButton({
	Parent=invPanel, ZIndex=21,
	Size=UDim2.new(0,32,0,32),
	Position=UDim2.new(1,-42,0,12),
	BackgroundColor3=TC.UIBorder, Text="✕", TextSize=16,
})

-- Tabs
local invTabBar = Instance.new("Frame")
invTabBar.Size = UDim2.new(1,-16,0,36)
invTabBar.Position = UDim2.new(0,8,0,54)
invTabBar.BackgroundColor3 = TC.UIBottom
invTabBar.BorderSizePixel = 0
invTabBar.ZIndex = 21
invTabBar.Parent = invPanel
addCorner(invTabBar, 10)

local invTabLayout = Instance.new("UIListLayout")
invTabLayout.FillDirection = Enum.FillDirection.Horizontal
invTabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
invTabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
invTabLayout.Padding = UDim.new(0,4)
invTabLayout.Parent = invTabBar

local invTabs = {}
local activeInvTab = "Creatures"

local function createInvTab(name)
	local btn = newButton({
		Parent=invTabBar, ZIndex=22,
		Size=UDim2.new(0.32,0,0,28),
		BackgroundColor3 = name=="Creatures" and TC.MutantGlow or TC.UIBorder,
		Text=name, TextSize=12,
		TextColor3 = name=="Creatures" and Color3.new(0,0,0) or TC.Text,
	})
	invTabs[name] = btn
	return btn
end

local invCreaturesTab = createInvTab("Creatures")
local invEggsTab = createInvTab("Eggs")
local invItemsTab = createInvTab("Items")

-- Scroll content
local invScroll = Instance.new("ScrollingFrame")
invScroll.Size = UDim2.new(1,-8,1,-108)
invScroll.Position = UDim2.new(0,4,0,100)
invScroll.BackgroundTransparency = 1
invScroll.BorderSizePixel = 0
invScroll.ScrollBarThickness = 4
invScroll.ScrollBarImageColor3 = TC.UIBorder
invScroll.ZIndex = 21
invScroll.Parent = invPanel

local invLayout = Instance.new("UIListLayout")
invLayout.SortOrder = Enum.SortOrder.LayoutOrder
invLayout.Padding = UDim.new(0,6)
invLayout.Parent = invScroll

local function clearScroll(scroll)
	for _, c in scroll:GetChildren() do
		if c:IsA("Frame") then c:Destroy() end
	end
end

local function buildCreatureList()
	clearScroll(invScroll)
	local ok, inv = safeInvoke(RF_Inventory)
	if not ok or not inv then
		local empty = newLabel({
			Parent=invScroll, ZIndex=22, Size=UDim2.new(1,-8,0,40),
			Text="No creatures yet — hatch some eggs!", TextSize=13, TextColor3=TC.TextMuted,
		})
		return
	end

	local i = 0
	for creatureId, entry in (inv.creatures or {}) do
		local def = CreatureConfig.Creatures[creatureId]
		if not def then continue end
		local rarityColor = RarityColors[def.rarity] or TC.ShinyWhite
		local happiness = math.random(40,100) -- placeholder

		local card = Instance.new("Frame")
		card.Size = UDim2.new(1,-8,0,78)
		card.BackgroundColor3 = TC.UIBottom
		card.BorderSizePixel = 0
		card.LayoutOrder = i
		card.ZIndex = 22
		card.Parent = invScroll
		addCorner(card, 10)
		addStroke(card, rarityColor, 1)

		-- Rarity bar left
		local rBar = Instance.new("Frame")
		rBar.Size = UDim2.new(0,4,1,0)
		rBar.BackgroundColor3 = rarityColor
		rBar.BorderSizePixel = 0
		rBar.ZIndex = 23
		rBar.Parent = card
		addCorner(rBar, 4)

		local cName = newLabel({
			Parent=card, ZIndex=23,
			Size=UDim2.new(0.6,0,0,20),
			Position=UDim2.new(0,12,0,6),
			Text=def.name, TextSize=14, Font=Enum.Font.GothamBold,
			TextXAlignment=Enum.TextXAlignment.Left,
		})

		-- Rarity pill
		local rarityPill = Instance.new("Frame")
		rarityPill.Size = UDim2.new(0,72,0,18)
		rarityPill.Position = UDim2.new(1,-80,0,6)
		rarityPill.BackgroundColor3 = rarityColor
		rarityPill.BorderSizePixel = 0
		rarityPill.ZIndex = 23
		rarityPill.Parent = card
		addCorner(rarityPill, 9)
		local rPillLabel = newLabel({
			Parent=rarityPill, ZIndex=24,
			Size=UDim2.new(1,0,1,0),
			Text=string.upper(def.rarity), TextSize=9,
			Font=Enum.Font.GothamBlack, TextColor3=Color3.new(0,0,0),
		})

		local incomeRate = (def.baseIncome or 5) * (entry.count or 1)
		local incomeLabel = newLabel({
			Parent=card, ZIndex=23,
			Size=UDim2.new(0.7,0,0,16),
			Position=UDim2.new(0,12,0,28),
			Text="💰 +" .. fmt(incomeRate) .. "/min", TextSize=11,
			TextColor3=TC.ToxicAmber, TextXAlignment=Enum.TextXAlignment.Left,
		})

		-- Happiness bar
		local happyLbl = newLabel({
			Parent=card, ZIndex=23,
			Size=UDim2.new(1,-16,0,14),
			Position=UDim2.new(0,12,0,46),
			Text=(happiness < 30 and "😞 " or "❤️ ") .. happiness .. "% happy",
			TextSize=11, TextColor3=(happiness < 30 and TC.ToxicAmber or TC.MutantGlow),
			TextXAlignment=Enum.TextXAlignment.Left,
		})

		-- Count badge
		local cCount = newLabel({
			Parent=card, ZIndex=23,
			Size=UDim2.new(0,40,0,16),
			Position=UDim2.new(1,-52,0,28),
			Text="x" .. tostring(entry.count or 1), TextSize=12,
			Font=Enum.Font.GothamBold, TextColor3=TC.TextMuted,
			TextXAlignment=Enum.TextXAlignment.Right,
		})

		-- Action buttons
		local btnRow = Instance.new("Frame")
		btnRow.Size = UDim2.new(1,-12,0,22)
		btnRow.Position = UDim2.new(0,8,1,-28)
		btnRow.BackgroundTransparency = 1
		btnRow.ZIndex = 23
		btnRow.Parent = card

		local bLayout = Instance.new("UIListLayout")
		bLayout.FillDirection = Enum.FillDirection.Horizontal
		bLayout.Padding = UDim.new(0,4)
		bLayout.Parent = btnRow

		local function miniBtn(txt, col)
			return newButton({
				Parent=btnRow, ZIndex=24,
				Size=UDim2.new(0,60,1,0),
				BackgroundColor3=col,
				Text=txt, TextSize=10,
			})
		end

		local placeBtn = miniBtn("PLACE", TC.MutantGlow)
		placeBtn.TextColor3 = Color3.new(0,0,0)
		local sellBtn = miniBtn("SELL", TC.CorruptionRed)
		local infoBtn = miniBtn("INFO", TC.CrystalBlue)

		infoBtn.MouseButton1Click:Connect(function()
			-- Will show creature info panel (defined later)
			showToast("📋","Creature Info", def.name .. " — " .. def.rarity, rarityColor)
		end)

		i += 1
	end

	invScroll.CanvasSize = UDim2.new(0,0,0, i * 84 + 10)
end

local function switchInvTab(tabName)
	activeInvTab = tabName
	for tName, btn in invTabs do
		if tName == tabName then
			btn.BackgroundColor3 = TC.MutantGlow
			btn.TextColor3 = Color3.new(0,0,0)
		else
			btn.BackgroundColor3 = TC.UIBorder
			btn.TextColor3 = TC.Text
		end
	end
	buildCreatureList()
end

invCreaturesTab.MouseButton1Click:Connect(function() switchInvTab("Creatures") end)
invEggsTab.MouseButton1Click:Connect(function() switchInvTab("Eggs") end)
invItemsTab.MouseButton1Click:Connect(function() switchInvTab("Items") end)

local IP_OPEN  = UDim2.new(0,8,0,8)
local IP_CLOSE = UDim2.new(-0.45,0,0,0)

local invPanelObj = {
	frame = invPanel,
	open = function()
		buildCreatureList()
		setActiveButton("bag")
		slideIn(invPanel, IP_CLOSE, IP_OPEN)
	end,
	close = function()
		slideOut(invPanel, IP_CLOSE)
		setActiveButton(nil)
	end,
}
invClose.MouseButton1Click:Connect(function() closePanel(invPanelObj) end)
bagClick.MouseButton1Click:Connect(function()
	if invPanel.Visible then closePanel(invPanelObj) else openPanel(invPanelObj) end
end)

-- ════════════════════════════════════════════
-- SHOP PANEL
-- ════════════════════════════════════════════
local shopPanel = Instance.new("Frame")
shopPanel.Name = "ShopPanel"
shopPanel.Size = UDim2.new(0.52,0,1,-100)
shopPanel.Position = UDim2.new(1.05,0,0,0)
shopPanel.BackgroundColor3 = TC.UISurface
shopPanel.BorderSizePixel = 0
shopPanel.ZIndex = 20
shopPanel.Visible = false
shopPanel.Parent = sg
addCorner(shopPanel, 20)
addStroke(shopPanel, TC.UIBorder)
addGradient(shopPanel)

local shopHeader = newLabel({
	Parent=shopPanel, ZIndex=21,
	Size=UDim2.new(1,-56,0,44),
	Position=UDim2.new(0,16,0,8),
	Text="🏪 Ranch Shop", TextSize=20,
	Font=Enum.Font.GothamBlack,
	TextXAlignment=Enum.TextXAlignment.Left,
})

local shopClose = newButton({
	Parent=shopPanel, ZIndex=21,
	Size=UDim2.new(0,32,0,32),
	Position=UDim2.new(1,-42,0,12),
	BackgroundColor3=TC.UIBorder, Text="✕", TextSize=16,
})

-- Shop tab bar
local shopTabBar = Instance.new("Frame")
shopTabBar.Size = UDim2.new(1,-16,0,36)
shopTabBar.Position = UDim2.new(0,8,0,54)
shopTabBar.BackgroundColor3 = TC.UIBottom
shopTabBar.BorderSizePixel = 0
shopTabBar.ZIndex = 21
shopTabBar.Parent = shopPanel
addCorner(shopTabBar, 10)

local shopTabLayout = Instance.new("UIListLayout")
shopTabLayout.FillDirection = Enum.FillDirection.Horizontal
shopTabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
shopTabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
shopTabLayout.Padding = UDim.new(0,2)
shopTabLayout.Parent = shopTabBar

local shopTabs = {}
local activeShopTab = "Ranch"
local function createShopTab(name)
	local btn = newButton({
		Parent=shopTabBar, ZIndex=22,
		Size=UDim2.new(0.24,-2,0,28),
		BackgroundColor3 = name=="Ranch" and TC.ToxicAmber or TC.UIBorder,
		Text=name, TextSize=11,
		TextColor3 = name=="Ranch" and Color3.new(0,0,0) or TC.Text,
	})
	shopTabs[name] = btn
	return btn
end
createShopTab("Ranch")
createShopTab("Food")
createShopTab("Boosts")
createShopTab("Premium")

local SHOP_ITEMS = {
	Ranch = {
		{name="Deluxe Pen Slot x2", desc="Adds 2 pen slots to any zone", cost="1,200 🪙", icon="🏠"},
		{name="Zone: Mutation Marsh", desc="Unlock the Mutation Marsh zone", cost="500 🪙", icon="🌿"},
		{name="Glowing Fence Pack", desc="Cosmetic neon fence for your ranch", cost="300 🪙", icon="✨"},
		{name="Signboard Upgrade", desc="Custom font for your ranch name sign", cost="100 🪙", icon="📋"},
	},
	Food = {
		{name="Basic Feed", desc="Boosts happiness +10%", cost="50 🪙", icon="🌾"},
		{name="Luxury Feed", desc="Boosts happiness +30%, income +10% 1h", cost="200 🪙", icon="🍖"},
		{name="Happiness Booster", desc="All creatures +50% happiness instantly", cost="500 🪙", icon="💖"},
	},
	Boosts = {
		{name="Income Boost 1h", desc="+50% income for 1 hour", cost="300 🪙", icon="⚡"},
		{name="Income Boost 8h", desc="+50% income for 8 hours", cost="800 🪙", icon="⚡"},
		{name="Hatch Luck Boost", desc="+25% luck on next 5 hatches", cost="250 🪙", icon="🍀"},
		{name="Mutation Chance x2", desc="Double mutation roll next 10 hatches", cost="600 🪙", icon="🧬"},
	},
	Premium = {
		{name="Golden Egg", desc="Guaranteed Legendary+ creature", cost="R$ 99", icon="✨", isRobux=true},
		{name="VIP Ranch Pass", desc="2x income forever + exclusive creatures", cost="R$ 499", icon="👑", isRobux=true},
		{name="Gem Pack x100", desc="100 premium gems", cost="R$ 49", icon="💎", isRobux=true},
	},
}

local shopScroll = Instance.new("ScrollingFrame")
shopScroll.Size = UDim2.new(1,-8,1,-108)
shopScroll.Position = UDim2.new(0,4,0,100)
shopScroll.BackgroundTransparency = 1
shopScroll.BorderSizePixel = 0
shopScroll.ScrollBarThickness = 4
shopScroll.ScrollBarImageColor3 = TC.UIBorder
shopScroll.ZIndex = 21
shopScroll.Parent = shopPanel

local shopListLayout = Instance.new("UIListLayout")
shopListLayout.SortOrder = Enum.SortOrder.LayoutOrder
shopListLayout.Padding = UDim.new(0,6)
shopListLayout.Parent = shopScroll

local function buildShopItems(tabName)
	clearScroll(shopScroll)
	local items = SHOP_ITEMS[tabName] or {}
	for i, item in items do
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1,-8,0,72)
		card.BackgroundColor3 = TC.UIBottom
		card.BorderSizePixel = 0
		card.LayoutOrder = i
		card.ZIndex = 22
		card.Parent = shopScroll
		addCorner(card, 10)

		local icoLbl = newLabel({
			Parent=card, ZIndex=23,
			Size=UDim2.new(0,48,1,0),
			Text=item.icon, TextSize=28,
		})

		local nameLbl = newLabel({
			Parent=card, ZIndex=23,
			Size=UDim2.new(0.5,0,0,22),
			Position=UDim2.new(0,52,0,8),
			Text=item.name, TextSize=13,
			Font=Enum.Font.GothamBold,
			TextXAlignment=Enum.TextXAlignment.Left,
		})

		local descLbl = newLabel({
			Parent=card, ZIndex=23,
			Size=UDim2.new(0.6,0,0,16),
			Position=UDim2.new(0,52,0,30),
			Text=item.desc, TextSize=10,
			TextColor3=TC.TextMuted,
			TextXAlignment=Enum.TextXAlignment.Left,
		})

		local costLbl = newLabel({
			Parent=card, ZIndex=23,
			Size=UDim2.new(0.3,0,0,18),
			Position=UDim2.new(0.68,0,0,8),
			Text=item.cost, TextSize=12,
			Font=Enum.Font.GothamBold,
			TextColor3 = item.isRobux and Color3.fromHex("#FCFC00") or TC.ToxicAmber,
			TextXAlignment=Enum.TextXAlignment.Right,
		})

		if item.isRobux then
			local badge = Instance.new("Frame")
			badge.Size = UDim2.new(0,26,0,14)
			badge.Position = UDim2.new(0.68,0,0,28)
			badge.BackgroundColor3 = Color3.fromHex("#00B06F")
			badge.BorderSizePixel = 0
			badge.ZIndex = 23
			badge.Parent = card
			addCorner(badge, 7)
			newLabel({Parent=badge, ZIndex=24, Size=UDim2.new(1,0,1,0), Text="R$", TextSize=9, Font=Enum.Font.GothamBlack, TextColor3=Color3.new(1,1,1)})
		end

		local buyBtn = newButton({
			Parent=card, ZIndex=23,
			Size=UDim2.new(0,70,0,32),
			Position=UDim2.new(1,-80,0.5,-16),
			BackgroundColor3=TC.ToxicAmber,
			Text="BUY", TextSize=13,
			TextColor3=Color3.new(0,0,0),
		})
		buyBtn.MouseButton1Click:Connect(function()
			showToast("🏪","Purchase Sent", item.name .. " — processing.", TC.ToxicAmber)
		end)
	end
	shopScroll.CanvasSize = UDim2.new(0,0,0, #items * 78 + 10)
end

for tabName, btn in shopTabs do
	btn.MouseButton1Click:Connect(function()
		activeShopTab = tabName
		for tn, b in shopTabs do
			b.BackgroundColor3 = tn == tabName and TC.ToxicAmber or TC.UIBorder
			b.TextColor3 = tn == tabName and Color3.new(0,0,0) or TC.Text
		end
		buildShopItems(tabName)
	end)
end

local SP_OPEN  = UDim2.new(0.47,0,0,8)
local SP_CLOSE = UDim2.new(1.05,0,0,0)

local shopPanelObj = {
	frame = shopPanel,
	open = function()
		buildShopItems(activeShopTab)
		setActiveButton("shop")
		slideIn(shopPanel, SP_CLOSE, SP_OPEN)
	end,
	close = function()
		slideOut(shopPanel, SP_CLOSE)
		setActiveButton(nil)
	end,
}
shopClose.MouseButton1Click:Connect(function() closePanel(shopPanelObj) end)
shopClick.MouseButton1Click:Connect(function()
	if shopPanel.Visible then closePanel(shopPanelObj) else openPanel(shopPanelObj) end
end)

-- ════════════════════════════════════════════
-- CREATURE BOOK (Pokédex)
-- ════════════════════════════════════════════
local bookPanel = Instance.new("Frame")
bookPanel.Name = "CreatureBook"
bookPanel.Size = UDim2.new(0.92,0,0.88,0)
bookPanel.Position = UDim2.new(0.04,0,1,10)
bookPanel.BackgroundColor3 = TC.UISurface
bookPanel.BorderSizePixel = 0
bookPanel.ZIndex = 30
bookPanel.Visible = false
bookPanel.Parent = sg
addCorner(bookPanel, 22)
addStroke(bookPanel, TC.UIBorder)
addGradient(bookPanel)

local bookHeader = newLabel({
	Parent=bookPanel, ZIndex=31,
	Size=UDim2.new(1,-56,0,44),
	Position=UDim2.new(0,20,0,8),
	Text="📖 Creature Book", TextSize=22,
	Font=Enum.Font.GothamBlack,
	TextXAlignment=Enum.TextXAlignment.Left,
})

local bookClose = newButton({
	Parent=bookPanel, ZIndex=31,
	Size=UDim2.new(0,36,0,36),
	Position=UDim2.new(1,-48,0,10),
	BackgroundColor3=TC.UIBorder, Text="✕", TextSize=18,
})

-- Progress bar
local bookProgressBg = Instance.new("Frame")
bookProgressBg.Size = UDim2.new(1,-24,0,16)
bookProgressBg.Position = UDim2.new(0,12,0,58)
bookProgressBg.BackgroundColor3 = TC.UIBottom
bookProgressBg.BorderSizePixel = 0
bookProgressBg.ZIndex = 31
bookProgressBg.Parent = bookPanel
addCorner(bookProgressBg, 8)

local bookProgressFill = Instance.new("Frame")
bookProgressFill.Size = UDim2.new(0.25,0,1,0) -- placeholder 25%
bookProgressFill.BackgroundColor3 = TC.MutantGlow
bookProgressFill.BorderSizePixel = 0
bookProgressFill.ZIndex = 32
bookProgressFill.Parent = bookProgressBg
addCorner(bookProgressFill, 8)

local bookProgressLabel = newLabel({
	Parent=bookPanel, ZIndex=31,
	Size=UDim2.new(1,-24,0,16),
	Position=UDim2.new(0,12,0,76),
	Text="Discovered: 2 / 48 Creatures", TextSize=11,
	TextColor3=TC.TextMuted, TextXAlignment=Enum.TextXAlignment.Left,
})

-- Grid
local bookScroll = Instance.new("ScrollingFrame")
bookScroll.Size = UDim2.new(1,-16,1,-108)
bookScroll.Position = UDim2.new(0,8,0,100)
bookScroll.BackgroundTransparency = 1
bookScroll.BorderSizePixel = 0
bookScroll.ScrollBarThickness = 4
bookScroll.ScrollBarImageColor3 = TC.UIBorder
bookScroll.ZIndex = 31
bookScroll.Parent = bookPanel

local bookGrid = Instance.new("UIGridLayout")
bookGrid.CellSize = UDim2.new(0.22,-8,0,140)
bookGrid.CellPadding = UDim2.new(0,8,0,8)
bookGrid.Parent = bookScroll

local BOOK_CREATURES = {
	{name="Blobkin",    rarity="Common",    discovered=true,  icon="🫧"},
	{name="Spikemaw",   rarity="Uncommon",  discovered=true,  icon="🦔"},
	{name="Fluffalo",   rarity="Rare",      discovered=false, icon="🐑"},
	{name="Gloomfin",   rarity="Rare",      discovered=false, icon="🐟"},
	{name="Crunchback", rarity="Epic",      discovered=false, icon="🐢"},
	{name="Vexling",    rarity="Legendary", discovered=false, icon="👻"},
}

local function buildBookGrid()
	for _, c in bookScroll:GetChildren() do
		if c:IsA("Frame") then c:Destroy() end
	end

	for _, creature in BOOK_CREATURES do
		local rarityColor = RarityColors[creature.rarity] or TC.ShinyWhite

		local card = Instance.new("Frame")
		card.BackgroundColor3 = TC.UIBottom
		card.BorderSizePixel = 0
		card.ZIndex = 32
		card.Parent = bookScroll
		addCorner(card, 12)
		addStroke(card, creature.discovered and rarityColor or TC.UIBorder)

		if creature.discovered then
			local ico = newLabel({
				Parent=card, ZIndex=33,
				Size=UDim2.new(1,0,0,72),
				Position=UDim2.new(0,0,0,6),
				Text=creature.icon, TextSize=44,
			})
			local nameLbl = newLabel({
				Parent=card, ZIndex=33,
				Size=UDim2.new(1,-8,0,18),
				Position=UDim2.new(0,4,0,80),
				Text=creature.name, TextSize=12,
				Font=Enum.Font.GothamBold,
			})
			local rBadge = Instance.new("Frame")
			rBadge.Size = UDim2.new(1,-8,0,16)
			rBadge.Position = UDim2.new(0,4,0,100)
			rBadge.BackgroundColor3 = rarityColor
			rBadge.BorderSizePixel = 0
			rBadge.ZIndex = 33
			rBadge.Parent = card
			addCorner(rBadge, 8)
			newLabel({
				Parent=rBadge, ZIndex=34,
				Size=UDim2.new(1,0,1,0),
				Text=string.upper(creature.rarity), TextSize=8,
				Font=Enum.Font.GothamBlack, TextColor3=Color3.new(0,0,0),
			})
		else
			-- Silhouette
			local silhouette = newLabel({
				Parent=card, ZIndex=33,
				Size=UDim2.new(1,0,0,72),
				Position=UDim2.new(0,0,0,6),
				Text="❓", TextSize=40,
				TextColor3=Color3.new(0.1,0.1,0.1),
			})
			local lockLbl = newLabel({
				Parent=card, ZIndex=33,
				Size=UDim2.new(1,-8,0,18),
				Position=UDim2.new(0,4,0,80),
				Text="🔒 Undiscovered", TextSize=10,
				TextColor3=TC.TextMuted,
			})
			local unknownBadge = Instance.new("Frame")
			unknownBadge.Size = UDim2.new(1,-8,0,16)
			unknownBadge.Position = UDim2.new(0,4,0,100)
			unknownBadge.BackgroundColor3 = TC.UIBorder
			unknownBadge.BorderSizePixel = 0
			unknownBadge.ZIndex = 33
			unknownBadge.Parent = card
			addCorner(unknownBadge, 8)
			newLabel({Parent=unknownBadge, ZIndex=34, Size=UDim2.new(1,0,1,0), Text="UNKNOWN", TextSize=8, Font=Enum.Font.GothamBlack, TextColor3=TC.TextMuted})
		end
	end

	local rows = math.ceil(#BOOK_CREATURES / 4)
	bookScroll.CanvasSize = UDim2.new(0,0,0, rows * 148 + 8)
end

local BK_OPEN  = UDim2.new(0.04,0,0.06,0)
local BK_CLOSE = UDim2.new(0.04,0,1,10)

local bookPanelObj = {
	frame = bookPanel,
	open = function()
		buildBookGrid()
		setActiveButton("book")
		slideIn(bookPanel, BK_CLOSE, BK_OPEN)
	end,
	close = function()
		slideOut(bookPanel, BK_CLOSE)
		setActiveButton(nil)
	end,
}
bookClose.MouseButton1Click:Connect(function() closePanel(bookPanelObj) end)
bookClick.MouseButton1Click:Connect(function()
	if bookPanel.Visible then closePanel(bookPanelObj) else openPanel(bookPanelObj) end
end)

-- ════════════════════════════════════════════
-- MORE MENU (Rebirth + Quests links)
-- ════════════════════════════════════════════
local moreMenu = Instance.new("Frame")
moreMenu.Name = "MoreMenu"
moreMenu.Size = UDim2.new(0,200,0,160)
moreMenu.Position = UDim2.new(1,-212,1,10)
moreMenu.BackgroundColor3 = TC.UISurface
moreMenu.BorderSizePixel = 0
moreMenu.ZIndex = 25
moreMenu.Visible = false
moreMenu.Parent = sg
addCorner(moreMenu, 14)
addStroke(moreMenu, TC.UIBorder)
addGradient(moreMenu)

local moreLayout = Instance.new("UIListLayout")
moreLayout.SortOrder = Enum.SortOrder.LayoutOrder
moreLayout.Padding = UDim.new(0,4)
moreLayout.Parent = moreMenu

local function moreMenuItem(icon, label, order)
	local btn = newButton({
		Parent=moreMenu, ZIndex=26,
		Size=UDim2.new(1,-8,0,40),
		BackgroundColor3=TC.UIBottom,
		Text=icon .. "  " .. label, TextSize=14,
		TextXAlignment=Enum.TextXAlignment.Left,
		LayoutOrder=order,
	})
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0,12)
	pad.Parent = btn
	return btn
end

local rebirthMenuItem = moreMenuItem("🔁","Rebirth", 1)
local questMenuItem   = moreMenuItem("📋","Daily Quests", 2)
local settingsMenuItem = moreMenuItem("⚙️","Settings", 3)

moreClick.MouseButton1Click:Connect(function()
	if moreMenu.Visible then
		slideOut(moreMenu, UDim2.new(1,-212,1,10))
	else
		setActiveButton("more")
		moreMenu.Visible = true
		slideIn(moreMenu, UDim2.new(1,-212,1,10), UDim2.new(1,-212,1,-270))
	end
end)

-- ════════════════════════════════════════════
-- REBIRTH PANEL
-- ════════════════════════════════════════════
local rebirthPanel = Instance.new("Frame")
rebirthPanel.Name = "RebirthPanel"
rebirthPanel.Size = UDim2.new(1,0,1,0)
rebirthPanel.Position = UDim2.new(0,0,0,0)
rebirthPanel.BackgroundColor3 = Color3.new(0,0,0)
rebirthPanel.BackgroundTransparency = 0.15
rebirthPanel.BorderSizePixel = 0
rebirthPanel.ZIndex = 80
rebirthPanel.Visible = false
rebirthPanel.Parent = sg

-- Purple vignette
local vignette = Instance.new("Frame")
vignette.Size = UDim2.new(1,0,1,0)
vignette.BackgroundColor3 = TC.VoidPurple
vignette.BackgroundTransparency = 0.75
vignette.BorderSizePixel = 0
vignette.ZIndex = 81
vignette.Parent = rebirthPanel

local rebirthCard = Instance.new("Frame")
rebirthCard.Size = UDim2.new(0,480,0,520)
rebirthCard.Position = UDim2.new(0.5,-240,0.5,-260)
rebirthCard.BackgroundColor3 = TC.UISurface
rebirthCard.BorderSizePixel = 0
rebirthCard.ZIndex = 82
rebirthCard.Parent = rebirthPanel
addCorner(rebirthCard, 20)
addStroke(rebirthCard, TC.VoidPurple, 2)
addGradient(rebirthCard)
pulseMutation(rebirthCard, TC.VoidPurple)

local rebirthTitle = newLabel({
	Parent=rebirthCard, ZIndex=83,
	Size=UDim2.new(1,0,0,50),
	Position=UDim2.new(0,0,0,12),
	Text="⚠ REBIRTH", TextSize=34,
	Font=Enum.Font.GothamBlack,
	TextColor3=TC.VoidPurple,
})

local rebirthWarn = newLabel({
	Parent=rebirthCard, ZIndex=83,
	Size=UDim2.new(1,-40,0,30),
	Position=UDim2.new(0,20,0,62),
	Text="Your ranch resets. Your creatures stay in the vault.",
	TextSize=14, TextColor3=TC.TextMuted,
	Font=Enum.Font.Gotham,
	TextWrapped=true,
})

-- Two-column comparison
local loseCol = Instance.new("Frame")
loseCol.Size = UDim2.new(0.46,-6,0,150)
loseCol.Position = UDim2.new(0,12,0,110)
loseCol.BackgroundColor3 = Color3.fromHex("#2A0A0A")
loseCol.BorderSizePixel = 0
loseCol.ZIndex = 83
loseCol.Parent = rebirthCard
addCorner(loseCol, 10)
addStroke(loseCol, TC.CorruptionRed)

newLabel({Parent=loseCol, ZIndex=84, Size=UDim2.new(1,0,0,26), Position=UDim2.new(0,0,0,4),
	Text="YOU WILL LOSE ❌", TextSize=12, Font=Enum.Font.GothamBold, TextColor3=TC.CorruptionRed})
for i, item in {"Placed creatures","Coins & upgrades","Zone progress"} do
	newLabel({Parent=loseCol, ZIndex=84, Size=UDim2.new(1,-12,0,22), Position=UDim2.new(0,8,0,20+i*26),
		Text="• " .. item, TextSize=12, TextColor3=TC.TextMuted, TextXAlignment=Enum.TextXAlignment.Left})
end

local keepCol = Instance.new("Frame")
keepCol.Size = UDim2.new(0.46,-6,0,150)
keepCol.Position = UDim2.new(0.54,-6,0,110)
keepCol.BackgroundColor3 = Color3.fromHex("#0A2A0A")
keepCol.BorderSizePixel = 0
keepCol.ZIndex = 83
keepCol.Parent = rebirthCard
addCorner(keepCol, 10)
addStroke(keepCol, TC.MutantGlow)

newLabel({Parent=keepCol, ZIndex=84, Size=UDim2.new(1,0,0,26), Position=UDim2.new(0,0,0,4),
	Text="YOU WILL KEEP ✅", TextSize=12, Font=Enum.Font.GothamBold, TextColor3=TC.MutantGlow})
for i, item in {"Creature collection","Gems","Rebirth bonuses"} do
	newLabel({Parent=keepCol, ZIndex=84, Size=UDim2.new(1,-12,0,22), Position=UDim2.new(0,8,0,20+i*26),
		Text="• " .. item, TextSize=12, TextColor3=TC.TextMuted, TextXAlignment=Enum.TextXAlignment.Left})
end

-- Bonus preview
local bonusBox = Instance.new("Frame")
bonusBox.Size = UDim2.new(1,-24,0,90)
bonusBox.Position = UDim2.new(0,12,0,278)
bonusBox.BackgroundColor3 = Color3.fromHex("#1A1000")
bonusBox.BorderSizePixel = 0
bonusBox.ZIndex = 83
bonusBox.Parent = rebirthCard
addCorner(bonusBox, 10)
addStroke(bonusBox, TC.ToxicAmber)

newLabel({Parent=bonusBox, ZIndex=84, Size=UDim2.new(1,0,0,24), Position=UDim2.new(0,0,0,4),
	Text="🎁 REBIRTH BONUS PREVIEW", TextSize=12, Font=Enum.Font.GothamBold, TextColor3=TC.ToxicAmber})
newLabel({Parent=bonusBox, ZIndex=84, Size=UDim2.new(1,-12,0,20), Position=UDim2.new(0,8,0,28),
	Text="+10% permanent income", TextSize=12, TextColor3=TC.MutantGlow, TextXAlignment=Enum.TextXAlignment.Left})
newLabel({Parent=bonusBox, ZIndex=84, Size=UDim2.new(1,-12,0,20), Position=UDim2.new(0,8,0,50),
	Text="+5% hatch luck", TextSize=12, TextColor3=TC.CrystalBlue, TextXAlignment=Enum.TextXAlignment.Left})
newLabel({Parent=bonusBox, ZIndex=84, Size=UDim2.new(1,-12,0,20), Position=UDim2.new(0,8,0,68),
	Text="Unlock: Crystal Cavern (on Rebirth 3)", TextSize=12, TextColor3=TC.FleshPink, TextXAlignment=Enum.TextXAlignment.Left})

-- Hold-to-confirm button
local rebirthBtn = Instance.new("Frame")
rebirthBtn.Size = UDim2.new(1,-24,0,56)
rebirthBtn.Position = UDim2.new(0,12,1,-72)
rebirthBtn.BackgroundColor3 = TC.CorruptionRed
rebirthBtn.BorderSizePixel = 0
rebirthBtn.ZIndex = 83
rebirthBtn.Parent = rebirthCard
addCorner(rebirthBtn, 14)

local rebirthFill = Instance.new("Frame")
rebirthFill.Size = UDim2.new(0,0,1,0)
rebirthFill.BackgroundColor3 = Color3.fromHex("#7F0000")
rebirthFill.BorderSizePixel = 0
rebirthFill.ZIndex = 84
rebirthFill.Parent = rebirthBtn
addCorner(rebirthFill, 14)

local rebirthBtnLabel = newLabel({
	Parent=rebirthBtn, ZIndex=85,
	Size=UDim2.new(1,0,1,0),
	Text="🔁 Hold to Rebirth", TextSize=18,
	Font=Enum.Font.GothamBlack,
})

local rebirthClickable = Instance.new("TextButton")
rebirthClickable.Size = UDim2.new(1,0,1,0)
rebirthClickable.BackgroundTransparency = 1
rebirthClickable.Text = ""
rebirthClickable.ZIndex = 86
rebirthClickable.Parent = rebirthBtn

local isHolding = false
rebirthClickable.MouseButton1Down:Connect(function()
	isHolding = true
	TweenService:Create(rebirthFill, TweenInfo.new(3, Enum.EasingStyle.Linear), {Size = UDim2.new(1,0,1,0)}):Play()
	task.delay(3, function()
		if isHolding then
			isHolding = false
			local ok, res = safeInvoke(RF_PerformRebirth)
			if ok and res and res.success then
				showToast("Rebirth","Rebirth Complete!", "Reached rebirth " .. tostring(res.rebirthCount or 0) .. ".", TC.VoidPurple)
				rebirthPanel.Visible = false
				coinAmountLabel.Text = "0"
				playerSubLabel.Text = "Lv 1   Rebirth " .. tostring(res.rebirthCount or 0)
			else
				local err = res and res.error or "Rebirth failed"
				showToast("Rebirth","Rebirth Locked", tostring(err), TC.CorruptionRed)
			end
			TweenService:Create(rebirthFill, TweenInfo.new(0.2), {Size = UDim2.new(0,0,1,0)}):Play()
		end
	end)
end)
rebirthClickable.MouseButton1Up:Connect(function()
	isHolding = false
	TweenService:Create(rebirthFill, TweenInfo.new(0.3), {Size = UDim2.new(0,0,1,0)}):Play()
end)

local rebirthCancelBtn = newButton({
	Parent=rebirthCard, ZIndex=83,
	Size=UDim2.new(0,80,0,30),
	Position=UDim2.new(0.5,-40,0,8),
	BackgroundColor3=TC.UIBorder,
	Text="✕ Cancel", TextSize=12,
	Position=UDim2.new(1,-90,0,12),
})
rebirthCancelBtn.MouseButton1Click:Connect(function()
	rebirthPanel.Visible = false
end)

rebirthMenuItem.MouseButton1Click:Connect(function()
	moreMenu.Visible = false
	rebirthPanel.Visible = true
end)

-- ════════════════════════════════════════════
-- DAILY REWARD POPUP
-- ════════════════════════════════════════════
local function showDailyReward(streakDay)
	local popup = Instance.new("Frame")
	popup.Size = UDim2.new(0,500,0,320)
	popup.Position = UDim2.new(0.5,-250,1,10)
	popup.BackgroundColor3 = TC.UISurface
	popup.BorderSizePixel = 0
	popup.ZIndex = 70
	popup.Parent = sg
	addCorner(popup, 20)
	addStroke(popup, TC.ToxicAmber, 2)
	addGradient(popup)
	pulseMutation(popup, TC.ToxicAmber)

	dimOverlay.Visible = true
	TweenService:Create(dimOverlay, TweenInfo.new(0.4), {BackgroundTransparency = 0.5}):Play()
	slideIn(popup, UDim2.new(0.5,-250,1,10), UDim2.new(0.5,-250,0.5,-160))

	newLabel({Parent=popup, ZIndex=71, Size=UDim2.new(1,0,0,40), Position=UDim2.new(0,0,0,8),
		Text="🎁 Daily Reward!", TextSize=22, Font=Enum.Font.GothamBlack, TextColor3=TC.ToxicAmber})

	newLabel({Parent=popup, ZIndex=71, Size=UDim2.new(1,-20,0,18), Position=UDim2.new(0,10,0,48),
		Text="Come back every day to keep your streak!", TextSize=12, TextColor3=TC.TextMuted})

	-- 7-day calendar row
	local calRow = Instance.new("Frame")
	calRow.Size = UDim2.new(1,-20,0,80)
	calRow.Position = UDim2.new(0,10,0,72)
	calRow.BackgroundTransparency = 1
	calRow.ZIndex = 71
	calRow.Parent = popup

	local calLayout = Instance.new("UIListLayout")
	calLayout.FillDirection = Enum.FillDirection.Horizontal
	calLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	calLayout.Padding = UDim.new(0,4)
	calLayout.Parent = calRow

	local DAY_REWARDS = {"🪙 50","🪙 100","💎 1","🪙 200","💎 2","🪙 500","💎 10"}
	for i = 1, 7 do
		local tile = Instance.new("Frame")
		tile.Size = UDim2.new(0,60,1,0)
		tile.BackgroundColor3 = i == streakDay and TC.ToxicAmber or TC.UIBottom
		tile.BorderSizePixel = 0
		tile.ZIndex = 72
		tile.Parent = calRow
		addCorner(tile, 8)
		if i == streakDay then addStroke(tile, TC.MutantGlow, 2) end

		newLabel({Parent=tile, ZIndex=73, Size=UDim2.new(1,0,0,26), Position=UDim2.new(0,0,0,4),
			Text="Day " .. i, TextSize=10, Font=Enum.Font.GothamBold,
			TextColor3 = i == streakDay and Color3.new(0,0,0) or TC.TextMuted})
		newLabel({Parent=tile, ZIndex=73, Size=UDim2.new(1,0,0,30), Position=UDim2.new(0,0,0,30),
			Text=DAY_REWARDS[i], TextSize=11, Font=Enum.Font.GothamBold,
			TextColor3 = i == streakDay and Color3.new(0,0,0) or TC.Text})
		if i > streakDay then
			newLabel({Parent=tile, ZIndex=74, Size=UDim2.new(1,0,1,0), Text="❓", TextSize=20, TextColor3=TC.TextMuted})
		end
	end

	local claimBtn = newButton({
		Parent=popup, ZIndex=71,
		Size=UDim2.new(0.6,0,0,48),
		Position=UDim2.new(0.2,0,1,-64),
		BackgroundColor3=TC.MutantGlow,
		Text="🎁 Claim Day " .. streakDay .. " Reward!", TextSize=14,
		TextColor3=Color3.new(0,0,0),
	})
	claimBtn.MouseButton1Click:Connect(function()
		local reward = DAY_REWARDS[streakDay] or "🪙 50"
		slideOut(popup, UDim2.new(0.5,-250,1,10), function() popup:Destroy() end)
		TweenService:Create(dimOverlay, TweenInfo.new(0.3), {BackgroundTransparency=1}):Play()
		task.delay(0.35, function() dimOverlay.Visible = false end)
		showToast("🎁","Daily Reward Claimed!", "You got: " .. reward, TC.ToxicAmber, 5)
	end)

	local closeX = newButton({
		Parent=popup, ZIndex=71,
		Size=UDim2.new(0,32,0,32),
		Position=UDim2.new(1,-42,0,10),
		BackgroundColor3=TC.UIBorder, Text="✕", TextSize=16,
	})
	closeX.MouseButton1Click:Connect(function()
		slideOut(popup, UDim2.new(0.5,-250,1,10), function() popup:Destroy() end)
		TweenService:Create(dimOverlay, TweenInfo.new(0.3), {BackgroundTransparency=1}):Play()
		task.delay(0.35, function() dimOverlay.Visible = false end)
	end)
end

-- ════════════════════════════════════════════
-- COIN POPUP (floating "+N" above creature)
-- ════════════════════════════════════════════
if RE_CoinPopup then
	RE_CoinPopup.OnClientEvent:Connect(function(amount)
		if not amount or amount <= 0 then return end
		local popup = newLabel({
			Parent=sg, ZIndex=40,
			Size=UDim2.new(0,120,0,28),
			Position=UDim2.new(0.5,-60,0.5,0),
			Text="+" .. fmt(amount) .. " 🪙",
			TextSize=18, Font=Enum.Font.GothamBlack,
			TextColor3=TC.ToxicAmber,
			BackgroundTransparency=1,
		})
		TweenService:Create(popup, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{Position=UDim2.new(0.5,-60,0.5,-80), TextTransparency=1}):Play()
		task.delay(1.6, function() popup:Destroy() end)
	end)
end

-- ════════════════════════════════════════════
-- COIN UPDATE REMOTE
-- ════════════════════════════════════════════
if RE_CoinUpdate then
	RE_CoinUpdate.OnClientEvent:Connect(function(newCoins)
		local prev = tonumber(coinAmountLabel.Text:gsub(",","")) or 0
		coinAmountLabel.Text = fmt(newCoins)
		bounceCurrency(coinAmountLabel, newCoins >= prev)
	end)
end

-- ════════════════════════════════════════════
-- OFFLINE INCOME POPUP
-- ════════════════════════════════════════════
if RE_OfflineIncome then
	RE_OfflineIncome.OnClientEvent:Connect(function(data)
		if data and data.earned and data.earned > 0 then
			showToast("💤","Welcome back!", "Earned " .. fmt(data.earned) .. " coins offline.", TC.ToxicAmber, 6)
		end
	end)
end

-- ════════════════════════════════════════════
-- INITIAL DATA LOAD
-- ════════════════════════════════════════════
task.spawn(function()
	task.wait(1)
	safeEvent(RE_CollectOffline)

	local ok, data = safeInvoke(RF_Data)
	if ok and data then
		coinAmountLabel.Text = fmt(data.coins or 0)
		gemAmountLabel.Text = fmt(data.gems or 0)
		playerSubLabel.Text = "Lv " .. tostring(data.level or 1) .. "   Rebirth " .. tostring(data.rebirthCount or data.rebirths or 0)
		if data.level then
			playerSubLabel.Text = "⭐ Lv " .. (data.level or 1) .. "   🔁 Rebirth " .. (data.rebirths or 0)
		end
	end

	-- Show daily reward on first load (day 1 placeholder)
	task.wait(1.5)
	showDailyReward(1)
end)

-- ════════════════════════════════════════════
-- PERIODIC REFRESH
-- ════════════════════════════════════════════
local refreshAccum = 0
RunService.Heartbeat:Connect(function(dt)
	refreshAccum += dt
	if refreshAccum >= 8 then
		refreshAccum = 0
		task.spawn(function()
			local ok, data = safeInvoke(RF_Data)
			if ok and data then
				coinAmountLabel.Text = fmt(data.coins or 0)
				gemAmountLabel.Text = fmt(data.gems or 0)
				playerSubLabel.Text = "Lv " .. tostring(data.level or 1) .. "   Rebirth " .. tostring(data.rebirthCount or data.rebirths or 0)
			end
		end)
	end
end)

print("[UI] Mutant Ranch UI loaded — Phase 4 complete")

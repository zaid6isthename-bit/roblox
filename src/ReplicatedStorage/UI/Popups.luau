local Theme = require(script.Parent.Theme)
local Components = require(script.Parent.Components)

local Popups = {}
local TweenService = game:GetService("TweenService")
local activePopups = {}

local function makeOverlay(parent)
	local overlay = Components.New("Frame", {
		Parent = parent,
		Name = "PopupOverlay",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		ZIndex = Theme.Size.PopupZ,
	})
	return overlay
end

local function makePopupContainer(parent, zOffset)
	zOffset = zOffset or 0
	local container = Components.New("Frame", {
		Parent = parent,
		Name = "PopupContainer",
		Size = UDim2.new(0, 300, 0, 0),
		Position = UDim2.new(0.5, -150, 0.5, -100),
		BackgroundColor3 = Theme.Colors.Surface,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = Theme.Size.PopupZ + 1 + zOffset,
	})
	Components.New("UICorner", { Parent = container, CornerRadius = UDim.new(0, Theme.Size.Corner + 4) })
	return container
end

local function animateIn(container, overlay, callback)
	container.Size = UDim2.new(0, 300, 0, 0)
	container.BackgroundTransparency = 1
	overlay.BackgroundTransparency = 1

	local t1 = TweenService:Create(overlay, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0.6,
	})
	local t2 = TweenService:Create(container, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 300, 0, 180),
		BackgroundTransparency = 0,
	})

	t1:Play()
	t2:Play()

	if callback then
		t2.Completed:Connect(callback)
	end
end

local function animateOut(container, overlay, callback)
	local t1 = TweenService:Create(container, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = UDim2.new(0, 300, 0, 0),
		BackgroundTransparency = 1,
	})
	local t2 = TweenService:Create(overlay, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	})
	t1:Play()
	t2:Play()
	t2.Completed:Connect(function()
		container:Destroy()
		overlay:Destroy()
		if callback then callback() end
	end)
end

function Popups.Show(parent, popupType, data)
	data = data or {}

	-- Clean up old popups of the same type
	for i = #activePopups, 1, -1 do
		local entry = activePopups[i]
		if entry.type == popupType then
			entry.overlay:Destroy()
			entry.container:Destroy()
			table.remove(activePopups, i)
		end
	end

	local overlay = makeOverlay(parent)
	local zOff = #activePopups
	local container = makePopupContainer(parent, zOff)

	-- Content based on type
	local headerColor = Theme.Colors.Secondary
	local iconText = "!"
	local titleText = "Notification"
	local bodyText = ""
	local autoDismiss = 3

	if popupType == "hatch" then
		headerColor = Theme.Colors.Success
		iconText = Theme.Format.Hatch
		titleText = "Creature Hatched!"
		bodyText = "A " .. (data.rarity or "") .. " " .. (data.creatureName or "???") .. " has emerged!"
		autoDismiss = 4
	elseif popupType == "mutation" then
		headerColor = Color3.fromRGB(180, 80, 255)
		iconText = Theme.Format.Star
		titleText = "Mutation!"
		bodyText = "Your " .. (data.creatureName or "???") .. " gained " .. (data.mutationName or "a") .. " mutation!"
		autoDismiss = 5
	elseif popupType == "rebirth" then
		headerColor = Color3.fromRGB(180, 60, 80)
		iconText = Theme.Format.Rebirth
		titleText = "Rebirth!"
		bodyText = "You reached " .. (data.tierName or "a new tier") .. "! Level " .. tostring(data.rebirthCount or "?")
		autoDismiss = 6
	elseif popupType == "weather" then
		headerColor = Color3.fromRGB(100, 140, 200)
		iconText = Theme.Format.Weather
		titleText = "Weather Change"
		bodyText = "The weather changed to " .. (data.weatherName or "???") .. "!"
		autoDismiss = 3
	elseif popupType == "event" then
		headerColor = Theme.Colors.Primary
		iconText = Theme.Format.Event
		titleText = "Event Active!"
		bodyText = data.eventName and ("'" .. data.eventName .. "' is now active!") or "A special event has started!"
		autoDismiss = 5
	elseif popupType == "purchase" then
		headerColor = Theme.Colors.Primary
		iconText = Theme.Format.Egg
		titleText = "Purchase Successful"
		bodyText = data.eggName and ("Bought " .. data.eggName .. "!") or "Egg purchased!"
		autoDismiss = 2.5
	elseif popupType == "coin" then
		headerColor = Theme.Colors.Primary
		iconText = Theme.Format.Coin
		titleText = "Coins Earned"
		bodyText = "+" .. Theme.FormatNumber(data.amount or 0) .. " coins"
		autoDismiss = 2
	end

	-- Header bar
	local header = Components.New("Frame", {
		Parent = container,
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = headerColor,
		BorderSizePixel = 0,
	})
	Components.New("UICorner", { Parent = header, CornerRadius = UDim.new(0, Theme.Size.Corner + 4) })
	-- Clip bottom corners
	local headerClip = Components.New("Frame", {
		Parent = header,
		Size = UDim2.new(1, 0, 0, 4),
		Position = UDim2.new(0, 0, 1, -4),
		BackgroundColor3 = headerColor,
		BorderSizePixel = 0,
	})

	Components.MakeLabel(header, iconText .. "  " .. titleText, {
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.new(0, 8, 0, 0),
		TextSize = 18,
		Font = Theme.Font.Bold,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextYAlignment = Enum.TextYAlignment.Center,
	})

	-- Body
	local bodyFrame = Components.New("Frame", {
		Parent = container,
		Size = UDim2.new(1, 0, 1, -40),
		Position = UDim2.new(0, 0, 0, 40),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})

	Components.MakeLabel(bodyFrame, bodyText, {
		Size = UDim2.new(1, -16, 0, 40),
		Position = UDim2.new(0, 8, 0, 12),
		TextSize = 15,
		TextColor3 = Theme.Colors.Text,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Font = Theme.Font.Semibold,
	})

	-- Dismiss button
	local dismissBtn = Components.MakeButton(bodyFrame, "OK", {
		Size = UDim2.new(0, 80, 0, 32),
		Position = UDim2.new(0.5, -40, 1, -44),
		BackgroundColor3 = headerColor,
		TextSize = 14,
		TextColor3 = Color3.fromRGB(255, 255, 255),
	})
	dismissBtn.MouseButton1Click:Connect(function()
		animateOut(container, overlay)
	end)

	-- Animate in
	animateIn(container, overlay, function()
		container.Size = UDim2.new(0, 300, 0, 180)
	end)

	-- Auto-dismiss
	if autoDismiss > 0 then
		task.delay(autoDismiss, function()
			if container and container.Parent then
				animateOut(container, overlay)
			end
		end)
	end

	table.insert(activePopups, { type = popupType, container = container, overlay = overlay })
end

return Popups

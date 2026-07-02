local Theme = require(script.Parent.Theme)

local Components = {}
local TweenService = game:GetService("TweenService")

function Components.New(className, props)
	local obj = Instance.new(className)
	for k, v in props do
		obj[k] = v
	end
	return obj
end

function Components.Clear(frame)
	for _, child in frame:GetChildren() do
		child:Destroy()
	end
end

function Components.MakeCard(parent, overrides)
	local props = {
		Name = "Card",
		Parent = parent,
		Size = UDim2.new(1, -Theme.Size.CardGap, 0, 80),
		BackgroundColor3 = Theme.Colors.Card,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}
	for k, v in overrides or {} do
		props[k] = v
	end
	local frame = Components.New("Frame", props)
	local uic = Components.New("UICorner", {
		Parent = frame,
		CornerRadius = UDim.new(0, Theme.Size.Corner),
	})
	return frame
end

function Components.MakeRarityBar(parent, color, overrides)
	local bar = Components.New("Frame", {
		Parent = parent,
		Size = UDim2.new(0, 4, 1, 0),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	})
	for k, v in overrides or {} do
		bar[k] = v
	end
	Components.New("UICorner", {
		Parent = bar,
		CornerRadius = UDim.new(0, 2),
	})
	return bar
end

function Components.MakeButton(parent, text, overrides)
	local props = {
		Name = "Button",
		Parent = parent,
		Size = UDim2.new(0, 100, 0, 36),
		BackgroundColor3 = Theme.Colors.SurfaceLight,
		Text = text,
		TextColor3 = Theme.Colors.Text,
		TextSize = 15,
		Font = Theme.Font.Bold,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		ClipsDescendants = true,
	}
	for k, v in overrides or {} do
		props[k] = v
	end
	local btn = Components.New("TextButton", props)
	Components.New("UICorner", {
		Parent = btn,
		CornerRadius = UDim.new(0, Theme.Size.SmallCorner),
	})
	local hover = TweenService:Create(btn, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = Theme.Colors.CardHover })
	local unhover = TweenService:Create(btn, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = btn.BackgroundColor3 })
	local pressIn = TweenService:Create(btn, TweenInfo.new(0.08, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = UDim2.new(btn.Size.X.Scale, btn.Size.X.Offset, btn.Size.Y.Scale, btn.Size.Y.Offset - 2) })
	local pressOut = TweenService:Create(btn, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = btn.Size })
	btn.MouseEnter:Connect(function()
		if btn.Active then hover:Play() end
	end)
	btn.MouseLeave:Connect(function()
		if btn.Active then unhover:Play() end
	end)
	btn.MouseButton1Down:Connect(function()
		if btn.Active then pressIn:Play() end
	end)
	btn.MouseButton1Up:Connect(function()
		if btn.Active then pressOut:Play() end
	end)
	return btn
end

function Components.MakeProgressBar(parent, width, height, progress, fillColor)
	local bg = Components.New("Frame", {
		Parent = parent,
		Size = UDim2.new(0, width, 0, height),
		BackgroundColor3 = Color3.fromRGB(35, 35, 48),
		BorderSizePixel = 0,
	})
	Components.New("UICorner", {
		Parent = bg,
		CornerRadius = UDim.new(0, math.floor(height / 2)),
	})
	local fill = Components.New("Frame", {
		Parent = bg,
		Size = UDim2.new(math.clamp(progress, 0, 1), 0, 1, 0),
		BackgroundColor3 = fillColor or Theme.Colors.Secondary,
		BorderSizePixel = 0,
	})
	Components.New("UICorner", {
		Parent = fill,
		CornerRadius = UDim.new(0, math.floor(height / 2)),
	})
	return bg, fill
end

function Components.MakeBadge(parent, text, color, overrides)
	local props = {
		Parent = parent,
		Size = UDim2.new(0, 50, 0, 18),
		BackgroundColor3 = color or Theme.Colors.Primary,
		Text = text,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextSize = 11,
		Font = Theme.Font.Bold,
		BorderSizePixel = 0,
	}
	for k, v in overrides or {} do
		props[k] = v
	end
	local badge = Components.New("TextLabel", props)
	Components.New("UICorner", {
		Parent = badge,
		CornerRadius = UDim.new(0, 9),
	})
	return badge
end

function Components.MakeLabel(parent, text, overrides)
	local props = {
		Parent = parent,
		Size = UDim2.new(1, -8, 0, 20),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = Theme.Colors.Text,
		TextSize = 15,
		Font = Theme.Font.Regular,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for k, v in overrides or {} do
		props[k] = v
	end
	return Components.New("TextLabel", props)
end

function Components.MakeScrollFrame(parent, overrides)
	local props = {
		Parent = parent,
		Size = UDim2.new(1, -4, 1, -4),
		Position = UDim2.new(0, 2, 0, 2),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = Theme.Size.Scrollbar,
		ScrollBarImageColor3 = Theme.Colors.Scrollbar,
		ClipsDescendants = true,
	}
	for k, v in overrides or {} do
		props[k] = v
	end
	return Components.New("ScrollingFrame", props)
end

function Components.MakeSectionHeader(parent, text, overrides)
	local props = {
		Parent = parent,
		Size = UDim2.new(1, -8, 0, 28),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = Theme.Colors.TextDim,
		TextSize = 14,
		Font = Theme.Font.Semibold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for k, v in overrides or {} do
		props[k] = v
	end
	local lbl = Components.New("TextLabel", props)
	return lbl
end

function Components.AnimateClaim(parent, scaleMultiplier)
	scaleMultiplier = scaleMultiplier or 1.15
	local originalSize = parent.Size
	local tweenUp = TweenService:Create(parent, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(originalSize.X.Scale * scaleMultiplier, originalSize.X.Offset, originalSize.Y.Scale * scaleMultiplier, originalSize.Y.Offset),
	})
	local tweenDown = TweenService:Create(parent, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = originalSize,
	})
	tweenUp:Play()
	tweenUp.Completed:Connect(function()
		tweenDown:Play()
	end)
end

function Components.AnimateSlideIn(frame, direction, duration)
	duration = duration or 0.2
	direction = direction or "left"
	local offset
	if direction == "left" then
		offset = UDim2.new(-1, 0, 0, 0)
	elseif direction == "right" then
		offset = UDim2.new(1, 0, 0, 0)
	elseif direction == "up" then
		offset = UDim2.new(0, 0, -1, 0)
	else
		offset = UDim2.new(0, 0, 1, 0)
	end
	frame.Position = offset
	local tween = TweenService:Create(frame, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0, 0, 0, 0),
	})
	tween:Play()
	return tween
end

function Components.AnimateSlideOut(frame, direction, duration)
	duration = duration or 0.15
	direction = direction or "left"
	local target
	if direction == "left" then
		target = UDim2.new(-1, 0, 0, 0)
	elseif direction == "right" then
		target = UDim2.new(1, 0, 0, 0)
	elseif direction == "up" then
		target = UDim2.new(0, 0, -1, 0)
	else
		target = UDim2.new(0, 0, 1, 0)
	end
	local tween = TweenService:Create(frame, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = target,
	})
	tween:Play()
	return tween
end

function Components.AnimatePulse(frame, color, count)
	count = count or 1
	local og = frame.BackgroundColor3
	local t1 = TweenService:Create(frame, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = color })
	local t2 = TweenService:Create(frame, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = og })
	local function pulse(c)
		if c <= 0 then return end
		t1:Play()
		t1.Completed:Connect(function()
			t2:Play()
			t2.Completed:Connect(function()
				pulse(c - 1)
			end)
		end)
	end
	pulse(count)
end

function Components.AnimateFadeIn(frame, duration)
	duration = duration or 0.2
	frame.BackgroundTransparency = 1
	local tween = TweenService:Create(frame, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0,
	})
	tween:Play()
	return tween
end

return Components

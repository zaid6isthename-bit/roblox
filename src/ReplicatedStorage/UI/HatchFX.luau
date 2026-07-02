local HatchFX = {}
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

-- Timing per rarity (seconds)
local TIMING = {
	Common    = { preShake = 0.2, shake = 0.6, crack = 0.3, flash = 0.08, reveal = 0.8, hold = 1.0, total = 3.0 },
	Uncommon  = { preShake = 0.3, shake = 0.8, crack = 0.4, flash = 0.10, reveal = 1.0, hold = 1.2, total = 3.8 },
	Rare      = { preShake = 0.4, shake = 1.0, crack = 0.5, flash = 0.12, reveal = 1.2, hold = 1.5, total = 4.7 },
	Epic      = { preShake = 0.5, shake = 1.3, crack = 0.6, flash = 0.15, reveal = 1.5, hold = 2.0, total = 6.1 },
	Legendary = { preShake = 0.6, shake = 1.5, crack = 0.8, flash = 0.20, reveal = 2.0, hold = 2.5, total = 7.6 },
	Event     = { preShake = 0.3, shake = 0.8, crack = 0.4, flash = 0.12, reveal = 1.2, hold = 1.8, total = 4.6 },
}

local RARITY_COLORS = {
	Common    = Color3.fromRGB(180, 180, 190),
	Uncommon  = Color3.fromRGB(60, 200, 80),
	Rare      = Color3.fromRGB(60, 130, 255),
	Epic      = Color3.fromRGB(180, 60, 255),
	Legendary = Color3.fromRGB(255, 180, 30),
	Event     = Color3.fromRGB(255, 150, 50),
}

local EGG_TINT = {
	Common    = Color3.fromRGB(200, 180, 150),
	Uncommon  = Color3.fromRGB(100, 200, 120),
	Rare      = Color3.fromRGB(80, 140, 255),
	Epic      = Color3.fromRGB(180, 80, 255),
	Legendary = Color3.fromRGB(255, 200, 40),
	Event     = Color3.fromRGB(255, 150, 50),
}

local MUTATION_COLORS = {
	minor     = Color3.fromRGB(120, 200, 120),
	major     = Color3.fromRGB(100, 160, 255),
	epic      = Color3.fromRGB(160, 80, 255),
	legendary = Color3.fromRGB(255, 180, 30),
	godly     = Color3.fromRGB(255, 60, 60),
}

local MUTATION_NAMES = {
	minor     = "Minor",
	major     = "Major",
	epic      = "Epic",
	legendary = "Legendary",
	godly     = "Godly",
}

--====================================================================
-- Helpers
--====================================================================
local function new(className, props)
	local obj = Instance.new(className)
	for k, v in props do
		obj[k] = v
	end
	return obj
end

local function formatNum(n)
	if n >= 1e12 then return string.format("%.1fT", n / 1e12) end
	if n >= 1e9 then return string.format("%.1fB", n / 1e9) end
	if n >= 1e6 then return string.format("%.1fM", n / 1e6) end
	if n >= 1e3 then return string.format("%.1fK", n / 1e3) end
	return tostring(math.floor(n))
end

local function spawnParticles(parent, pos, color, count, speed, sizeMin, sizeMax)
	sizeMin = sizeMin or 4
	sizeMax = sizeMax or 8
	local particles = {}
	for i = 1, count do
		local size = math.random(sizeMin, sizeMax)
		local p = new("Frame", {
			Parent = parent,
			Size = UDim2.new(0, size, 0, size),
			Position = UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = 3,
		})
		new("UICorner", { Parent = p, CornerRadius = UDim.new(0, size / 2) })

		local angle = math.rad(math.random(0, 360))
		local dist = math.random(60, 180)
		local tx = pos.X.Offset + math.cos(angle) * dist
		local ty = pos.Y.Offset + math.sin(angle) * dist

		local tween = TweenService:Create(p, TweenInfo.new(speed, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0, tx, 0, ty),
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 0, 0, 0),
		})
		tween:Play()
		table.insert(particles, { obj = p, tween = tween })
	end
	task.delay(speed + 0.1, function()
		for _, entry in particles do
			if entry.obj and entry.obj.Parent then
				entry.obj:Destroy()
			end
		end
	end)
end

local function makeRipple(parent, pos, color, scale)
	local ripple = new("Frame", {
		Parent = parent,
		Size = UDim2.new(0, 10, 0, 10),
		Position = UDim2.new(pos.X.Scale - UDim.new(0, 5), pos.X.Offset - 5, pos.Y.Scale - UDim.new(0, 5), pos.Y.Offset - 5),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		ZIndex = 2,
	})
	new("UICorner", { Parent = ripple, CornerRadius = UDim.new(0, 5) })

	local grow = TweenService:Create(ripple, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 120 * (scale or 1), 0, 120 * (scale or 1)),
		Position = UDim2.new(pos.X.Scale - UDim.new(0, 60 * (scale or 1)), pos.X.Offset - 60 * (scale or 1), pos.Y.Scale - UDim.new(0, 60 * (scale or 1)), pos.Y.Offset - 60 * (scale or 1)),
		BackgroundTransparency = 1,
	})
	grow:Play()
	task.delay(0.7, function()
		if ripple and ripple.Parent then ripple:Destroy() end
	end)
	return ripple
end

--====================================================================
-- Main show function
--====================================================================
local activeHatch = nil
local lastHatchId = nil
local lastHatchTime = 0

function HatchFX.Play(parent, data)
	local dedupId = data.creatureId or data.creatureName
	if activeHatch or (dedupId and dedupId == lastHatchId and os.clock() - lastHatchTime < 2) then
		return { skip = function() end, skipToReveal = function() end, fastForward = function() end }
	end
	if activeHatch then
		activeHatch:skip()
	end
	lastHatchId = dedupId
	lastHatchTime = os.clock()

	local isSkipped = false
	local speedMul = 1.0
	local timing = TIMING[data.rarity] or TIMING.Common
	local rarityColor = RARITY_COLORS[data.rarity] or RARITY_COLORS.Common
	local eggColor = EGG_TINT[data.rarity] or EGG_TINT.Common

	-- Overlay
	local overlay = new("Frame", {
		Parent = parent,
		Name = "HatchFX_Overlay",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 100,
		Active = true,
	})

	local animLayer = new("Frame", {
		Parent = overlay,
		Name = "AnimLayer",
		Size = UDim2.new(0, 300, 0, 400),
		Position = UDim2.new(0.5, -150, 0.4, -200),
		BackgroundTransparency = 1,
		ZIndex = 101,
	})

	-- Skip bar
	local skipBar = new("Frame", {
		Parent = overlay,
		Name = "SkipBar",
		Size = UDim2.new(1, 0, 0, 50),
		Position = UDim2.new(0, 0, 1, -70),
		BackgroundTransparency = 1,
		ZIndex = 102,
	})

	local function makeSkipBtn(text, pos, color)
		local btn = new("TextButton", {
			Parent = skipBar,
			Size = UDim2.new(0, 90, 0, 36),
			Position = pos,
			BackgroundColor3 = color,
			Text = text,
			TextSize = 14,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			Font = Enum.Font.SourceSansBold,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			ZIndex = 103,
		})
		new("UICorner", { Parent = btn, CornerRadius = UDim.new(0, 6) })
		return btn
	end

	local skipBtn = makeSkipBtn("Skip", UDim2.new(0, 10, 0, 8), Color3.fromRGB(120, 120, 130))
	local fastBtn = makeSkipBtn("Fast", UDim2.new(0, 105, 0, 8), Color3.fromRGB(80, 130, 180))
	local instantBtn = makeSkipBtn("Instant", UDim2.new(0, 200, 0, 8), Color3.fromRGB(160, 60, 60))

	-- Audio placeholder info
	local AUDIO_HATCH = "rbxassetid://HATCH_SOUND_ID"
	local AUDIO_RARE = "rbxassetid://RARE_HATCH_SOUND_ID"
	local AUDIO_MUTATION = "rbxassetid://MUTATION_SOUND_ID"
	local AUDIO_REBIRTH = "rbxassetid://REBIRTH_SOUND_ID"

	-- Egg
	local egg = new("Frame", {
		Parent = animLayer,
		Name = "Egg",
		Size = UDim2.new(0, 60, 0, 80),
		Position = UDim2.new(0.5, -30, 0.5, -40),
		BackgroundColor3 = eggColor,
		BorderSizePixel = 0,
		ZIndex = 2,
	})
	new("UICorner", { Parent = egg, CornerRadius = UDim.new(0, 30) })

	-- Egg highlight
	local eggHighlight = new("Frame", {
		Parent = egg,
		Size = UDim2.new(0.5, 0, 0.3, 0),
		Position = UDim2.new(0.2, 0, 0.1, 0),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	new("UICorner", { Parent = eggHighlight, CornerRadius = UDim.new(0, 10) })

	-- Cracks container
	local cracks = new("Frame", {
		Parent = animLayer,
		Name = "Cracks",
		Size = UDim2.new(0, 100, 0, 120),
		Position = UDim2.new(0.5, -50, 0.5, -60),
		BackgroundTransparency = 1,
		ZIndex = 3,
	})

	-- Flash overlay
	local flash = new("Frame", {
		Parent = overlay,
		Name = "Flash",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 105,
	})

	-- Reveal content
	local reveal = new("Frame", {
		Parent = animLayer,
		Name = "Reveal",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 4,
	})

	local creatureIcon = new("Frame", {
		Parent = reveal,
		Name = "CreatureIcon",
		Size = UDim2.new(0, 50, 0, 50),
		Position = UDim2.new(0.5, -25, 0.3, -25),
		BackgroundColor3 = rarityColor,
		BorderSizePixel = 0,
		ZIndex = 5,
	})
	new("UICorner", { Parent = creatureIcon, CornerRadius = UDim.new(0, 25) })

	local creatureNameLbl = new("TextLabel", {
		Parent = reveal,
		Name = "CreatureName",
		Size = UDim2.new(1, -20, 0, 36),
		Position = UDim2.new(0, 10, 0, 0.38),
		BackgroundTransparency = 1,
		Text = data.creatureName or "???",
		TextSize = 28,
		TextColor3 = rarityColor,
		Font = Enum.Font.SourceSansBold,
		TextStrokeTransparency = 0.4,
		TextStrokeColor3 = rarityColor,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	})

	local rarityLbl = new("TextLabel", {
		Parent = reveal,
		Name = "RarityLabel",
		Size = UDim2.new(1, -20, 0, 24),
		Position = UDim2.new(0, 10, 0, 0.44),
		BackgroundTransparency = 1,
		Text = data.rarity or "",
		TextSize = 18,
		TextColor3 = rarityColor,
		Font = Enum.Font.SourceSansSemibold,
		TextStrokeTransparency = 0.6,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	})

	-- Mutation badge
	local mutationBadge = nil
	if data.mutationId and MUTATION_COLORS[data.mutationId] then
		local mutColor = MUTATION_COLORS[data.mutationId]
		mutationBadge = new("Frame", {
			Parent = reveal,
			Name = "MutationBadge",
			Size = UDim2.new(0, 120, 0, 28),
			Position = UDim2.new(0.5, -60, 0, 0.50),
			BackgroundColor3 = mutColor,
			BorderSizePixel = 0,
			ZIndex = 5,
		})
		new("UICorner", { Parent = mutationBadge, CornerRadius = UDim.new(0, 14) })

		local mutText = new("TextLabel", {
			Parent = mutationBadge,
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Text = "✦ " .. (MUTATION_NAMES[data.mutationId] or data.mutationId) .. " MUTATION",
			TextSize = 14,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			Font = Enum.Font.SourceSansBold,
			TextStrokeTransparency = 0.3,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 6,
		})
	end

	--===== ANIMATION SEQUENCE =====
	local totalTime = timing.total
	local elapsed = 0
	local phase = "preShake"
	local heartbeat = nil

	local controller = {
		skip = function()
			isSkipped = true
			if heartbeat then
				heartbeat:Disconnect()
				heartbeat = nil
			end
			if overlay and overlay.Parent then
				overlay:Destroy()
			end
			activeHatch = nil
		end,
		skipToReveal = function()
			elapsed = timing.preShake + timing.shake + timing.crack + timing.flash
		end,
		fastForward = function()
			speedMul = 3.0
		end,
	}

	skipBtn.MouseButton1Click:Connect(function()
		controller.skip()
	end)
	fastBtn.MouseButton1Click:Connect(function()
		controller.fastForward()
	end)
	instantBtn.MouseButton1Click:Connect(function()
		controller.skipToReveal()
		speedMul = 10.0
	end)

	activeHatch = controller

	-- Step 1: Fade in overlay
	local fadeIn = TweenService:Create(overlay, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0.4,
	})
	fadeIn:Play()

	-- Animate egg appearance (scale 0 → 1)
	egg.Size = UDim2.new(0, 0, 0, 0)
	egg.Position = UDim2.new(0.5, 0, 0.5, 0)
	local eggAppear = TweenService:Create(egg, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 60, 0, 80),
		Position = UDim2.new(0.5, -30, 0.5, -40),
	})
	eggAppear:Play()

	-- Main animation loop
	local eggBasePos = UDim2.new(0.5, -30, 0.5, -40)
	local shakeIntensity = 1

	heartbeat = RunService.Heartbeat:Connect(function(dt)
		if isSkipped then return end

		local step = dt * speedMul
		elapsed += step

		if phase == "preShake" then
			if elapsed >= timing.preShake then
				phase = "shake"
			end
		elseif phase == "shake" then
			local shakeElapsed = elapsed - timing.preShake
			local progress = shakeElapsed / timing.shake
			shakeIntensity = 1 + progress * 4

			local offsetX = math.sin(os.clock() * 30 * shakeIntensity) * 3 * shakeIntensity
			local offsetY = math.cos(os.clock() * 25 * shakeIntensity) * 2 * shakeIntensity
			egg.Position = UDim2.new(eggBasePos.X.Scale, eggBasePos.X.Offset + offsetX, eggBasePos.Y.Scale, eggBasePos.Y.Offset + offsetY)

			if progress >= 1 then
				egg.Position = eggBasePos
				phase = "crack"
				-- Create crack lines
				local crackPositions = {
					{ UDim2.new(0.3, 0, 0.2, 0), UDim2.new(0.7, 0, 0.3, 0) },
					{ UDim2.new(0.2, 0, 0.5, 0), UDim2.new(0.5, 0, 0.8, 0) },
					{ UDim2.new(0.6, 0, 0.4, 0), UDim2.new(0.8, 0, 0.7, 0) },
					{ UDim2.new(0.4, 0, 0.6, 0), UDim2.new(0.6, 0, 0.5, 0) },
				}
				for _, cp in crackPositions do
					local crackPart = new("Frame", {
						Parent = cracks,
						Size = UDim2.new(0, math.random(3, 5), 0, 2),
						Position = UDim2.new(0.3 + math.random() * 0.4, 0, 0.2 + math.random() * 0.4, 0),
						BackgroundColor3 = Color3.fromRGB(30, 30, 30),
						BorderSizePixel = 0,
						Rotation = math.random(-45, 45),
						ZIndex = 4,
					})
					local crackGrow = TweenService:Create(crackPart, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Size = UDim2.new(0, math.random(12, 20), 0, 2),
					})
					crackGrow:Play()
				end
			end
		elseif phase == "crack" then
			local crackElapsed = elapsed - timing.preShake - timing.shake
			if crackElapsed >= timing.crack then
				phase = "flash"
				-- Flash
				local flashIn = TweenService:Create(flash, TweenInfo.new(timing.flash * 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					BackgroundTransparency = 0,
				})
				local flashOut = TweenService:Create(flash, TweenInfo.new(timing.flash * 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					BackgroundTransparency = 1,
				})
				flashIn:Play()
				flashIn.Completed:Connect(function()
					egg.Visible = false
					cracks.Visible = false
					flashOut:Play()
				end)
				-- Particles
				spawnParticles(animLayer, UDim2.new(0.5, 0, 0.5, 0), eggColor, 12, 0.6, 4, 10)
				spawnParticles(animLayer, UDim2.new(0.5, 0, 0.5, 0), rarityColor, 6, 0.8, 6, 14)
			end
		elseif phase == "flash" then
			local flashElapsed = elapsed - timing.preShake - timing.shake - timing.crack
			if flashElapsed >= timing.flash then
				phase = "reveal"
				reveal.Visible = true

				-- Animate reveal elements
				creatureNameLbl.Size = UDim2.new(1, -20, 0, 0)
				local nameReveal = TweenService:Create(creatureNameLbl, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Size = UDim2.new(1, -20, 0, 36),
				})
				nameReveal:Play()

				creatureIcon.Size = UDim2.new(0, 0, 0, 0)
				local iconReveal = TweenService:Create(creatureIcon, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Size = UDim2.new(0, 50, 0, 50),
				})
				iconReveal:Play()

				-- Rarity-specific effects
				if data.rarity == "Legendary" then
					for i = 1, 3 do
						task.spawn(function()
							task.wait(i * 0.15)
							makeRipple(animLayer, UDim2.new(0.5, 0, 0.5, 0), rarityColor, 2.0)
						end)
					end
					spawnParticles(animLayer, UDim2.new(0.5, 0, 0.4, 0), Color3.fromRGB(255, 220, 60), 20, 1.0, 4, 12)
					spawnParticles(animLayer, UDim2.new(0.5, 0, 0.4, 0), Color3.fromRGB(255, 255, 200), 10, 0.8, 2, 6)
				elseif data.rarity == "Epic" then
					for i = 1, 2 do
						task.spawn(function()
							task.wait(i * 0.2)
							makeRipple(animLayer, UDim2.new(0.5, 0, 0.4, 0), rarityColor, 1.5)
						end)
					end
					spawnParticles(animLayer, UDim2.new(0.5, 0, 0.4, 0), rarityColor, 15, 0.8, 4, 10)
				elseif data.rarity == "Rare" then
					spawnParticles(animLayer, UDim2.new(0.5, 0, 0.4, 0), rarityColor, 10, 0.6, 3, 8)
				elseif data.rarity == "Event" then
					spawnParticles(animLayer, UDim2.new(0.5, 0, 0.4, 0), Color3.fromRGB(255, 200, 60), 16, 0.9, 3, 10)
					spawnParticles(animLayer, UDim2.new(0.5, 0, 0.4, 0), Color3.fromRGB(255, 100, 100), 16, 0.9, 3, 10)
				end

				-- Mutation effect
				if data.mutationId and mutationBadge then
					task.delay(0.5, function()
						if isSkipped then return end
						mutationBadge.Visible = true
						mutationBadge.Size = UDim2.new(0, 0, 0, 0)
						mutationBadge.Position = UDim2.new(0.5, 0, 0, 0.50)
						local badgeAppear = TweenService:Create(mutationBadge, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
							Size = UDim2.new(0, 120, 0, 28),
							Position = UDim2.new(0.5, -60, 0, 0.50),
						})
						badgeAppear:Play()

						-- Mutation-specific effects
						local mc = MUTATION_COLORS[data.mutationId]
						if data.mutationId == "godly" then
							-- Screen flash red
							local redFlash = new("Frame", {
								Parent = overlay,
								Size = UDim2.new(1, 0, 1, 0),
								BackgroundColor3 = Color3.fromRGB(255, 0, 0),
								BackgroundTransparency = 0.8,
								BorderSizePixel = 0,
								ZIndex = 106,
							})
							local rfIn = TweenService:Create(redFlash, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 0.5 })
							local rfOut = TweenService:Create(redFlash, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
							rfIn:Play()
							rfIn.Completed:Connect(function()
								rfOut:Play()
								rfOut.Completed:Connect(function() redFlash:Destroy() end)
							end)
							spawnParticles(animLayer, UDim2.new(0.5, 0, 0.4, 0), mc, 30, 1.2, 4, 14)
							spawnParticles(animLayer, UDim2.new(0.5, 0, 0.4, 0), Color3.fromRGB(255, 200, 0), 20, 1.0, 4, 10)
						elseif data.mutationId == "legendary" then
							spawnParticles(animLayer, UDim2.new(0.5, 0, 0.4, 0), mc, 20, 0.8, 4, 12)
							for i = 1, 2 do
								task.spawn(function() task.wait(i * 0.2) makeRipple(animLayer, UDim2.new(0.5, 0, 0.4, 0), mc, 1.5) end)
							end
						elseif data.mutationId == "epic" then
							spawnParticles(animLayer, UDim2.new(0.5, 0, 0.4, 0), mc, 14, 0.7, 3, 10)
							makeRipple(animLayer, UDim2.new(0.5, 0, 0.4, 0), mc, 1.2)
						else
							spawnParticles(animLayer, UDim2.new(0.5, 0, 0.4, 0), mc, 8, 0.5, 3, 8)
						end
					end)
				end
			end
		elseif phase == "reveal" then
			local revealElapsed = elapsed - timing.preShake - timing.shake - timing.crack - timing.flash
			if revealElapsed >= timing.reveal + timing.hold then
				-- Auto-close
				local fadeOut = TweenService:Create(overlay, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					BackgroundTransparency = 1,
				})
				fadeOut:Play()
				fadeOut.Completed:Connect(function()
					if overlay and overlay.Parent then
						overlay:Destroy()
					end
					activeHatch = nil
				end)
				if heartbeat then
					heartbeat:Disconnect()
					heartbeat = nil
				end
			end
		end
	end)

	return controller
end

function HatchFX.SkipActive()
	if activeHatch then
		activeHatch:skip()
	end
end

function HatchFX.IsPlaying()
	return activeHatch ~= nil
end

return HatchFX

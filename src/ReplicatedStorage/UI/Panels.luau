local Theme = require(script.Parent.Theme)
local Components = require(script.Parent.Components)

local Panels = {}

local function safeInvokeRF(rf, ...)
	if not rf then return nil end
	local ok, res = pcall(function() return rf:InvokeServer(...) end)
	if ok then return res end
	return nil
end

-- Helper: income per creature
local function getIncomePer(def, level, mutationMult)
	local base = def.baseIncome or 0
	local lvlMult = 1.2 ^ ((level or 1) - 1)
	return math.floor(base * lvlMult * (mutationMult or 1) * 100) / 100
end

-- Helper: dynamic egg cost
local function getEggCost(eggDef, purchased)
	return math.floor(eggDef.cost * (1.15 ^ (purchased or 0)))
end

-- Helper: reward string builder
local function rewardString(rewards)
	local parts = {}
	for _, r in rewards do
		if r.type == "coins" then
			table.insert(parts, Theme.FormatNumber(r.amount) .. " coins")
		elseif r.type == "egg" then
			table.insert(parts, r.eggId)
		end
	end
	return table.concat(parts, " + ")
end

--========================================================================
-- INVENTORY PANEL
--========================================================================
function Panels.BuildInventory(parent, ctx)
	Components.Clear(parent)

	local scroll = Components.MakeScrollFrame(parent, {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = 3,
	})

	local creatureCount = 0
	local y = 4

	for creatureId, entry in ctx.data.creatures do
		local def = ctx.CreatureConfig.Creatures[creatureId]
		if not def then continue end
		creatureCount += 1

		local rarityColor = Theme.GetRarityColor(def.rarity)
		local mutMult = ctx.MutationModule and ctx.MutationModule.GetIncomeMultiplier(entry.mutation) or 1
		local incomePer = getIncomePer(def, entry.level, mutMult)

		local cardH = 72
		local card = Components.MakeCard(scroll, {
			Size = UDim2.new(1, -8, 0, cardH),
			Position = UDim2.new(0, 4, 0, y),
			BackgroundColor3 = Theme.Colors.Card,
		})
		Components.MakeRarityBar(card, rarityColor)

		local nameLbl = Components.MakeLabel(card, def.name, {
			Size = UDim2.new(0, 140, 0, 20),
			Position = UDim2.new(0, 12, 0, 6),
			TextSize = 16,
			Font = Theme.Font.Bold,
			TextColor3 = Theme.Colors.Text,
		})

		local countLbl = Components.MakeLabel(card, "x" .. tostring(entry.count), {
			Size = UDim2.new(0, 50, 0, 18),
			Position = UDim2.new(1, -56, 0, 6),
			TextSize = 14,
			Font = Theme.Font.Bold,
			TextColor3 = Theme.Colors.TextDim,
			TextXAlignment = Enum.TextXAlignment.Center,
		})

		local levelLbl = Components.MakeLabel(card, "Lv." .. tostring(entry.level or 1), {
			Size = UDim2.new(0, 60, 0, 16),
			Position = UDim2.new(0, 12, 0, 26),
			TextSize = 12,
			TextColor3 = rarityColor,
		})

		local incomeLbl = Components.MakeLabel(card, "+" .. Theme.FormatNumber(incomePer) .. "/s", {
			Size = UDim2.new(0, 100, 0, 16),
			Position = UDim2.new(0, 12, 0, 42),
			TextSize = 13,
			Font = Theme.Font.Bold,
			TextColor3 = Theme.Colors.Success,
		})

		if entry.mutation and ctx.MutationConfig then
			local tier = ctx.MutationConfig.Tiers[entry.mutation]
			if tier then
				local badge = Components.MakeBadge(card, tier.name, tier.color, {
					Size = UDim2.new(0, 54, 0, 18),
					Position = UDim2.new(1, -116, 0, 26),
					TextSize = 10,
				})
			end
		end

		if ctx.data.plotIndex and ctx.data.plotIndex > 0 then
			local placeBtn = Components.MakeButton(card, "Place", {
				Size = UDim2.new(0, 54, 0, 24),
				Position = UDim2.new(1, -60, 0, 42),
				BackgroundColor3 = Theme.Colors.Success,
				TextSize = 12,
				TextColor3 = Color3.fromRGB(255, 255, 255),
			})
			placeBtn.MouseButton1Click:Connect(function()
				placeBtn.Text = "..."
				placeBtn.Active = false
				local ok, res = pcall(function()
					return safeInvokeRF(ctx.remotes.placeCreatureRF, creatureId)
				end)
				if ok and res and res.success then
					ctx.showSnackbar("Placed " .. def.name, 2.5, Theme.Colors.Success)
				else
					ctx.showSnackbar(res and res.error or "Failed", 2.5, Theme.Colors.Danger)
				end
				placeBtn.Text = "Place"
				placeBtn.Active = true
				ctx.onRefresh()
			end)
		end

		y += cardH + 6
	end

	if creatureCount == 0 then
		local empty = Components.MakeLabel(scroll, "No creatures yet. Buy eggs in the Shop!", {
			Size = UDim2.new(1, 0, 0, 40),
			Position = UDim2.new(0, 8, 0, 20),
			TextSize = 15,
			TextColor3 = Theme.Colors.TextMuted,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		y = 80
	end

	local slotText = tostring(ctx.data.creatureCount) .. "/" .. tostring(ctx.data.creatureSlots)
	local slotInfo = Components.MakeLabel(scroll, "Creatures: " .. slotText, {
		Size = UDim2.new(1, -8, 0, 24),
		Position = UDim2.new(0, 4, 0, y),
		TextSize = 13,
		TextColor3 = Theme.Colors.TextDim,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	y += 28

	scroll.CanvasSize = UDim2.new(0, 0, 0, y + 4)
end

--========================================================================
-- EGGS PANEL (Owned + Hatches)
--========================================================================
function Panels.BuildEggs(parent, ctx)
	Components.Clear(parent)

	local scroll = Components.MakeScrollFrame(parent, {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = 3,
	})

	local y = 4

	-- Section: Owned Eggs
	Components.MakeSectionHeader(scroll, "Owned Eggs", {
		Position = UDim2.new(0, 8, 0, y),
	})
	y += 30

	local eggCount = 0
	for eggId, entry in ctx.data.eggs do
		local def = ctx.CreatureConfig.Eggs[eggId]
		if not def then continue end
		eggCount += 1

		local cardH = 44
		local card = Components.MakeCard(scroll, {
			Size = UDim2.new(1, -8, 0, cardH),
			Position = UDim2.new(0, 4, 0, y),
			BackgroundColor3 = Theme.Colors.Card,
		})

		Components.MakeLabel(card, def.name, {
			Size = UDim2.new(0, 160, 0, 20),
			Position = UDim2.new(0, 12, 0, 4),
			TextSize = 15,
			Font = Theme.Font.Bold,
		})

		Components.MakeLabel(card, "x" .. tostring(entry.count), {
			Size = UDim2.new(0, 50, 0, 18),
			Position = UDim2.new(1, -56, 0, 6),
			TextSize = 14,
			Font = Theme.Font.Bold,
			TextColor3 = Theme.Colors.TextDim,
			TextXAlignment = Enum.TextXAlignment.Center,
		})

		local creatureNames = {}
		for _, cid in def.possibleCreatures do
			local cd = ctx.CreatureConfig.Creatures[cid]
			if cd then table.insert(creatureNames, cd.name) end
		end
		Components.MakeLabel(card, table.concat(creatureNames, ", "), {
			Size = UDim2.new(1, -80, 0, 16),
			Position = UDim2.new(0, 12, 0, 24),
			TextSize = 11,
			TextColor3 = Theme.Colors.TextMuted,
		})

		y += cardH + 4
	end

	if eggCount == 0 then
		Components.MakeLabel(scroll, "No eggs owned. Buy them in the Shop!", {
			Size = UDim2.new(1, 0, 0, 24),
			Position = UDim2.new(0, 12, 0, y),
			TextSize = 13,
			TextColor3 = Theme.Colors.TextMuted,
		})
		y += 28
	end

	y += 8

	-- Section: Active Hatches
	Components.MakeSectionHeader(scroll, "Active Hatches", {
		Position = UDim2.new(0, 8, 0, y),
	})
	y += 30

	local hatchCount = 0
	for hatchId, info in ctx.data.hatches do
		local eggDef = ctx.CreatureConfig.Eggs[info.eggId]
		if not eggDef then continue end
		hatchCount += 1

		local elapsed = os.time() - info.startTime
		local remaining = math.max(0, info.hatchTime - elapsed)
		local progress = 1 - (remaining / info.hatchTime)
		local isReady = remaining <= 0

		local cardH = 60
		local card = Components.MakeCard(scroll, {
			Size = UDim2.new(1, -8, 0, cardH),
			Position = UDim2.new(0, 4, 0, y),
			BackgroundColor3 = isReady and Color3.fromRGB(30, 45, 30) or Theme.Colors.Card,
		})

		Components.MakeLabel(card, eggDef.name, {
			Size = UDim2.new(1, -80, 0, 18),
			Position = UDim2.new(0, 12, 0, 4),
			TextSize = 15,
			Font = Theme.Font.Bold,
			TextColor3 = isReady and Theme.Colors.Success or Theme.Colors.Text,
		})

		local _, fill = Components.MakeProgressBar(card, 0, 8, progress,
			isReady and Theme.Colors.Success or Theme.Colors.Secondary)
		fill.Parent = card
		fill.Size = UDim2.new(math.clamp(progress, 0, 1), 0, 1, 0)
		fill.Position = UDim2.new(0, 12, 0, 26)
		local bg = Components.New("Frame", {
			Parent = card,
			Size = UDim2.new(1, -24, 0, 8),
			Position = UDim2.new(0, 12, 0, 26),
			BackgroundColor3 = Color3.fromRGB(35, 35, 48),
			BorderSizePixel = 0,
		})
		Components.New("UICorner", { Parent = bg, CornerRadius = UDim.new(0, 4) })
		fill.Parent = bg

		local timeLbl = Components.MakeLabel(card, "", {
			Size = UDim2.new(0, 80, 0, 18),
			Position = UDim2.new(1, -86, 0, 4),
			TextSize = 13,
			TextColor3 = isReady and Theme.Colors.Success or Theme.Colors.TextDim,
			TextXAlignment = Enum.TextXAlignment.Center,
		})

		if isReady then
			timeLbl.Text = "Ready!"
			local claimBtn = Components.MakeButton(card, "Claim", {
				Size = UDim2.new(0, 64, 0, 24),
				Position = UDim2.new(1, -70, 0, 32),
				BackgroundColor3 = Theme.Colors.Success,
				TextSize = 12,
				TextColor3 = Color3.fromRGB(255, 255, 255),
			})
			claimBtn.MouseButton1Click:Connect(function()
				claimBtn.Text = "..."
				claimBtn.Active = false
				local ok, result = pcall(function()
					return safeInvokeRF(ctx.remotes.completeHatchRF, hatchId)
				end)
				if ok and result and result.success then
					local cd = ctx.CreatureConfig.Creatures[result.creatureId]
					if ctx.onHatchAnimation then
						ctx.onHatchAnimation({
							creatureName = cd and cd.name or result.creatureId,
							rarity = cd and cd.rarity or "Unknown",
							mutationId = result.mutationId,
							creatureId = result.creatureId,
						})
					end
				else
					ctx.showSnackbar(result and result.error or "Claim failed", 3, Theme.Colors.Danger)
				end
				ctx.onRefresh()
			end)
		else
			timeLbl.Text = Theme.TimeString(remaining)
			task.spawn(function()
				while card and card.Parent do
					task.wait(1)
					if not card or not card.Parent then break end
					local nowRemaining = math.max(0, info.hatchTime - (os.time() - info.startTime))
					if timeLbl and timeLbl.Parent then
						timeLbl.Text = Theme.TimeString(nowRemaining)
					end
					if nowRemaining <= 0 then
						ctx.onRefresh()
						break
					end
				end
			end)
		end

		y += cardH + 4
	end

	if hatchCount == 0 then
		Components.MakeLabel(scroll, "No active hatches. Buy an egg to start!", {
			Size = UDim2.new(1, 0, 0, 24),
			Position = UDim2.new(0, 12, 0, y),
			TextSize = 13,
			TextColor3 = Theme.Colors.TextMuted,
		})
		y += 28
	end

	scroll.CanvasSize = UDim2.new(0, 0, 0, y + 8)
end

--========================================================================
-- RANCH PANEL (Placed creatures + plot)
--========================================================================
function Panels.BuildRanch(parent, ctx)
	Components.Clear(parent)

	local scroll = Components.MakeScrollFrame(parent, {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = 3,
	})

	local y = 4

	-- Plot info
	if ctx.data.plotIndex and ctx.data.plotIndex > 0 then
		Components.MakeSectionHeader(scroll, "Plot #" .. tostring(ctx.data.plotIndex), {
			Position = UDim2.new(0, 8, 0, y),
		})
	else
		local claimBtn = Components.MakeButton(scroll, "Claim a Plot", {
			Size = UDim2.new(1, -16, 0, 44),
			Position = UDim2.new(0, 8, 0, y),
			BackgroundColor3 = Theme.Colors.Secondary,
			TextSize = 16,
			TextColor3 = Color3.fromRGB(255, 255, 255),
		})
		claimBtn.MouseButton1Click:Connect(function()
			claimBtn.Text = "..."
			claimBtn.Active = false
			local ok, res = pcall(function()
				return safeInvokeRF(ctx.remotes.claimPlotRF)
			end)
			if ok and res and res.success then
				ctx.data.plotIndex = res.plotIndex
				ctx.showSnackbar("Plot #" .. tostring(res.plotIndex) .. " claimed!", 3, Theme.Colors.Secondary)
			else
				ctx.showSnackbar(res and res.error or "Claim failed", 3, Theme.Colors.Danger)
			end
			claimBtn.Text = "Claim a Plot"
			claimBtn.Active = true
			ctx.onRefresh()
		end)
		y += 50
	end

	y += 4

	-- Placed creatures
	Components.MakeSectionHeader(scroll, "Placed Creatures", {
		Position = UDim2.new(0, 8, 0, y),
	})
	y += 30

	local placedCount = 0
	for slotIndex, entry in ctx.data.placedCreatures do
		local def = ctx.CreatureConfig.Creatures[entry.creatureId]
		if not def then continue end
		placedCount += 1

		local rarityColor = Theme.GetRarityColor(def.rarity)
		local cardH = 48
		local card = Components.MakeCard(scroll, {
			Size = UDim2.new(1, -8, 0, cardH),
			Position = UDim2.new(0, 4, 0, y),
		})
		Components.MakeRarityBar(card, rarityColor)

		Components.MakeLabel(card, def.name, {
			Size = UDim2.new(0, 140, 0, 18),
			Position = UDim2.new(0, 12, 0, 4),
			TextSize = 15,
			Font = Theme.Font.Bold,
		})

		Components.MakeLabel(card, "Slot " .. tostring(slotIndex), {
			Size = UDim2.new(0, 80, 0, 16),
			Position = UDim2.new(0, 12, 0, 22),
			TextSize = 12,
			TextColor3 = Theme.Colors.TextDim,
		})

		if entry.mutation and ctx.MutationConfig then
			local tier = ctx.MutationConfig.Tiers[entry.mutation]
			if tier then
				Components.MakeBadge(card, tier.name, tier.color, {
					Size = UDim2.new(0, 54, 0, 16),
					Position = UDim2.new(0, 60, 0, 22),
					TextSize = 10,
				})
			end
		end

		local removeBtn = Components.MakeButton(card, "Remove", {
			Size = UDim2.new(0, 60, 0, 24),
			Position = UDim2.new(1, -66, 0, 12),
			BackgroundColor3 = Theme.Colors.Danger,
			TextSize = 12,
			TextColor3 = Color3.fromRGB(255, 255, 255),
		})
		removeBtn.MouseButton1Click:Connect(function()
			removeBtn.Text = "..."
			removeBtn.Active = false
			local ok, res = pcall(function()
				return safeInvokeRF(ctx.remotes.removeCreatureRF, slotIndex)
			end)
			if ok and res and res.success then
				ctx.showSnackbar("Removed " .. def.name, 2, Theme.Colors.Warning)
			else
				ctx.showSnackbar(res and res.error or "Failed", 2, Theme.Colors.Danger)
			end
			removeBtn.Text = "Remove"
			removeBtn.Active = true
			ctx.onRefresh()
		end)

		y += cardH + 4
	end

	if placedCount == 0 then
		Components.MakeLabel(scroll, "No placed creatures. Place from Inventory!", {
			Size = UDim2.new(1, 0, 0, 24),
			Position = UDim2.new(0, 12, 0, y),
			TextSize = 13,
			TextColor3 = Theme.Colors.TextMuted,
		})
		y += 28
	end

	scroll.CanvasSize = UDim2.new(0, 0, 0, y + 8)
end

--========================================================================
-- QUESTS PANEL (Daily + Quests + Achievements + Playtime)
--========================================================================
function Panels.BuildQuests(parent, ctx)
	Components.Clear(parent)

	local scroll = Components.MakeScrollFrame(parent, {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = 3,
	})

	local y = 4

	-- Daily Login
	Components.MakeSectionHeader(scroll, "Daily Login", {
		Position = UDim2.new(0, 8, 0, y),
	})
	y += 28

	local ld = ctx.data.loginData
	local today = os.date("%Y-%m-%d", os.time())
	local currentDay = ld.currentDay or 1
	local isClaimed = ld.claimedDays and ld.claimedDays[currentDay]
	local isDifferentDay = ld.lastLoginDate ~= today

	-- Day strip
	local dayStrip = Components.New("Frame", {
		Parent = scroll,
		Size = UDim2.new(1, -8, 0, 50),
		Position = UDim2.new(0, 4, 0, y),
		BackgroundTransparency = 1,
	})
	y += 54

	for day = 1, 7 do
		local claimed = ld.claimedDays and ld.claimedDays[day]
		local isToday = day == currentDay
		local canClaim = isToday and not claimed and not isDifferentDay

		local dayBox = Components.New("Frame", {
			Parent = dayStrip,
			Size = UDim2.new(0, 42, 0, 48),
			Position = UDim2.new(0, (day - 1) * 46, 0, 0),
			BackgroundColor3 = claimed and Color3.fromRGB(40, 60, 40) or (isToday and Color3.fromRGB(55, 50, 30) or Theme.Colors.SurfaceDark),
			BorderSizePixel = 0,
		})
		Components.New("UICorner", { Parent = dayBox, CornerRadius = UDim.new(0, 6) })

		Components.MakeLabel(dayBox, tostring(day), {
			Size = UDim2.new(1, 0, 0, 18),
			Position = UDim2.new(0, 0, 0, 2),
			TextSize = 14,
			Font = Theme.Font.Bold,
			TextColor3 = claimed and Theme.Colors.Success or (isToday and Theme.Colors.Primary or Theme.Colors.TextDim),
			TextXAlignment = Enum.TextXAlignment.Center,
		})

		if claimed then
			Components.MakeLabel(dayBox, "✓", {
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.new(0, 0, 0, 22),
				TextSize = 14,
				TextColor3 = Theme.Colors.Success,
				TextXAlignment = Enum.TextXAlignment.Center,
				Font = Theme.Font.Bold,
			})
		elseif canClaim then
			local claimDayBtn = Components.MakeButton(dayBox, "Claim", {
				Size = UDim2.new(1, -4, 0, 20),
				Position = UDim2.new(0, 2, 0, 24),
				BackgroundColor3 = Theme.Colors.Success,
				TextSize = 10,
				TextColor3 = Color3.fromRGB(255, 255, 255),
			})
			claimDayBtn.MouseButton1Click:Connect(function()
				claimDayBtn.Text = "..."
				claimDayBtn.Active = false
				local ok, res = pcall(function()
					return safeInvokeRF(ctx.remotes.claimDailyRF)
				end)
				if ok and res and res.success then
					ctx.showSnackbar("Daily reward claimed!", 2.5, Theme.Colors.Success)
				else
					ctx.showSnackbar(res and res.error or "Failed", 2.5, Theme.Colors.Danger)
				end
				ctx.onRefresh()
			end)
		else
			Components.MakeLabel(dayBox, "●", {
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.new(0, 0, 0, 22),
				TextSize = 14,
				TextColor3 = Theme.Colors.TextMuted,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
		end
	end

	y += 4

	-- Active Quests
	Components.MakeSectionHeader(scroll, "Active Quests", {
		Position = UDim2.new(0, 8, 0, y),
	})
	y += 28

	local questCount = 0
	for questId, info in ctx.data.quests do
		local config = ctx.RetentionConfig and ctx.RetentionConfig.Quests[questId]
		if not config then continue end
		questCount += 1

		local pct = info.target > 0 and info.progress / info.target or 0
		local done = info.completed or false
		local isClaimed = info.claimed or false

		local cardH = 60
		local card = Components.MakeCard(scroll, {
			Size = UDim2.new(1, -8, 0, cardH),
			Position = UDim2.new(0, 4, 0, y),
			BackgroundColor3 = done and not isClaimed and Color3.fromRGB(35, 50, 35) or (isClaimed and Color3.fromRGB(30, 35, 30) or Theme.Colors.Card),
		})

		Components.MakeLabel(card, config.name, {
			Size = UDim2.new(1, -80, 0, 18),
			Position = UDim2.new(0, 12, 0, 4),
			TextSize = 15,
			Font = Theme.Font.Bold,
			TextColor3 = isClaimed and Theme.Colors.Success or Theme.Colors.Text,
		})

		Components.MakeLabel(card, config.description .. " (" .. tostring(info.progress) .. "/" .. tostring(info.target) .. ")", {
			Size = UDim2.new(1, -80, 0, 16),
			Position = UDim2.new(0, 12, 0, 22),
			TextSize = 12,
			TextColor3 = Theme.Colors.TextDim,
		})

		local _, fill = Components.MakeProgressBar(card, 0, 6, pct,
			done and not isClaimed and Theme.Colors.Success or Theme.Colors.Secondary)
		local bg = Components.New("Frame", {
			Parent = card,
			Size = UDim2.new(1, -24, 0, 6),
			Position = UDim2.new(0, 12, 0, 40),
			BackgroundColor3 = Color3.fromRGB(35, 35, 48),
			BorderSizePixel = 0,
		})
		Components.New("UICorner", { Parent = bg, CornerRadius = UDim.new(0, 3) })
		fill.Parent = bg

		if done and not isClaimed then
			local claimQBtn = Components.MakeButton(card, "Claim", {
				Size = UDim2.new(0, 60, 0, 22),
				Position = UDim2.new(1, -66, 0, 6),
				BackgroundColor3 = Theme.Colors.Success,
				TextSize = 12,
				TextColor3 = Color3.fromRGB(255, 255, 255),
			})
			claimQBtn.MouseButton1Click:Connect(function()
				claimQBtn.Text = "..."
				claimQBtn.Active = false
				local ok, res = pcall(function()
					return safeInvokeRF(ctx.remotes.claimQuestRF, questId)
				end)
				if ok and res and res.success then
					ctx.showSnackbar("Quest reward claimed!", 2.5, Theme.Colors.Success)
				else
					ctx.showSnackbar(res and res.error or "Failed", 2.5, Theme.Colors.Danger)
				end
				ctx.onRefresh()
			end)
		elseif isClaimed then
			Components.MakeLabel(card, "✓ Done", {
				Size = UDim2.new(0, 60, 0, 18),
				Position = UDim2.new(1, -66, 0, 8),
				TextSize = 12,
				TextColor3 = Theme.Colors.Success,
				TextXAlignment = Enum.TextXAlignment.Center,
				Font = Theme.Font.Bold,
			})
		end

		y += cardH + 4
	end

	if questCount == 0 then
		Components.MakeLabel(scroll, "No quests yet. Progress will appear here!", {
			Size = UDim2.new(1, 0, 0, 24),
			Position = UDim2.new(0, 12, 0, y),
			TextSize = 13,
			TextColor3 = Theme.Colors.TextMuted,
		})
		y += 28
	end

	y += 6

	-- Achievements
	Components.MakeSectionHeader(scroll, "Achievements (" .. tostring(ctx.data.achievements.points or 0) .. " pts)", {
		Position = UDim2.new(0, 8, 0, y),
	})
	y += 28

	local earned = ctx.data.achievements.earned or {}
	local achCount = 0
	for achId, config in ctx.RetentionConfig.Achievements do
		achCount += 1
		local isEarned = earned[achId] or false

		local cardH = 36
		local card = Components.MakeCard(scroll, {
			Size = UDim2.new(1, -8, 0, cardH),
			Position = UDim2.new(0, 4, 0, y),
			BackgroundColor3 = isEarned and Color3.fromRGB(35, 45, 35) or Theme.Colors.Card,
		})

		Components.MakeLabel(card, config.name, {
			Size = UDim2.new(1, -80, 0, 18),
			Position = UDim2.new(0, 12, 0, 2),
			TextSize = 14,
			Font = Theme.Font.Semibold,
			TextColor3 = isEarned and Theme.Colors.Success or Theme.Colors.Text,
		})

		Components.MakeLabel(card, config.description, {
			Size = UDim2.new(1, -80, 0, 16),
			Position = UDim2.new(0, 12, 0, 18),
			TextSize = 11,
			TextColor3 = Theme.Colors.TextMuted,
		})

		Components.MakeLabel(card, isEarned and "✓" or "★", {
			Size = UDim2.new(0, 40, 0, 18),
			Position = UDim2.new(1, -46, 0, 8),
			TextSize = 16,
			TextColor3 = isEarned and Theme.Colors.Success or Theme.Colors.TextMuted,
			TextXAlignment = Enum.TextXAlignment.Center,
		})

		y += cardH + 3
	end

	y += 6

	-- Playtime Milestones
	Components.MakeSectionHeader(scroll, "Playtime (" .. tostring(math.floor((ctx.data.playtime.totalSeconds or 0) / 60)) .. " min)", {
		Position = UDim2.new(0, 8, 0, y),
	})
	y += 28

	local pt = ctx.data.playtime
	local totalMinutes = math.floor((pt.totalSeconds or 0) / 60)
	local claimedMs = pt.claimedMilestones or {}
	local msCount = 0
	for i, milestone in ctx.RetentionConfig.PlaytimeMilestones do
		msCount += 1
		local isClaimed = claimedMs[i] or false
		local unlocked = totalMinutes >= milestone.minutes

		local cardH = 36
		local card = Components.MakeCard(scroll, {
			Size = UDim2.new(1, -8, 0, cardH),
			Position = UDim2.new(0, 4, 0, y),
			BackgroundColor3 = isClaimed and Color3.fromRGB(35, 45, 35) or (unlocked and Color3.fromRGB(40, 40, 50) or Theme.Colors.Card),
		})

		Components.MakeLabel(card, milestone.label, {
			Size = UDim2.new(1, -90, 0, 18),
			Position = UDim2.new(0, 12, 0, 2),
			TextSize = 14,
			Font = Theme.Font.Semibold,
			TextColor3 = isClaimed and Theme.Colors.Success or (unlocked and Theme.Colors.Text or Theme.Colors.TextDim),
		})

		local rs = rewardString(milestone.rewards)
		Components.MakeLabel(card, rs, {
			Size = UDim2.new(1, -90, 0, 16),
			Position = UDim2.new(0, 12, 0, 18),
			TextSize = 11,
			TextColor3 = Theme.Colors.TextMuted,
		})

		if not isClaimed and unlocked then
			local claimMsBtn = Components.MakeButton(card, "Claim", {
				Size = UDim2.new(0, 60, 0, 22),
				Position = UDim2.new(1, -66, 0, 7),
				BackgroundColor3 = Theme.Colors.Success,
				TextSize = 12,
				TextColor3 = Color3.fromRGB(255, 255, 255),
			})
			claimMsBtn.MouseButton1Click:Connect(function()
				claimMsBtn.Text = "..."
				claimMsBtn.Active = false
				local ok, res = pcall(function()
					return safeInvokeRF(ctx.remotes.claimMilestoneRF, i)
				end)
				if ok and res and res.success then
					ctx.showSnackbar("Milestone reward claimed!", 2.5, Theme.Colors.Success)
				else
					ctx.showSnackbar(res and res.error or "Failed", 2.5, Theme.Colors.Danger)
				end
				ctx.onRefresh()
			end)
		elseif isClaimed then
			Components.MakeLabel(card, "✓", {
				Size = UDim2.new(0, 40, 0, 18),
				Position = UDim2.new(1, -46, 0, 8),
				TextSize = 16,
				TextColor3 = Theme.Colors.Success,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
		end

		y += cardH + 3
	end

	scroll.CanvasSize = UDim2.new(0, 0, 0, y + 8)
end

--========================================================================
-- SHOP PANEL (Egg shop)
--========================================================================
function Panels.BuildShop(parent, ctx)
	Components.Clear(parent)

	local scroll = Components.MakeScrollFrame(parent, {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = 3,
	})

	local purchaseCounts = ctx.data.eggPurchaseCount or {}
	local unlocked = ctx.data.unlockedEggs or {}
	local lockedEggs = { cosmic_egg = true, nebula_egg = true, singularity_egg = true }

	local y = 4
	local eggOrder = {
		"basic_egg", "uncommon_egg", "rare_egg",
		"epic_egg", "legendary_egg",
		"cosmic_egg", "nebula_egg", "singularity_egg",
	}

	for _, eggId in eggOrder do
		local eggDef = ctx.CreatureConfig.Eggs[eggId]
		if not eggDef then continue end

		local isLocked = lockedEggs[eggId] and not (unlocked and unlocked[eggId])
		local purchased = purchaseCounts[eggId] or 0
		local cost = getEggCost(eggDef, purchased)

		local cardH = 100
		local card = Components.MakeCard(scroll, {
			Size = UDim2.new(1, -8, 0, cardH),
			Position = UDim2.new(0, 4, 0, y),
			BackgroundColor3 = isLocked and Color3.fromRGB(30, 28, 28) or Theme.Colors.Card,
		})

		-- Egg icon circle
		local iconSize = 36
		local iconColors = {
			basic_egg = Color3.fromRGB(200, 180, 140),
			uncommon_egg = Color3.fromRGB(100, 220, 120),
			rare_egg = Color3.fromRGB(80, 140, 255),
			epic_egg = Color3.fromRGB(180, 80, 255),
			legendary_egg = Color3.fromRGB(255, 200, 40),
			cosmic_egg = Color3.fromRGB(80, 60, 200),
			nebula_egg = Color3.fromRGB(200, 80, 200),
			singularity_egg = Color3.fromRGB(60, 20, 80),
		}
		local eggColor = iconColors[eggId] or Color3.fromRGB(180, 160, 120)

		local icon = Components.New("Frame", {
			Parent = card,
			Size = UDim2.new(0, iconSize, 0, iconSize),
			Position = UDim2.new(0, 8, 0, 8),
			BackgroundColor3 = eggColor,
			BorderSizePixel = 0,
		})
		Components.New("UICorner", { Parent = icon, CornerRadius = UDim.new(0, iconSize / 2) })

		if isLocked then
			Components.MakeLabel(icon, "🔒", {
				Size = UDim2.new(1, 0, 1, 0),
				TextSize = 16,
				TextXAlignment = Enum.TextXAlignment.Center,
				BackgroundTransparency = 1,
			})
		end

		-- Egg name
		local nameColor = isLocked and Theme.Colors.TextMuted or Theme.Colors.Text
		Components.MakeLabel(card, eggDef.name, {
			Size = UDim2.new(1, -(iconSize + 20), 0, 20),
			Position = UDim2.new(0, iconSize + 14, 0, 6),
			TextSize = 16,
			Font = Theme.Font.Bold,
			TextColor3 = nameColor,
		})

		-- Cost
		if isLocked then
			Components.MakeLabel(card, "Requires Rebirth", {
				Size = UDim2.new(1, -(iconSize + 20), 0, 16),
				Position = UDim2.new(0, iconSize + 14, 0, 26),
				TextSize = 12,
				TextColor3 = Color3.fromRGB(140, 80, 80),
			})
		else
			Components.MakeLabel(card, Theme.Format.Coin .. " " .. Theme.FormatNumber(cost), {
				Size = UDim2.new(1, -(iconSize + 20), 0, 16),
				Position = UDim2.new(0, iconSize + 14, 0, 26),
				TextSize = 14,
				Font = Theme.Font.Bold,
				TextColor3 = cost <= ctx.data.coins and Theme.Colors.Primary or Theme.Colors.Danger,
			})
		end

		-- Hatch time
		Components.MakeLabel(card, "Hatch: " .. Theme.TimeString(eggDef.hatchTime), {
			Size = UDim2.new(1, -(iconSize + 20), 0, 16),
			Position = UDim2.new(0, iconSize + 14, 0, 44),
			TextSize = 11,
			TextColor3 = Theme.Colors.TextDim,
		})

		-- Possible creatures
		local creatureNames = {}
		for _, cid in eggDef.possibleCreatures do
			local cd = ctx.CreatureConfig.Creatures[cid]
			if cd then
				table.insert(creatureNames, "[" .. cd.rarity .. "] " .. cd.name)
			end
		end
		Components.MakeLabel(card, "Contains: " .. table.concat(creatureNames, ", "), {
			Size = UDim2.new(1, -(iconSize + 20), 0, 16),
			Position = UDim2.new(0, iconSize + 14, 0, 60),
			TextSize = 11,
			TextColor3 = Theme.Colors.TextMuted,
		})

		-- Rarity badges
		local rarityCounts = {}
		for _, cid in eggDef.possibleCreatures do
			local cd = ctx.CreatureConfig.Creatures[cid]
			if cd then
				rarityCounts[cd.rarity] = (rarityCounts[cd.rarity] or 0) + 1
			end
		end
		local rx = iconSize + 14
		for r, c in rarityCounts do
			local rc = Theme.GetRarityColor(r)
			local badge = Components.MakeBadge(card, r .. (c > 1 and " x" .. tostring(c) or ""), rc, {
				Size = UDim2.new(0, 0, 0, 16),
				Position = UDim2.new(0, rx, 0, 80),
				TextSize = 10,
			})
			badge.Size = UDim2.new(0, badge.TextBounds.X + 12, 0, 16)
			rx += badge.Size.X.Offset + 4
		end

		-- Buy / Locked
		if isLocked then
			Components.MakeBadge(card, "LOCKED", Color3.fromRGB(100, 60, 60), {
				Size = UDim2.new(0, 64, 0, 22),
				Position = UDim2.new(1, -70, 0, 72),
				TextSize = 11,
			})
		else
			local canAfford = ctx.data.coins >= cost
			local buyBtn = Components.MakeButton(card, "Buy", {
				Size = UDim2.new(0, 64, 0, 28),
				Position = UDim2.new(1, -70, 0, 66),
				BackgroundColor3 = canAfford and Theme.Colors.Success or Color3.fromRGB(60, 55, 55),
				TextSize = 14,
				TextColor3 = canAfford and Color3.fromRGB(255, 255, 255) or Theme.Colors.TextMuted,
			})
			buyBtn.MouseButton1Click:Connect(function()
				if not canAfford then
					ctx.showSnackbar("Not enough coins! Need " .. Theme.FormatNumber(cost), 2.5, Theme.Colors.Danger)
					return
				end
				buyBtn.Text = "..."
				buyBtn.Active = false
				local ok, result = pcall(function()
					return safeInvokeRF(ctx.remotes.purchaseEggRF, eggId)
				end)
				if ok and result and result.success then
					ctx.showSnackbar("Bought " .. eggDef.name .. "! Hatching started.", 3, Theme.Colors.Success)
					ctx.showPopup("purchase", { eggName = eggDef.name })
				else
					ctx.showSnackbar(result and result.error or "Purchase failed", 3, Theme.Colors.Danger)
				end
				ctx.onRefresh()
			end)
		end

		y += cardH + 6
	end

	scroll.CanvasSize = UDim2.new(0, 0, 0, y + 8)
end

--========================================================================
-- REBIRTH PANEL
--========================================================================
function Panels.BuildRebirth(parent, ctx)
	Components.Clear(parent)

	local scroll = Components.MakeScrollFrame(parent, {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = 3,
	})

	local rb = ctx.data.rebirthData
	local count = rb.rebirthCount or 0
	local currency = rb.rebirthCurrency or 0
	local totalCoins = rb.totalCoinsEarned or 0

	local y = 4

	-- Current status banner
	local banner = Components.New("Frame", {
		Parent = scroll,
		Size = UDim2.new(1, -8, 0, 60),
		Position = UDim2.new(0, 4, 0, y),
		BackgroundColor3 = Color3.fromRGB(50, 35, 60),
		BorderSizePixel = 0,
	})
	Components.New("UICorner", { Parent = banner, CornerRadius = UDim.new(0, Theme.Size.Corner) })

	Components.MakeLabel(banner, "Rebirth Level " .. tostring(count), {
		Size = UDim2.new(1, -12, 0, 24),
		Position = UDim2.new(0, 6, 0, 4),
		TextSize = 20,
		Font = Theme.Font.Bold,
		TextColor3 = Color3.fromRGB(200, 160, 255),
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local nextTier = ctx.RebirthConfig.GetNextTier(count)
	if nextTier then
		local pct = math.min(1, totalCoins / nextTier.requiredCoinsEarned)
		local _, fill = Components.MakeProgressBar(banner, 0, 10, pct, Color3.fromRGB(180, 80, 255))
		local bg = Components.New("Frame", {
			Parent = banner,
			Size = UDim2.new(1, -16, 0, 10),
			Position = UDim2.new(0, 8, 0, 36),
			BackgroundColor3 = Color3.fromRGB(35, 35, 48),
			BorderSizePixel = 0,
		})
		Components.New("UICorner", { Parent = bg, CornerRadius = UDim.new(0, 5) })
		fill.Parent = bg

		Components.MakeLabel(banner, Theme.FormatNumber(totalCoins) .. " / " .. Theme.FormatNumber(nextTier.requiredCoinsEarned), {
			Size = UDim2.new(1, -12, 0, 16),
			Position = UDim2.new(0, 6, 0, 44),
			TextSize = 11,
			TextColor3 = Theme.Colors.TextDim,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	else
		Components.MakeLabel(banner, "MAX LEVEL — All tiers completed!", {
			Size = UDim2.new(1, -12, 0, 18),
			Position = UDim2.new(0, 6, 0, 38),
			TextSize = 13,
			TextColor3 = Theme.Colors.Primary,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end

	y += 68

	-- Cumulative stats
	local cumMult = ctx.RebirthConfig.GetCumulativeMultiplier(count)
	local cumSlots = ctx.RebirthConfig.GetCumulativeSlotBonus(count)
	local statsFrame = Components.New("Frame", {
		Parent = scroll,
		Size = UDim2.new(1, -8, 0, 32),
		Position = UDim2.new(0, 4, 0, y),
		BackgroundColor3 = Theme.Colors.Surface,
		BorderSizePixel = 0,
	})
	Components.New("UICorner", { Parent = statsFrame, CornerRadius = UDim.new(0, Theme.Size.SmallCorner) })

	Components.MakeLabel(statsFrame, string.format("%.1fx Income", cumMult), {
		Size = UDim2.new(0.5, -4, 1, 0),
		Position = UDim2.new(0, 8, 0, 0),
		TextSize = 14,
		Font = Theme.Font.Bold,
		TextColor3 = Theme.Colors.Primary,
		TextYAlignment = Enum.TextYAlignment.Center,
	})

	Components.MakeLabel(statsFrame, "+" .. tostring(cumSlots) .. " Slots", {
		Size = UDim2.new(0.5, -4, 1, 0),
		Position = UDim2.new(0.5, 4, 0, 0),
		TextSize = 14,
		Font = Theme.Font.Bold,
		TextColor3 = Theme.Colors.Secondary,
		TextYAlignment = Enum.TextYAlignment.Center,
	})

	y += 40

	-- Rebirth currency
	if currency > 0 then
		Components.MakeLabel(scroll, "Rebirth Currency: " .. tostring(currency), {
			Size = UDim2.new(1, -12, 0, 22),
			Position = UDim2.new(0, 6, 0, y),
			TextSize = 14,
			TextColor3 = Color3.fromRGB(200, 160, 255),
			TextXAlignment = Enum.TextXAlignment.Center,
			Font = Theme.Font.Bold,
		})
		y += 26
	end

	y += 4

	-- Tier list
	Components.MakeSectionHeader(scroll, "Rebirth Tiers", {
		Position = UDim2.new(0, 8, 0, y),
	})
	y += 28

	for i, tier in ctx.RebirthConfig.Tiers do
		local isReached = count >= i
		local isNext = i == count + 1

		local cardH = 56
		local card = Components.MakeCard(scroll, {
			Size = UDim2.new(1, -8, 0, cardH),
			Position = UDim2.new(0, 4, 0, y),
			BackgroundColor3 = isReached and Color3.fromRGB(35, 45, 35) or (isNext and Color3.fromRGB(50, 40, 55) or Theme.Colors.Card),
		})

		Components.MakeLabel(card, (isReached and "✓ " or "") .. tier.name, {
			Size = UDim2.new(1, -8, 0, 20),
			Position = UDim2.new(0, 12, 0, 4),
			TextSize = 15,
			Font = Theme.Font.Bold,
			TextColor3 = isReached and Theme.Colors.Success or (isNext and Color3.fromRGB(200, 160, 255) or Theme.Colors.Text),
		})

		Components.MakeLabel(card, "Need: " .. Theme.FormatNumber(tier.requiredCoinsEarned) .. " coins", {
			Size = UDim2.new(0.5, 0, 0, 16),
			Position = UDim2.new(0, 12, 0, 24),
			TextSize = 12,
			TextColor3 = Theme.Colors.TextDim,
		})

		Components.MakeLabel(card, "+" .. tostring(math.floor((tier.incomeMultiplier - 1) * 100)) .. "% income | +" .. tostring(tier.slotBonus) .. " slots", {
			Size = UDim2.new(0.5, 0, 0, 16),
			Position = UDim2.new(0.5, 4, 0, 24),
			TextSize = 12,
			TextColor3 = Theme.Colors.TextDim,
		})

		if #tier.unlockEggs > 0 then
			Components.MakeLabel(card, "Unlocks: " .. table.concat(tier.unlockEggs, ", "), {
				Size = UDim2.new(1, -8, 0, 14),
				Position = UDim2.new(0, 12, 0, 40),
				TextSize = 11,
				TextColor3 = Color3.fromRGB(180, 120, 80),
			})
		end

		y += cardH + 4

		if isNext then
			y += 4
			local meetsReq = totalCoins >= tier.requiredCoinsEarned
			local rebBtn = Components.MakeButton(scroll, meetsReq and "PERFORM REBIRTH" or "LOCKED", {
				Size = UDim2.new(1, -32, 0, 48),
				Position = UDim2.new(0, 16, 0, y),
				BackgroundColor3 = meetsReq and Color3.fromRGB(160, 50, 60) or Color3.fromRGB(50, 45, 45),
				TextSize = 18,
				TextColor3 = meetsReq and Color3.fromRGB(255, 255, 255) or Theme.Colors.TextMuted,
				Font = Theme.Font.Bold,
			})
			if meetsReq then
				rebBtn.MouseButton1Click:Connect(function()
					rebBtn.Text = "..."
					rebBtn.Active = false
					local ok, res = pcall(function()
						return safeInvokeRF(ctx.remotes.performRebirthRF)
					end)
					if ok and res and res.success then
						ctx.showSnackbar("Rebirthed to Level " .. tostring(res.rebirthCount) .. "!", 4, Color3.fromRGB(180, 60, 80))
						ctx.showPopup("rebirth", { tierName = tier.name, rebirthCount = res.rebirthCount })
					else
						ctx.showSnackbar(res and res.error or "Rebirth failed", 3, Theme.Colors.Danger)
					end
					ctx.onRefresh()
				end)
			end

			Components.MakeLabel(scroll, "⚠ This will reset coins, creatures, eggs, and hatches!", {
				Size = UDim2.new(1, -16, 0, 20),
				Position = UDim2.new(0, 8, 0, y + 52),
				TextSize = 11,
				TextColor3 = Color3.fromRGB(200, 120, 80),
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			y += 74
		end
	end

	scroll.CanvasSize = UDim2.new(0, 0, 0, y + 16)
end

return Panels

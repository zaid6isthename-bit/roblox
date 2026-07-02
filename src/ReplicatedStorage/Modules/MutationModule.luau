local MutationConfig = require(script.Parent.Parent.Config.MutationConfig)

local MutationModule = {}

function MutationModule.RollMutation(rarity)
	return MutationConfig.RollMutation(rarity)
end

function MutationModule.GetIncomeMultiplier(mutationId)
	return MutationConfig.GetIncomeMultiplier(mutationId)
end

function MutationModule.GetMutationColor(mutationId)
	return MutationConfig.GetColor(mutationId)
end

function MutationModule.GetMutationName(mutationId)
	if not mutationId then return nil end
	local tier = MutationConfig.Tiers[mutationId]
	if tier then return tier.name end
	return nil
end

function MutationModule.IsMutated(creatureEntry)
	return creatureEntry and creatureEntry.mutation ~= nil
end

function MutationModule.GetMutationDisplay(mutationId)
	if not mutationId then return "" end
	local tier = MutationConfig.Tiers[mutationId]
	if tier then return tier.name end
	return "Unknown"
end

function MutationModule.ApplyVisuals(creatureModel, mutationId)
	if not mutationId or not creatureModel then return end
	
	local ThemeConfig = require(script.Parent.Parent.Config.ThemeConfig)
	
	if mutationId == "shiny" then
		for _, part in creatureModel:GetDescendants() do
			if part:IsA("BasePart") then
				part.Material = Enum.Material.Ice
			end
		end
		-- Add sparkle
		local sparkle = Instance.new("Sparkles")
		sparkle.Parent = creatureModel.PrimaryPart
	elseif mutationId == "golden" then
		for _, part in creatureModel:GetDescendants() do
			if part:IsA("BasePart") then
				part.Color = ThemeConfig.Colors.ToxicAmber
				part.Material = Enum.Material.Metal
			end
		end
	elseif mutationId == "toxic" then
		for _, part in creatureModel:GetDescendants() do
			if part:IsA("BasePart") then
				part.Color = ThemeConfig.Colors.MutantGlow
			end
		end
	elseif mutationId == "crystal" then
		for _, part in creatureModel:GetDescendants() do
			if part:IsA("BasePart") then
				part.Color = ThemeConfig.Colors.CrystalBlue
				part.Transparency = 0.3
				part.Material = Enum.Material.Glass
			end
		end
	elseif mutationId == "shadow" then
		for _, part in creatureModel:GetDescendants() do
			if part:IsA("BasePart") then
				part.Color = Color3.new(0.2, 0.2, 0.2)
			end
		end
		local pl = Instance.new("PointLight")
		pl.Color = ThemeConfig.Colors.VoidPurple
		pl.Parent = creatureModel.PrimaryPart
	elseif mutationId == "corrupted" then
		for _, part in creatureModel:GetDescendants() do
			if part:IsA("BasePart") then
				part.Color = ThemeConfig.Colors.CorruptionRed
				part.Material = Enum.Material.Neon
			end
		end
	end
end

return MutationModule

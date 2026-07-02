local MutationConfig = {}

MutationConfig.Tiers = {
	minor = {
		name = "Minor",
		incomeMultiplier = 1.2,
		chancePerRarity = { Common = 0.30, Uncommon = 0.22, Rare = 0.15, Epic = 0.10, Legendary = 0.06 },
		color = Color3.fromRGB(120, 200, 120),
		particleColor = Color3.fromRGB(120, 255, 120),
	},
	major = {
		name = "Major",
		incomeMultiplier = 1.5,
		chancePerRarity = { Common = 0.10, Uncommon = 0.08, Rare = 0.06, Epic = 0.04, Legendary = 0.03 },
		color = Color3.fromRGB(100, 160, 255),
		particleColor = Color3.fromRGB(100, 180, 255),
	},
	epic = {
		name = "Epic",
		incomeMultiplier = 2.0,
		chancePerRarity = { Common = 0.04, Uncommon = 0.03, Rare = 0.025, Epic = 0.02, Legendary = 0.015 },
		color = Color3.fromRGB(160, 80, 255),
		particleColor = Color3.fromRGB(180, 100, 255),
	},
	legendary = {
		name = "Legendary",
		incomeMultiplier = 3.0,
		chancePerRarity = { Common = 0.015, Uncommon = 0.01, Rare = 0.008, Epic = 0.006, Legendary = 0.004 },
		color = Color3.fromRGB(255, 180, 30),
		particleColor = Color3.fromRGB(255, 200, 60),
	},
	godly = {
		name = "Godly",
		incomeMultiplier = 5.0,
		chancePerRarity = { Common = 0.005, Uncommon = 0.003, Rare = 0.002, Epic = 0.0015, Legendary = 0.001 },
		color = Color3.fromRGB(255, 60, 60),
		particleColor = Color3.fromRGB(255, 100, 100),
	},
}

local TIER_ORDER = { "minor", "major", "epic", "legendary", "godly" }

function MutationConfig.GetChance(rarity)
	local tier = MutationConfig.Tiers[rarity]
	if tier then return tier.incomeMultiplier end
	return 1.0
end

function MutationConfig.RollMutation(rarity)
	local roll = math.random()
	local cumulative = 0
	for _, tierId in TIER_ORDER do
		local tier = MutationConfig.Tiers[tierId]
		local chance = tier.chancePerRarity[rarity]
		if chance then
			cumulative += chance
			if roll <= cumulative then
				return tierId
			end
		end
	end
	return nil
end

function MutationConfig.GetIncomeMultiplier(mutationId)
	if not mutationId then return 1.0 end
	local tier = MutationConfig.Tiers[mutationId]
	if tier then return tier.incomeMultiplier end
	return 1.0
end

function MutationConfig.GetColor(mutationId)
	if not mutationId then return nil end
	local tier = MutationConfig.Tiers[mutationId]
	if tier then return tier.color end
	return nil
end

return MutationConfig

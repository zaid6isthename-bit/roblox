local RebirthConfig = {}

RebirthConfig.Tiers = {
	{
		name = "Novice Rebirth",
		requiredCoinsEarned = 10000,
		incomeMultiplier = 1.1,
		slotBonus = 5,
		rebirthCurrencyReward = 100,
		unlockEggs = {},
	},
	{
		name = "Adept Rebirth",
		requiredCoinsEarned = 100000,
		incomeMultiplier = 1.25,
		slotBonus = 10,
		rebirthCurrencyReward = 250,
		unlockEggs = {},
	},
	{
		name = "Expert Rebirth",
		requiredCoinsEarned = 1000000,
		incomeMultiplier = 1.5,
		slotBonus = 15,
		rebirthCurrencyReward = 500,
		unlockEggs = { "cosmic_egg" },
	},
	{
		name = "Master Rebirth",
		requiredCoinsEarned = 10000000,
		incomeMultiplier = 2.0,
		slotBonus = 20,
		rebirthCurrencyReward = 1000,
		unlockEggs = { "cosmic_egg", "nebula_egg" },
	},
	{
		name = "Grandmaster Rebirth",
		requiredCoinsEarned = 100000000,
		incomeMultiplier = 3.0,
		slotBonus = 30,
		rebirthCurrencyReward = 2500,
		unlockEggs = { "cosmic_egg", "nebula_egg", "singularity_egg" },
	},
}

function RebirthConfig.GetTier(rebirthCount)
	return RebirthConfig.Tiers[rebirthCount + 1]
end

function RebirthConfig.GetNextTier(rebirthCount)
	local index = rebirthCount + 1
	if index > #RebirthConfig.Tiers then return nil end
	return RebirthConfig.Tiers[index]
end

function RebirthConfig.GetCumulativeMultiplier(rebirthCount)
	local mult = 1.0
	for i = 1, rebirthCount do
		local tier = RebirthConfig.Tiers[i]
		if tier then
			mult = mult + (tier.incomeMultiplier - 1)
		end
	end
	return mult
end

function RebirthConfig.GetCumulativeSlotBonus(rebirthCount)
	local total = 0
	for i = 1, rebirthCount do
		local tier = RebirthConfig.Tiers[i]
		if tier then
			total += tier.slotBonus
		end
	end
	return total
end

return RebirthConfig

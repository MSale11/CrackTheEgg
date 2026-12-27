local CannonConfig = {
	BaseDamage = 10,
	CaliberGrowth = 1.18,
	BaseCooldown = 0.8,
	CooldownReduction = 0.04,
	MinCooldown = 0.25,
	WeakspotMultiplier = 2.0,
	ShellBreakerBonusPerLevel = 0.15,

	MaxLevels = {
		Caliber = 15,
		FireRate = 15,
		ShellBreaker = 5,
	},

	UpgradeCosts = {
		Caliber = { Base = 100, Exponent = 1.35 },
		FireRate = { Base = 150, Exponent = 1.35 },
		ShellBreaker = { Base = 200, Exponent = 1.45 },
	},
}

local function clampLevel(level, maxLevel)
	return math.clamp(math.floor(tonumber(level) or 1), 1, maxLevel)
end

function CannonConfig.getDamage(level)
	local safeLevel = clampLevel(level, CannonConfig.MaxLevels.Caliber)
	return CannonConfig.BaseDamage * (CannonConfig.CaliberGrowth ^ (safeLevel - 1))
end

function CannonConfig.getCooldown(level)
	local safeLevel = clampLevel(level, CannonConfig.MaxLevels.FireRate)
	return math.max(
		CannonConfig.MinCooldown,
		CannonConfig.BaseCooldown - (safeLevel - 1) * CannonConfig.CooldownReduction
	)
end

function CannonConfig.getShellBreakerMultiplier(level, layerIndex)
	local safeLevel = clampLevel(level, CannonConfig.MaxLevels.ShellBreaker)
	if layerIndex > 2 then
		return 1
	end
	return 1 + (safeLevel - 1) * CannonConfig.ShellBreakerBonusPerLevel
end

function CannonConfig.getUpgradeCost(upgrade, currentLevel)
	local maxLevel = CannonConfig.MaxLevels[upgrade]
	local costConfig = CannonConfig.UpgradeCosts[upgrade]
	if not maxLevel or not costConfig then
		return nil
	end
	if currentLevel >= maxLevel then
		return nil
	end
	return math.floor(costConfig.Base * (currentLevel ^ costConfig.Exponent) + 0.5)
end

return CannonConfig

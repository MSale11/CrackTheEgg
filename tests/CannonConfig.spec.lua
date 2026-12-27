local CannonConfigSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error("Expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertNear(actual, expected)
	if math.abs(actual - expected) > 0.0001 then
		error("Expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function CannonConfigSpec.run(CannonConfig)
	local tests = {}

	function tests.levelOneValuesAndCosts()
		assertNear(CannonConfig.getDamage(1), 10)
		assertNear(CannonConfig.getCooldown(1), 0.8)
		assertNear(CannonConfig.getShellBreakerMultiplier(1, 1), 1)
		assertEqual(CannonConfig.getUpgradeCost("Caliber", 1), 100)
		assertEqual(CannonConfig.getUpgradeCost("FireRate", 1), 150)
		assertEqual(CannonConfig.getUpgradeCost("ShellBreaker", 1), 200)
	end

	function tests.caliberGrowthAndCostCurve()
		assertNear(CannonConfig.getDamage(2), 11.8)
		assertEqual(CannonConfig.getUpgradeCost("Caliber", 2), math.floor(100 * (2 ^ 1.35) + 0.5))
	end

	function tests.fireRateReductionAndMinimum()
		assertNear(CannonConfig.getCooldown(2), 0.76)
		assertNear(CannonConfig.getCooldown(15), 0.25)
		assertNear(CannonConfig.getCooldown(99), 0.25)
	end

	function tests.shellBreakerOnlyAffectsOuterLayers()
		assertNear(CannonConfig.getShellBreakerMultiplier(3, 1), 1.3)
		assertNear(CannonConfig.getShellBreakerMultiplier(3, 2), 1.3)
		assertNear(CannonConfig.getShellBreakerMultiplier(3, 3), 1)
		assertNear(CannonConfig.getShellBreakerMultiplier(99, 1), 1.6)
	end

	function tests.maxLevelAndUnknownUpgradeHaveNoCost()
		assertEqual(CannonConfig.getUpgradeCost("Caliber", 15), nil)
		assertEqual(CannonConfig.getUpgradeCost("FireRate", 15), nil)
		assertEqual(CannonConfig.getUpgradeCost("ShellBreaker", 5), nil)
		assertEqual(CannonConfig.getUpgradeCost("Unknown", 1), nil)
	end

	function tests.autoFireUnlockAndStats()
		assertEqual(CannonConfig.MaxLevels.AutoFire, 1)
		assertEqual(CannonConfig.getUpgradeCost("AutoFire", 0), 0)
		assertEqual(CannonConfig.getUpgradeCost("AutoFire", 1), nil)
		local stats = CannonConfig.getAutoFireStats(1, 1, 0.8)
		assertNear(stats.Damage, 8)
		assertNear(stats.Cooldown, 1.0)
		local upgraded = CannonConfig.getAutoFireStats(2, 2, 0.8)
		assertNear(upgraded.Damage, 9.44)
		assertNear(upgraded.Cooldown, 0.95)
	end

	function tests.autoFirePausesWhileSeatedAndResumesAfterDismount()
		assertEqual(CannonConfig.shouldAutoFire(1, true), false)
		assertEqual(CannonConfig.shouldAutoFire(1, false), true)
		assertEqual(CannonConfig.shouldAutoFire(0, false), false)
		assertEqual(CannonConfig.shouldAutoFire(nil, false), false)
	end

	return tests
end

return CannonConfigSpec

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

function CannonConfigSpec.run(CannonConfig, GameConfig)
	local tests = {}

	function tests.levelOneValuesAndCosts()
		assertNear(CannonConfig.getDamage(1), 5)
		assertNear(CannonConfig.getCooldown(1), 0.4)
		assertNear(CannonConfig.getShellBreakerMultiplier(1, 1), 1)
		assertEqual(CannonConfig.getUpgradeCost("Caliber", 1), 100)
		assertEqual(CannonConfig.getUpgradeCost("FireRate", 1), 150)
		assertEqual(CannonConfig.getUpgradeCost("ShellBreaker", 1), 200)
	end

	function tests.caliberGrowthAndCostCurve()
		assertNear(CannonConfig.getDamage(2), 5.9)
		assertEqual(CannonConfig.getUpgradeCost("Caliber", 2), math.floor(100 * (2 ^ 1.35) + 0.5))
	end

	function tests.fireRateReductionAndMinimum()
		assertNear(CannonConfig.getCooldown(2), 0.38)
		assertNear(CannonConfig.getCooldown(15), 0.125)
		assertNear(CannonConfig.getCooldown(99), 0.125)
	end

	function tests.doubledFireRateAndHalvedDamagePreserveDpsAtEveryLevel()
		for _, level in ipairs({ 1, 2, 8, 15 }) do
			local previousDamage = 10 * (1.18 ^ (level - 1))
			local previousCooldown = math.max(0.25, 0.8 - (level - 1) * 0.04)
			assertNear(CannonConfig.getDps(level, level), previousDamage / previousCooldown)
		end
		assertNear(CannonConfig.getDps(1, 1), 12.5)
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

	function tests.autoFireDamageLevelsAndCosts()
		assertEqual(CannonConfig.MaxLevels.AutoFire, 6)
		assertEqual(CannonConfig.MaxLevels.AutoFireSpeed, 6)
		local multipliers = { 0.5, 0.56, 0.62, 0.68, 0.74, 0.8 }
		local costs = { 100, 200, 400, 800, 1600, 3200 }
		assertEqual(CannonConfig.getAutoFireDamageMultiplier(0), 0)
		for index, multiplier in ipairs(multipliers) do
			assertNear(CannonConfig.getAutoFireDamageMultiplier(index), multiplier)
			assertEqual(CannonConfig.getUpgradeCost("AutoFire", index - 1), costs[index])
			assertEqual(CannonConfig.getUpgradeCost("AutoFireSpeed", index - 1), costs[index])
		end
		assertEqual(CannonConfig.getUpgradeCost("AutoFire", 6), nil)
		assertEqual(CannonConfig.getUpgradeCost("AutoFireSpeed", 6), nil)
	end

	function tests.autoFireSpeedUsesTotalTurretSpeedMultiplier()
		local multipliers = { 0.5, 0.56, 0.62, 0.68, 0.74, 0.8 }
		assertNear(CannonConfig.getAutoFireSpeedMultiplier(0), 0.5)
		for index, multiplier in ipairs(multipliers) do
			assertNear(CannonConfig.getAutoFireSpeedMultiplier(index), multiplier)
		end
		local stats = CannonConfig.getAutoFireStats(1, 1, 0.5, 0.5)
		assertNear(stats.Damage, 2.5)
		assertNear(stats.Cooldown, 0.8)
		local upgraded = CannonConfig.getAutoFireStats(2, 2, 0.56, 0.56)
		assertNear(upgraded.Damage, 3.304)
		assertNear(upgraded.Cooldown, 0.38 / 0.56)
		local mastery = CannonConfig.getAutoFireStats(1, 1, 1, 0.8)
		assertNear(mastery.Damage, 5)
		assertNear(mastery.Cooldown, 0.5)
	end

	function tests.autoFireSpeedRequiresTheDamageUnlock()
		assertEqual(CannonConfig.getUpgradeLockReason("AutoFireSpeed", 0, 0), "AutoFireRequired")
		assertEqual(CannonConfig.getUpgradeLockReason("AutoFireSpeed", 0, 1), "AutoFireRequired")
		assertEqual(CannonConfig.getUpgradeLockReason("AutoFireSpeed", 1, 0), "AutoFireRequired")
		assertEqual(CannonConfig.getUpgradeLockReason("AutoFireSpeed", 1, 1), nil)
		assertEqual(CannonConfig.getUpgradeLockReason("AutoFire", 0, 0), nil)
	end

	function tests.autoFireMigrationGrantsSpeedLevelOneWithDamage()
		local legacy = { cannon = { autoFire = 1 } }
		CannonConfig.migrateData(legacy)
		assertEqual(legacy.cannon.autoFire, 1)
		assertEqual(legacy.cannon.autoFireSpeed, 1)
		local locked = { cannon = { autoFire = 0, autoFireSpeed = 4 } }
		CannonConfig.migrateData(locked)
		assertEqual(locked.cannon.autoFire, 0)
		assertEqual(locked.cannon.autoFireSpeed, 0)
		local capped = { cannon = { autoFire = 99, autoFireSpeed = 99 } }
		CannonConfig.migrateData(capped)
		assertEqual(capped.cannon.autoFire, 6)
		assertEqual(capped.cannon.autoFireSpeed, 6)
	end

	function tests.shotAudioUsesOwnerSelectedAssetAndBoundedMix()
		assertEqual(GameConfig.Turret.ShotSoundId, "rbxassetid://134876319507428")
		assertNear(GameConfig.Turret.ShotSoundVolume, 0.3)
		assertNear(GameConfig.Turret.ShotSoundMaxDistance, 150)
		assertEqual(GameConfig.MaxPlayers, 8)
	end

	function tests.autoFirePausesWhileSeatedAndResumesAfterDismount()
		assertEqual(CannonConfig.shouldAutoFire(1, true), false)
		assertEqual(CannonConfig.shouldAutoFire(1, false), true)
		assertEqual(CannonConfig.shouldAutoFire(0, false), false)
		assertEqual(CannonConfig.shouldAutoFire(nil, false), false)
	end

	function tests.evolutionUsesOnlyCaliberBoundaries()
		local expectations = {
			{ level = 1, id = "Bronze" },
			{ level = 4, id = "Bronze" },
			{ level = 5, id = "Stahl" },
			{ level = 9, id = "Stahl" },
			{ level = 10, id = "Plasma" },
			{ level = 14, id = "Plasma" },
			{ level = 15, id = "Void" },
		}
		for _, expectation in ipairs(expectations) do
			assertEqual(CannonConfig.getEvolutionStage(expectation.level).Id, expectation.id)
		end
	end

	function tests.evolutionClampsInvalidLevelsAndPreservesMaxLevel()
		assertEqual(CannonConfig.MaxLevels.Caliber, 15)
		assertEqual(CannonConfig.getEvolutionStage(nil).Id, "Bronze")
		assertEqual(CannonConfig.getEvolutionStage(0).Id, "Bronze")
		assertEqual(CannonConfig.getEvolutionStage(5.9).Id, "Stahl")
		assertEqual(CannonConfig.getEvolutionStage(99).Id, "Void")
	end

	function tests.evolutionStagesAreContiguousAndHaveDistinctVisuals()
		local stages = CannonConfig.EvolutionStages
		assertEqual(#stages, 4)
		for index, stage in ipairs(stages) do
			assertEqual(stage.MinLevel >= 1, true)
			assertEqual(stage.MaxLevel >= stage.MinLevel, true)
			assertEqual(stage.LightBrightness > 0, true)
			assertEqual(stage.LightRange > 0, true)
			assertEqual(type(stage.BodyMaterial), "string")
			for _, color in ipairs({ stage.BodyColor, stage.GlowColor }) do
				for _, component in pairs(color) do
					assertEqual(component >= 0 and component <= 1, true)
				end
			end
			if index > 1 then
				local previous = stages[index - 1]
				assertEqual(previous.MaxLevel + 1, stage.MinLevel)
				assertEqual(previous.GlowColor == stage.GlowColor, false)
				assertEqual(previous.LightBrightness == stage.LightBrightness, false)
			end
		end
		assertEqual(stages[1].MinLevel, 1)
		assertEqual(stages[#stages].MaxLevel, CannonConfig.MaxLevels.Caliber)
	end

	return tests
end

return CannonConfigSpec

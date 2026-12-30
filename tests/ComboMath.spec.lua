local ComboMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertNear(actual, expected, tolerance, message)
	if math.abs(actual - expected) > (tolerance or 0.000001) then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function ComboMathSpec.run(ComboMath, GameConfig)
	local tests = {}
	local config = GameConfig.Boss.Combo

	function tests.zeroComboHasNeutralMultipliers()
		assertNear(ComboMath.getSpinMultiplier(0, config), 1)
		assertNear(ComboMath.getDamageMultiplier(0, config), 1)
	end

	function tests.spinAddsEightPercentAndCapsAtThreeAndAHalf()
		assertNear(ComboMath.getSpinMultiplier(14, config), 2.12)
		assertNear(ComboMath.getSpinMultiplier(100, config), 3.5)
	end

	function tests.damageMatchesOwnerScreenshotAndCaps()
		assertNear(ComboMath.getDamageMultiplier(14, config), 2.75)
		assertNear(ComboMath.getDamageMultiplier(20, config), 3.5)
		assertNear(ComboMath.getDamageMultiplier(100, config), 3.5)
	end

	function tests.onlyManualWeakspotsBuildCombo()
		assertEqual(ComboMath.canBuildCombo(false, true, nil), true)
		assertEqual(ComboMath.canBuildCombo(false, false, nil), false)
		assertEqual(ComboMath.canBuildCombo(true, true, nil), false)
		assertEqual(ComboMath.canBuildCombo(false, true, false), false)
	end

	function tests.onlyManualCannonShotsReceiveComboDamage()
		assertEqual(ComboMath.canBenefitFromDamage(false, nil), true)
		assertEqual(ComboMath.canBenefitFromDamage(true, nil), false)
		assertEqual(ComboMath.canBenefitFromDamage(false, false), false)
	end

	function tests.weakspotHitsIncrementAndRefreshActiveCombo()
		local first = ComboMath.recordHit(nil, 10, config)
		assertEqual(first.count, 1)
		assertEqual(first.lastHitAt, 10)
		local second = ComboMath.recordHit(first, 12, config)
		assertEqual(second.count, 2)
		assertEqual(second.lastHitAt, 12)
	end

	function tests.comboResetsAtThreeSecondsWithoutAHit()
		local entry = { count = 7, lastHitAt = 10 }
		assertEqual(ComboMath.getActiveCombo(entry, 12.999, config), 7)
		assertEqual(ComboMath.getActiveCombo(entry, 13, config), 0)
		local restarted = ComboMath.recordHit(entry, 13, config)
		assertEqual(restarted.count, 1)
	end

	function tests.highestActiveComboIgnoresExpiredEntries()
		local entries = {
			{ count = 4, lastHitAt = 10 },
			{ count = 9, lastHitAt = 11 },
			{ count = 20, lastHitAt = 1 },
		}
		assertEqual(ComboMath.getHighestActiveCombo(entries, 12, config), 9)
		assertEqual(ComboMath.getHighestActiveCombo(entries, 15, config), 0)
	end

	function tests.disconnectedEntriesDoNotDriveLobbySpin()
		local entries = {
			{ count = 12, lastHitAt = 10, connected = false },
			{ count = 3, lastHitAt = 10, connected = true },
		}
		assertEqual(ComboMath.getHighestActiveCombo(entries, 11, config), 3)
	end

	function tests.timerRemainingAndFractionAreBounded()
		local entry = { count = 2, lastHitAt = 10 }
		assertNear(ComboMath.getTimeRemaining(entry, 11, config), 2)
		assertNear(ComboMath.getRemainingFraction(2, config), 2 / 3)
		assertNear(ComboMath.getRemainingFraction(2, config, 4), 0.5)
		assertNear(ComboMath.getRemainingFraction(99, config), 1)
		assertNear(ComboMath.getRemainingFraction(-1, config), 0)
		assertNear(ComboMath.getTimeRemaining(entry, 14, config), 0)
	end

	function tests.smoothingUsesLerpWithoutOvershoot()
		local expected = math.lerp(1, 3.5, 1 - math.exp(-config.SmoothingRate * 0.1))
		local smoothed = ComboMath.smoothMultiplier(1, 3.5, 0.1, config)
		assertNear(smoothed, expected)
		assert(smoothed > 1 and smoothed < 3.5)
		local slowed = ComboMath.smoothMultiplier(3.5, 1, 0.1, config)
		assert(slowed < 3.5 and slowed > 1)
	end

	function tests.zeroOrNegativeDeltaDoesNotJump()
		assertNear(ComboMath.smoothMultiplier(1.7, 3.5, 0, config), 1.7)
		assertNear(ComboMath.smoothMultiplier(1.7, 3.5, -5, config), 1.7)
	end

	function tests.comboFractionSmoothingIsBounded()
		local expected = math.lerp(0.2, 0.8, 1 - math.exp(-config.SmoothingRate * 0.1))
		local smoothed = ComboMath.smoothFraction(0.2, 0.8, 0.1, config)
		assertNear(smoothed, expected)
		assert(smoothed > 0.2 and smoothed < 0.8)
		assertNear(ComboMath.smoothFraction(0.2, 0.8, 0, config), 0.2)
		assertNear(ComboMath.smoothFraction(-1, 2, 0.1, config), math.lerp(0, 1, 1 - math.exp(-config.SmoothingRate * 0.1)))
	end

	function tests.comboHudVisibilityRequiresActiveComboAndTime()
		assertNear(ComboMath.getViewportBottomOffset(92, 28), 120)
		assertNear(ComboMath.getViewportBottomOffset(0, 28), 28)
		assertNear(ComboMath.getViewportBottomOffset(-5, -2), 0)
		assertEqual(ComboMath.shouldShowHud(0, 3, true, true, false, true), false)
		assertEqual(ComboMath.shouldShowHud(2, 0, true, true, false, true), false)
		assertEqual(ComboMath.shouldShowHud(2, 1, true, true, false, true), true)
		assertEqual(ComboMath.shouldShowHud(2, 1, false, true, false, true), false)
		assertEqual(ComboMath.shouldShowHud(2, 1, true, false, false, true), false)
		assertEqual(ComboMath.shouldShowHud(2, 1, true, true, true, true), false)
		assertEqual(ComboMath.shouldShowHud(2, 1, true, true, false, false), false)
	end

	function tests.comboHudAbsoluteFitUsesRenderedBounds()
		local deltaX, deltaY = ComboMath.getAbsoluteFitDelta(100, 400, 300, 92, 400, 528, 0.5)
		assertNear(deltaX, 150)
		assertNear(deltaY, 36)
		deltaX, deltaY = ComboMath.getAbsoluteFitDelta(250, 500, 300, 92, 400, 528, 0.5)
		assertNear(deltaX, 0)
		assertNear(deltaY, -64)
		deltaX, deltaY = ComboMath.getAbsoluteFitDelta(250, 500 + deltaY, 300, 92, 400, 528, 0.5)
		assertNear(deltaX, 0)
		assertNear(deltaY, 0)
		deltaX, deltaY = ComboMath.getAbsoluteFitDelta(250, 436.25, 300, 92, 400, 528, 0.5)
		assertNear(deltaX, 0)
		assertNear(deltaY, 0)
		assertNear(ComboMath.getComboBarWidth(642, 0.46, 340, 640), 340)
		assertNear(ComboMath.getComboBarWidth(1000, 0.46, 340, 640), 460)
		assertNear(ComboMath.getComboBarWidth(1920, 0.46, 340, 640), 640)
	end

	function tests.highSpeedThresholdAndPlaybackSpeedAreBounded()
		assertEqual(ComboMath.isHighSpeed(1.99, config), false)
		assertEqual(ComboMath.isHighSpeed(2, config), true)
		assertEqual(ComboMath.isTrailSpeed(1.2, config), false)
		assertEqual(ComboMath.isTrailSpeed(1.21, config), true)
		assertEqual(ComboMath.isHighSpeed(1.21, config), false)
		assertNear(ComboMath.getPlaybackSpeed(2.4, config), 2.4)
		assertNear(ComboMath.getPlaybackSpeed(99, config), config.MaxPlaybackSpeed)
		assertNear(ComboMath.getPlaybackSpeed(0, config), 1)
	end

	function tests.armorPlateCountScalesFromThreeToEightWithLobbyCombo()
		assertEqual(ComboMath.getArmorPlateCount(0, GameConfig.Boss), 3)
		assertEqual(ComboMath.getArmorPlateCount(1, GameConfig.Boss), 4)
		assertEqual(ComboMath.getArmorPlateCount(4, GameConfig.Boss), 7)
		assertEqual(ComboMath.getArmorPlateCount(5, GameConfig.Boss), 8)
		assertEqual(ComboMath.getArmorPlateCount(99, GameConfig.Boss), 8)
		assertEqual(ComboMath.getArmorPlateCount(-2, GameConfig.Boss), 3)
	end

	function tests.comboTextMatchesHudContract()
		assertEqual(
			ComboMath.formatComboText(14, 2.75, 2.12),
			"COMBO x14  •  2.8x DMG  •  ⚡ 2.1x SPIN"
		)
	end

	function tests.comboRichTextMatchesHudContract()
		local richText = ComboMath.formatComboRichText(14, 2.75, 2.12)
		assertEqual(
			richText,
			'<font color="#FFD84D">COMBO x14</font> <font color="#FFF3C4">•</font> <font color="#FFC93C">2.8x DMG</font> <font color="#FFF3C4">•</font> <font color="#FFE047">⚡ 2.1x SPIN</font>'
		)
		assertEqual(string.find(richText, "\n", 1, true), nil)
	end

	function tests.comboAudioUsesApprovedNonPseAssets()
		assertEqual(config.RotationSoundId, "rbxassetid://141268701")
		assertEqual(config.PowerDownSoundId, "rbxassetid://162611968")
	end

	function tests.invalidComboValuesAreSafe()
		assertEqual(ComboMath.normalizeCombo(-4), 0)
		assertEqual(ComboMath.normalizeCombo(2.9), 2)
		assertEqual(ComboMath.normalizeCombo(0 / 0), 0)
		assertEqual(ComboMath.getHighestActiveCombo(nil, 10, config), 0)
	end

	return tests
end

return ComboMathSpec

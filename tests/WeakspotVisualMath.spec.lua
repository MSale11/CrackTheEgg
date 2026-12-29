local WeakspotVisualMathSpec = {}

local function assertNear(actual, expected)
	if math.abs(actual - expected) > 0.0001 then
		error("Expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function WeakspotVisualMathSpec.run(WeakspotVisualMath, GameConfig)
	local tests = {}

	function tests.lifetimeFractionTracksEightSecondCountdown()
		assertNear(WeakspotVisualMath.getLifetimeFraction(8, 8), 1)
		assertNear(WeakspotVisualMath.getLifetimeFraction(4, 8), 0.5)
		assertNear(WeakspotVisualMath.getLifetimeFraction(0, 8), 0)
		assertNear(WeakspotVisualMath.getLifetimeFraction(-1, 8), 0)
		assertNear(WeakspotVisualMath.getLifetimeFraction(99, 8), 1)
		assertNear(WeakspotVisualMath.getLifetimeFraction(4, 0), 0)
		assertNear(GameConfig.Boss.WeakspotLifetime, 8)
	end

	function tests.pulseIsBoundedAndDeterministic()
		assertNear(WeakspotVisualMath.getPulseScale(0, 0, 0.035, 3), 1)
		assertNear(WeakspotVisualMath.getPulseScale(0, math.pi / 2, 0.035, 1), 1.035)
		assertNear(WeakspotVisualMath.getPulseScale(0, 0, 0, 3), 1)
		assertNear(WeakspotVisualMath.getPulseScale(nil, 0, 0.035, 3), 1)
		assertNear(GameConfig.Boss.WeakspotPulseAmplitude, 0.035)
	end

	function tests.armorPresentationMatchesWeakspotFeedbackWithoutChangingArmorRules()
		assertNear(GameConfig.Boss.ArmorVisualScale, 1.45)
		assertNear(GameConfig.Boss.ArmorPopDuration, GameConfig.Boss.WeakspotPopDuration)
		assertNear(GameConfig.Boss.ArmorHitDuration, GameConfig.Boss.WeakspotHitDuration)
		assertNear(GameConfig.Boss.ArmorHitScale, GameConfig.Boss.WeakspotHitScale)
		assertNear(GameConfig.Boss.ArmorPulseAmplitude, 0.035)
		assertNear(GameConfig.Boss.ArmorPulseSpeed, 3)
		assertNear(WeakspotVisualMath.getPulseScale(0, math.pi / 2, GameConfig.Boss.ArmorPulseAmplitude, 1), 1.035)
		assertNear(GameConfig.Boss.ArmorBaseCount, 3)
		assertNear(GameConfig.Boss.ArmorMaxCount, 8)
	end

	function tests.armorSurfaceAlignmentUsesWeakspotLiftAndIndependentCap()
		assertNear(GameConfig.Boss.ArmorSurfaceLift, 0.05)
		assertNear(GameConfig.Boss.ArmorSurfaceLift, GameConfig.Boss.WeakspotSurfaceLift)
		assertNear(GameConfig.Boss.SpawnCapExclusionFraction, 0.1)
		assertNear(GameConfig.Boss.WeakspotEquatorHalfBandFraction, 0.25)
	end

	return tests
end

return WeakspotVisualMathSpec

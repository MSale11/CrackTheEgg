local JoinIntroMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error(string.format("expected %s, got %s", tostring(expected), tostring(actual)), 2)
	end
end

local function assertNear(actual, expected)
	if math.abs(actual - expected) > 0.00001 then
		error(string.format("expected %.5f, got %.5f", expected, actual), 2)
	end
end

function JoinIntroMathSpec.run(JoinIntroMath, JoinIntroConfig)
	local tests = {}

	function tests.panAlphaIsSmoothAndClamped()
		assertNear(JoinIntroMath.getPanAlpha(-1, JoinIntroConfig.Duration), 0)
		assertNear(JoinIntroMath.getPanAlpha(0, JoinIntroConfig.Duration), 0)
		assertNear(JoinIntroMath.getPanAlpha(JoinIntroConfig.Duration / 2, JoinIntroConfig.Duration), 0.5)
		assertNear(JoinIntroMath.getPanAlpha(JoinIntroConfig.Duration, JoinIntroConfig.Duration), 1)
		assertNear(JoinIntroMath.getPanAlpha(JoinIntroConfig.Duration + 1, JoinIntroConfig.Duration), 1)
		assertNear(JoinIntroMath.getPanAlpha(0.5, 0), 0)
		assertNear(JoinIntroMath.getPanAlpha(nil, JoinIntroConfig.Duration), 0)
	end

	function tests.blendWeightStartsAndEndsAtZero()
		assertNear(JoinIntroMath.getBlendWeight(0, JoinIntroConfig), 0)
		assertNear(JoinIntroMath.getBlendWeight(JoinIntroConfig.Duration, JoinIntroConfig), 0)
		assertNear(JoinIntroMath.getBlendWeight(JoinIntroConfig.Duration + 1, JoinIntroConfig), 0)
		assertNear(JoinIntroMath.getBlendWeight(JoinIntroConfig.Duration / 2, JoinIntroConfig), JoinIntroConfig.MaxWeight)
		local early = JoinIntroMath.getBlendWeight(0.1, JoinIntroConfig)
		local late = JoinIntroMath.getBlendWeight(JoinIntroConfig.Duration - 0.1, JoinIntroConfig)
		assertEqual(early > 0 and early < 1, true)
		assertEqual(late > 0 and late < 1, true)
	end

	function tests.blendWeightHandlesCustomAndInvalidConfigs()
		local custom = {
			Duration = 1,
			BlendInDuration = 0,
			BlendOutDuration = 0,
			MaxWeight = 0.5,
		}
		assertNear(JoinIntroMath.getBlendWeight(0.5, custom), 0.5)
		assertNear(JoinIntroMath.getBlendWeight(-1, custom), 0)
		assertNear(JoinIntroMath.getBlendWeight(nil, custom), 0)
		assertNear(JoinIntroMath.getBlendWeight(0.5, nil), 0)
		assertNear(JoinIntroMath.getBlendWeight(0.5, { Duration = 0 }), 0)
		custom.MaxWeight = 0
		assertNear(JoinIntroMath.getBlendWeight(0.5, custom), 0)
	end

	function tests.cancellationHonorsEveryProtectedState()
		assertEqual(JoinIntroMath.shouldCancel(false, false, false, false), false)
		assertEqual(JoinIntroMath.shouldCancel(true, false, false, false), true)
		assertEqual(JoinIntroMath.shouldCancel(false, true, false, false), true)
		assertEqual(JoinIntroMath.shouldCancel(false, false, true, false), true)
		assertEqual(JoinIntroMath.shouldCancel(false, false, false, true), true)
	end

	function tests.lookThresholdsRejectJitterAndAcceptIntentionalInput()
		assertEqual(JoinIntroMath.exceedsLookThreshold(0.5, JoinIntroConfig.MouseCancelDelta), false)
		assertEqual(JoinIntroMath.exceedsLookThreshold(JoinIntroConfig.MouseCancelDelta, JoinIntroConfig.MouseCancelDelta), true)
		assertEqual(JoinIntroMath.exceedsLookThreshold(0.1, JoinIntroConfig.ThumbstickCancelDeadzone), false)
		assertEqual(JoinIntroMath.exceedsLookThreshold(1, JoinIntroConfig.ThumbstickCancelDeadzone), true)
		assertEqual(JoinIntroMath.exceedsLookThreshold(nil, JoinIntroConfig.MouseCancelDelta), false)
		assertEqual(JoinIntroMath.exceedsLookThreshold(1, nil), false)
	end

	return tests
end

return JoinIntroMathSpec

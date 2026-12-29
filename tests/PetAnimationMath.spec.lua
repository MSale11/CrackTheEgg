local PetAnimationMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error("Values differ: expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertNear(actual, expected)
	if math.abs(actual - expected) > 0.000001 then
		error("Values differ: expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function PetAnimationMathSpec.run(PetAnimationMath, GameConfig)
	local tests = {}

	function tests.uidPhaseIsDeterministicAndBounded()
		local first = PetAnimationMath.phaseForUid("pet-123")
		assertEqual(first, PetAnimationMath.phaseForUid("pet-123"))
		assert(first >= 0 and first < math.pi * 2)
		assert(PetAnimationMath.phaseForUid("pet-124") ~= first)
	end

	function tests.idleOffsetUsesConfiguredAmplitudes()
		local config = table.clone(GameConfig.PetAnimation)
		local bob, sway = PetAnimationMath.getIdleOffset(0, math.pi / 2, config)
		assertNear(bob, config.BobHeight)
		assertNear(sway, math.sin(math.pi / 2 * 0.73) * config.SwayRadians)
	end

	function tests.disabledAnimationReturnsNeutralOffset()
		local config = table.clone(GameConfig.PetAnimation)
		config.Enabled = false
		local bob, sway = PetAnimationMath.getIdleOffset(100, 1, config)
		assertEqual(bob, 0)
		assertEqual(sway, 0)
	end

	return tests
end

return PetAnimationMathSpec

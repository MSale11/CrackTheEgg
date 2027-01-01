local DamageMeterMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error(string.format("expected %s, got %s", tostring(expected), tostring(actual)), 2)
	end
end

local function assertNear(actual, expected)
	if math.abs(actual - expected) > 0.000001 then
		error(string.format("expected %.6f, got %.6f", expected, actual), 2)
	end
end

function DamageMeterMathSpec.run(DamageMeterMath)
	local tests = {}

	function tests.emptyAndInvalidInputsReturnZero()
		assertEqual(DamageMeterMath.getDps(nil, 10, 5), 0)
		assertEqual(DamageMeterMath.getDps({}, 0 / 0, 5), 0)
		local samples = DamageMeterMath.record(nil, 0, 10, 5)
		assertEqual(#samples, 0)
		samples = DamageMeterMath.record(samples, math.huge, 10, 5)
		assertEqual(#samples, 0)
		samples = DamageMeterMath.record(samples, 10, 0 / 0, 5)
		assertEqual(#samples, 0)
	end

	function tests.acceptedDamageIsDividedByRollingWindow()
		local samples = DamageMeterMath.record(nil, 100, 10, 5)
		assertNear(DamageMeterMath.getDps(samples, 10, 5), 20)
		samples = DamageMeterMath.record(samples, 50, 11, 5)
		assertNear(DamageMeterMath.getDps(samples, 11, 5), 30)
	end

	function tests.manualAndAutomaticDamageProduceDifferentValues()
		local manual = DamageMeterMath.record(nil, 100, 10, 5)
		local automatic = DamageMeterMath.record(nil, 50, 10, 5)
		local manualDps = DamageMeterMath.getDps(manual, 10, 5)
		local automaticDps = DamageMeterMath.getDps(automatic, 10, 5)
		assertNear(manualDps, 20)
		assertNear(automaticDps, 10)
		assertEqual(manualDps > automaticDps, true)
	end

	function tests.oldDamageExpiresAndLeavesZeroDps()
		local samples = DamageMeterMath.record(nil, 100, 0, 5)
		assertNear(DamageMeterMath.getDps(samples, 4.9, 5), 20)
		assertEqual(DamageMeterMath.getDps(samples, 5, 5), 0)
		assertEqual(#samples, 0)
		assertEqual(DamageMeterMath.getDps(samples, 20, 5), 0)
	end

	function tests.futureAndInvalidSamplesAreIgnored()
		local samples = {
			{ time = 9, damage = 25 },
			{ time = 11, damage = 100 },
			{ time = 9.5, damage = -10 },
			{ time = 0 / 0, damage = 10 },
			{ time = 9.7, damage = math.huge },
		}
		assertNear(DamageMeterMath.getDps(samples, 10, 5), 5)
		assertEqual(#samples, 1)
		assertEqual(samples[1].damage, 25)
	end

	return tests
end

return DamageMeterMathSpec

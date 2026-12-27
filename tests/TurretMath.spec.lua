local TurretMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error("Expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function TurretMathSpec.run(TurretMath)
	local tests = {}

	function tests.sitWhenNearAndFree()
		local action, reason = TurretMath.evaluateToggle(3, 8, false, false)
		assertEqual(action, "sit")
		assertEqual(reason, nil)
	end

	function tests.standWhenAlreadySeated()
		local action = TurretMath.evaluateToggle(3, 8, true, false)
		assertEqual(action, "stand")
	end

	function tests.rejectTooFar()
		local action, reason = TurretMath.evaluateToggle(9, 8, false, false)
		assertEqual(action, nil)
		assertEqual(reason, "TooFar")
	end

	function tests.rejectOccupiedByOther()
		local action, reason = TurretMath.evaluateToggle(3, 8, false, true)
		assertEqual(action, nil)
		assertEqual(reason, "SeatOccupied")
	end

	return tests
end

return TurretMathSpec

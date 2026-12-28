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

	function tests.rejectNonFiniteDistance()
		local action, reason = TurretMath.evaluateToggle(0 / 0, 8, false, false)
		assertEqual(action, nil)
		assertEqual(reason, "InvalidDistance")
		action, reason = TurretMath.evaluateToggle(3, math.huge, false, false)
		assertEqual(action, nil)
		assertEqual(reason, "InvalidDistance")
	end

	function tests.rejectOccupiedByOther()
		local action, reason = TurretMath.evaluateToggle(3, 8, false, true)
		assertEqual(action, nil)
		assertEqual(reason, "SeatOccupied")
	end

	function tests.projectionDistanceNormalizesDirection()
		local distance = TurretMath.getProjectionDistance(
			{ X = 0, Y = 0, Z = 0 },
			{ X = 0, Y = 0, Z = 2 },
			{ X = 0, Y = 0, Z = 10 },
			100
		)
		assertEqual(distance, 10)
	end

	function tests.projectionRejectsInvalidGeometry()
		local origin = { X = 0, Y = 0, Z = 0 }
		local forward = { X = 0, Y = 0, Z = 1 }
		assertEqual(TurretMath.getProjectionDistance(origin, forward, { X = 0, Y = 0, Z = -10 }, 100), nil)
		assertEqual(TurretMath.getProjectionDistance(origin, forward, { X = 0, Y = 0, Z = 1000 }, 100), nil)
		assertEqual(TurretMath.getProjectionDistance(origin, { X = 0, Y = 0, Z = 0 }, { X = 0, Y = 0, Z = 10 }, 100), nil)
		assertEqual(TurretMath.getProjectionDistance(origin, forward, { X = 0 / 0, Y = 0, Z = 10 }, 100), nil)
	end

	function tests.dismountRequiresSeatPartAndOccupantClear()
		local seat = {}
		local humanoid = {}
		assertEqual(TurretMath.isDismountComplete(seat, nil), false)
		assertEqual(TurretMath.isDismountComplete(nil, humanoid), false)
		assertEqual(TurretMath.isDismountComplete(seat, humanoid), false)
		assertEqual(TurretMath.isDismountComplete(nil, nil), true)
	end

	function tests.seatStateAcceptsEitherRobloxSeatIndicator()
		local seat = {}
		local humanoid = {}
		assertEqual(TurretMath.isSeatedAtSeat(seat, humanoid, seat, humanoid), true)
		assertEqual(TurretMath.isSeatedAtSeat(seat, nil, seat, humanoid), true)
		assertEqual(TurretMath.isSeatedAtSeat(nil, humanoid, seat, humanoid), true)
		assertEqual(TurretMath.isSeatedAtSeat(nil, nil, seat, humanoid), false)
		assertEqual(TurretMath.isSeatedAtSeat({}, {}, seat, humanoid), false)
		assertEqual(TurretMath.isSeatedAtSeat(seat, humanoid, nil, humanoid), false)
	end

	return tests
end

return TurretMathSpec

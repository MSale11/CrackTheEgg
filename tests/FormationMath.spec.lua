local FormationMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertNear(actual, expected, tolerance)
	if math.abs(actual - expected) > (tolerance or 0.0001) then
		error(string.format("Values differ: expected %.4f, got %.4f", expected, actual), 2)
	end
end

function FormationMathSpec.run(FormationMath)
	local tests = {}
	local config = {
		MaxSlots = 10,
		ColumnSpacing = 6,
		VisualScale = 2.75,
		FormationZOffset = 12,
		FormationCenterX = 0,
	}

	function tests.singleRowCentersAllTenSlots()
		local seen = {}
		for slotIndex = 1, config.MaxSlots do
			local offset = FormationMath.getSlotOffset(slotIndex, config)
			assertEqual(offset.Z, 12)
			assertNear(offset.Y, 0.4125)
			assertEqual(seen[offset.X], nil)
			seen[offset.X] = true
		end
		local first = FormationMath.getSlotOffset(1, config)
		local last = FormationMath.getSlotOffset(10, config)
		assertNear(first.X, -27)
		assertNear(last.X, 27)
		assertNear(first.X + last.X, 0)
		assertEqual(config.FormationCenterX, 0)
	end

	function tests.rowWidthLeavesPositiveStationGap()
		local width = FormationMath.getRowWidth(config)
		assertNear(width, 58.51)
		assertNear(FormationMath.getStationGap({ ColumnSpacing = 120 }, config), 61.49)
		assertNear(FormationMath.getStationGap({ ColumnSpacing = 50 }, config), -8.51)
		assertNear(FormationMath.getRowWidth({ MaxSlots = 1, ColumnSpacing = 6, VisualScale = 2.75 }), 4.51)
	end

	function tests.invalidSlotIndicesAreRejected()
		assertEqual(FormationMath.getSlotOffset(0, config), nil)
		assertEqual(FormationMath.getSlotOffset(11, config), nil)
		assertEqual(FormationMath.getSlotOffset(1.5, config), nil)
		assertEqual(FormationMath.getSlotOffset("bad", config), nil)
		assertEqual(FormationMath.getSlotOffset(1, nil), nil)
		assertEqual(FormationMath.getRowWidth(nil), 0)
	end

	return tests
end

return FormationMathSpec

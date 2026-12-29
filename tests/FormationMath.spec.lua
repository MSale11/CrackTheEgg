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
		ColumnSpacing = 12,
		VisualScale = 5.5,
		FormationZOffset = 18,
	}

	function tests.singleRowCentersAllTenSlots()
		local seen = {}
		local left = 0
		local right = 0
		for slotIndex = 1, config.MaxSlots do
			local offset = FormationMath.getSlotOffset(slotIndex, config)
			assertEqual(offset.Z, 18)
			assertNear(offset.Y, 0.825)
			assertEqual(seen[offset.X], nil)
			seen[offset.X] = true
			if offset.X < 0 then
				left += 1
			elseif offset.X > 0 then
				right += 1
			end
		end
		assertEqual(left, 5)
		assertEqual(right, 5)
		local first = FormationMath.getSlotOffset(1, config)
		local last = FormationMath.getSlotOffset(10, config)
		assertNear(first.X, -54)
		assertNear(last.X, 54)
		assertNear(first.X + last.X, 0)
	end

	function tests.rowWidthLeavesPositiveStationGap()
		local width = FormationMath.getRowWidth(config)
		assertNear(width, 117.02)
		assertNear(FormationMath.getStationGap({ ColumnSpacing = 120 }, config), 2.98)
		assertNear(FormationMath.getStationGap({ ColumnSpacing = 110 }, config), -7.02)
		assertNear(FormationMath.getRowWidth({ MaxSlots = 1, ColumnSpacing = 12, VisualScale = 5.5 }), 9.02)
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

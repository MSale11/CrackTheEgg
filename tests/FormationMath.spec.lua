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

function FormationMathSpec.run(FormationMath, GameConfig)
	local tests = {}
	local config = {
		MaxSlots = 10,
		VisualScale = 2.75,
		FormationRadiusX = 30,
		FormationRadiusZ = 10,
	}

	function tests.ellipticalSlotsSurroundEachTurret()
		local seen = {}
		local sumX = 0
		local sumZ = 0
		local left = 0
		local right = 0
		for slotIndex = 1, config.MaxSlots do
			local offset = FormationMath.getSlotOffset(slotIndex, config)
			assertNear(offset.Y, 0.4125)
			local key = string.format("%.6f/%.6f", offset.X, offset.Z)
			assertEqual(seen[key], nil)
			seen[key] = true
			sumX += offset.X
			sumZ += offset.Z
			if offset.X < 0 then
				left += 1
			elseif offset.X > 0 then
				right += 1
			end
		end
		assertNear(sumX, 0)
		assertNear(sumZ, 0)
		assertEqual(left, 5)
		assertEqual(right, 5)
		local first = FormationMath.getSlotOffset(1, config)
		local last = FormationMath.getSlotOffset(10, config)
		assertNear(first.X, math.sin(math.rad(18)) * 30)
		assertNear(first.Z, math.cos(math.rad(18)) * 10)
		assertNear(first.X + last.X, 0)
		assertNear(first.Z, last.Z)
	end

	function tests.ringWidthIncludesPodiumExtent()
		local width = FormationMath.getRowWidth(config)
		assertNear(width, 64.51)
		assertNear(FormationMath.getStationGap({ ColumnSpacing = 120 }, config), 55.49)
		assertNear(FormationMath.getStationGap({ ColumnSpacing = 50 }, config), -14.51)
	end

	function tests.legacyRowOffsetsRemainSupported()
		local legacy = {
			MaxSlots = 10,
			ColumnSpacing = 6,
			VisualScale = 2.75,
			FormationZOffset = 12,
		}
		local first = FormationMath.getSlotOffset(1, legacy)
		local last = FormationMath.getSlotOffset(10, legacy)
		assertNear(first.X, -27)
		assertNear(last.X, 27)
		assertNear(first.Z, 12)
		assertNear(last.Z, 12)
		assertNear(FormationMath.getRowWidth(legacy), 58.51)
		assertNear(FormationMath.getRowWidth({ MaxSlots = 1, ColumnSpacing = 6, VisualScale = 2.75 }), 4.51)
	end

	function tests.invalidSlotIndicesAndRadiiAreRejected()
		assertEqual(FormationMath.getSlotOffset(0, config), nil)
		assertEqual(FormationMath.getSlotOffset(11, config), nil)
		assertEqual(FormationMath.getSlotOffset(1.5, config), nil)
		assertEqual(FormationMath.getSlotOffset("bad", config), nil)
		assertEqual(FormationMath.getSlotOffset(1, nil), nil)
		assertEqual(FormationMath.getSlotOffset(1, { MaxSlots = 10, FormationRadiusX = -1, FormationRadiusZ = 10 }), nil)
		assertEqual(FormationMath.getSlotOffset(1, { MaxSlots = 10, FormationRadiusX = 30 }), nil)
		assertEqual(FormationMath.getRowWidth(nil), 0)
		assertEqual(FormationMath.getRowWidth({ MaxSlots = 0 }), 0)
		assertEqual(FormationMath.getRowWidth({ MaxSlots = 10, FormationRadiusX = 30 }), 0)
		assertEqual(FormationMath.getRowWidth({ MaxSlots = 10, FormationRadiusX = -1, FormationRadiusZ = 10 }), 0)
	end

	function tests.socketPetScaleFitsEveryTierAndSpecies()
		local socketScale = GameConfig.Slots.SocketPetVisualScale
		local previousScale = 0.12 * GameConfig.Slots.VisualScale
		local deliveredScale = 0.18 * GameConfig.Slots.VisualScale * 1.05
		local podiumDiameter = 1.64 * GameConfig.Slots.VisualScale
		assertNear(socketScale, 2.25)
		assertNear(socketScale, previousScale * 6.818181818181818)
		assertNear(socketScale, deliveredScale * 4.329004329004329)
		assertNear(podiumDiameter, 4.51)
		assertNear(FormationMath.getPetTargetMaximum(1), 1.6)
		assertNear(FormationMath.getPetTargetMaximum(8), 2.86)
		assertNear(FormationMath.getPetFinalMaximum(1, socketScale), 3.6)
		assertNear(FormationMath.getPetFinalMaximum(8, socketScale), 6.435)
		assertNear(FormationMath.getPetFinalMaximum(1, socketScale), FormationMath.getPetFinalMaximum(1, previousScale) * 6.818181818181818)
		assertNear(FormationMath.getPetFinalMaximum(8, socketScale), FormationMath.getPetFinalMaximum(8, previousScale) * 6.818181818181818)
		assert(FormationMath.getPetFinalMaximum(8, socketScale) > FormationMath.getPetFinalMaximum(1, socketScale))
		assertNear(GameConfig.Slots.PetVisualScale, 2.3375)
		local species = {
			{ nativeMaximum = 2.6279056, nativeHeight = 2.0407372, minTier = 1, expectedHeight = 2.7956308324012857 },
			{ nativeMaximum = 1.7839555, nativeHeight = 1.7839555, minTier = 1, expectedHeight = 3.6 },
			{ nativeMaximum = 3.8763392, nativeHeight = 3.8763392, minTier = 1, expectedHeight = 3.6 },
			{ nativeMaximum = 4.0089555, nativeHeight = 2.832407, minTier = 2, expectedHeight = 2.8296123603766614 },
			{ nativeMaximum = 14.107196, nativeHeight = 8.618572, minTier = 8, expectedHeight = 3.9313631723837967 },
		}
		for _, sample in ipairs(species) do
			local importedScale = FormationMath.getImportedPetScale(sample.nativeMaximum, sample.minTier, socketScale)
			local previousImportedScale = FormationMath.getImportedPetScale(sample.nativeMaximum, sample.minTier, previousScale)
			local finalMaximum = importedScale * sample.nativeMaximum
			assertNear(finalMaximum, FormationMath.getPetFinalMaximum(sample.minTier, socketScale))
			assertNear(finalMaximum, previousImportedScale * sample.nativeMaximum * 6.818181818181818)
			assert(finalMaximum <= FormationMath.getSocketWidthLimit(GameConfig.Slots))
			assertNear(sample.nativeHeight * importedScale, sample.expectedHeight)
		end
	end

	function tests.socketPetOverhangAndNeighborLimitsUsePodiumRadius()
		local slots = GameConfig.Slots
		local radius = FormationMath.getPodiumRadius(slots)
		local overhangLimit = FormationMath.getSocketOverhangLimit(slots)
		local widthLimit = FormationMath.getSocketWidthLimit(slots)
		local tierEightMaximum = FormationMath.getPetFinalMaximum(8, slots.SocketPetVisualScale)
		local actualOverhang = FormationMath.getSocketOverhang(tierEightMaximum, slots)
		local neighborDistance = FormationMath.getMinimumNeighborDistance(slots)
		assertNear(radius, 2.255)
		assertNear(overhangLimit, 1.1275)
		assertNear(widthLimit, 6.765)
		assertNear(actualOverhang, 0.9625)
		assertNear(neighborDistance, 7.694538191799162)
		assert(actualOverhang <= overhangLimit)
		assert(tierEightMaximum <= widthLimit)
		assert(tierEightMaximum < neighborDistance)
		assertNear(FormationMath.getSocketOverhang(2 * radius, slots), 0)
		assertEqual(FormationMath.getPodiumRadius(nil), nil)
		assertEqual(FormationMath.getPodiumRadius({ VisualScale = -1 }), nil)
		assertEqual(FormationMath.getSocketOverhangLimit(nil), nil)
		assertEqual(FormationMath.getSocketOverhangLimit({ VisualScale = 2.75 }), nil)
		assertEqual(FormationMath.getSocketOverhangLimit({ VisualScale = 2.75, SocketPetOverhang = -1 }), nil)
		assertEqual(FormationMath.getSocketWidthLimit(nil), nil)
		assertEqual(FormationMath.getSocketOverhang(-1, slots), nil)
		assertEqual(FormationMath.getSocketOverhang(1, nil), nil)
		assertEqual(FormationMath.getMinimumNeighborDistance(nil), nil)
		assertEqual(FormationMath.getMinimumNeighborDistance({ MaxSlots = 1 }), nil)
		assertEqual(FormationMath.getMinimumNeighborDistance({ MaxSlots = 10, FormationRadiusX = -1, FormationRadiusZ = 10 }), nil)
		assertEqual(FormationMath.getMinimumNeighborDistance({ MaxSlots = 10, FormationRadiusX = 26 }), nil)
	end

	function tests.canonicalScalePreservesOriginalImportSize()
		local currentScale = 0.00497989
		local nativeMaximum = 2.1219053
		local initialHeight = 426.09485
		local nativeHeight = 2.1219053
		local socketScale = GameConfig.Slots.SocketPetVisualScale
		local relativeScale = FormationMath.getImportedPetScale(nativeMaximum, 1, socketScale)
		local canonicalScale = FormationMath.getCanonicalPetScale(currentScale, nativeMaximum, 1, socketScale)
		assertNear(canonicalScale, currentScale * relativeScale)
		assertNear(initialHeight * canonicalScale, nativeHeight * relativeScale)
		assertNear(initialHeight * canonicalScale, FormationMath.getPetFinalMaximum(1, socketScale))
		assertEqual(FormationMath.getCanonicalPetScale(0, nativeMaximum, 1, socketScale), nil)
		assertEqual(FormationMath.getCanonicalPetScale(-1, nativeMaximum, 1, socketScale), nil)
		assertEqual(FormationMath.getCanonicalPetScale(currentScale, 0, 1, socketScale), nil)
		assertEqual(FormationMath.getCanonicalPetScale(currentScale, nativeMaximum, 1, 0), nil)
	end

	function tests.socketPetCenterOffsetUsesVisibleMeshAndSocketLift()
		local socketScale = GameConfig.Slots.SocketPetVisualScale
		local nativeMaximum = 2.6279056
		local nativeHeight = 2.0407372
		local importedScale = FormationMath.getImportedPetScale(nativeMaximum, 1, socketScale)
		local primaryHeight = nativeHeight * importedScale
		local offset = FormationMath.getPetCenterOffset(primaryHeight, GameConfig.Slots)
		local anchorY = 0.45 * GameConfig.Slots.VisualScale
		local centerY = anchorY + offset
		local socketLift = GameConfig.Slots.SocketPetLift * GameConfig.Slots.VisualScale
		assertNear(primaryHeight, 2.7956308324012857)
		assertNear(socketLift, 0.4125)
		assertNear(offset - primaryHeight / 2, socketLift)
		assertNear(centerY - primaryHeight / 2, 1.65)
		assertNear(centerY + primaryHeight / 2, 4.445630832401285)
		local vfxCenterY = anchorY + FormationMath.getPetCenterOffset(4.5331197 * importedScale, GameConfig.Slots)
		assert(centerY < vfxCenterY)
		local legacyOffset = FormationMath.getPetCenterOffset(primaryHeight, {
			VisualScale = GameConfig.Slots.VisualScale,
			PetLift = GameConfig.Slots.PetLift,
		})
		assertNear(legacyOffset - primaryHeight / 2, 2.3375)
		assertNear(GameConfig.Slots.PetLift, 0.60)
		assertEqual(FormationMath.getPetCenterOffset(-1, GameConfig.Slots), nil)
		assertEqual(FormationMath.getPetCenterOffset(1, nil), nil)
		assertEqual(FormationMath.getPetCenterOffset(1, { VisualScale = 2.75, SocketPetLift = -1 }), nil)
		assertEqual(FormationMath.getPetCenterOffset(1, { VisualScale = 2.75, SocketPetLift = "bad" }), nil)
	end

	function tests.socketHologramOnlyAppearsWhenSlotIsEmpty()
		assertNear(FormationMath.getSocketHologramTransparency(nil), 0.35)
		assertNear(FormationMath.getSocketHologramTransparency("pet-uid"), 1)
	end

	function tests.petScaleRejectsInvalidInputs()
		assertEqual(FormationMath.getPetTargetMaximum(0), nil)
		assertEqual(FormationMath.getPetTargetMaximum(1.5), nil)
		assertEqual(FormationMath.getPetTargetMaximum("bad"), nil)
		assertEqual(FormationMath.getPetTargetMaximum(math.huge), nil)
		assertEqual(FormationMath.getPetFinalMaximum(1, -1), nil)
		assertEqual(FormationMath.getImportedPetScale(0, 1, 1), nil)
		assertEqual(FormationMath.getImportedPetScale(-2, 1, 1), nil)
		assertEqual(FormationMath.getImportedPetScale(2, 0, 1), nil)
		assertEqual(FormationMath.getImportedPetScale(2, 1, -1), nil)
		assertNear(FormationMath.getImportedPetScale(2, 1, 0), 0)
	end

	return tests
end

return FormationMathSpec

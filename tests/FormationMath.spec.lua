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
		local podiumDiameter = 1.64 * GameConfig.Slots.VisualScale
		local ringDiameter = 2 * (0.64 + 0.10 / 2) * GameConfig.Slots.VisualScale
		assertNear(socketScale, 0.51975)
		assertNear(socketScale, previousScale * 1.575)
		assertNear(podiumDiameter, 4.51)
		assertNear(ringDiameter, 3.795)
		assertNear(FormationMath.getPetTargetMaximum(1), 1.6)
		assertNear(FormationMath.getPetTargetMaximum(8), 2.86)
		assertNear(FormationMath.getPetFinalMaximum(1, socketScale), 0.8316)
		assertNear(FormationMath.getPetFinalMaximum(8, socketScale), 1.486485)
		assertNear(FormationMath.getPetFinalMaximum(1, socketScale), FormationMath.getPetFinalMaximum(1, previousScale) * 1.575)
		assertNear(FormationMath.getPetFinalMaximum(8, socketScale), FormationMath.getPetFinalMaximum(8, previousScale) * 1.575)
		assertNear(ringDiameter * 0.40 - FormationMath.getPetFinalMaximum(8, socketScale), 0.031515)
		assert(FormationMath.getPetFinalMaximum(8, socketScale) < ringDiameter * 0.40)
		assert(FormationMath.getPetFinalMaximum(8, socketScale) > FormationMath.getPetFinalMaximum(1, socketScale))
		assertNear(GameConfig.Slots.PetVisualScale, 2.3375)
		local species = {
			{ nativeMaximum = 2.6279056, nativeHeight = 2.0407372, minTier = 1, expectedHeight = 0.6457907223 },
			{ nativeMaximum = 1.7839555, nativeHeight = 1.7839555, minTier = 1, expectedHeight = 0.8316 },
			{ nativeMaximum = 3.8763392, nativeHeight = 3.8763392, minTier = 1, expectedHeight = 0.8316 },
			{ nativeMaximum = 4.0089555, nativeHeight = 2.832407, minTier = 2, expectedHeight = 0.6536404553 },
			{ nativeMaximum = 14.107196, nativeHeight = 8.618572, minTier = 8, expectedHeight = 0.9081443928 },
		}
		for _, sample in ipairs(species) do
			local importedScale = FormationMath.getImportedPetScale(sample.nativeMaximum, sample.minTier, socketScale)
			local previousImportedScale = FormationMath.getImportedPetScale(sample.nativeMaximum, sample.minTier, previousScale)
			local finalMaximum = importedScale * sample.nativeMaximum
			assertNear(finalMaximum, FormationMath.getPetFinalMaximum(sample.minTier, socketScale))
			assertNear(finalMaximum, previousImportedScale * sample.nativeMaximum * 1.575)
			assert(finalMaximum < ringDiameter * 0.40)
			assertNear(sample.nativeHeight * importedScale, sample.expectedHeight)
		end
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
		assertNear(primaryHeight, 0.6457907223)
		assertNear(socketLift, 0.4125)
		assertNear(offset - primaryHeight / 2, socketLift)
		assertNear(centerY - primaryHeight / 2, 1.65)
		assertNear(centerY + primaryHeight / 2, 2.2957907223)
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

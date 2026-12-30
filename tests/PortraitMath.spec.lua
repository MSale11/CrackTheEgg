local PortraitMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertNear(actual, expected, tolerance)
	if not actual or math.abs(actual - expected) > (tolerance or 0.0001) then
		error("Expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function dot(first, second)
	return first[1] * second[1] + first[2] * second[2] + first[3] * second[3]
end

local function cross(first, second)
	return {
		first[2] * second[3] - first[3] * second[2],
		first[3] * second[1] - first[1] * second[3],
		first[1] * second[2] - first[2] * second[1],
	}
end

local function normalize(vector)
	local length = math.sqrt(dot(vector, vector))
	return { vector[1] / length, vector[2] / length, vector[3] / length }
end

local function assertProjectsInsideMargin(size, direction, fov, aspect, margin, distance, focusOffset)
	local cameraDirection = normalize(direction)
	local forward = { -cameraDirection[1], -cameraDirection[2], -cameraDirection[3] }
	local right = normalize(cross(forward, { 0, 1, 0 }))
	local up = normalize(cross(right, forward))
	local verticalTangent = math.tan(math.rad(fov) / 2)
	local horizontalTangent = verticalTangent * aspect
	for _, xSign in ipairs({ -1, 1 }) do
		for _, ySign in ipairs({ -1, 1 }) do
			for _, zSign in ipairs({ -1, 1 }) do
				local corner = { xSign * size[1] / 2, ySign * size[2] / 2, zSign * size[3] / 2 }
				if focusOffset then
					corner[1] -= focusOffset[1]
					corner[2] -= focusOffset[2]
					corner[3] -= focusOffset[3]
				end
				local depth = distance - dot(corner, cameraDirection)
				assert(depth > 0, "corner must remain in front of the camera")
				assert(math.abs(dot(corner, right)) <= depth * horizontalTangent * margin + 0.0001, "horizontal crop")
				assert(math.abs(dot(corner, up)) <= depth * verticalTangent * margin + 0.0001, "vertical crop")
			end
		end
	end
end

function PortraitMathSpec.run(PortraitMath, EggTiers, AnimalVariants)
	local tests = {}

	function tests.straightOnCubeMatchesAnalyticFovDistance()
		local distance = PortraitMath.getCameraDistance({ 2, 2, 2 }, { 0, 0, 1 }, 90, 1, 1, 0)
		assertNear(distance, 2)
		assertNear(PortraitMath.getCameraDistance({ 2, 2, 2 }, { 0, 0, 1 }, 90, 1, 0.8, 0), 2.25)
	end

	function tests.verticalFovAndMarginControlTallPortraits()
		local fov = 32
		local aspect = 0.88 / 0.54
		local margin = 0.82
		local expected = 1 + 2 / (margin * math.tan(math.rad(fov) / 2))
		local distance = PortraitMath.getCameraDistance({ 2, 4, 2 }, { 0, 0, 1 }, fov, aspect, margin, 1.5)
		assertNear(distance, expected)
		assertProjectsInsideMargin({ 2, 4, 2 }, { 0, 0, 1 }, fov, aspect, margin, distance)
	end

	function tests.angledOwlBoundsFitWithoutCropping()
		local size = { 1.728426, 2.7680607, 1.6242106 }
		local direction = { 0.85, 0.35, 1 }
		local aspect = 0.88 / 0.54
		local distance = PortraitMath.getCameraDistance(size, direction, 32, aspect, 0.82, 1.5)
		assert(distance > 0, "Owl distance")
		assertProjectsInsideMargin(size, direction, 32, aspect, 0.82, distance)
		local explicitDirection = normalize(direction)
		assertNear(distance, PortraitMath.getCameraDistance(size, explicitDirection, 32, aspect, 0.82, 1.5))
	end

	function tests.goldfishFaceFocusKeepsTheWholeMeshInsideTheFrame()
		local size = { 2.0359275, 2.0407372, 2.6279056 }
		local focusOffset = PortraitMath.getFaceFocusOffset(size)
		assertNear(focusOffset[1], 0)
		assertNear(focusOffset[2], 0.367333296)
		assertNear(focusOffset[3], 0.630697344)
		local direction = PortraitMath.CameraDirection
		local aspect = 0.88 / 0.54
		local distance = PortraitMath.getCameraDistance(size, direction, 32, aspect, 0.82, 1.5, focusOffset)
		assert(distance > 0, "Goldfish face-focus distance")
		assertProjectsInsideMargin(size, direction, 32, aspect, 0.82, distance, focusOffset)
		assertEqual(PortraitMath.getFaceFocusOffset({ 1, 0, 1 }), nil)
		assertEqual(PortraitMath.getFaceFocusOffset(nil), nil)
	end

	function tests.narrowViewportsIncreaseDistanceInsteadOfCroppingWidth()
		local size = { 6, 2, 2 }
		local direction = { 0, 0, 1 }
		local narrow = PortraitMath.getCameraDistance(size, direction, 32, 0.5, 0.82, 1.5)
		local wide = PortraitMath.getCameraDistance(size, direction, 32, 2, 0.82, 1.5)
		assert(narrow > wide, "narrow aspect must move the camera back")
		assertProjectsInsideMargin(size, direction, 32, 0.5, 0.82, narrow)
		assertProjectsInsideMargin(size, direction, 32, 2, 0.82, wide)
	end

	function tests.depthOnlyBoundsKeepANearPlanePadding()
		local distance = PortraitMath.getCameraDistance({ 0.1, 0.1, 100 }, { 0, 0, 1 }, 90, 1, 1, 0)
		assertNear(distance, 51)
		assertProjectsInsideMargin({ 0.1, 0.1, 100 }, { 0, 0, 1 }, 90, 1, 1, distance)
	end

	function tests.everyCatalogVariantFitsCardAndListViewports()
		local aspects = { 0.88 / 0.54, 0.84 / 0.52, 1, 0.65 }
		local direction = PortraitMath.CameraDirection
		local petCount = 0
		local variantCount = 0
		for petId, definition in pairs(EggTiers.Pets) do
			if definition.MeshId and definition.Legacy ~= true then
				petCount += 1
				for _, variant in ipairs({ "Base", "Gold", "Diamond", "Rainbow" }) do
					local asset = AnimalVariants.get(petId, variant)
					if asset then
						variantCount += 1
						local focusOffset = PortraitMath.getFaceFocusOffset(asset.Size)
						for _, aspect in ipairs(aspects) do
							local distance = PortraitMath.getCameraDistance(asset.Size, direction, 32, aspect, 0.82, 1.5, focusOffset)
							assert(distance, petId .. ":" .. variant .. " distance")
							assertProjectsInsideMargin(asset.Size, direction, 32, aspect, 0.82, distance, focusOffset)
						end
					end
				end
			end
		end
		assertEqual(petCount, 42)
		assertEqual(variantCount, 167)
	end

	function tests.invalidInputsReturnNil()
		assertEqual(PortraitMath.getCameraDistance(nil, { 0, 0, 1 }, 32, 1, 0.82, 1.5), nil)
		assertEqual(PortraitMath.getCameraDistance({ 0, 0, 0 }, { 0, 0, 1 }, 32, 1, 0.82, 1.5), nil)
		assertEqual(PortraitMath.getCameraDistance({ -1, 2, 2 }, { 0, 0, 1 }, 32, 1, 0.82, 1.5), nil)
		assertEqual(PortraitMath.getCameraDistance({ 1, 2, 2 }, { 0, 0, 0 }, 32, 1, 0.82, 1.5), nil)
		assertEqual(PortraitMath.getCameraDistance({ 1, 2, 2 }, { 0, 0, 1 }, 0, 1, 0.82, 1.5), nil)
		assertEqual(PortraitMath.getCameraDistance({ 1, 2, 2 }, { 0, 0, 1 }, 32, 0, 0.82, 1.5), nil)
		assertEqual(PortraitMath.getCameraDistance({ 1, 2, 2 }, { 0, 0, 1 }, 32, 1, 0, 1.5), nil)
		assertEqual(PortraitMath.getCameraDistance({ 1, 2, 2 }, { 0, 0, 1 }, 32, 1, 1.1, 1.5), nil)
		assertEqual(PortraitMath.getCameraDistance({ 1, 2, 2 }, { 0, 0, 1 }, 32, 1, 0.82, -1), nil)
		assertEqual(PortraitMath.getCameraDistance({ 1, 2, 2 }, { 0, 0, 1 }, 32, 1, 0.82, 1.5, { 0, 0 }), nil)
	end

	function tests.topDownDirectionUsesStableFallbackBasis()
		local distance = PortraitMath.getCameraDistance({ 2, 2, 2 }, { 0, 1, 0 }, 90, 1, 1, 0)
		assertNear(distance, 2)
	end

	return tests
end

return PortraitMathSpec

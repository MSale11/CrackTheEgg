local BossMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertNear(actual, expected, tolerance, message)
	if math.abs(actual - expected) > (tolerance or 0.0001) then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function BossMathSpec.run(BossMath, GameConfig)
	local tests = {}

	function tests.soloHPUsesBaseValue()
		assertNear(BossMath.scaleHP(240, 1, GameConfig.Boss), 240)
	end

	function tests.twoPlayersAddEighteenPercent()
		assertNear(BossMath.scaleHP(240, 2, GameConfig.Boss), 283.2)
	end

	function tests.playerScalingCapsAtEight()
		local eight = BossMath.scaleHP(240, 8, GameConfig.Boss)
		local overhead = BossMath.scaleHP(240, 99, GameConfig.Boss)
		assertNear(eight, 542.4)
		assertNear(overhead, eight)
	end

	function tests.layerHPAddsUpToScaledTotal()
		local layers, totalHP = BossMath.createLayers(240, { 1 / 6, 2 / 6, 3 / 6 }, 1, GameConfig.Boss, 0)
		assertEqual(totalHP, 2400)
		assertEqual(#layers, 3)
		assertEqual(layers[1].hp, 400)
		assertEqual(layers[2].hp, 800)
		assertEqual(layers[3].hp, 1200)
		assertEqual(layers[1].name, "ShellLayer_1")
		local sum = 0
		for _, layer in ipairs(layers) do
			sum += layer.hp
		end
		assertEqual(sum, totalHP)
	end

	function tests.roundedMultiplayerLayersPreserveTotal()
		local layers, totalHP = BossMath.createLayers(240, { 1 / 6, 2 / 6, 3 / 6 }, 2, GameConfig.Boss, 0)
		local sum = 0
		for _, layer in ipairs(layers) do
			assert(layer.hp > 0)
			sum += layer.hp
		end
		assertEqual(totalHP, 2832)
		assertEqual(sum, totalHP)
	end

	function tests.layerScaleGrowsOutwardFromSharedInnerEgg()
		local expectedCounts = { 3, 4, 5, 6, 7, 8, 9, 10 }
		local previous = nil
		for tier, count in ipairs(expectedCounts) do
			local scales = {}
			for index = 1, count do
				scales[index] = BossMath.getLayerScale(index, count, GameConfig.Boss)
			end
			assertNear(scales[1], 2.5 + (tier - 1) * 0.1)
			assertNear(scales[count], 2.3)
			for index = 2, count do
				assertNear(scales[index - 1] - scales[index], 0.1)
			end
			if previous then
				assertEqual(#scales, #previous + 1)
				for index = 1, #previous do
					assertNear(scales[index + 1], previous[index])
				end
			end
			previous = scales
		end
		assertNear(BossMath.getLayerScale(1, 1, GameConfig.Boss), 2.3)
		assertNear(BossMath.getLayerScale(1, 10, GameConfig.Boss), 3.2)
		assertNear(BossMath.getLayerScale(10, 10, GameConfig.Boss), 2.3)
		assert(GameConfig.Boss.LayerScaleStep < 0.35)
	end

	function tests.weakspotRadiusScalesWithEveryLayer()
		assertNear(BossMath.getWeakspotRadius(0.4, 60), 24)
		assertNear(BossMath.getWeakspotRadius(GameConfig.Boss.WeakspotNativeRadius, 60), 24)
		assertNear(BossMath.getWeakspotRadius(nil, nil), 0.4)
		assertNear(BossMath.getWeakspotRadius(-2, -3), 0.0001)
	end

	function tests.ellipsoidSurfacePointsSitOnShellAndFaceOutward()
		local size = { X = 2.56, Y = 3.3, Z = 2.56 }
		local front = BossMath.getEllipsoidSurface({ X = 0, Y = 0, Z = 2 }, size)
		assertNear(front.Position.X, 0)
		assertNear(front.Position.Y, 0)
		assertNear(front.Position.Z, 1.28)
		assertNear(front.Normal.Z, 1)
		local angled = BossMath.getEllipsoidSurface({ X = -0.85, Y = -0.35, Z = -0.55 }, size)
		local equation = (angled.Position.X / 1.28) ^ 2
			+ (angled.Position.Y / 1.65) ^ 2
			+ (angled.Position.Z / 1.28) ^ 2
		assertNear(equation, 1)
		local outward = angled.Position.X * angled.Normal.X
			+ angled.Position.Y * angled.Normal.Y
			+ angled.Position.Z * angled.Normal.Z
		assert(outward > 0)
		assertEqual(BossMath.getEllipsoidSurface({ X = 0, Y = 0, Z = 0 }, size), nil)
		assertEqual(BossMath.getEllipsoidSurface({ X = 1, Y = 0, Z = 0 }, { X = 0, Y = 1, Z = 1 }), nil)
		assertEqual(BossMath.getEllipsoidSurface({ X = 1e308, Y = 1e308, Z = 1e308 }, size), nil)
	end

	function tests.spawnCapsExcludeTopAndBottomTenPercent()
		local size = { X = 2, Y = 10, Z = 2 }
		assertEqual(BossMath.isInSpawnCap({ X = 0, Y = 3.999, Z = 0 }, size, 0.1), false)
		assertEqual(BossMath.isInSpawnCap({ X = 0, Y = 4, Z = 0 }, size, 0.1), true)
		assertEqual(BossMath.isInSpawnCap({ X = 0, Y = -4, Z = 0 }, size, 0.1), true)
		assertEqual(BossMath.isInSpawnCap({ X = 0, Y = -3.999, Z = 0 }, size, 0.1), false)
		assertEqual(BossMath.isInSpawnCap({ X = 0, Y = 0, Z = 0 }, size, 0.1), false)
		assertEqual(BossMath.getSpawnSurface({ X = 0, Y = 1, Z = 0 }, size, 0.1), nil)
		assertEqual(BossMath.getSpawnSurface({ X = 0, Y = -1, Z = 0 }, size, 0.1), nil)
		assert(BossMath.getSpawnSurface({ X = 1, Y = 0, Z = 0 }, size, 0.1) ~= nil)
		assert(BossMath.getSpawnSurface({ X = 0, Y = 1, Z = 0 }, size, 0) ~= nil)
	end

	function tests.armorCapAllowsSurfaceBandsOutsideWeakspotEquator()
		local size = { X = 2, Y = 10, Z = 2 }
		local armorOnlyPosition = { X = 0, Y = 3, Z = 0 }
		assertEqual(BossMath.isInSpawnCap(armorOnlyPosition, size, GameConfig.Boss.SpawnCapExclusionFraction), false)
		assertEqual(
			BossMath.isOutsideWeakspotEquator(armorOnlyPosition, size, GameConfig.Boss.WeakspotEquatorHalfBandFraction),
			true
		)
	end

	function tests.weakspotEquatorAllowsOnlyMiddleHalf()
		local size = { X = 2, Y = 10, Z = 2 }
		assertEqual(BossMath.isOutsideWeakspotEquator({ X = 0, Y = 2.5, Z = 0 }, size, 0.25), false)
		assertEqual(BossMath.isOutsideWeakspotEquator({ X = 0, Y = 2.501, Z = 0 }, size, 0.25), true)
		assertEqual(BossMath.isOutsideWeakspotEquator({ X = 0, Y = -2.5, Z = 0 }, size, 0.25), false)
		assertEqual(BossMath.isOutsideWeakspotEquator({ X = 0, Y = -2.501, Z = 0 }, size, 0.25), true)
		assertEqual(BossMath.isOutsideWeakspotEquator({ X = 0, Y = 0, Z = 0 }, size, 0.25), false)
		assertEqual(BossMath.getWeakspotSpawnSurface({ X = 0, Y = 1, Z = 0 }, size, 0.25), nil)
		assert(BossMath.getWeakspotSpawnSurface({ X = 1, Y = 0, Z = 0 }, size, 0.25) ~= nil)
	end

	function tests.configuredSpawnDirectionsStayInHeightBands()
		local sizes = {
			{ X = 2.5559523, Y = 3.2999997, Z = 2.5559518 },
			{ X = 2.5, Y = 4.1, Z = 2.5 },
		}
		assertEqual(#GameConfig.Boss.WeakspotDirections, 12)
		assertEqual(#GameConfig.Boss.ArmorDirections, 8)
		for _, size in ipairs(sizes) do
			for index, direction in ipairs(GameConfig.Boss.WeakspotDirections) do
				local surface = BossMath.getWeakspotSpawnSurface(
					direction,
					size,
					GameConfig.Boss.WeakspotEquatorHalfBandFraction
				)
				assertEqual(surface ~= nil, true, "equator-excluded weakspot direction " .. tostring(index))
				assertEqual(
					BossMath.isOutsideWeakspotEquator(surface.Position, size, GameConfig.Boss.WeakspotEquatorHalfBandFraction),
					false
				)
			end
			for index, direction in ipairs(GameConfig.Boss.ArmorDirections) do
				local surface = BossMath.getSpawnSurface(direction, size, GameConfig.Boss.SpawnCapExclusionFraction)
				assertEqual(surface ~= nil, true, "cap-excluded armor direction " .. tostring(index))
				assertEqual(BossMath.isInSpawnCap(surface.Position, size, GameConfig.Boss.SpawnCapExclusionFraction), false)
			end
		end
	end

	function tests.petCountScalesHPAndCapsAtConfiguredMaximum()
		assertNear(BossMath.scaleHPWithPets(240, 1, 4, GameConfig.Boss), 3360)
		local capped = BossMath.scaleHPWithPets(240, 1, GameConfig.Boss.MaxPetCount, GameConfig.Boss)
		local overhead = BossMath.scaleHPWithPets(240, 1, 999, GameConfig.Boss)
		assertNear(overhead, capped)
	end

	function tests.totalHPMatchesLayerCreationForSafety()
		local expected = math.floor(BossMath.scaleHPWithPets(600, 2, 3, GameConfig.Boss) + 0.5)
		local layers, totalHP = BossMath.createLayers(600, { 0.1, 0.2, 0.3, 0.4 }, 2, GameConfig.Boss, 3)
		assertEqual(BossMath.getTotalHP(600, 2, GameConfig.Boss, 3), expected)
		assertEqual(totalHP, expected)
		assertEqual(#layers, 4)
		local sum = 0
		for _, layer in ipairs(layers) do
			sum += layer.hp
		end
		assertEqual(sum, totalHP)
	end

	function tests.aimEllipsoidAcceptsVisibleShellAndTolerance()
		local center = { X = 0, Y = 0, Z = 0 }
		local size = { X = 10, Y = 20, Z = 30 }
		assertEqual(BossMath.isAimOnLayer({ X = 5, Y = 0, Z = 0 }, center, size, 0), true)
		assertEqual(BossMath.isAimOnLayer({ X = 5.1, Y = 0, Z = 0 }, center, size, 0), false)
		assertEqual(BossMath.isAimOnLayer({ X = 5.1, Y = 0, Z = 0 }, center, size, 1), true)
		assertEqual(BossMath.isAimOnLayer({ X = 50, Y = 0, Z = 0 }, center, size, 0), false)
	end

	function tests.aimEllipsoidUsesOptionalLayerCFrame()
		local center = { X = 10, Y = 0, Z = 20 }
		local size = { X = 10, Y = 20, Z = 4 }
		local frame = {
			PointToObjectSpace = function(_, value)
				return { X = value.Z - 20, Y = value.Y, Z = value.X - 10 }
			end,
		}
		local rotatedHit = { X = 10, Y = 0, Z = 25 }
		local rotatedMiss = { X = 15, Y = 0, Z = 20 }
		assertEqual(BossMath.isAimOnLayer(rotatedHit, center, size, 0, frame), true)
		assertEqual(BossMath.isAimOnLayer(rotatedHit, center, size, 0), false)
		assertEqual(BossMath.isAimOnLayer(rotatedMiss, center, size, 0, frame), false)
		assertEqual(BossMath.isAimOnLayer(rotatedMiss, center, size, 0), true)
		assertEqual(BossMath.isAimOnLayer(rotatedHit, center, size, 0, {
			PointToObjectSpace = function()
				error("invalid frame")
			end,
		}), false)
	end

	function tests.armorBoxesUseOrientedBoundsAndFirstHit()
		local center = { X = 0, Y = 0, Z = 0 }
		local size = { X = 10, Y = 20, Z = 4 }
		assertEqual(BossMath.isAimOnArmor({ X = 5, Y = 10, Z = 2 }, center, size, 0), true)
		assertEqual(BossMath.isAimOnArmor({ X = 5.1, Y = 0, Z = 0 }, center, size, 0), false)
		assertEqual(BossMath.isAimOnArmor({ X = 5.1, Y = 0, Z = 0 }, center, size, 0.2), true)
		local frame = {
			PointToObjectSpace = function(_, value)
				return { X = value.Z, Y = value.Y, Z = value.X }
			end,
		}
		assertEqual(BossMath.isAimOnArmor({ X = 2, Y = 0, Z = 5 }, center, size, 0, frame), true)
		local first = { Position = center, Size = size }
		local second = { Position = { X = 30, Y = 0, Z = 0 }, Size = size }
		assertEqual(BossMath.getArmorHit({ X = 0, Y = 0, Z = 0 }, { first, second }, 0) == first, true)
		assertEqual(BossMath.getArmorHit({ X = 30, Y = 0, Z = 0 }, { first, second }, 0) == second, true)
		assertEqual(BossMath.getArmorHit({ X = 90, Y = 0, Z = 0 }, { first, second }, 0), nil)
	end

	function tests.nonFiniteAimIsRejected()
		local nan = 0 / 0
		assertEqual(BossMath.isFiniteVector({ X = nan, Y = 0, Z = 0 }), false)
		assertEqual(BossMath.isFiniteVector({ X = 0, Y = 0, Z = 0 }), true)
	end

	function tests.petTargetsStayInsideLowerEggThird()
		local size = { X = 30, Y = 20, Z = 24 }
		for slotIndex = 1, 20 do
			local offset = BossMath.getPetTargetOffset(slotIndex, size, GameConfig.PetCombat)
			assert(offset.Y <= -size.Y / 6 + 0.000001)
			assert(offset.Y >= -size.Y / 2)
			assert(math.abs(offset.X) <= size.X * GameConfig.PetCombat.TargetLowerThird.RadiusX + 0.000001)
			assert(offset.Z > 0)
		end
	end

	function tests.damageCannotExceedRemainingHP()
		local remaining, dealt, broken = BossMath.damageLayer(100, 150)
		assertEqual(remaining, 0)
		assertEqual(dealt, 100)
		assertEqual(broken, true)
		remaining, dealt, broken = BossMath.damageLayer(100, 30)
		assertEqual(remaining, 70)
		assertEqual(dealt, 30)
		assertEqual(broken, false)
	end

	function tests.negativeDamageDoesNotHealOrDamage()
		local remaining, dealt, broken = BossMath.damageLayer(100, -20)
		assertEqual(remaining, 100)
		assertEqual(dealt, 0)
		assertEqual(broken, false)
	end

	function tests.armorCrackWindow()
		assertNear(BossMath.armorCrackMultiplier(10, 14, GameConfig.Boss), 1.25)
		assertNear(BossMath.armorCrackMultiplier(14, 14, GameConfig.Boss), 1)
	end

	function tests.elementTriangle()
		local elements = GameConfig.Hatch.Elements
		assertNear(BossMath.elementMultiplier("Pyro", "Cryo", elements), 1.35)
		assertNear(BossMath.elementMultiplier("Cryo", "Volt", elements), 1.35)
		assertNear(BossMath.elementMultiplier("Volt", "Pyro", elements), 1.35)
		assertNear(BossMath.elementMultiplier("Cryo", "Pyro", elements), 1)
		assertNear(BossMath.elementMultiplier("Neutral", "Pyro", elements), 1)
		assertNear(BossMath.elementMultiplier("Pyro", "Void", elements), 1)
	end

	return tests
end

return BossMathSpec

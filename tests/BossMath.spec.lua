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
		local layers, totalHP = BossMath.createLayers(240, { 0.25, 0.35, 0.40 }, 1, GameConfig.Boss, 0)
		assertEqual(totalHP, 2400)
		assertEqual(#layers, 3)
		assertEqual(layers[1].hp, 600)
		assertEqual(layers[2].hp, 840)
		assertEqual(layers[3].hp, 960)
		assertEqual(layers[1].name, "ShellLayer_1")
		local sum = 0
		for _, layer in ipairs(layers) do
			sum += layer.hp
		end
		assertEqual(sum, totalHP)
	end

	function tests.roundedMultiplayerLayersPreserveTotal()
		local layers, totalHP = BossMath.createLayers(240, { 0.25, 0.35, 0.40 }, 2, GameConfig.Boss, 0)
		local sum = 0
		for _, layer in ipairs(layers) do
			assert(layer.hp > 0)
			sum += layer.hp
		end
		assertEqual(totalHP, 2832)
		assertEqual(sum, totalHP)
	end

	function tests.petCountScalesHPAndCapsAtConfiguredMaximum()
		assertNear(BossMath.scaleHPWithPets(240, 1, 4, GameConfig.Boss), 4800)
		local capped = BossMath.scaleHPWithPets(240, 1, GameConfig.Boss.MaxPetCount, GameConfig.Boss)
		local overhead = BossMath.scaleHPWithPets(240, 1, 999, GameConfig.Boss)
		assertNear(overhead, capped)
	end

	function tests.totalHPMatchesLayerCreationForDpsCap()
		local expected = math.floor(BossMath.scaleHPWithPets(600, 2, 3, GameConfig.Boss) + 0.5)
		local layers, totalHP = BossMath.createLayers(600, { 0.2, 0.3, 0.5 }, 2, GameConfig.Boss, 3)
		assertEqual(BossMath.getTotalHP(600, 2, GameConfig.Boss, 3), expected)
		assertEqual(totalHP, expected)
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

	function tests.nonFiniteAimIsRejected()
		local nan = 0 / 0
		assertEqual(BossMath.isFiniteVector({ X = nan, Y = 0, Z = 0 }), false)
		assertEqual(BossMath.isFiniteVector({ X = 0, Y = 0, Z = 0 }), true)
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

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
		local layers, totalHP = BossMath.createLayers(240, { 0.25, 0.35, 0.40 }, 1, GameConfig.Boss)
		assertEqual(totalHP, 240)
		assertEqual(#layers, 3)
		assertEqual(layers[1].hp, 60)
		assertEqual(layers[2].hp, 84)
		assertEqual(layers[3].hp, 96)
		assertEqual(layers[1].name, "ShellLayer_1")
		local sum = 0
		for _, layer in ipairs(layers) do
			sum += layer.hp
		end
		assertEqual(sum, totalHP)
	end

	function tests.roundedMultiplayerLayersPreserveTotal()
		local layers, totalHP = BossMath.createLayers(240, { 0.25, 0.35, 0.40 }, 2, GameConfig.Boss)
		local sum = 0
		for _, layer in ipairs(layers) do
			assert(layer.hp > 0)
			sum += layer.hp
		end
		assertEqual(totalHP, 283)
		assertEqual(sum, totalHP)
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

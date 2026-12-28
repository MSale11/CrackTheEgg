local HatchMathSpec = {}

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

function HatchMathSpec.run(HatchMath, GameConfig, EggTiers)
	local tests = {}

	function tests.emptyPoolUsesTierOneFallback()
		local result = HatchMath.calculatePool({}, GameConfig.Coop)
		assertEqual(result.effectiveTier, 1)
		assertEqual(result.averageTier, 0)
		assertEqual(result.fallback, true)
	end

	function tests.soloTierIsExact()
		for tier = 1, 8 do
			local result = HatchMath.calculatePool({
				{ userId = 42, tier = tier, damage = 0 },
			}, GameConfig.Coop)
			assertEqual(result.effectiveTier, tier)
			assertNear(result.weights["42"], 1)
		end
		local above = HatchMath.calculatePool({ { userId = 42, tier = 99, damage = 0 } }, GameConfig.Coop)
		assertEqual(above.effectiveTier, 8)
		local below = HatchMath.calculatePool({ { userId = 42, tier = 0, damage = 0 } }, GameConfig.Coop)
		assertEqual(below.effectiveTier, 1)
	end

	function tests.zeroDamagePoolUsesEqualDamageShares()
		local result = HatchMath.calculatePool({
			{ userId = 1, tier = 1, damage = 0 },
			{ userId = 2, tier = 5, damage = 0 },
		}, GameConfig.Coop)
		assertNear(result.averageTier, 3)
		assertNear(result.weights["1"], 0.5)
		assertNear(result.weights["2"], 0.5)
		assertEqual(result.effectiveTier, 3)
	end

	function tests.damageWeightsAreNormalizedAndCompensated()
		local result = HatchMath.calculatePool({
			{ userId = 1, tier = 1, damage = 90 },
			{ userId = 2, tier = 5, damage = 10 },
		}, GameConfig.Coop)
		assertNear(result.weights["1"], 0.78)
		assertNear(result.weights["2"], 0.22)
		assertNear(result.weights["1"] + result.weights["2"], 1)
		assertNear(result.weightedTier, 1.88)
		assertEqual(result.effectiveTier, 2)
		assertEqual(result.compensation["2"].shards, 15)
		assertEqual(result.compensation["2"].pity, 1)
		assertEqual(result.compensation["1"], nil)
	end

	function tests.negativeDamageIsIgnored()
		local result = HatchMath.calculatePool({
			{ userId = 1, tier = 2, damage = -50 },
			{ userId = 2, tier = 4, damage = 0 },
		}, GameConfig.Coop)
		assertEqual(result.totalDamage, 0)
		assertNear(result.weights["1"], 0.5)
		assertNear(result.weights["2"], 0.5)
	end

	function tests.rarityBoundariesMatchBaseWeights()
		local cases = {
			{ roll = 0, expected = "Common" },
			{ roll = 60, expected = "Rare" },
			{ roll = 85, expected = "Epic" },
			{ roll = 95, expected = "Legendary" },
			{ roll = 99, expected = "Mythic" },
			{ roll = 99.95, expected = "Godly" },
		}
		for _, case in ipairs(cases) do
			local rarity = HatchMath.rollRarity(case.roll, 0, 0, EggTiers.Rarities, GameConfig.Hatch)
			assertEqual(rarity, case.expected)
		end
	end

	function tests.hardPityGuaranteesLegendaryOrBetter()
		local lowRoll = HatchMath.rollRarity(0, 150, 0, EggTiers.Rarities, GameConfig.Hatch)
		local highRoll = HatchMath.rollRarity(99.999, 150, 0, EggTiers.Rarities, GameConfig.Hatch)
		assertEqual(lowRoll, "Legendary")
		assertEqual(highRoll, "Godly")
	end

	function tests.pityResetsAtLegendary()
		assertEqual(HatchMath.nextPity(49, "Common", EggTiers.Rarities, GameConfig.Hatch), 50)
		assertEqual(HatchMath.nextPity(149, "Legendary", EggTiers.Rarities, GameConfig.Hatch), 0)
	end

	return tests
end

return HatchMathSpec

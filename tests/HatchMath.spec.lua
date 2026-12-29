local HatchMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function HatchMathSpec.run(HatchMath, GameConfig, EggTiers)
	local tests = {}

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

	function tests.personalRarityLuckMultipliesOnlyNonCommonWeights()
		assertEqual(HatchMath.rollRarity(50, 0, 0, EggTiers.Rarities, GameConfig.Hatch), "Common")
		assertEqual(HatchMath.rollRarity(50, 0, 1, EggTiers.Rarities, GameConfig.Hatch), "Rare")
		assertEqual(HatchMath.rollRarity(0, 0, 4, EggTiers.Rarities, GameConfig.Hatch), "Common")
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

	function tests.retiredPoolCalculationIsNotPartOfHatchMath()
		assertEqual(HatchMath.calculatePool, nil)
	end

	return tests
end

return HatchMathSpec

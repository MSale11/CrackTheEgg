local InventoryMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function InventoryMathSpec.run(InventoryMath, EggTiers, GameConfig)
	local tests = {}

	function tests.eggSnapshotContainsEveryTierInOrder()
		local eggs = InventoryMath.getEggSnapshot({ eggs = {}, submittedEggId = "BasicEgg" }, EggTiers, GameConfig.Coop.MaxTier)
		assertEqual(#eggs, 8)
		for tier, egg in ipairs(eggs) do
			assertEqual(egg.tier, tier)
			assertEqual(egg.eggId, EggTiers.Tiers[tier].EggId)
			assertEqual(egg.count, 0)
		end
	end

	function tests.eggSnapshotUsesRealCountsAndSubmittedSelection()
		local eggs = InventoryMath.getEggSnapshot({
			eggs = { BasicEgg = 3, WaterEgg = 2, GalaxyEgg = 1 },
			submittedEggId = "WaterEgg",
		}, EggTiers, GameConfig.Coop.MaxTier)
		assertEqual(eggs[1].count, 3)
		assertEqual(eggs[1].submitted, false)
		assertEqual(eggs[2].count, 2)
		assertEqual(eggs[2].submitted, true)
		assertEqual(eggs[8].count, 1)
	end

	function tests.eggSnapshotNormalizesInvalidAndNegativeCounts()
		local eggs = InventoryMath.getEggSnapshot({
			eggs = { BasicEgg = -4, WaterEgg = "invalid", IceEgg = 2.9 },
		}, EggTiers, GameConfig.Coop.MaxTier)
		assertEqual(eggs[1].count, 0)
		assertEqual(eggs[2].count, 0)
		assertEqual(eggs[3].count, 2)
		assertEqual(InventoryMath.getEggSnapshot({ eggs = "invalid" }, EggTiers, 8)[1].count, 0)
	end

	function tests.eggSnapshotRejectsInvalidCatalogInputs()
		assertEqual(#InventoryMath.getEggSnapshot(nil, EggTiers, 8), 0)
		assertEqual(#InventoryMath.getEggSnapshot({}, nil, 8), 0)
		assertEqual(#InventoryMath.getEggSnapshot({}, EggTiers, -1), 0)
		assertEqual(#InventoryMath.getEggSnapshot({}, EggTiers, 2.5), 2)
		assertEqual(#InventoryMath.getEggSnapshot({}, EggTiers, math.huge), 0)
		assertEqual(InventoryMath.getEggSnapshot({ eggs = { BasicEgg = math.huge } }, EggTiers, 8)[1].count, 0)
	end

	return tests
end

return InventoryMathSpec

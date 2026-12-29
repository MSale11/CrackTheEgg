local PetItemMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function makeData()
	return {
		gems = 100,
		pets = {
			{ uid = "pet-1", petId = "Bunny", rarity = "Common", variant = "Base", tier = 2, trait = "Volt" },
			{ uid = "pet-2", petId = "Frog", rarity = "Rare", variant = "Gold", tier = 1 },
		},
		slots = { unlocked = 1, equipped = {} },
		traitItems = { Volt = 1 },
		rarityShards = { Common = 100, Rare = 100, Epic = 100, Legendary = 100, Mythic = 100, Godly = 100 },
	}
end

function PetItemMathSpec.run(PetItemMath, PetItemConfig, EggTiers, TraitConfig)
	local tests = {}
	local function ensure(data)
		return PetItemMath.ensureData(data, PetItemConfig, TraitConfig)
	end

	function tests.ownerEconomyPresetIsExact()
		assertEqual(PetItemConfig.ExtractGems, 25)
		assertEqual(PetItemConfig.ApplyGems, 40)
		local yields = { 10, 20, 40, 80, 160, 320 }
		local costs = { 25, 50, 75, 100, 150 }
		for index, rarity in ipairs(PetItemConfig.RarityOrder) do
			assertEqual(PetItemConfig.RecycleYields[rarity], yields[index])
			if index < #PetItemConfig.RarityOrder then
				assertEqual(PetItemConfig.UpgradeCosts[rarity], costs[index])
			end
		end
		assertEqual(#PetItemConfig.Tabs, 4)
		local expectedLabels = { "FUSION", "EXTRACT TRAIT", "APPLY TRAIT", "RARITY" }
		for index, tab in ipairs(PetItemConfig.Tabs) do
			assertEqual(tab.Label, expectedLabels[index])
		end
	end

	function tests.extractMovesTraitToItemAndKeepsPet()
		local data = ensure(makeData())
		local evaluation = PetItemMath.evaluateExtract(data, "pet-1", PetItemConfig, TraitConfig)
		assertEqual(evaluation.ok, true)
		assertEqual(PetItemMath.applyExtract(data, evaluation).ok, true)
		assertEqual(data.gems, 75)
		assertEqual(#data.pets, 2)
		assertEqual(data.pets[1].trait, nil)
		assertEqual(data.traitItems.Volt, 2)
		assertEqual(PetItemMath.evaluateExtract(data, "pet-1", PetItemConfig, TraitConfig).reason, "NoTrait")
	end

	function tests.extractRejectsEquippedPoorAndUnknownWithoutMutation()
		local data = ensure(makeData())
		data.slots.equipped[1] = "pet-1"
		assertEqual(PetItemMath.evaluateExtract(data, "pet-1", PetItemConfig, TraitConfig).reason, "PetEquipped")
		data.slots.equipped = {}
		data.gems = 24
		assertEqual(PetItemMath.evaluateExtract(data, "pet-1", PetItemConfig, TraitConfig).reason, "NotEnoughGems")
		assertEqual(PetItemMath.evaluateExtract(data, "missing", PetItemConfig, TraitConfig).reason, "UnknownPet")
		assertEqual(data.gems, 24)
		assertEqual(data.pets[1].trait, "Volt")
		assertEqual(data.traitItems.Volt, 1)
	end

	function tests.applyConsumesItemAndGemsAndFillsEmptySlot()
		local data = ensure(makeData())
		local evaluation = PetItemMath.evaluateApply(data, "pet-2", "Volt", PetItemConfig, TraitConfig)
		assertEqual(evaluation.ok, true)
		assertEqual(PetItemMath.applyTrait(data, evaluation).ok, true)
		assertEqual(data.gems, 60)
		assertEqual(data.traitItems.Volt, nil)
		assertEqual(data.pets[2].trait, "Volt")
		assertEqual(PetItemMath.evaluateApply(data, "pet-2", "Volt", PetItemConfig, TraitConfig).reason, "TraitOccupied")
	end

	function tests.applyRejectsMissingItemUnknownTraitAndInsufficientGems()
		local data = ensure(makeData())
		assertEqual(PetItemMath.evaluateApply(data, "pet-2", "Greed", PetItemConfig, TraitConfig).reason, "ItemMissing")
		assertEqual(PetItemMath.evaluateApply(data, "pet-2", "NotATrait", PetItemConfig, TraitConfig).reason, "InvalidTrait")
		data.gems = 39
		assertEqual(PetItemMath.evaluateApply(data, "pet-2", "Volt", PetItemConfig, TraitConfig).reason, "NotEnoughGems")
		assertEqual(data.pets[2].trait, nil)
		assertEqual(data.traitItems.Volt, 1)
	end

	function tests.rarityUpgradePaysCurrentShardsAndPreservesIdentity()
		local data = ensure(makeData())
		local evaluation = PetItemMath.evaluateUpgrade(data, "pet-1", EggTiers, PetItemConfig)
		assertEqual(evaluation.cost, 25)
		assertEqual(PetItemMath.applyUpgrade(data, evaluation).ok, true)
		assertEqual(data.rarityShards.Common, 75)
		assertEqual(data.pets[1].rarity, "Rare")
		assertEqual(data.pets[1].uid, "pet-1")
		assertEqual(data.pets[1].variant, "Base")
		assertEqual(data.pets[1].tier, 2)
		assertEqual(data.pets[1].trait, "Volt")
	end

	function tests.rarityUpgradeRejectsMaximumInsufficientShardsAndEquipped()
		local data = ensure(makeData())
		data.pets[1].rarity = "Godly"
		assertEqual(PetItemMath.evaluateUpgrade(data, "pet-1", EggTiers, PetItemConfig).reason, "MaxRarity")
		data.pets[1].rarity = "Common"
		data.rarityShards.Common = 24
		assertEqual(PetItemMath.evaluateUpgrade(data, "pet-1", EggTiers, PetItemConfig).reason, "NotEnoughShards")
		data.rarityShards.Common = 25
		data.slots.equipped[1] = "pet-1"
		assertEqual(PetItemMath.evaluateUpgrade(data, "pet-1", EggTiers, PetItemConfig).reason, "PetEquipped")
		assertEqual(data.pets[1].rarity, "Common")
	end

	function tests.recycleDestroysSelectedPetAndPaysOwnRarity()
		local data = ensure(makeData())
		local evaluation = PetItemMath.evaluateRecycle(data, "pet-1", EggTiers, PetItemConfig)
		assertEqual(evaluation.yield, 10)
		assertEqual(PetItemMath.applyRecycle(data, evaluation).ok, true)
		assertEqual(#data.pets, 1)
		assertEqual(data.pets[1].uid, "pet-2")
		assertEqual(data.rarityShards.Common, 110)
		assertEqual(PetItemMath.evaluateRecycle(data, "pet-1", EggTiers, PetItemConfig).reason, "UnknownPet")
		data.slots.equipped[1] = "pet-2"
		assertEqual(PetItemMath.evaluateRecycle(data, "pet-2", EggTiers, PetItemConfig).reason, "PetEquipped")
		assertEqual(#data.pets, 1)
	end

	function tests.recycleEvaluationUsesEveryConfiguredYield()
		local expected = { 10, 20, 40, 80, 160, 320 }
		for index, rarity in ipairs(PetItemConfig.RarityOrder) do
			local data = ensure(makeData())
			data.pets[1].rarity = rarity
			local evaluation = PetItemMath.evaluateRecycle(data, "pet-1", EggTiers, PetItemConfig)
			assertEqual(evaluation.ok, true)
			assertEqual(evaluation.rarity, rarity)
			assertEqual(evaluation.yield, expected[index])
		end
	end

	function tests.ensureDataNormalizesAndSnapshotContainsOwnedItems()
		local data = makeData()
		data.traitItems = { Volt = 2.9, Greed = -4, NotATrait = 8 }
		data.rarityShards = { Common = -10, Rare = 3.8 }
		ensure(data)
		assertEqual(data.traitItems.Volt, 2)
		assertEqual(data.traitItems.Greed, nil)
		assertEqual(data.traitItems.NotATrait, nil)
		assertEqual(data.rarityShards.Common, 0)
		assertEqual(data.rarityShards.Rare, 3)
		assertEqual(data.rarityShards.Godly, 0)
		local snapshot = PetItemMath.getTraitItemSnapshot(data, TraitConfig)
		assertEqual(#snapshot, 1)
		assertEqual(snapshot[1].traitId, "Volt")
		assertEqual(snapshot[1].count, 2)
		assertEqual(snapshot[1].displayName, "Volt")
	end

	return tests
end

return PetItemMathSpec

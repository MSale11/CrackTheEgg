local FusionMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function makePet(uid, petId, variant, tier, rarity, trait)
	return {
		uid = uid,
		petId = petId or "StarterPup",
		variant = variant or "Base",
		tier = tier or 1,
		rarity = rarity or "Common",
		trait = trait,
		acquiredAt = 1,
	}
end

local function makeData(pets, equipped)
	return {
		pets = pets,
		coins = 50,
		slots = {
			unlocked = 3,
			equipped = equipped or {},
		},
	}
end

function FusionMathSpec.run(FusionMath, GameConfig, EggTiers, TraitConfig)
	local tests = {}
	local function evaluate(data, uids, newUid)
		return FusionMath.evaluateFusion(data, uids, EggTiers, GameConfig, 100, newUid or "new-pet", TraitConfig)
	end
	local function findAutoFill(pets, config)
		return FusionMath.findAutoFillUids(pets, EggTiers, config or GameConfig, TraitConfig)
	end
	local function assertAutoFillAccepted(pets, uids, config)
		local equipped = {}
		for _, pet in ipairs(pets) do
			if pet.slotIndex then
				equipped[pet.slotIndex] = pet.uid
			end
		end
		local evaluation = FusionMath.evaluateFusion(
			makeData(pets, equipped),
			uids,
			EggTiers,
			config or GameConfig,
			100,
			"auto-fill-result",
			TraitConfig
		)
		assertEqual(evaluation.ok, true, evaluation.reason)
		return evaluation
	end

	function tests.baseToGoldUsesLowestRarityAndPreservesEquipment()
		local other = makePet("other", "EmberPup", "Diamond", 5, "Mythic")
		local data = makeData({
			makePet("c", "StarterPup", "Base", 1, "Common"),
			makePet("a", "StarterPup", "Base", 3, "Rare"),
			makePet("b", "StarterPup", "Base", 2, "Epic"),
			other,
		}, { [1] = "other" })
		local evaluation = evaluate(data, { "c", "a", "b" }, "result")
		assertEqual(evaluation.ok, true)
		assertEqual(evaluation.result.variant, "Gold")
		assertEqual(evaluation.result.tier, 3)
		assertEqual(evaluation.result.rarity, "Common")
		assertEqual(evaluation.result.petId, "StarterPup")
		assertEqual(evaluation.result.uid, "result")
		assertEqual(evaluation.result.acquiredAt, 100)
		assertEqual(evaluation.consumedUids[1], "a")
		assertEqual(evaluation.consumedUids[2], "b")
		assertEqual(evaluation.consumedUids[3], "c")
		assertEqual(FusionMath.applyFusion(data, evaluation), true)
		assertEqual(#data.pets, 2)
		assertEqual(data.coins, 50)
		assertEqual(data.slots.equipped[1], "other")
		assertEqual(data.slots.equipped[2], nil)
		assertEqual(data.pets[1], other)
		assertEqual(data.pets[2].uid, "result")
		assertEqual(data.pets[2].variant, "Gold")
		assertEqual(data.pets[2].trait, nil)
	end

	function tests.fullChainReachesRainbowAndThenRejectsFurtherFusion()
		local data = makeData({
			makePet("a", "Bunny", "Gold", 2, "Rare"),
			makePet("b", "Bunny", "Gold", 2, "Rare"),
			makePet("c", "Bunny", "Gold", 2, "Rare"),
		})
		local diamond = evaluate(data, { "a", "b", "c" }, "diamond-pet")
		assertEqual(diamond.ok, true)
		assertEqual(diamond.result.variant, "Diamond")
		assertEqual(FusionMath.applyFusion(data, diamond), true)
		data.pets[2] = makePet("d", "Bunny", "Diamond", 2, "Rare")
		data.pets[3] = makePet("e", "Bunny", "Diamond", 2, "Rare")
		local rainbow = evaluate(data, { "diamond-pet", "d", "e" }, "rainbow-pet")
		assertEqual(rainbow.ok, true)
		assertEqual(rainbow.result.variant, "Rainbow")
		assertEqual(FusionMath.applyFusion(data, rainbow), true)
		data.pets[2] = makePet("f", "Bunny", "Rainbow", 2, "Rare")
		data.pets[3] = makePet("g", "Bunny", "Rainbow", 2, "Rare")
		local maximum = evaluate(data, { "rainbow-pet", "f", "g" }, "next-pet")
		assertEqual(maximum.ok, false)
		assertEqual(maximum.reason, "MaxVariant")
	end

	function tests.snailDiamondIsMaximumForFusionAndAutoFill()
		local pets = {
			makePet("a", "Snail", "Diamond", 2, "Rare"),
			makePet("b", "Snail", "Diamond", 2, "Rare"),
			makePet("c", "Snail", "Diamond", 2, "Rare"),
		}
		local evaluation = evaluate(makeData(pets), { "a", "b", "c" }, "snail-rainbow")
		assertEqual(evaluation.ok, false)
		assertEqual(evaluation.reason, "MaxVariant")
		assertEqual(findAutoFill(pets), nil)
	end

	function tests.fusionRejectsMixedPetIdsAndVariants()
		local mixedIds = makeData({
			makePet("a", "StarterPup", "Base"),
			makePet("b", "StarterPup", "Base"),
			makePet("c", "EmberPup", "Base"),
		})
		local idResult = evaluate(mixedIds, { "a", "b", "c" })
		assertEqual(idResult.ok, false)
		assertEqual(idResult.reason, "MixedPets")
		local mixedVariants = makeData({
			makePet("a", "StarterPup", "Base"),
			makePet("b", "StarterPup", "Base"),
			makePet("c", "StarterPup", "Gold"),
		})
		local variantResult = evaluate(mixedVariants, { "a", "b", "c" })
		assertEqual(variantResult.ok, false)
		assertEqual(variantResult.reason, "MixedPets")
	end

	function tests.fusionRejectsEquippedPets()
		local data = makeData({
			makePet("a", "StarterPup", "Base"),
			makePet("b", "StarterPup", "Base"),
			makePet("c", "StarterPup", "Base"),
		}, { [2] = "c" })
		local evaluation = evaluate(data, { "a", "b", "c" })
		assertEqual(evaluation.ok, false)
		assertEqual(evaluation.reason, "PetEquipped")
		assertEqual(data.slots.equipped[2], "c")
		assertEqual(#data.pets, 3)
	end

	function tests.fusionRejectsInvalidCountsDuplicatesAndUnknownPets()
		local data = makeData({
			makePet("a", "StarterPup", "Base"),
			makePet("b", "StarterPup", "Base"),
			makePet("c", "StarterPup", "Base"),
		})
		local count = evaluate(data, { "a", "b" })
		assertEqual(count.reason, "InvalidCount")
		local empty = evaluate(data, {})
		assertEqual(empty.reason, "InvalidCount")
		local duplicate = evaluate(data, { "a", "a", "c" })
		assertEqual(duplicate.reason, "InvalidPetUids")
		local unknown = evaluate(data, { "a", "b", "missing" })
		assertEqual(unknown.reason, "UnknownPet")
		local invalidUid = evaluate(data, { "a", "b", 7 })
		assertEqual(invalidUid.reason, "InvalidPetUids")
		assertEqual(#data.pets, 3)
	end

	function tests.fusionRejectsInvalidRarityAndUidConflicts()
		local invalidRarity = makeData({
			makePet("a", "StarterPup", "Base", 1, "Common"),
			makePet("b", "StarterPup", "Base", 1, "Common"),
			makePet("c", "StarterPup", "Base", 1, "NotARealRarity"),
		})
		local rarityResult = evaluate(invalidRarity, { "a", "b", "c" })
		assertEqual(rarityResult.reason, "InvalidRarity")
		local conflict = evaluate(invalidRarity, { "a", "b", "c" }, "a")
		assertEqual(conflict.reason, "UidConflict")
		local invalidResult = FusionMath.evaluateFusion(invalidRarity, { "a", "b", "c" }, EggTiers, GameConfig, 100, "", TraitConfig)
		assertEqual(invalidResult.reason, "InvalidResult")
		local duplicateStored = makeData({
			makePet("a", "StarterPup", "Base"),
			makePet("b", "StarterPup", "Base"),
			makePet("a", "StarterPup", "Base"),
		})
		local duplicateResult = evaluate(duplicateStored, { "a", "b", "missing" })
		assertEqual(duplicateResult.reason, "DuplicatePetUid")
	end

	function tests.fusionInheritsSharedTrait()
		local data = makeData({
			makePet("a", "StarterPup", "Base", 1, "Common", "Volt"),
			makePet("b", "StarterPup", "Base", 2, "Rare", "Volt"),
			makePet("c", "StarterPup", "Base", 3, "Epic", "Volt"),
		})
		local evaluation = evaluate(data, { "a", "b", "c" }, "trait-result")
		assertEqual(evaluation.ok, true)
		assertEqual(evaluation.result.trait, "Volt")
		assertEqual(FusionMath.applyFusion(data, evaluation), true)
		assertEqual(data.pets[1].trait, "Volt")
	end

	function tests.fusionAllowsMixedTraitsButOnlyInheritsUnanimousTrait()
		local mixed = makeData({
			makePet("a", "StarterPup", "Base", 1, "Rare", "Volt"),
			makePet("b", "StarterPup", "Base", 1, "Epic", "Volt"),
			makePet("c", "StarterPup", "Base", 1, "Legendary", "Greed"),
		})
		local mixedResult = evaluate(mixed, { "a", "b", "c" })
		assertEqual(mixedResult.ok, true)
		assertEqual(mixedResult.result.trait, nil)
		assertEqual(mixedResult.result.rarity, "Rare")
		local mixedEmpty = makeData({
			makePet("a", "StarterPup", "Base"),
			makePet("b", "StarterPup", "Base"),
			makePet("c", "StarterPup", "Base", 1, "Common", "Volt"),
		})
		local emptyResult = evaluate(mixedEmpty, { "a", "b", "c" })
		assertEqual(emptyResult.ok, true)
		assertEqual(emptyResult.result.trait, nil)
		local invalid = makeData({
			makePet("a", "StarterPup", "Base", 1, "Common", "NotATrait"),
			makePet("b", "StarterPup", "Base", 1, "Common", "NotATrait"),
			makePet("c", "StarterPup", "Base", 1, "Common", "NotATrait"),
		})
		local invalidResult = evaluate(invalid, { "a", "b", "c" })
		assertEqual(invalidResult.ok, false)
		assertEqual(invalidResult.reason, "InvalidTrait")
	end

	function tests.autoFillFindsFirstCompleteGroupInInventoryOrder()
		local pets = {
			makePet("a", "StarterPup", "Base"),
			makePet("x", "EmberPup", "Base"),
			makePet("b", "StarterPup", "Base"),
			makePet("y", "EmberPup", "Base"),
			makePet("c", "StarterPup", "Base"),
			makePet("z", "EmberPup", "Base"),
		}
		local uids = findAutoFill(pets)
		assertEqual(#uids, 3)
		assertEqual(uids[1], "a")
		assertEqual(uids[2], "b")
		assertEqual(uids[3], "c")
		assertAutoFillAccepted(pets, uids)
	end

	function tests.autoFillSkipsEquippedAndFindsGoldToDiamond()
		local equippedBase = makePet("a", "StarterPup", "Base")
		equippedBase.slotIndex = 1
		local pets = {
			equippedBase,
			makePet("b", "StarterPup", "Base"),
			makePet("c", "StarterPup", "Base"),
			makePet("x", "EmberPup", "Gold", 2, "Rare", "Volt"),
			makePet("y", "EmberPup", "Gold", 3, "Epic", "Volt"),
			makePet("z", "EmberPup", "Gold", 4, "Legendary", "Volt"),
			makePet("v1", "FrostPup", "Diamond"),
			makePet("v2", "FrostPup", "Diamond"),
			makePet("v3", "FrostPup", "Diamond"),
		}
		local uids = findAutoFill(pets)
		assertEqual(#uids, 3)
		assertEqual(uids[1], "x")
		assertEqual(uids[2], "y")
		assertEqual(uids[3], "z")
		local evaluation = assertAutoFillAccepted(pets, uids)
		assertEqual(evaluation.result.variant, "Diamond")
		assertEqual(evaluation.result.trait, "Volt")
	end

	function tests.autoFillAllowsMixedTraitsButRejectsOtherMismatches()
		local mixedTraits = {
			makePet("a", "StarterPup", "Base", 1, "Common", "Volt"),
			makePet("b", "StarterPup", "Base", 1, "Common", "Volt"),
			makePet("c", "StarterPup", "Base", 1, "Common", "Greed"),
		}
		local mixedUids = findAutoFill(mixedTraits)
		assertEqual(#mixedUids, 3)
		local mixedEvaluation = assertAutoFillAccepted(mixedTraits, mixedUids)
		assertEqual(mixedEvaluation.result.trait, nil)
		local mixedVariants = {
			makePet("a", "EmberPup", "Base"),
			makePet("b", "EmberPup", "Base"),
			makePet("c", "EmberPup", "Gold"),
		}
		assertEqual(findAutoFill(mixedVariants), nil)
		local equipped = makePet("d", "FrostPup", "Base")
		equipped.slotIndex = 2
		assertEqual(findAutoFill({ equipped, makePet("e", "FrostPup", "Base"), makePet("f", "FrostPup", "Base") }), nil)
	end

	function tests.autoFillRejectsInvalidCatalogDataAndDuplicateUids()
		local invalid = {
			makePet("a", "UnknownPet", "Base"),
			makePet("b", "UnknownPet", "Base"),
			makePet("c", "UnknownPet", "Base"),
			makePet("d", "StarterPup", "Base", 1, "NotARealRarity"),
			makePet("e", "StarterPup", "Base", 1, "NotARealRarity"),
			makePet("f", "StarterPup", "Base", 1, "NotARealRarity"),
			makePet("g", "EmberPup", "Base", 1, "Common", "NotATrait"),
			makePet("h", "EmberPup", "Base", 1, "Common", "NotATrait"),
			makePet("i", "EmberPup", "Base", 1, "Common", "NotATrait"),
		}
		assertEqual(findAutoFill(invalid), nil)
		local duplicate = {
			makePet("a", "StarterPup", "Base"),
			makePet("b", "StarterPup", "Base"),
			makePet("c", "StarterPup", "Base"),
			makePet("a", "EmberPup", "Base"),
		}
		assertEqual(findAutoFill(duplicate), nil)
		assertEqual(findAutoFill(nil), nil)
	end

	function tests.autoFillUsesConfiguredCountAndLeavesExtraPets()
		local config = table.clone(GameConfig)
		config.Hatch = table.clone(GameConfig.Hatch)
		config.Hatch.Fusion = table.clone(GameConfig.Hatch.Fusion)
		config.Hatch.Fusion.BaseToGoldCount = 2
		local pets = {
			makePet("a", "StarterPup", "Base"),
			makePet("b", "StarterPup", "Base"),
			makePet("c", "StarterPup", "Base"),
		}
		local uids = findAutoFill(pets, config)
		assertEqual(#uids, 2)
		assertEqual(uids[1], "a")
		assertEqual(uids[2], "b")
		assertAutoFillAccepted(pets, uids, config)
		assertEqual(pets[3].uid, "c")
	end

	return tests
end

return FusionMathSpec

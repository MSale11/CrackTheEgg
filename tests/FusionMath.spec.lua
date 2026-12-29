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
		variant = variant or "Normal",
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

	function tests.normalToShinyUsesBestInputStatsAndPreservesEquipment()
		local other = makePet("other", "EmberPup", "Void", 5, "Mythic")
		local data = makeData({
			makePet("c", "StarterPup", "Normal", 1, "Common"),
			makePet("a", "StarterPup", "Normal", 3, "Rare"),
			makePet("b", "StarterPup", "Normal", 2, "Epic"),
			other,
		}, { [1] = "other" })
		local evaluation = evaluate(data, { "c", "a", "b" }, "result")
		assertEqual(evaluation.ok, true)
		assertEqual(evaluation.result.variant, "Shiny")
		assertEqual(evaluation.result.tier, 3)
		assertEqual(evaluation.result.rarity, "Epic")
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
		assertEqual(data.pets[2].variant, "Shiny")
		assertEqual(data.pets[2].trait, nil)
	end

	function tests.shinyToVoidRejectsFurtherFusion()
		local data = makeData({
			makePet("a", "EmberPup", "Shiny", 2, "Rare"),
			makePet("b", "EmberPup", "Shiny", 2, "Rare"),
			makePet("c", "EmberPup", "Shiny", 2, "Rare"),
		})
		local evaluation = evaluate(data, { "a", "b", "c" }, "void-pet")
		assertEqual(evaluation.ok, true)
		assertEqual(evaluation.result.variant, "Void")
		assertEqual(FusionMath.applyFusion(data, evaluation), true)
		data.pets[2] = makePet("d", "EmberPup", "Void", 2, "Rare")
		data.pets[3] = makePet("e", "EmberPup", "Void", 2, "Rare")
		local maximum = evaluate(data, { "void-pet", "d", "e" }, "next-pet")
		assertEqual(maximum.ok, false)
		assertEqual(maximum.reason, "MaxVariant")
	end

	function tests.fusionRejectsMixedPetIdsAndVariants()
		local mixedIds = makeData({
			makePet("a", "StarterPup", "Normal"),
			makePet("b", "StarterPup", "Normal"),
			makePet("c", "EmberPup", "Normal"),
		})
		local idResult = evaluate(mixedIds, { "a", "b", "c" })
		assertEqual(idResult.ok, false)
		assertEqual(idResult.reason, "MixedPets")
		local mixedVariants = makeData({
			makePet("a", "StarterPup", "Normal"),
			makePet("b", "StarterPup", "Normal"),
			makePet("c", "StarterPup", "Shiny"),
		})
		local variantResult = evaluate(mixedVariants, { "a", "b", "c" })
		assertEqual(variantResult.ok, false)
		assertEqual(variantResult.reason, "MixedPets")
	end

	function tests.fusionRejectsEquippedPets()
		local data = makeData({
			makePet("a", "StarterPup", "Normal"),
			makePet("b", "StarterPup", "Normal"),
			makePet("c", "StarterPup", "Normal"),
		}, { [2] = "c" })
		local evaluation = evaluate(data, { "a", "b", "c" })
		assertEqual(evaluation.ok, false)
		assertEqual(evaluation.reason, "PetEquipped")
		assertEqual(data.slots.equipped[2], "c")
		assertEqual(#data.pets, 3)
	end

	function tests.fusionRejectsInvalidCountsDuplicatesAndUnknownPets()
		local data = makeData({
			makePet("a", "StarterPup", "Normal"),
			makePet("b", "StarterPup", "Normal"),
			makePet("c", "StarterPup", "Normal"),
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
			makePet("a", "StarterPup", "Normal", 1, "Common"),
			makePet("b", "StarterPup", "Normal", 1, "Common"),
			makePet("c", "StarterPup", "Normal", 1, "NotARealRarity"),
		})
		local rarityResult = evaluate(invalidRarity, { "a", "b", "c" })
		assertEqual(rarityResult.reason, "InvalidRarity")
		local conflict = evaluate(invalidRarity, { "a", "b", "c" }, "a")
		assertEqual(conflict.reason, "UidConflict")
		local invalidResult = FusionMath.evaluateFusion(invalidRarity, { "a", "b", "c" }, EggTiers, GameConfig, 100, "", TraitConfig)
		assertEqual(invalidResult.reason, "InvalidResult")
		local duplicateStored = makeData({
			makePet("a", "StarterPup", "Normal"),
			makePet("b", "StarterPup", "Normal"),
			makePet("a", "StarterPup", "Normal"),
		})
		local duplicateResult = evaluate(duplicateStored, { "a", "b", "missing" })
		assertEqual(duplicateResult.reason, "DuplicatePetUid")
	end

	function tests.fusionInheritsSharedTrait()
		local data = makeData({
			makePet("a", "StarterPup", "Normal", 1, "Common", "Volt"),
			makePet("b", "StarterPup", "Normal", 2, "Rare", "Volt"),
			makePet("c", "StarterPup", "Normal", 3, "Epic", "Volt"),
		})
		local evaluation = evaluate(data, { "a", "b", "c" }, "trait-result")
		assertEqual(evaluation.ok, true)
		assertEqual(evaluation.result.trait, "Volt")
		assertEqual(FusionMath.applyFusion(data, evaluation), true)
		assertEqual(data.pets[1].trait, "Volt")
	end

	function tests.fusionRejectsMixedAndInvalidTraits()
		local mixed = makeData({
			makePet("a", "StarterPup", "Normal", 1, "Common", "Volt"),
			makePet("b", "StarterPup", "Normal", 1, "Common", "Volt"),
			makePet("c", "StarterPup", "Normal", 1, "Common", "Greed"),
		})
		local mixedResult = evaluate(mixed, { "a", "b", "c" })
		assertEqual(mixedResult.ok, false)
		assertEqual(mixedResult.reason, "MixedTraits")
		local mixedEmpty = makeData({
			makePet("a", "StarterPup", "Normal"),
			makePet("b", "StarterPup", "Normal"),
			makePet("c", "StarterPup", "Normal", 1, "Common", "Volt"),
		})
		assertEqual(evaluate(mixedEmpty, { "a", "b", "c" }).reason, "MixedTraits")
		local invalid = makeData({
			makePet("a", "StarterPup", "Normal", 1, "Common", "NotATrait"),
			makePet("b", "StarterPup", "Normal", 1, "Common", "NotATrait"),
			makePet("c", "StarterPup", "Normal", 1, "Common", "NotATrait"),
		})
		local invalidResult = evaluate(invalid, { "a", "b", "c" })
		assertEqual(invalidResult.ok, false)
		assertEqual(invalidResult.reason, "InvalidTrait")
	end

	function tests.autoFillFindsFirstCompleteGroupInInventoryOrder()
		local pets = {
			makePet("a", "StarterPup", "Normal"),
			makePet("x", "EmberPup", "Normal"),
			makePet("b", "StarterPup", "Normal"),
			makePet("y", "EmberPup", "Normal"),
			makePet("c", "StarterPup", "Normal"),
			makePet("z", "EmberPup", "Normal"),
		}
		local uids = findAutoFill(pets)
		assertEqual(#uids, 3)
		assertEqual(uids[1], "a")
		assertEqual(uids[2], "b")
		assertEqual(uids[3], "c")
		assertAutoFillAccepted(pets, uids)
	end

	function tests.autoFillSkipsEquippedAndFindsShinyToVoid()
		local equippedNormal = makePet("a", "StarterPup", "Normal")
		equippedNormal.slotIndex = 1
		local pets = {
			equippedNormal,
			makePet("b", "StarterPup", "Normal"),
			makePet("c", "StarterPup", "Normal"),
			makePet("x", "EmberPup", "Shiny", 2, "Rare", "Volt"),
			makePet("y", "EmberPup", "Shiny", 3, "Epic", "Volt"),
			makePet("z", "EmberPup", "Shiny", 4, "Legendary", "Volt"),
			makePet("v1", "FrostPup", "Void"),
			makePet("v2", "FrostPup", "Void"),
			makePet("v3", "FrostPup", "Void"),
		}
		local uids = findAutoFill(pets)
		assertEqual(#uids, 3)
		assertEqual(uids[1], "x")
		assertEqual(uids[2], "y")
		assertEqual(uids[3], "z")
		local evaluation = assertAutoFillAccepted(pets, uids)
		assertEqual(evaluation.result.variant, "Void")
		assertEqual(evaluation.result.trait, "Volt")
	end

	function tests.autoFillReturnsNilWithoutCompatibleGroup()
		local mixedTraits = {
			makePet("a", "StarterPup", "Normal", 1, "Common", "Volt"),
			makePet("b", "StarterPup", "Normal", 1, "Common", "Volt"),
			makePet("c", "StarterPup", "Normal", 1, "Common", "Greed"),
		}
		assertEqual(findAutoFill(mixedTraits), nil)
		local mixedVariants = {
			makePet("a", "EmberPup", "Normal"),
			makePet("b", "EmberPup", "Normal"),
			makePet("c", "EmberPup", "Shiny"),
		}
		assertEqual(findAutoFill(mixedVariants), nil)
		local equipped = makePet("d", "FrostPup", "Normal")
		equipped.slotIndex = 2
		assertEqual(findAutoFill({ equipped, makePet("e", "FrostPup", "Normal"), makePet("f", "FrostPup", "Normal") }), nil)
	end

	function tests.autoFillRejectsInvalidCatalogDataAndDuplicateUids()
		local invalid = {
			makePet("a", "UnknownPet", "Normal"),
			makePet("b", "UnknownPet", "Normal"),
			makePet("c", "UnknownPet", "Normal"),
			makePet("d", "StarterPup", "Normal", 1, "NotARealRarity"),
			makePet("e", "StarterPup", "Normal", 1, "NotARealRarity"),
			makePet("f", "StarterPup", "Normal", 1, "NotARealRarity"),
			makePet("g", "EmberPup", "Normal", 1, "Common", "NotATrait"),
			makePet("h", "EmberPup", "Normal", 1, "Common", "NotATrait"),
			makePet("i", "EmberPup", "Normal", 1, "Common", "NotATrait"),
		}
		assertEqual(findAutoFill(invalid), nil)
		local duplicate = {
			makePet("a", "StarterPup", "Normal"),
			makePet("b", "StarterPup", "Normal"),
			makePet("c", "StarterPup", "Normal"),
			makePet("a", "EmberPup", "Normal"),
		}
		assertEqual(findAutoFill(duplicate), nil)
		assertEqual(findAutoFill(nil), nil)
	end

	function tests.autoFillUsesConfiguredCountAndLeavesExtraPets()
		local config = table.clone(GameConfig)
		config.Hatch = table.clone(GameConfig.Hatch)
		config.Hatch.Fusion = table.clone(GameConfig.Hatch.Fusion)
		config.Hatch.Fusion.NormalToShinyCount = 2
		local pets = {
			makePet("a", "StarterPup", "Normal"),
			makePet("b", "StarterPup", "Normal"),
			makePet("c", "StarterPup", "Normal"),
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

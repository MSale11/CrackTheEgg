local PetCombatMathSpec = {}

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

function PetCombatMathSpec.run(PetCombatMath, GameConfig, EggTiers, BossMath)
	local tests = {}

	function tests.commonBaseUsesBaseDPS()
		local stats = PetCombatMath.calculateStats(
			{ tier = 1, rarity = "Common", variant = "Base" },
			EggTiers.Pets.StarterPup,
			GameConfig
		)
		assertNear(stats.DPS, 2)
		assertNear(stats.DamagePerProjectile, 2)
		assertNear(stats.AttackInterval, 1)
	end

	function tests.tierRarityAndVariantMultiplyDPS()
		local stats = PetCombatMath.calculateStats(
			{ tier = 3, rarity = "Rare", variant = "Gold" },
			EggTiers.Pets.EmberPup,
			GameConfig
		)
		assertNear(stats.TierMultiplier, 1.3)
		assertNear(stats.RarityMultiplier, 1.15)
		assertNear(stats.VariantMultiplier, 1.6)
		assertNear(stats.DPS, 7.176)
		assertNear(stats.DamagePerProjectile, 6.4584)
	end

	function tests.diamondGodlyScalesDamageAndProjectileSize()
		local stats = PetCombatMath.calculateStats(
			{ tier = 5, rarity = "Godly", variant = "Diamond" },
			EggTiers.Pets.ColossusWhelp,
			GameConfig
		)
		assertNear(stats.DPS, 560)
		assertNear(stats.DamagePerProjectile, 560)
		assertNear(stats.ProjectileSize, 0.35 + math.sqrt(560) * 0.025)
		assert(stats.ProjectileSize < GameConfig.PetCombat.MaxProjectileSize)
	end

	function tests.rainbowUsesFiveTimesVariantMultiplierWithoutChangingRarity()
		local stats = PetCombatMath.calculateStats(
			{ tier = 1, rarity = "Common", variant = "Rainbow" },
			EggTiers.Pets.Bunny,
			GameConfig
		)
		assertNear(stats.VariantMultiplier, 5)
		assertNear(stats.RarityMultiplier, 1)
		assertNear(stats.DPS, EggTiers.Pets.Bunny.BaseDPS * 5)
	end

	function tests.tierEightUsesConfiguredMaximum()
		local definition = EggTiers.Pets.Triceratops
		local stats = PetCombatMath.calculateStats(
			{ tier = 8, rarity = "Common", variant = "Base" },
			definition,
			GameConfig
		)
		assertNear(stats.TierMultiplier, 2.05)
		assertNear(stats.DPS, 180.4)
		assertNear(stats.DamagePerProjectile, 243.54)
		local above = PetCombatMath.calculateStats(
			{ tier = 99, rarity = "Common", variant = "Base" },
			definition,
			GameConfig
		)
		assertNear(above.DPS, stats.DPS)
	end

	function tests.unknownMultipliersFallBackToOne()
		local stats = PetCombatMath.calculateStats(
			{ tier = 1, rarity = "Unknown", variant = "Unknown" },
			EggTiers.Pets.StarterPup,
			GameConfig
		)
		assertNear(stats.DPS, 2)
		assertEqual(PetCombatMath.calculateStats(nil, EggTiers.Pets.StarterPup, GameConfig), nil)
	end

	function tests.slotNormalizationRejectsInvalidValues()
		assertEqual(PetCombatMath.normalizeSlotIndex("2", 10), 2)
		assertEqual(PetCombatMath.normalizeSlotIndex(1.5, 10), nil)
		assertEqual(PetCombatMath.normalizeSlotIndex(0, 10), nil)
		assertEqual(PetCombatMath.normalizeSlotIndex(11, 10), nil)
	end

	function tests.slotUnlockTextMatchesImplementedRequirements()
		assertEqual(PetCombatMath.getSlotUnlockText(1, GameConfig), "Erster Hatch")
		assertEqual(PetCombatMath.getSlotUnlockText(2, GameConfig), "250 Coins")
		assertEqual(PetCombatMath.getSlotUnlockText(3, GameConfig), "750 Coins")
		assertEqual(PetCombatMath.getSlotUnlockText(4, GameConfig), "10 Hatches oder Rebirth 1")
		assertEqual(PetCombatMath.getSlotUnlockText(5, GameConfig), "35 Hatches oder Rebirth 1")
		assertEqual(PetCombatMath.getSlotUnlockText(6, GameConfig), "75 Hatches oder Rebirth 1")
		assertEqual(PetCombatMath.getSlotUnlockText(7, GameConfig), "Rebirth 2")
		assertEqual(PetCombatMath.getSlotUnlockText(8, GameConfig), "Rebirth 2")
		assertEqual(PetCombatMath.getSlotUnlockText(9, GameConfig), "Rebirth 4")
		assertEqual(PetCombatMath.getSlotUnlockText(10, GameConfig), "Rebirth 6")
		assertEqual(PetCombatMath.getSlotUnlockText(11, GameConfig), "Ungültiger Slot")
	end

	function tests.slotUnlockEvaluationChecksSequenceAndCoins()
		local data = {
			coins = 250,
			totalHatches = 0,
			rebirths = 0,
			slots = { unlocked = 1 },
		}
		local unlock = PetCombatMath.evaluateSlotUnlock(data, 2, GameConfig)
		assertEqual(unlock.ok, true)
		assertEqual(unlock.slotIndex, 2)
		assertEqual(unlock.cost, 250)
		assertEqual(PetCombatMath.evaluateSlotUnlock(data, 3, GameConfig).reason, "InvalidSlot")
		data.coins = 249
		assertEqual(PetCombatMath.evaluateSlotUnlock(data, 2, GameConfig).reason, "NotEnoughCoins")
		data.slots.unlocked = 2
		data.coins = 750
		local unlockThree = PetCombatMath.evaluateSlotUnlock(data, 3, GameConfig)
		assertEqual(unlockThree.ok, true)
		assertEqual(unlockThree.cost, 750)
		data.coins = 749
		assertEqual(PetCombatMath.evaluateSlotUnlock(data, 3, GameConfig).reason, "NotEnoughCoins")
		data.slots.unlocked = 0
		assertEqual(PetCombatMath.evaluateSlotUnlock(data, 2, GameConfig).reason, "InvalidSlot")
	end

	function tests.slotUnlockEvaluationChecksProgressRequirements()
		local data = {
			coins = 0,
			totalHatches = 9,
			rebirths = 0,
			slots = { unlocked = 3 },
		}
		local milestone = PetCombatMath.evaluateSlotUnlock(data, 4, GameConfig)
		assertEqual(milestone.reason, "MilestoneRequired")
		assertEqual(milestone.required, 10)
		data.totalHatches = 10
		assertEqual(PetCombatMath.evaluateSlotUnlock(data, 4, GameConfig).ok, true)
		data.slots.unlocked = 6
		data.rebirths = 1
		local rebirth = PetCombatMath.evaluateSlotUnlock(data, 7, GameConfig)
		assertEqual(rebirth.reason, "RebirthRequired")
		assertEqual(rebirth.required, 2)
		data.rebirths = 2
		assertEqual(PetCombatMath.evaluateSlotUnlock(data, 7, GameConfig).ok, true)
	end

	function tests.equippedPetCountHonorsUnlocksAndUniqueUid()
		local data = {
			pets = { { uid = "a" }, { uid = "b" }, { uid = "c" } },
			slots = {
				unlocked = 3,
				equipped = { [1] = "a", [2] = "b", [3] = "a", [4] = "c", [5] = "missing" },
			},
		}
		assertEqual(PetCombatMath.countEquippedPets(data, 10), 2)
		data.slots.unlocked = 4
		assertEqual(PetCombatMath.countEquippedPets(data, 10), 3)
	end

	function tests.equippedCheckNormalizesSlotKeys()
		local data = { slots = { equipped = { ["2"] = "a" } } }
		assertEqual(PetCombatMath.isPetEquipped(data, 2, "a", 10), true)
		assertEqual(PetCombatMath.isPetEquipped(data, 1, "a", 10), false)
		assertEqual(PetCombatMath.isPetEquipped(data, 2, "b", 10), false)
	end

	function tests.normalizeEquipmentCleansPersistentSlotData()
		local data = {
			pets = { { uid = "a" }, { uid = "b" } },
			slots = {
				unlocked = "4",
				equipped = { ["1"] = "a", [2] = "a", [3] = "missing", [4] = "b", [5] = "b" },
			},
		}
		PetCombatMath.normalizeEquipment(data, 10)
		assertEqual(data.slots.unlocked, 4)
		assertEqual(data.slots.equipped[1], "a")
		assertEqual(data.slots.equipped[2], nil)
		assertEqual(data.slots.equipped[3], nil)
		assertEqual(data.slots.equipped[4], "b")
		assertEqual(data.slots.equipped[5], nil)
	end

	function tests.autoEquipRankingUsesCurrentElementBonus()
		local data = {
			pets = {
				{ uid = "frost", petId = "FrostPup", tier = 1, rarity = "Common", variant = "Base" },
				{ uid = "ember", petId = "EmberPup", tier = 1, rarity = "Common", variant = "Base" },
				{ uid = "volt", petId = "VoltPup", tier = 1, rarity = "Common", variant = "Base" },
			},
			slots = { unlocked = 2 },
		}
		local equipped, ranked, unlocked = PetCombatMath.buildBestEquipment(data, EggTiers.Pets, GameConfig, "Cryo", BossMath.elementMultiplier)
		assertEqual(unlocked, 2)
		assertEqual(#ranked, 3)
		assertEqual(ranked[1].uid, "ember")
		assertNear(ranked[1].targetDPS, 4.05)
		assertNear(ranked[1].elementMultiplier, 1.35)
		assertEqual(equipped[1], "ember")
		assertEqual(equipped[2], "frost")
		assertEqual(equipped[3], nil)
		local voltEquipped, voltRanked = PetCombatMath.buildBestEquipment(data, EggTiers.Pets, GameConfig, "Volt", BossMath.elementMultiplier)
		assertEqual(voltRanked[1].uid, "frost")
		assertNear(voltRanked[1].targetDPS, 4.05)
		assertEqual(voltEquipped[1], "frost")
		assertEqual(voltEquipped[2], "ember")
	end

	function tests.autoEquipRankingFiltersDuplicatesAndBreaksTies()
		local data = {
			pets = {
				{ uid = "b", petId = "StarterPup", tier = 1, rarity = "Common", variant = "Base" },
				{ uid = "a", petId = "StarterPup", tier = 1, rarity = "Common", variant = "Base" },
				{ uid = "shiny", petId = "StarterPup", tier = 1, rarity = "Common", variant = "Gold" },
				{ uid = "a", petId = "ColossusWhelp", tier = 5, rarity = "Godly", variant = "Diamond" },
				{ uid = "unknown", petId = "MissingPet", tier = 1, rarity = "Common", variant = "Base" },
			},
			slots = { unlocked = 2 },
		}
		local equipped, ranked = PetCombatMath.buildBestEquipment(data, EggTiers.Pets, GameConfig, "Neutral", BossMath.elementMultiplier)
		assertEqual(#ranked, 3)
		assertEqual(ranked[1].uid, "shiny")
		assertNear(ranked[1].targetDPS, 3.2)
		assertEqual(ranked[2].uid, "a")
		assertEqual(ranked[3].uid, "b")
		assertEqual(equipped[1], "shiny")
		assertEqual(equipped[2], "a")
		assertEqual(equipped[3], nil)
	end

	function tests.autoEquipEquipmentHonorsUnlocksAndEmptyInventory()
		local data = {
			pets = {
				{ uid = "one", petId = "StarterPup", tier = 1, rarity = "Common", variant = "Base" },
			},
			slots = { unlocked = 0 },
		}
		local equipped, ranked, unlocked = PetCombatMath.buildBestEquipment(data, EggTiers.Pets, GameConfig, "Neutral", BossMath.elementMultiplier)
		assertEqual(unlocked, 0)
		assertEqual(#ranked, 1)
		assertEqual(equipped[1], nil)
		data.slots.unlocked = 10
		equipped = PetCombatMath.buildBestEquipment(data, EggTiers.Pets, GameConfig, "Neutral", BossMath.elementMultiplier)
		assertEqual(equipped[1], "one")
		assertEqual(equipped[2], nil)
		data.pets = {}
		equipped, ranked = PetCombatMath.buildBestEquipment(data, EggTiers.Pets, GameConfig, "Neutral", BossMath.elementMultiplier)
		assertEqual(#ranked, 0)
		assertEqual(equipped[1], nil)
	end

	function tests.slotUnlockEvaluationAcceptsRebirthAlternative()
		local data = { slots = { unlocked = 3 }, totalHatches = 0, rebirths = 1 }
		assertEqual(PetCombatMath.evaluateSlotUnlock(data, 4, GameConfig).ok, true)
		data.rebirths = 0
		data.totalHatches = 9
		local locked = PetCombatMath.evaluateSlotUnlock(data, 4, GameConfig)
		assertEqual(locked.ok, false)
		assertEqual(locked.reason, "MilestoneRequired")
		assertEqual(locked.required, 10)
		assertEqual(locked.rebirthRequired, 1)
		data.totalHatches = 10
		assertEqual(PetCombatMath.evaluateSlotUnlock(data, 4, GameConfig).ok, true)
	end

	return tests
end

return PetCombatMathSpec

local TraitMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertNear(actual, expected, tolerance)
	if math.abs(actual - expected) > (tolerance or 0.0001) then
		error(string.format("Values differ: expected %.4f, got %.4f", expected, actual), 2)
	end
end

function TraitMathSpec.run(TraitMath, TraitConfig, PetCombatMath, GameConfig, EggTiers)
	local tests = {}

	function tests.hatchRollUsesTenPercentAndUniformOrder()
		assertEqual(TraitConfig.rollTrait(0.09, 1), "Splitter")
		assertEqual(TraitConfig.rollTrait(0.09, 5), "Overclock")
		assertEqual(TraitConfig.rollTrait(0.10, 1), nil)
		assertEqual(TraitConfig.rollTrait(1, 1), nil)
		assertEqual(TraitConfig.rollTrait(-0.1, 1), nil)
		assertEqual(TraitConfig.rollTrait(math.sqrt(-1), 1), nil)
		assertEqual(TraitConfig.rollTrait(0.05, 0), nil)
		assertEqual(TraitConfig.rollTrait(0.05, 6), nil)
		assertEqual(TraitConfig.rollTrait(0.05, 1.5), nil)
		for index, traitId in ipairs(TraitConfig.Order) do
			assertEqual(TraitConfig.rollTrait(0, index), traitId)
			assertEqual(TraitConfig.isValidTrait(traitId), true)
		end
		assertEqual(TraitConfig.isValidTrait(nil), true)
		assertEqual(TraitConfig.isValidTrait("NotATrait"), false)
	end

	function tests.overclockBoostsTempoWithoutChangingProjectileDamage()
		local definition = EggTiers.Pets.StarterPup
		local normal = PetCombatMath.calculateStats({ tier = 1, rarity = "Common", variant = "Normal" }, definition, GameConfig, TraitConfig)
		local overclocked = PetCombatMath.calculateStats({ tier = 1, rarity = "Common", variant = "Normal", trait = "Overclock" }, definition, GameConfig, TraitConfig)
		local greed = PetCombatMath.calculateStats({ tier = 1, rarity = "Common", variant = "Normal", trait = "Greed" }, definition, GameConfig, TraitConfig)
		assertNear(normal.DPS, 2)
		assertNear(normal.AttackInterval, 1)
		assertNear(overclocked.DPS, 2.5)
		assertNear(overclocked.AttackInterval, 0.8)
		assertNear(overclocked.DamagePerProjectile, normal.DamagePerProjectile)
		assertNear(overclocked.TempoMultiplier, 1.25)
		assertNear(greed.DPS, normal.DPS)
		assertNear(greed.AttackInterval, normal.AttackInterval)
	end

	function tests.equippedTraitsHonorUnlocksDuplicatesAndCaps()
		local data = {
			pets = {
				{ uid = "a", petId = "StarterPup", trait = "Shatter" },
				{ uid = "b", petId = "StarterPup", trait = "Shatter" },
				{ uid = "c", petId = "StarterPup", trait = "Greed" },
			},
			slots = {
				unlocked = 2,
				equipped = { [1] = "a", [2] = "a", [3] = "b", [4] = "missing" },
			},
		}
		assertEqual(PetCombatMath.countEquippedTraits(data, "Shatter", 4), 1)
		assertEqual(PetCombatMath.hasEquippedTrait(data, "Greed", 4), false)
		data.slots.equipped[2] = "c"
		assertEqual(PetCombatMath.hasEquippedTrait(data, "Greed", 4), true)
		data.slots.unlocked = 3
		assertEqual(PetCombatMath.countEquippedTraits(data, "Shatter", 4), 2)
		assertNear(TraitMath.getShatterMultiplier(0, TraitConfig), 1)
		assertNear(TraitMath.getShatterMultiplier(1, TraitConfig), 1.12)
		assertNear(TraitMath.getShatterMultiplier(2, TraitConfig), 1.24)
		assertNear(TraitMath.getShatterMultiplier(3, TraitConfig), 1.24)
		assertNear(TraitMath.getCoinMultiplier(true, TraitConfig), 1.2)
		assertNear(TraitMath.getCoinMultiplier(false, TraitConfig), 1)
	end

	function tests.splitterUsesFallbackOrAllSecondaryTargetsInRadius()
		local primary = { id = "boss", distance = 0 }
		local near = { id = "near", distance = 3 }
		local nearer = { id = "nearer", distance = 2 }
		local far = { id = "far", distance = 5 }
		local fallback = TraitMath.getBonusTargets("Splitter", "boss", { primary }, TraitConfig)
		assertEqual(#fallback, 1)
		assertEqual(fallback[1].target, primary)
		assertEqual(fallback[1].fallback, true)
		assertNear(fallback[1].multiplier, 0.5)
		local outOfRange = TraitMath.getBonusTargets("Splitter", "boss", { primary, far }, TraitConfig)
		assertEqual(outOfRange[1].target, primary)
		assertEqual(outOfRange[1].fallback, true)
		local splash = TraitMath.getBonusTargets("Splitter", "boss", { primary, near, nearer, far }, TraitConfig)
		assertEqual(#splash, 2)
		assertEqual(splash[1].target, nearer)
		assertEqual(splash[2].target, near)
		assertEqual(splash[1].fallback, false)
		assertNear(splash[1].multiplier, 0.5)
	end

	function tests.voltSelectsOneNearestTargetOrPrimaryFallback()
		local primary = { id = "boss", distance = 0 }
		local near = { id = "near", distance = 3 }
		local farther = { id = "farther", distance = 7 }
		local outOfRange = { id = "out", distance = 9 }
		local chain = TraitMath.getBonusTargets("Volt", "boss", { primary, farther, near, outOfRange }, TraitConfig)
		assertEqual(#chain, 1)
		assertEqual(chain[1].target, near)
		assertEqual(chain[1].fallback, false)
		assertNear(chain[1].multiplier, 0.6)
		local fallback = TraitMath.getBonusTargets("Volt", "boss", { primary, outOfRange }, TraitConfig)
		assertEqual(fallback[1].target, primary)
		assertEqual(fallback[1].fallback, true)
		assertNear(fallback[1].multiplier, 0.6)
		assertEqual(#TraitMath.getBonusTargets("Greed", "boss", { primary }, TraitConfig), 0)
		assertEqual(#TraitMath.getBonusTargets("Volt", "missing", { primary }, TraitConfig), 0)
	end

	function tests.overclockDpsParticipatesInAutoEquipRanking()
		local data = {
			pets = {
				{ uid = "a", petId = "EmberPup", tier = 1, rarity = "Common", variant = "Normal" },
				{ uid = "b", petId = "VoltPup", tier = 1, rarity = "Common", variant = "Normal", trait = "Overclock" },
			},
		}
		local ranked = PetCombatMath.rankPetsForTarget(data, EggTiers.Pets, GameConfig, "Neutral", function()
			return 1
		end, TraitConfig)
		assertEqual(ranked[1].uid, "b")
		assertNear(ranked[1].targetDPS, 3.75)
		assertNear(ranked[2].targetDPS, 3)
	end

	return tests
end

return TraitMathSpec

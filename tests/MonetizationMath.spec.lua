local MonetizationMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertNear(actual, expected, tolerance)
	if math.abs(actual - expected) > (tolerance or 0.0001) then
		error("Values differ: expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertSlots(actual, expected)
	assertEqual(#actual, #expected, "Slot count")
	for index, slotIndex in ipairs(expected) do
		assertEqual(actual[index], slotIndex, "Slot at index " .. tostring(index))
	end
end

local function passData()
	return {
		pets = {
			{ uid = "a", petId = "A", tier = 1, rarity = "Common", variant = "Normal" },
			{ uid = "b", petId = "B", tier = 1, rarity = "Common", variant = "Normal" },
			{ uid = "c", petId = "C", tier = 1, rarity = "Common", variant = "Normal" },
			{ uid = "d", petId = "D", tier = 1, rarity = "Common", variant = "Normal" },
		},
		slots = {
			unlocked = 1,
			equipped = { [1] = "a", [2] = "d", [9] = "b", [10] = "c" },
		},
		monetization = {
			passes = { TeamSlots = true },
			passStoreIds = { TeamSlots = 123 },
		},
	}
end

function MonetizationMathSpec.run(MonetizationMath, MonetizationConfig, GameConfig, PetCombatMath)
	local tests = {}

	function tests.allStoreIdsAreDisabledAndNotResolvable()
		for offerId, offer in pairs(MonetizationConfig.Offers) do
			assertEqual(offer.StoreId, 0, offerId .. " StoreId")
			assertEqual(MonetizationMath.isConfigured(offer), false, offerId .. " configured")
			assertEqual(MonetizationMath.getOfferStatus(offer, {}, false).reason, "NotConfigured")
		end
		assertEqual(MonetizationConfig.getProductByStoreId(0), nil)
		assertEqual(MonetizationConfig.getPassByStoreId(0), nil)
	end

	function tests.multipliersAndAutoRefillAreExplicit()
		assertEqual(MonetizationMath.getDamageMultiplier(false, MonetizationConfig), 1)
		assertEqual(MonetizationMath.getDamageMultiplier(true, MonetizationConfig), 2)
		assertEqual(MonetizationMath.getCoinMultiplier(true, MonetizationConfig), 2)
		assertNear(MonetizationMath.getShellBreakerMultiplier(true, MonetizationConfig), 1.2)
		assertNear(MonetizationMath.getWeakspotRadius(5, true, MonetizationConfig), 7.5)
		assertEqual(MonetizationMath.shouldAutoRefill({ autoRefill = false }, false), false)
		assertEqual(MonetizationMath.shouldAutoRefill({ autoRefill = false }, true), true)
		assertEqual(MonetizationMath.shouldAutoRefill({ autoRefill = true }, false), true)
	end

	function tests.luckSourcesDoNotStack()
		local data = { starterLuckUntil = 2000, serverLuckUntil = 2000 }
		assertEqual(MonetizationMath.getLuckBonus(data, 2000, 1000, MonetizationConfig), 1)
		assertEqual(MonetizationMath.getLuckBonus({ starterLuckUntil = 2000 }, 0, 1000, MonetizationConfig), 1)
		assertEqual(MonetizationMath.getLuckBonus({ serverLuckUntil = 2000 }, 0, 1000, MonetizationConfig), 1)
		assertEqual(MonetizationMath.getLuckBonus(data, 2000, 2000, MonetizationConfig), 0)
	end

	function tests.downAverageShieldHasPriorityAndConsumesOnce()
		local data = { tierShield = 1, pityCharm = 1 }
		local shield = MonetizationMath.evaluateDownAverageProtection(data, 5, 2, MonetizationConfig)
		assertEqual(shield.rewardTier, 5)
		assertEqual(shield.consumeTierShield, true)
		assertEqual(shield.consumePityCharm, false)
		assertEqual(MonetizationMath.applyDownAverageProtection(data, shield).ok, true)
		assertEqual(data.tierShield, 0)
		assertEqual(data.pityCharm, 1)
		local charm = MonetizationMath.evaluateDownAverageProtection(data, 5, 2, MonetizationConfig)
		assertEqual(charm.rewardTier, 2)
		assertEqual(charm.pityBonus, 25)
		assertEqual(charm.consumePityCharm, true)
		assertEqual(MonetizationMath.applyDownAverageProtection(data, charm).ok, true)
		assertEqual(data.pityCharm, 0)
		local unprotected = MonetizationMath.evaluateDownAverageProtection(data, 5, 2, MonetizationConfig)
		assertEqual(unprotected.rewardTier, 2)
		assertEqual(unprotected.consumeTierShield, false)
		assertEqual(unprotected.consumePityCharm, false)
		assertEqual(MonetizationMath.applyDownAverageProtection(data, charm).reason, "ConsumableUnavailable")
	end

	function tests.noDownAverageDoesNotConsume()
		local data = { tierShield = 2, pityCharm = 2 }
		local result = MonetizationMath.evaluateDownAverageProtection(data, 3, 3, MonetizationConfig)
		assertEqual(result.rewardTier, 3)
		assertEqual(result.consumeTierShield, false)
		assertEqual(result.consumePityCharm, false)
		assertEqual(data.tierShield, 2)
		assertEqual(data.pityCharm, 2)
	end

	function tests.starterPackGrantsOnceAndRejectsDuplicateUid()
		local data = { pets = {}, slots = { unlocked = 0, equipped = {} } }
		local pet = MonetizationMath.createStarterPet(MonetizationConfig, "starter-uid", 1000)
		assertEqual(pet.variant, "Base")
		local result = MonetizationMath.applyStarterPack(data, pet, 1000, GameConfig, MonetizationConfig, { 1 })
		assertEqual(result.ok, true)
		assertEqual(result.slotIndex, 1)
		assertEqual(data.starterPackClaimed, true)
		assertEqual(data.starterLuckUntil, 1900)
		assertEqual(data.slots.unlocked, 1)
		assertEqual(data.slots.equipped[1], "starter-uid")
		assertEqual(#data.pets, 1)
		local duplicateClaim = MonetizationMath.applyStarterPack(data, MonetizationMath.createStarterPet(MonetizationConfig, "other-uid", 1000), 1000, GameConfig, MonetizationConfig, { 1 })
		assertEqual(duplicateClaim.reason, "AlreadyClaimed")
		local fresh = { pets = { { uid = "starter-uid" } }, slots = { unlocked = 1, equipped = {} } }
		local duplicatePet = MonetizationMath.applyStarterPack(fresh, pet, 1000, GameConfig, MonetizationConfig, { 1 })
		assertEqual(duplicatePet.reason, "DuplicatePet")
		assertEqual(fresh.starterPackClaimed, nil)
	end

	function tests.contextOffersRequireTheMatchingState()
		local offer = MonetizationConfig.Offers.TeamSlots
		assertEqual(MonetizationMath.isOfferVisible(offer, { lockedSlot = false, inventoryFull = false }), false)
		assertEqual(MonetizationMath.isOfferVisible(offer, { lockedSlot = true }), true)
		assertEqual(MonetizationMath.isOfferVisible(offer, { inventoryFull = true }), true)
		local configured = { Id = offer.Id, Kind = offer.Kind, StoreId = 123, Context = offer.Context }
		assertEqual(MonetizationMath.getOfferStatus(configured, {}, false).reason, "ContextRequired")
		assertEqual(MonetizationMath.getOfferStatus(configured, { lockedSlot = true }, false).ok, true)
		assertEqual(MonetizationMath.getOfferStatus(configured, { lockedSlot = true }, true).reason, "AlreadyOwned")
	end

	function tests.passSlotsAreAvailableWithoutChangingFreeProgress()
		assertEqual(GameConfig.Slots.PassSlots[1], 9)
		assertEqual(GameConfig.Slots.PassSlots[2], 10)
		local data = passData()
		assertSlots(PetCombatMath.getAvailableSlots(data, 10, { 9, 10 }), { 1, 9, 10 })
		assertEqual(PetCombatMath.countEquippedPets(data, 10, { 9, 10 }), 3)
		assertEqual(data.slots.unlocked, 1)
		PetCombatMath.normalizeEquipment(data, 10, { 9, 10 })
		assertEqual(data.slots.equipped[1], "a")
		assertEqual(data.slots.equipped[2], nil)
		assertEqual(data.slots.equipped[9], "b")
		assertEqual(data.slots.equipped[10], "c")
		data.monetization.passes.TeamSlots = false
		assertSlots(PetCombatMath.getAvailableSlots(data, 10, { 9, 10 }), { 1 })
	end

	function tests.autoEquipUsesNonContiguousAvailableSlots()
		local data = passData()
		data.slots.equipped = {}
		local definitions = {
			A = { Element = "Neutral", BaseDPS = 2, AttackInterval = 1 },
			B = { Element = "Neutral", BaseDPS = 4, AttackInterval = 1 },
			C = { Element = "Neutral", BaseDPS = 6, AttackInterval = 1 },
			D = { Element = "Neutral", BaseDPS = 8, AttackInterval = 1 },
		}
		local equipped, ranked, unlocked, available = PetCombatMath.buildBestEquipment(data, definitions, GameConfig, "Neutral", function()
			return 1
		end)
		assertEqual(unlocked, 1)
		assertSlots(available, { 1, 9, 10 })
		assertEqual(#ranked, 4)
		assertEqual(equipped[1], "d")
		assertEqual(equipped[9], "c")
		assertEqual(equipped[10], "b")
		assertEqual(equipped[2], nil)
	end

	function tests.passUnlockKeepsProgressionRequirementsAndDoesNotChargeTwice()
		local data = {
			coins = 0,
			totalHatches = 0,
			rebirths = 0,
			slots = { unlocked = 8, equipped = {} },
			monetization = { passes = { TeamSlots = true }, passStoreIds = { TeamSlots = 123 } },
		}
		local locked = PetCombatMath.evaluateSlotUnlock(data, 9, GameConfig)
		assertEqual(locked.ok, false)
		assertEqual(locked.reason, "RebirthRequired")
		data.rebirths = 4
		local unlocked = PetCombatMath.evaluateSlotUnlock(data, 9, GameConfig)
		assertEqual(unlocked.ok, true)
		assertEqual(unlocked.passUnlocked, true)
		assertEqual(unlocked.cost, 0)
	end

	function tests.teamSlotPassStoresOwnershipAndStoreId()
		local data = { slots = { unlocked = 1, equipped = {} } }
		local first = MonetizationMath.applyTeamSlotPass(data, true, 123)
		assertEqual(first.ok, true)
		assertEqual(first.changed, true)
		assertEqual(data.monetization.passes.TeamSlots, true)
		assertEqual(data.monetization.passStoreIds.TeamSlots, 123)
		local second = MonetizationMath.applyTeamSlotPass(data, true, 123)
		assertEqual(second.changed, false)
		local disabled = MonetizationMath.applyTeamSlotPass(data, false, 0)
		assertEqual(disabled.changed, true)
		assertEqual(data.monetization.passes.TeamSlots, false)
	end

	return tests
end

return MonetizationMathSpec

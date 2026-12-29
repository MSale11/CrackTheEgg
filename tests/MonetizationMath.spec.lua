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

local function passData(purchased)
	return {
		pets = {
			{ uid = "a", petId = "A", tier = 1, rarity = "Common", variant = "Base" },
			{ uid = "b", petId = "B", tier = 1, rarity = "Common", variant = "Base" },
			{ uid = "c", petId = "C", tier = 1, rarity = "Common", variant = "Base" },
			{ uid = "d", petId = "D", tier = 1, rarity = "Common", variant = "Base" },
		},
		slots = {
			unlocked = 1,
			equipped = { [1] = "a", [2] = "d", [9] = "b", [10] = "c" },
		},
		monetization = {
			passes = {},
			passStoreIds = {},
			teamSlotsPurchased = purchased,
		},
	}
end

local function configuredOffer(offer)
	return {
		Id = offer.Id,
		Kind = offer.Kind,
		StoreId = 123,
		TeamSlotIndex = offer.TeamSlotIndex,
		BundleCategory = offer.BundleCategory,
	}
end

function MonetizationMathSpec.run(MonetizationMath, MonetizationConfig, GameConfig, PetCombatMath)
	local tests = {}

	function tests.offerListIsExactAndEveryStoreIdIsDisabled()
		local expected = {
			"CombatBundle",
			"CoinBoost",
			"DamageBoost",
			"TeamSlotI",
			"TeamSlotII",
			"AutoTurretMastery",
			"ServerLuckBoost",
			"RarityLuckBoost",
		}
		assertEqual(#MonetizationConfig.OfferOrder, #expected)
		for index, offerId in ipairs(expected) do
			assertEqual(MonetizationConfig.OfferOrder[index], offerId)
			local offer = MonetizationConfig.Offers[offerId]
			assertEqual(offer.StoreId, 0, offerId .. " StoreId")
			assertEqual(offer.PriceRobux, nil, offerId .. " price")
			assertEqual(MonetizationMath.isConfigured(offer), false, offerId .. " configured")
			assertEqual(MonetizationMath.getOfferStatus(offer, {}, false).reason, "NotConfigured")
		end
		assertEqual(MonetizationConfig.Offers.StarterPack, nil)
		assertEqual(MonetizationConfig.Offers.TeamSlots, nil)
		assertEqual(MonetizationConfig.Offers.AutoHatch, nil)
		assertEqual(MonetizationConfig.Offers.SuperCannon, nil)
		assertEqual(MonetizationConfig.Offers.DoubleCoins, nil)
		assertEqual(MonetizationConfig.Offers.DoubleDamage, nil)
		assertEqual(MonetizationConfig.Offers.TierShield, nil)
		assertEqual(MonetizationConfig.Offers.PityCharm, nil)
		assertEqual(MonetizationConfig.Offers.InstantCoreCrack, nil)
		assert(MonetizationConfig.Offers.TeamSlotII.PriceOrder > MonetizationConfig.Offers.TeamSlotI.PriceOrder)
		assertEqual(MonetizationConfig.getProductByStoreId(0), nil)
		assertEqual(MonetizationConfig.getPassByStoreId(0), nil)
	end

	function tests.multipliersAreFiftyPercentAndNeverStack()
		assertEqual(MonetizationMath.getDamageMultiplier(false, false, MonetizationConfig), 1)
		assertEqual(MonetizationMath.getDamageMultiplier(true, false, MonetizationConfig), 1.5)
		assertEqual(MonetizationMath.getDamageMultiplier(false, true, MonetizationConfig), 1.5)
		assertEqual(MonetizationMath.getDamageMultiplier(true, true, MonetizationConfig), 1.5)
		assertEqual(MonetizationMath.getCoinMultiplier(true, true, MonetizationConfig), 1.5)
		assertNear(MonetizationMath.getAutoFireDamageMultiplier(false, 0.5, MonetizationConfig), 0.5)
		assertNear(MonetizationMath.getAutoFireDamageMultiplier(true, 0.5, MonetizationConfig), 1)
	end

	function tests.luckPurchasesStackDurationAndRespectCaps()
		local first = MonetizationMath.addLuckPurchase(nil, 1000, 900, 4)
		assertEqual(first.expiresAt, 1900)
		assertEqual(first.stacks, 1)
		local second = MonetizationMath.addLuckPurchase(first, 1100, 900, 4)
		assertEqual(second.expiresAt, 2800)
		assertEqual(second.stacks, 2)
		assertEqual(MonetizationMath.getLuckRemaining(second, 1100), 1700)
		local combined = MonetizationMath.combineLuck({
			second,
			{ expiresAt = 2000, stacks = 3 },
		}, 1100, 4)
		assertEqual(combined, 4)
		assertEqual(MonetizationMath.getLuckStacks(second, 2800, 4), 0)
		local capped = second
		for _ = 1, 5 do
			capped = MonetizationMath.addLuckPurchase(capped, 1200, 900, 4)
		end
		assertEqual(capped.stacks, 4)
	end

	function tests.ensureDataMigratesLegacyOwnershipAndNormalizesLuck()
		local data = {
			monetization = {
				passes = { TeamSlots = true, DoubleDamage = true, CoinBoost = true },
				passStoreIds = { TeamSlots = 1, DoubleDamage = 2, CoinBoost = 3 },
				serverLuck = { expiresAt = 2000, stacks = 99 },
				rarityLuck = { expiresAt = 500, stacks = 3 },
			},
		}
		MonetizationMath.ensureData(data, MonetizationConfig, 1000)
		assertEqual(data.monetization.teamSlotsPurchased, 2)
		assertEqual(data.monetization.passes.TeamSlots, nil)
		assertEqual(data.monetization.passes.DoubleDamage, nil)
		assertEqual(data.monetization.passes.CoinBoost, true)
		assertEqual(data.monetization.passStoreIds.DoubleDamage, nil)
		assertEqual(data.monetization.serverLuck.stacks, 4)
		assertEqual(data.monetization.rarityLuck.stacks, 0)
	end

	function tests.offerStatusPreventsRedundantBundlePurchases()
		local coin = configuredOffer(MonetizationConfig.Offers.CoinBoost)
		local bundle = configuredOffer(MonetizationConfig.Offers.CombatBundle)
		assertEqual(MonetizationMath.getOfferStatus(coin, { bundleOwned = true }, false).reason, "IncludedInBundle")
		assertEqual(
			MonetizationMath.getOfferStatus(bundle, { coinBoostOwned = true, damageBoostOwned = true }, false).reason,
			"BundleRedundant"
		)
		assertEqual(MonetizationMath.getOfferStatus(bundle, { coinBoostOwned = true }, false).ok, true)
		assertEqual(MonetizationMath.getOfferStatus(bundle, {}, true).reason, "AlreadyOwned")
	end

	function tests.teamSlotPurchasesAreSequential()
		local data = passData(0)
		assertEqual(PetCombatMath.getTeamSlotPurchaseStatus(data, 1, 10, { 9, 10 }).ok, true)
		assertEqual(PetCombatMath.getTeamSlotPurchaseStatus(data, 2, 10, { 9, 10 }).reason, "TeamSlotSequence")
		assertEqual(PetCombatMath.purchaseTeamSlot(data, 1, 10, { 9, 10 }).ok, true)
		assertSlots(PetCombatMath.getAvailableSlots(data, 10, { 9, 10 }), { 1, 9 })
		assertEqual(PetCombatMath.purchaseTeamSlot(data, 2, 10, { 9, 10 }).ok, true)
		assertSlots(PetCombatMath.getAvailableSlots(data, 10, { 9, 10 }), { 1, 9, 10 })
		assertEqual(PetCombatMath.purchaseTeamSlot(data, 2, 10, { 9, 10 }).reason, "AlreadyOwned")
	end

	function tests.teamSlotPurchaseSkipsAlreadyFreeSlots()
		local data = passData(0)
		data.slots.unlocked = 9
		data.slots.equipped = {}
		assertEqual(PetCombatMath.purchaseTeamSlot(data, 1, 10, { 9, 10 }).ok, true)
		assertEqual(data.monetization.teamSlotsPurchased, 1)
		assertEqual(PetCombatMath.isSlotUnlocked(data, 10, 10, { 9, 10 }), true)
		assertEqual(PetCombatMath.getTeamSlotPurchaseStatus(data, 2, 10, { 9, 10 }).reason, "NoLockedTeamSlot")
		local allFree = passData(0)
		allFree.slots.unlocked = 10
		assertEqual(PetCombatMath.getTeamSlotPurchaseStatus(allFree, 1, 10, { 9, 10 }).reason, "NoLockedTeamSlot")
		local noProgress = passData(0)
		noProgress.slots.unlocked = 0
		assertEqual(PetCombatMath.getTeamSlotPurchaseStatus(noProgress, 1, 10, { 9, 10 }).reason, "SlotProgressRequired")
	end

	function tests.purchasedSlotsAreAvailableWithoutChangingFreeProgress()
		local data = passData(2)
		assertSlots(PetCombatMath.getAvailableSlots(data, 10, { 9, 10 }), { 1, 9, 10 })
		assertEqual(PetCombatMath.countEquippedPets(data, 10, { 9, 10 }), 3)
		assertEqual(data.slots.unlocked, 1)
		PetCombatMath.normalizeEquipment(data, 10, { 9, 10 })
		assertEqual(data.slots.equipped[1], "a")
		assertEqual(data.slots.equipped[2], nil)
		assertEqual(data.slots.equipped[9], "b")
		assertEqual(data.slots.equipped[10], "c")
		data.monetization.teamSlotsPurchased = 0
		assertSlots(PetCombatMath.getAvailableSlots(data, 10, { 9, 10 }), { 1 })
	end

	function tests.autoEquipUsesNonContiguousAvailableSlots()
		local data = passData(2)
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
			monetization = { teamSlotsPurchased = 2 },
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

	return tests
end

return MonetizationMathSpec

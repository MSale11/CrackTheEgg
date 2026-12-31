local HatchRewardMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error(string.format("expected %s, got %s", tostring(expected), tostring(actual)), 2)
	end
end

local function makeReward(uid)
	return {
		petUid = uid,
		petId = "Hamster",
		cycleId = 7,
		acquiredAt = 1000,
		details = { rarity = "Rare" },
	}
end

function HatchRewardMathSpec.run(HatchRewardMath)
	local tests = {}

	function tests.enqueueCopiesRewardAndDeduplicatesUid()
		local pending = {}
		local reward = makeReward("reward-1")
		assertEqual(HatchRewardMath.enqueue(pending, reward), true)
		reward.petId = "Changed"
		reward.details.rarity = "Godly"
		assertEqual(pending[1].petId, "Hamster")
		assertEqual(pending[1].details.rarity, "Rare")
		assertEqual(HatchRewardMath.enqueue(pending, makeReward("reward-1")), false)
		assertEqual(#pending, 1)
		assertEqual(HatchRewardMath.enqueue(pending, makeReward("reward-2")), true)
		assertEqual(#pending, 2)
		assertEqual(HatchRewardMath.enqueue(pending, makeReward("reward-3"), { ["reward-3"] = true }), false)
		assertEqual(#pending, 2)
	end

	function tests.acknowledgeRemovesOnlyMatchingRewardAndRetainsUidMarker()
		local first = makeReward("reward-1")
		local second = makeReward("reward-2")
		local data = {
			pendingRewards = { first, second },
			petIndex = {
				processedRewards = { ["reward-1"] = true, ["reward-2"] = true },
			},
		}
		assertEqual(HatchRewardMath.acknowledge(data, first), true)
		assertEqual(#data.pendingRewards, 1)
		assertEqual(data.pendingRewards[1].petUid, "reward-2")
		assertEqual(data.petIndex.processedRewards["reward-1"], true)
		assertEqual(data.petIndex.processedRewards["reward-2"], true)
		assertEqual(HatchRewardMath.acknowledge(data, first), false)
		assertEqual(#data.pendingRewards, 1)
		assertEqual(data.petIndex.processedRewards["reward-1"], true)
		assertEqual(data.petIndex.processedRewards["reward-2"], true)
	end

	function tests.legacyRewardsUseStableFallbackIdentity()
		local pending = {
			{ petId = "Frog", cycleId = 3, acquiredAt = 50 },
		}
		local matching = { petId = "Frog", cycleId = 3, acquiredAt = 50 }
		local otherCycle = { petId = "Frog", cycleId = 4, acquiredAt = 50 }
		assertEqual(HatchRewardMath.findIndex(pending, matching), 1)
		assertEqual(HatchRewardMath.findIndex(pending, otherCycle), nil)
		assertEqual(HatchRewardMath.enqueue(pending, matching), false)
		assertEqual(HatchRewardMath.enqueue(pending, otherCycle), true)
		assertEqual(#pending, 2)
	end

	function tests.legacyPendingRewardGetsDeterministicUidWithoutDeletion()
		local legacy = { petId = "Frog", cycleId = 3, acquiredAt = 50, rarity = "Rare", tier = 2 }
		local data = { pets = {}, pendingRewards = { legacy }, petIndex = { processedRewards = {} } }
		local migrated = HatchRewardMath.migrateLegacyData(data)
		assertEqual(migrated.rewardsRepaired, 1)
		assertEqual(migrated.rewardsQuarantined, 0)
		assertEqual(#data.pendingRewards, 1)
		assertEqual(type(data.pendingRewards[1].petUid), "string")
		local uid = data.pendingRewards[1].petUid
		assertEqual(string.sub(uid, 1, 10), "legacy-v1-")
		local again = HatchRewardMath.migrateLegacyData(data)
		assertEqual(again.rewardsRepaired, 0)
		assertEqual(again.rewardsQuarantined, 0)
		assertEqual(data.pendingRewards[1].petUid, uid)
		assertEqual(#data.petIndex.quarantinedRewards, 0)
	end

	function tests.legacyPetsReceiveUniqueUsableUidsAndEquipmentRepair()
		local first = { petId = "Frog", acquiredAt = 50, rarity = "Rare", tier = 2 }
		local second = { petId = "Frog", acquiredAt = 50, rarity = "Rare", tier = 2 }
		local data = {
			pets = { first, second },
			pendingRewards = {},
			slots = { equipped = {} },
			petIndex = { processedRewards = {} },
		}
		local migrated = HatchRewardMath.migrateLegacyData(data)
		assertEqual(migrated.petsRepaired, 2)
		assertEqual(#data.pets, 2)
		assertEqual(type(first.uid), "string")
		assertEqual(type(second.uid), "string")
		assertEqual(first.uid ~= second.uid, true)
		assertEqual(#data.petIndex.quarantinedPets, 0)

		local equipped = { uid = "", petId = "Frog", acquiredAt = 75 }
		local equipmentData = {
			pets = { equipped },
			pendingRewards = {},
			slots = { equipped = { [1] = "" } },
			petIndex = { processedRewards = {} },
		}
		HatchRewardMath.migrateLegacyData(equipmentData)
		assertEqual(equipmentData.slots.equipped[1], equipped.uid)
		assertEqual(equipped.uid ~= "", true)
	end

	function tests.legacyCollisionsAndAmbiguityAreQuarantinedWithFullRecords()
		local legacyPet = { petId = "Frog", acquiredAt = 50, rarity = "Rare", tier = 2 }
		local collisionUid = HatchRewardMath.getLegacyUid(legacyPet)
		local collisionData = {
			pets = {
				{ uid = collisionUid, petId = "Hamster", acquiredAt = 999 },
				legacyPet,
			},
			pendingRewards = {},
			petIndex = { processedRewards = {} },
		}
		local collision = HatchRewardMath.migrateLegacyData(collisionData)
		assertEqual(collision.petsQuarantined, 1)
		assertEqual(#collisionData.pets, 1)
		assertEqual(collisionData.pets[1].petId, "Hamster")
		assertEqual(#collisionData.petIndex.quarantinedPets, 1)
		assertEqual(collisionData.petIndex.quarantinedPets[1].pet.petId, "Frog")
		assertEqual(collisionData.petIndex.quarantinedPets[1].reason, "LegacyPetUidCollision")

		local ambiguousData = {
			pets = {},
			pendingRewards = {
				{ petId = "Frog", cycleId = 3, acquiredAt = 50 },
				{ petId = "Frog", cycleId = 4, acquiredAt = 50 },
			},
			petIndex = { processedRewards = {} },
		}
		local ambiguous = HatchRewardMath.migrateLegacyData(ambiguousData)
		assertEqual(ambiguous.rewardsQuarantined, 2)
		assertEqual(#ambiguousData.pendingRewards, 0)
		assertEqual(#ambiguousData.petIndex.quarantinedRewards, 2)
		assertEqual(ambiguousData.petIndex.quarantinedRewards[1].reward.cycleId, 3)
		assertEqual(ambiguousData.petIndex.quarantinedRewards[2].reward.cycleId, 4)
	end

	function tests.reintroducedProcessedLegacyRewardIsQuarantinedNotGrantedAgain()
		local legacy = { petId = "Frog", cycleId = 3, acquiredAt = 50 }
		local data = { pets = {}, pendingRewards = { legacy }, petIndex = { processedRewards = {} } }
		HatchRewardMath.migrateLegacyData(data)
		local uid = data.pendingRewards[1].petUid
		data.petIndex.processedRewards[uid] = true
		assertEqual(HatchRewardMath.acknowledge(data, data.pendingRewards[1]), true)
		data.pendingRewards[1] = { petId = "Frog", cycleId = 3, acquiredAt = 50 }
		local migrated = HatchRewardMath.migrateLegacyData(data)
		assertEqual(migrated.rewardsQuarantined, 1)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(#data.petIndex.quarantinedRewards, 1)
		assertEqual(data.petIndex.quarantinedRewards[1].reason, "LegacyRewardAlreadyProcessed")
		assertEqual(data.petIndex.quarantinedRewards[1].reward.petId, "Frog")
	end

	function tests.invalidRewardsDoNotMutateQueue()
		local pending = {}
		assertEqual(HatchRewardMath.enqueue(pending, nil), false)
		assertEqual(HatchRewardMath.enqueue(pending, { petId = "Hamster" }), false)
		assertEqual(HatchRewardMath.enqueue(pending, { petUid = "missing-pet-id" }), false)
		assertEqual(#pending, 0)
		assertEqual(HatchRewardMath.acknowledge(nil, makeReward("reward-1")), false)
		assertEqual(HatchRewardMath.acknowledge({ pendingRewards = {} }, makeReward("reward-1")), false)
	end

	function tests.acknowledgeRetainsMarkerAtomicallyWithQueueRemoval()
		local reward = makeReward("reward-1")
		local data = {
			pendingRewards = { reward },
			petIndex = { processedRewards = { ["reward-1"] = true } },
		}
		assertEqual(HatchRewardMath.acknowledge(data, reward), true)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(data.petIndex.processedRewards["reward-1"], true)
		assertEqual(HatchRewardMath.acknowledge(data, reward), false)
		assertEqual(data.petIndex.processedRewards["reward-1"], true)
	end

	return tests
end

return HatchRewardMathSpec

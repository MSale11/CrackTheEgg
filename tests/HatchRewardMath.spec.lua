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

local PetIndexMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error(string.format("expected %s, got %s", tostring(expected), tostring(actual)), 2)
	end
end

local function makeData()
	return {
		coins = 0,
		shards = 0,
		gems = 0,
		eggs = { CommonEgg = 3 },
		pets = {},
		slots = { unlocked = 3, equipped = {} },
		cannon = { caliber = 1, fireRate = 1, shellBreaker = 1, autoFire = 0 },
		submittedEggId = "CommonEgg",
		autoRefill = true,
		pendingRewards = {},
		totalHatches = 10,
		highestEggTier = 1,
		rebirths = 0,
		pity = 0,
		petIndex = {
			discovered = {},
			progress = {},
			claimed = {},
		},
	}
end

local function recordAll(data, PetIndexMath, EggTiers, PetIndexConfig)
	for index, petId in ipairs(PetIndexMath.getPetIds(EggTiers)) do
		local result = PetIndexMath.recordHatch(data, petId, 1000 + index, EggTiers, PetIndexConfig)
		assertEqual(result.ok, true)
	end
end

local function getMilestone(snapshot, milestoneId)
	for _, milestone in ipairs(snapshot.milestones) do
		if milestone.id == milestoneId then
			return milestone
		end
	end
	return nil
end

function PetIndexMathSpec.run(PetIndexMath, PetIndexConfig, EggTiers, RebirthMath, RebirthConfig, GameConfig)
	local tests = {}

	function tests.configurationCoversCurrentCollectionAndValidRewards()
		local petIds = PetIndexMath.getPetIds(EggTiers)
		assertEqual(#petIds, 11)
		assertEqual(#PetIndexConfig.Milestones, 5)
		local expected = { 1, 3, 5, 8, 11 }
		for index, milestone in ipairs(PetIndexConfig.Milestones) do
			assertEqual(milestone.RequiredUnique, expected[index])
			assertEqual(type(PetIndexMath.getRewardText(milestone)), "string")
			for _, reward in ipairs(milestone.EggRewards) do
				assertEqual(EggTiers.Eggs[reward.Id] ~= nil, true)
				assertEqual(reward.Count > 0, true)
			end
		end
		assertEqual(PetIndexConfig.Milestones[5].RequiredUnique, #petIds)
	end

	function tests.firstHatchAddsCollectionAndProgressWithoutTouchingInventory()
		local data = makeData()
		data.pets = { { uid = "existing", petId = "StarterPup" } }
		local inventory = data.pets
		local result = PetIndexMath.recordHatch(data, "StarterPup", 123, EggTiers, PetIndexConfig)
		assertEqual(result.ok, true)
		assertEqual(result.newCollectionEntry, true)
		assertEqual(result.newProgressEntry, true)
		assertEqual(result.collectionCount, 1)
		assertEqual(result.progressCount, 1)
		assertEqual(result.hatchCount, 1)
		assertEqual(data.petIndex.discovered.StarterPup.firstAcquiredAt, 123)
		assertEqual(data.pets, inventory)
		assertEqual(#data.pets, 1)
	end

	function tests.duplicateHatchIncrementsCountWithoutExtraProgressOrInventoryLoss()
		local data = makeData()
		data.pets = {
			{ uid = "duplicate-a", petId = "StarterPup" },
			{ uid = "duplicate-b", petId = "StarterPup" },
		}
		PetIndexMath.recordHatch(data, "StarterPup", 100, EggTiers, PetIndexConfig)
		local duplicate = PetIndexMath.recordHatch(data, "StarterPup", 200, EggTiers, PetIndexConfig)
		assertEqual(duplicate.newCollectionEntry, false)
		assertEqual(duplicate.newProgressEntry, false)
		assertEqual(duplicate.hatchCount, 2)
		assertEqual(duplicate.collectionCount, 1)
		assertEqual(duplicate.progressCount, 1)
		assertEqual(data.petIndex.discovered.StarterPup.firstAcquiredAt, 100)
		assertEqual(#data.pets, 2)
		assertEqual(data.pets[1].uid, "duplicate-a")
		assertEqual(data.pets[2].uid, "duplicate-b")
	end

	function tests.snapshotShowsCollectionProgressAndMilestoneStates()
		local data = makeData()
		local petIds = PetIndexMath.getPetIds(EggTiers)
		for index = 1, 3 do
			PetIndexMath.recordHatch(data, petIds[index], 1000 + index, EggTiers, PetIndexConfig)
		end
		local snapshot = PetIndexMath.getSnapshot(data, EggTiers, PetIndexConfig)
		assertEqual(snapshot.ok, true)
		assertEqual(snapshot.collectionCount, 3)
		assertEqual(snapshot.progressCount, 3)
		assertEqual(snapshot.collectionTotal, 11)
		assertEqual(snapshot.collectionPercent, 27)
		assertEqual(#snapshot.pets, 11)
		assertEqual(getMilestone(snapshot, "Discover1").canClaim, true)
		assertEqual(getMilestone(snapshot, "Discover3").canClaim, true)
		assertEqual(getMilestone(snapshot, "Discover5").canClaim, false)
		assertEqual(getMilestone(snapshot, "Discover5").unlocked, false)
	end

	function tests.claimRewardAppliesEveryConfiguredRewardType()
		local data = makeData()
		recordAll(data, PetIndexMath, EggTiers, PetIndexConfig)
		data.coins = 10
		data.shards = 5
		data.gems = 1
		data.eggs.LegendaryEgg = 2
		local result = PetIndexMath.claimReward(data, "Discover11", EggTiers, PetIndexConfig)
		assertEqual(result.ok, true)
		assertEqual(result.rewardText, "500 Coins + 250 Shards + 5 Gems + 1 LegendaryEgg")
		assertEqual(data.coins, 510)
		assertEqual(data.shards, 255)
		assertEqual(data.gems, 6)
		assertEqual(data.eggs.LegendaryEgg, 3)
		assertEqual(data.petIndex.claimed.Discover11, true)
		local snapshot = PetIndexMath.getSnapshot(data, EggTiers, PetIndexConfig)
		assertEqual(getMilestone(snapshot, "Discover11").claimed, true)
		assertEqual(getMilestone(snapshot, "Discover11").canClaim, false)
	end

	function tests.doubleClaimDoesNotPayTwice()
		local data = makeData()
		PetIndexMath.recordHatch(data, "StarterPup", 100, EggTiers, PetIndexConfig)
		assertEqual(PetIndexMath.claimReward(data, "Discover1", EggTiers, PetIndexConfig).ok, true)
		local second = PetIndexMath.claimReward(data, "Discover1", EggTiers, PetIndexConfig)
		assertEqual(second.ok, false)
		assertEqual(second.reason, "AlreadyClaimed")
		assertEqual(data.coins, 100)
		assertEqual(data.eggs.CommonEgg, 3)
	end

	function tests.lockedAndUnknownClaimsDoNotMutateRewards()
		local data = makeData()
		local locked = PetIndexMath.claimReward(data, "Discover3", EggTiers, PetIndexConfig)
		assertEqual(locked.reason, "MilestoneLocked")
		assertEqual(locked.progressCount, 0)
		assertEqual(locked.requiredUnique, 3)
		assertEqual(PetIndexMath.claimReward(data, "Missing", EggTiers, PetIndexConfig).reason, "UnknownMilestone")
		assertEqual(data.coins, 0)
		assertEqual(data.shards, 0)
		assertEqual(data.gems, 0)
		assertEqual(data.eggs.CommonEgg, 3)
		assertEqual(data.petIndex.claimed.Discover3, nil)
	end

	function tests.unknownPetDoesNotMutateIndexOrInventory()
		local data = makeData()
		data.pets = { { uid = "keep", petId = "StarterPup" } }
		local inventory = data.pets
		local result = PetIndexMath.recordHatch(data, "MissingPet", 100, EggTiers, PetIndexConfig)
		assertEqual(result.ok, false)
		assertEqual(result.reason, "UnknownPet")
		assertEqual(data.pets, inventory)
		assertEqual(#data.pets, 1)
		assertEqual(data.petIndex.discovered.MissingPet, nil)
		assertEqual(data.petIndex.progress.MissingPet, nil)
	end

	function tests.normalizationRepairsLegacyEntriesAndDropsUnknownOrOrphanData()
		local data = makeData()
		data.petIndex = {
			discovered = {
				StarterPup = true,
				EmberPup = { firstAcquiredAt = "12", hatchCount = "4" },
				MissingPet = { firstAcquiredAt = 1, hatchCount = 1 },
			},
			progress = {
				StarterPup = true,
				EmberPup = true,
				MissingPet = true,
				VoidPup = true,
			},
			claimed = { Discover1 = true, MissingMilestone = true },
		}
		local snapshot = PetIndexMath.getSnapshot(data, EggTiers, PetIndexConfig)
		assertEqual(snapshot.collectionCount, 2)
		assertEqual(snapshot.progressCount, 2)
		assertEqual(data.petIndex.discovered.StarterPup.hatchCount, 1)
		assertEqual(data.petIndex.discovered.EmberPup.firstAcquiredAt, 12)
		assertEqual(data.petIndex.discovered.EmberPup.hatchCount, 4)
		assertEqual(data.petIndex.discovered.MissingPet, nil)
		assertEqual(data.petIndex.progress.VoidPup, nil)
		assertEqual(data.petIndex.claimed.Discover1, true)
		assertEqual(data.petIndex.claimed.MissingMilestone, nil)
	end

	function tests.rebirthPreservesCollectionButClearsProgressAndClaims()
		local data = makeData()
		data.coins = 500
		data.pets = { { uid = "reset-me", petId = "StarterPup" } }
		PetIndexMath.recordHatch(data, "StarterPup", 100, EggTiers, PetIndexConfig)
		PetIndexMath.recordHatch(data, "EmberPup", 200, EggTiers, PetIndexConfig)
		data.petIndex.claimed.Discover1 = true
		local result = RebirthMath.applyRebirth(data, RebirthConfig, GameConfig, false)
		assertEqual(result.ok, true)
		assertEqual(data.petIndex.discovered.StarterPup.hatchCount, 1)
		assertEqual(data.petIndex.discovered.EmberPup.firstAcquiredAt, 200)
		assertEqual(data.petIndex.progress.StarterPup, nil)
		assertEqual(data.petIndex.progress.EmberPup, nil)
		assertEqual(data.petIndex.claimed.Discover1, nil)
		assertEqual(#data.pets, 0)
		local snapshot = PetIndexMath.getSnapshot(data, EggTiers, PetIndexConfig)
		assertEqual(snapshot.collectionCount, 2)
		assertEqual(snapshot.progressCount, 0)
		assertEqual(getMilestone(snapshot, "Discover1").claimed, false)
		assertEqual(getMilestone(snapshot, "Discover1").canClaim, false)
	end

	return tests
end

return PetIndexMathSpec

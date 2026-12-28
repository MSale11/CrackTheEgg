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
		eggs = { BasicEgg = 3 },
		pets = {},
		slots = { unlocked = 3, equipped = {} },
		cannon = { caliber = 1, fireRate = 1, shellBreaker = 1, autoFire = 0 },
		submittedEggId = "BasicEgg",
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
		local activePetIds = PetIndexMath.getActivePetIds(EggTiers)
		assertEqual(#petIds, 53)
		assertEqual(#activePetIds, 42)
		assertEqual(#PetIndexConfig.Milestones, 5)
		local expected = { 1, 3, 5, 8, 42 }
		for index, milestone in ipairs(PetIndexConfig.Milestones) do
			assertEqual(milestone.RequiredUnique, expected[index])
			assertEqual(type(PetIndexMath.getRewardText(milestone)), "string")
			for _, reward in ipairs(milestone.EggRewards) do
				assertEqual(EggTiers.Eggs[reward.Id] ~= nil, true)
				assertEqual(reward.Count > 0, true)
			end
		end
		assertEqual(PetIndexConfig.Milestones[5].RequiredUnique, #activePetIds)
	end

	function tests.firstHatchAddsCollectionAndProgressWithoutTouchingInventory()
		local data = makeData()
		data.pets = { { uid = "existing", petId = "StarterPup" } }
		local inventory = data.pets
		local result = PetIndexMath.recordHatch(data, "Hamster", 123, EggTiers, PetIndexConfig)
		assertEqual(result.ok, true)
		assertEqual(result.newCollectionEntry, true)
		assertEqual(result.newProgressEntry, true)
		assertEqual(result.collectionCount, 1)
		assertEqual(result.progressCount, 1)
		assertEqual(result.progressTotal, 42)
		assertEqual(result.hatchCount, 1)
		assertEqual(data.petIndex.discovered.Hamster.firstAcquiredAt, 123)
		assertEqual(data.pets, inventory)
		assertEqual(#data.pets, 1)
	end

	function tests.duplicateHatchIncrementsCountWithoutExtraProgressOrInventoryLoss()
		local data = makeData()
		data.pets = {
			{ uid = "duplicate-a", petId = "Hamster" },
			{ uid = "duplicate-b", petId = "Hamster" },
		}
		PetIndexMath.recordHatch(data, "Hamster", 100, EggTiers, PetIndexConfig)
		local duplicate = PetIndexMath.recordHatch(data, "Hamster", 200, EggTiers, PetIndexConfig)
		assertEqual(duplicate.newCollectionEntry, false)
		assertEqual(duplicate.newProgressEntry, false)
		assertEqual(duplicate.hatchCount, 2)
		assertEqual(duplicate.collectionCount, 1)
		assertEqual(duplicate.progressCount, 1)
		assertEqual(data.petIndex.discovered.Hamster.firstAcquiredAt, 100)
		assertEqual(#data.pets, 2)
		assertEqual(data.pets[1].uid, "duplicate-a")
		assertEqual(data.pets[2].uid, "duplicate-b")
	end

	function tests.legacyHatchPreservesCollectionWithoutActiveProgress()
		local data = makeData()
		local result = PetIndexMath.recordHatch(data, "StarterPup", 100, EggTiers, PetIndexConfig)
		assertEqual(result.ok, true)
		assertEqual(result.newCollectionEntry, true)
		assertEqual(result.newProgressEntry, false)
		assertEqual(result.collectionCount, 1)
		assertEqual(result.progressCount, 0)
		assertEqual(result.progressTotal, 42)
		assertEqual(data.petIndex.discovered.StarterPup.hatchCount, 1)
		assertEqual(data.petIndex.progress.StarterPup, nil)
		assertEqual(PetIndexMath.claimReward(data, "Discover1", EggTiers, PetIndexConfig).reason, "MilestoneLocked")
	end

	function tests.snapshotShowsCollectionProgressAndMilestoneStates()
		local data = makeData()
		local petIds = PetIndexMath.getActivePetIds(EggTiers)
		for index = 1, 3 do
			PetIndexMath.recordHatch(data, petIds[index], 1000 + index, EggTiers, PetIndexConfig)
		end
		local snapshot = PetIndexMath.getSnapshot(data, EggTiers, PetIndexConfig)
		assertEqual(snapshot.ok, true)
		assertEqual(snapshot.collectionCount, 3)
		assertEqual(snapshot.progressCount, 3)
		assertEqual(snapshot.collectionTotal, 53)
		assertEqual(snapshot.progressTotal, 42)
		assertEqual(snapshot.collectionPercent, 6)
		assertEqual(#snapshot.pets, 53)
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
		data.eggs.FireEgg = 2
		local result = PetIndexMath.claimReward(data, "Discover11", EggTiers, PetIndexConfig)
		assertEqual(result.ok, true)
		assertEqual(result.rewardText, "500 Coins + 250 Shards + 5 Gems + 1 FireEgg")
		assertEqual(data.coins, 510)
		assertEqual(data.shards, 255)
		assertEqual(data.gems, 6)
		assertEqual(data.eggs.FireEgg, 3)
		assertEqual(data.petIndex.claimed.Discover11, true)
		local snapshot = PetIndexMath.getSnapshot(data, EggTiers, PetIndexConfig)
		assertEqual(getMilestone(snapshot, "Discover11").claimed, true)
		assertEqual(getMilestone(snapshot, "Discover11").canClaim, false)
	end

	function tests.doubleClaimDoesNotPayTwice()
		local data = makeData()
		PetIndexMath.recordHatch(data, "Hamster", 100, EggTiers, PetIndexConfig)
		assertEqual(PetIndexMath.claimReward(data, "Discover1", EggTiers, PetIndexConfig).ok, true)
		local second = PetIndexMath.claimReward(data, "Discover1", EggTiers, PetIndexConfig)
		assertEqual(second.ok, false)
		assertEqual(second.reason, "AlreadyClaimed")
		assertEqual(data.coins, 100)
		assertEqual(data.eggs.BasicEgg, 3)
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
		assertEqual(data.eggs.BasicEgg, 3)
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
		assertEqual(snapshot.progressCount, 0)
		assertEqual(snapshot.progressTotal, 42)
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
		PetIndexMath.recordHatch(data, "Hamster", 100, EggTiers, PetIndexConfig)
		PetIndexMath.recordHatch(data, "Frog", 200, EggTiers, PetIndexConfig)
		data.petIndex.claimed.Discover1 = true
		local result = RebirthMath.applyRebirth(data, RebirthConfig, GameConfig, false)
		assertEqual(result.ok, true)
		assertEqual(data.petIndex.discovered.Hamster.hatchCount, 1)
		assertEqual(data.petIndex.discovered.Frog.firstAcquiredAt, 200)
		assertEqual(data.petIndex.progress.Hamster, nil)
		assertEqual(data.petIndex.progress.Frog, nil)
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

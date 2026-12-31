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
		pets = {},
		slots = { unlocked = 3, equipped = {} },
		cannon = { caliber = 1, fireRate = 1, shellBreaker = 1, autoFire = 0 },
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
		assertEqual(PetIndexConfig.MaxProcessedRewards, 4096)
		local expected = { 1, 3, 5, 8, 42 }
		local expectedNames = { "First Discovery", "Small Swarm", "Growing Collection", "Rare Round", "Complete Tier Collection" }
		for index, milestone in ipairs(PetIndexConfig.Milestones) do
			assertEqual(milestone.Name, expectedNames[index])
			assertEqual(milestone.RequiredUnique, expected[index])
			assertEqual(type(PetIndexMath.getRewardText(milestone)), "string")
			assertEqual(milestone.EggRewards, nil)
		end
		assertEqual(PetIndexConfig.Milestones[5].RequiredUnique, #activePetIds)
		local expectedCoins = { 100, 90, 250, 180, 860 }
		for index, milestone in ipairs(PetIndexConfig.Milestones) do
			assertEqual(milestone.Coins, expectedCoins[index])
		end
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
		local result = PetIndexMath.claimReward(data, "Discover11", EggTiers, PetIndexConfig)
		assertEqual(result.ok, true)
		assertEqual(result.rewardText, "860 Coins + 250 Shards + 5 Gems")
		assertEqual(data.coins, 870)
		assertEqual(data.shards, 255)
		assertEqual(data.gems, 6)
		assertEqual(data.eggs, nil)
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
		assertEqual(data.eggs, nil)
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
		assertEqual(data.eggs, nil)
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

	function tests.rebirthClearsProgressWithoutArchivingOrChangingLegacyHistory()
		local data = makeData()
		data.rebirths = 1
		data.totalHatches = 20
		data.coins = 1000
		data.pets = { { uid = "reset-me", petId = "StarterPup" } }
		local legacyHistory = {
			["1"] = {
				rebirth = 1,
				completedAt = 900,
				roundHatches = 7,
				discovered = { Hamster = { firstAcquiredAt = 10, hatchCount = 1 } },
				progress = { Hamster = true },
				claimed = { Discover1 = true },
				unknownFutureField = { keep = true },
			},
		}
		data.petIndex.history = legacyHistory
		PetIndexMath.recordHatch(data, "Hamster", 100, EggTiers, PetIndexConfig, "reward-1")
		PetIndexMath.recordHatch(data, "Frog", 200, EggTiers, PetIndexConfig, "reward-2")
		data.petIndex.claimed.Discover1 = true
		local result = RebirthMath.applyRebirth(data, RebirthConfig, GameConfig, false)
		assertEqual(result.ok, true)
		assertEqual(data.rebirths, 2)
		assertEqual(data.petIndex.discovered.Hamster.hatchCount, 1)
		assertEqual(data.petIndex.discovered.Frog.firstAcquiredAt, 200)
		assertEqual(data.petIndex.progress.Hamster, nil)
		assertEqual(data.petIndex.progress.Frog, nil)
		assertEqual(data.petIndex.claimed.Discover1, nil)
		assertEqual(data.petIndex.roundHatches, 0)
		assertEqual(#data.pets, 0)
		assertEqual(data.petIndex.history, legacyHistory)
		assertEqual(data.petIndex.history["2"], nil)
		assertEqual(data.petIndex.history["1"].completedAt, 900)
		assertEqual(data.petIndex.history["1"].unknownFutureField.keep, true)
		local snapshot = PetIndexMath.getSnapshot(data, EggTiers, PetIndexConfig)
		assertEqual(snapshot.history, nil)
		assertEqual(data.petIndex.history, legacyHistory)
		assertEqual(snapshot.collectionCount, 2)
		assertEqual(snapshot.progressCount, 0)
		assertEqual(getMilestone(snapshot, "Discover1").claimed, false)
		assertEqual(getMilestone(snapshot, "Discover1").canClaim, false)
		PetIndexMath.recordHatch(data, "Hamster", 300, EggTiers, PetIndexConfig, "reward-3")
		assertEqual(data.petIndex.discovered.Hamster.hatchCount, 2)
		assertEqual(data.petIndex.history, legacyHistory)
		assertEqual(data.petIndex.history["1"].discovered.Hamster.hatchCount, 1)
	end

	function tests.rewardUidPreventsDuplicateHatchAndRoundProgress()
		local data = makeData()
		local first = PetIndexMath.recordHatch(data, "Hamster", 100, EggTiers, PetIndexConfig, "reward-1")
		assertEqual(first.ok, true)
		assertEqual(first.duplicate, false)
		assertEqual(first.hatchCount, 1)
		assertEqual(data.petIndex.roundHatches, 1)
		assertEqual(data.petIndex.processedRewards["reward-1"], true)
		local duplicate = PetIndexMath.recordHatch(data, "Hamster", 200, EggTiers, PetIndexConfig, "reward-1")
		assertEqual(duplicate.ok, true)
		assertEqual(duplicate.duplicate, true)
		assertEqual(duplicate.hatchCount, 1)
		assertEqual(duplicate.newCollectionEntry, false)
		assertEqual(duplicate.newProgressEntry, false)
		assertEqual(data.petIndex.roundHatches, 1)
		local nextReward = PetIndexMath.recordHatch(data, "Hamster", 300, EggTiers, PetIndexConfig, "reward-2")
		assertEqual(nextReward.duplicate, false)
		assertEqual(nextReward.hatchCount, 2)
		assertEqual(data.petIndex.roundHatches, 2)
	end

	function tests.processedRewardLimitFailsClosedWithoutEvictionOrPartialHatch()
		local limitedConfig = {
			MaxProcessedRewards = 2,
			LegacyUidPrefix = PetIndexConfig.LegacyUidPrefix,
			Milestones = PetIndexConfig.Milestones,
		}
		local data = makeData()
		assertEqual(PetIndexMath.recordHatch(data, "Hamster", 100, EggTiers, limitedConfig, "reward-1").ok, true)
		assertEqual(PetIndexMath.recordHatch(data, "Frog", 200, EggTiers, limitedConfig, "reward-2").ok, true)
		assertEqual(data.petIndex.processedRewardCount, 2)
		data.pendingRewards[1] = { petUid = "reward-3", petId = "StarterPup", acquiredAt = 300 }
		local blocked = PetIndexMath.recordHatch(data, "StarterPup", 300, EggTiers, limitedConfig, "reward-3")
		assertEqual(blocked.ok, false)
		assertEqual(blocked.reason, "RewardRetentionLimit")
		assertEqual(data.petIndex.processedRewardCount, 2)
		assertEqual(data.petIndex.processedRewards["reward-3"], nil)
		assertEqual(data.petIndex.discovered.StarterPup, nil)
		assertEqual(data.petIndex.roundHatches, 2)
		assertEqual(#data.pendingRewards, 1)
		local retry = PetIndexMath.recordHatch(data, "Frog", 200, EggTiers, limitedConfig, "reward-2")
		assertEqual(retry.ok, true)
		assertEqual(retry.duplicate, true)
		assertEqual(data.petIndex.processedRewardCount, 2)
	end

	function tests.configured4096MarkerBoundaryPreservesEveryMarkerAndPendingReward()
		local data = makeData()
		data.petIndex.processedRewards = {}
		for index = 1, PetIndexConfig.MaxProcessedRewards do
			data.petIndex.processedRewards["reward-" .. index] = true
		end
		data.pendingRewards[1] = {
			petUid = "reward-4097",
			petId = "Hamster",
			acquiredAt = 4097,
		}
		local blocked = PetIndexMath.recordHatch(
			data,
			"Hamster",
			4097,
			EggTiers,
			PetIndexConfig,
			"reward-4097"
		)
		assertEqual(blocked.ok, false)
		assertEqual(blocked.reason, "RewardRetentionLimit")
		assertEqual(data.petIndex.processedRewardCount, 4096)
		assertEqual(data.petIndex.processedRewards["reward-1"], true)
		assertEqual(data.petIndex.processedRewards["reward-4096"], true)
		assertEqual(data.petIndex.processedRewards["reward-4097"], nil)
		assertEqual(#data.pendingRewards, 1)
		local retry = PetIndexMath.recordHatch(
			data,
			"Hamster",
			4096,
			EggTiers,
			PetIndexConfig,
			"reward-4096"
		)
		assertEqual(retry.duplicate, true)
		assertEqual(data.petIndex.processedRewardCount, 4096)
	end

	function tests.oversizedLegacyMarkersArePreservedAndBlockOnlyNewRewards()
		local limitedConfig = {
			MaxProcessedRewards = 2,
			LegacyUidPrefix = PetIndexConfig.LegacyUidPrefix,
			Milestones = PetIndexConfig.Milestones,
		}
		local data = makeData()
		data.petIndex.processedRewards = { ["reward-1"] = true, ["reward-2"] = true, ["reward-3"] = true }
		local blocked = PetIndexMath.recordHatch(data, "Hamster", 100, EggTiers, limitedConfig, "reward-4")
		assertEqual(blocked.ok, false)
		assertEqual(blocked.reason, "RewardRetentionLimit")
		assertEqual(data.petIndex.processedRewardCount, 3)
		assertEqual(data.petIndex.processedRewards["reward-1"], true)
		assertEqual(data.petIndex.processedRewards["reward-2"], true)
		assertEqual(data.petIndex.processedRewards["reward-3"], true)
		local retry = PetIndexMath.recordHatch(data, "Hamster", 100, EggTiers, limitedConfig, "reward-3")
		assertEqual(retry.duplicate, true)
		assertEqual(data.petIndex.processedRewardCount, 3)
	end

	function tests.archiveApiAndSnapshotHistoryAreRemoved()
		assertEqual(PetIndexMath.archiveRebirth, nil)
		local data = makeData()
		local empty = PetIndexMath.getSnapshot(data, EggTiers, PetIndexConfig)
		assertEqual(empty.history, nil)
		assertEqual(data.petIndex.history, nil)
		data.petIndex.history = { legacy = { unknownFutureField = "keep" } }
		local legacyHistory = data.petIndex.history
		local snapshot = PetIndexMath.getSnapshot(data, EggTiers, PetIndexConfig)
		assertEqual(snapshot.history, nil)
		assertEqual(data.petIndex.history, legacyHistory)
		assertEqual(data.petIndex.history.legacy.unknownFutureField, "keep")
	end

	function tests.legacyHistorySurvivesNormalizationUnchangedWithoutReplication()
		local data = makeData()
		data.rebirths = 3
		data.petIndex.history = {
			["1"] = {
				completedAt = 1000,
				roundHatches = 4,
				discovered = { Hamster = { firstAcquiredAt = 10, hatchCount = 2 } },
				progress = { Hamster = true },
				claimed = { Discover1 = true },
				unknownFutureField = { keep = true },
			},
			invalid = { discovered = {}, unknown = "preserve" },
			["99"] = { discovered = {}, unknown = "preserve" },
		}
		local legacyHistory = data.petIndex.history
		data.petIndex.processedRewards = { valid = true, invalid = false }
		local snapshot = PetIndexMath.getSnapshot(data, EggTiers, PetIndexConfig)
		assertEqual(snapshot.history, nil)
		assertEqual(data.petIndex.history, legacyHistory)
		assertEqual(data.petIndex.history["1"].unknownFutureField.keep, true)
		assertEqual(data.petIndex.history.invalid.unknown, "preserve")
		assertEqual(data.petIndex.history["99"].unknown, "preserve")
		assertEqual(data.petIndex.processedRewards.valid, true)
		assertEqual(data.petIndex.processedRewards.invalid, nil)
		assertEqual(data.petIndex.processedRewardCount, 1)
		data.petIndex.quarantinedRewards = { { reason = "keep", reward = { petId = "Frog" } } }
		data.petIndex.quarantinedPets = { { reason = "keep", pet = { petId = "Frog" } } }
		local quarantinedRewards = data.petIndex.quarantinedRewards
		local quarantinedPets = data.petIndex.quarantinedPets
		PetIndexMath.ensureData(data, EggTiers, PetIndexConfig)
		assertEqual(data.petIndex.history, legacyHistory)
		assertEqual(data.petIndex.history["1"].unknownFutureField.keep, true)
		assertEqual(data.petIndex.quarantinedRewards, quarantinedRewards)
		assertEqual(data.petIndex.quarantinedPets, quarantinedPets)
		assertEqual(snapshot.quarantinedRewards, nil)
		assertEqual(snapshot.quarantinedPets, nil)
	end

	return tests
end

return PetIndexMathSpec

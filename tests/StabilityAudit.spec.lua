local StabilityAuditSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function makeReward(uid)
	return {
		petUid = uid,
		petId = "Hamster",
		cycleId = 7,
		acquiredAt = 1000,
		tier = 3,
		rarity = "Rare",
		variant = "Base",
		compensationShards = 4,
		pityAfter = 9,
	}
end

local function makeData()
	return {
		version = 9,
		coins = 500,
		shards = 0,
		gems = 0,
		xp = 0,
		pets = {},
		slots = { unlocked = 3, equipped = {} },
		cannon = { caliber = 1, fireRate = 1, shellBreaker = 1, autoFire = 0, autoFireSpeed = 0 },
		pendingRewards = {},
		totalHatches = 0,
		totalLayerBreaks = 0,
		totalQuestClaims = 0,
		highestEggTier = 1,
		rebirths = 0,
		pity = 0,
		traitItems = {},
		rarityShards = { Common = 0 },
		processedReceipts = {},
		petIndex = {
			discovered = {},
			progress = {},
			claimed = {},
			processedRewards = {},
			roundHatches = 0,
		},
		quests = {},
	}
end

local function questProgress(data, metric)
	local total = 0
	for _, group in pairs(data.quests) do
		if type(group) == "table" and type(group.progress) == "table" then
			total += tonumber(group.progress[metric]) or 0
		end
	end
	return total
end

local function snapshot(data)
	return {
		pets = #data.pets,
		totalHatches = data.totalHatches,
		xp = data.xp,
		shards = data.shards,
		pity = data.pity,
		highestEggTier = data.highestEggTier,
		indexHatches = data.petIndex.discovered.Hamster.hatchCount,
		roundHatches = data.petIndex.roundHatches,
		questHatches = questProgress(data, "hatch"),
		questDiscoveries = questProgress(data, "discovery"),
		processed = data.petIndex.processedRewards["reward-1"],
		pending = #data.pendingRewards,
	}
end

local function assertSnapshot(actual, expected)
	for key, value in pairs(expected) do
		assertEqual(actual[key], value, key)
	end
end

function StabilityAuditSpec.run(
	HatchRewardMath,
	PetIndexMath,
	PetIndexConfig,
	EggTiers,
	BossEggMath,
	BossEggConfig,
	QuestMath,
	QuestConfig,
	PetCombatMath,
	PlayerDataMath,
	RebirthMath,
	RebirthConfig,
	GameConfig,
	BossMath
)
	local tests = {}

	local function enqueue(data, reward)
		return HatchRewardMath.enqueue(data.pendingRewards, reward, data.petIndex.processedRewards)
	end

	local function recordIndexAtomic(data, reward, failureBoundary)
		local validationError = PetCombatMath.validatePetGrant(data, {
			uid = reward.petUid,
			petId = reward.petId,
			rarity = reward.rarity,
			tier = reward.tier,
			variant = reward.variant,
			trait = reward.trait,
			acquiredAt = reward.acquiredAt,
		}, EggTiers.Pets)
		if validationError then
			error(validationError)
		end
		local result = nil
		local ok, err = PlayerDataMath.updateAtomic(data, function(current)
			if failureBoundary == "beforeMarker" then
				error("injected before marker")
			end
			result = PetIndexMath.recordHatch(
				current,
				reward.petId,
				reward.acquiredAt,
				EggTiers,
				PetIndexConfig,
				reward.petUid
			)
			if failureBoundary == "afterMarker" then
				error("injected after marker")
			end
			if result.ok and not result.duplicate then
				current.shards += tonumber(reward.compensationShards) or 0
				current.pity = tonumber(reward.pityAfter) or current.pity
				current.totalHatches += 1
				current.highestEggTier = math.max(current.highestEggTier, tonumber(reward.tier) or 1)
				BossEggMath.addHatchXp(current, BossEggConfig)
				if failureBoundary == "afterXpBeforeQuests" then
					error("injected after XP before quests")
				end
				QuestMath.addProgress(current, "hatch", 1, QuestConfig, reward.acquiredAt)
				if result.newCollectionEntry then
					QuestMath.addProgress(current, "discovery", 1, QuestConfig, reward.acquiredAt)
				end
			end
		end)
		if not ok then
			error(err)
		end
		return result
	end

	local function addPetAtomic(data, reward, failureBoundary)
		local ok, err = PlayerDataMath.updateAtomic(data, function(current)
			if PetCombatMath.findPet(current, reward.petUid) then
				return
			end
			table.insert(current.pets, {
				uid = reward.petUid,
				petId = reward.petId,
				rarity = reward.rarity,
				tier = reward.tier,
				variant = reward.variant,
				trait = reward.trait,
				acquiredAt = reward.acquiredAt,
			})
			if failureBoundary == "duringPetGrant" then
				error("injected during pet grant")
			end
			current.slots.equipped[1] = reward.petUid
		end)
		if not ok then
			error(err)
		end
	end

	local function acknowledgeAtomic(data, reward, failureBoundary)
		local acknowledged = false
		local ok, err = PlayerDataMath.updateAtomic(data, function(current)
			acknowledged = HatchRewardMath.acknowledge(current, reward)
			if failureBoundary == "duringAcknowledge" then
				error("injected during acknowledge")
			end
		end)
		if not ok then
			error(err)
		end
		return acknowledged
	end

	local function grant(data, reward, skipPet)
		local result = recordIndexAtomic(data, reward)
		if not skipPet then
			addPetAtomic(data, reward)
		end
		return result
	end

	function tests.duplicateUidAfterAcknowledgeHasNoAdditionalEffect()
		local data = makeData()
		local reward = makeReward("reward-1")
		assertEqual(enqueue(data, reward), true)
		assertEqual(grant(data, reward).duplicate, false)
		assertEqual(HatchRewardMath.acknowledge(data, reward), true)
		local expected = snapshot(data)
		assertEqual(expected.pets, 1)
		assertEqual(expected.totalHatches, 1)
		assertEqual(expected.xp, 10)
		assertEqual(expected.indexHatches, 1)
		assertEqual(expected.pending, 0)
		assertEqual(expected.processed, true)

		assertEqual(enqueue(data, reward), false)
		assertSnapshot(snapshot(data), expected)
		data.pets = {}
		local recycled = snapshot(data)
		assertEqual(recycled.pets, 0)
		assertEqual(recycled.totalHatches, 1)
		assertEqual(recycled.xp, 10)
		assertEqual(enqueue(data, reward), false)
		assertSnapshot(snapshot(data), recycled)
	end

	function tests.interruptionBeforeAcknowledgeRetriesExactlyOnce()
		local data = makeData()
		local reward = makeReward("reward-1")
		assertEqual(enqueue(data, reward), true)
		assertEqual(grant(data, reward).duplicate, false)
		local interrupted = snapshot(data)
		assertEqual(interrupted.pending, 1)
		assertEqual(interrupted.processed, true)

		assertEqual(grant(data, data.pendingRewards[1]).duplicate, true)
		assertSnapshot(snapshot(data), interrupted)
		assertEqual(HatchRewardMath.acknowledge(data, reward), true)
		local completed = snapshot(data)
		assertEqual(completed.pending, 0)
		assertEqual(completed.pets, 1)
		assertEqual(completed.totalHatches, 1)
		assertEqual(completed.xp, 10)
		assertEqual(completed.indexHatches, 1)
		assertEqual(completed.processed, true)
		assertEqual(completed.questHatches, interrupted.questHatches)
		assertEqual(completed.questDiscoveries, interrupted.questDiscoveries)

		local crashed = makeData()
		assertEqual(enqueue(crashed, reward), true)
		assertEqual(grant(crashed, reward, true).duplicate, false)
		local beforeRetry = snapshot(crashed)
		assertEqual(beforeRetry.pets, 0)
		assertEqual(beforeRetry.pending, 1)
		assertEqual(beforeRetry.totalHatches, 1)
		assertEqual(grant(crashed, crashed.pendingRewards[1]).duplicate, true)
		assertEqual(HatchRewardMath.acknowledge(crashed, reward), true)
		local healed = snapshot(crashed)
		assertEqual(healed.pets, 1)
		assertEqual(healed.pending, 0)
		assertEqual(healed.totalHatches, 1)
		assertEqual(healed.xp, 10)
		assertEqual(healed.indexHatches, 1)
		assertEqual(healed.questHatches, beforeRetry.questHatches)
		assertEqual(healed.questDiscoveries, beforeRetry.questDiscoveries)
	end

	function tests.everyRewardFailureBoundaryRetriesToExactlyOneCompleteGrant()
		local function runBoundary(data, reward, failureBoundary)
			recordIndexAtomic(data, reward, failureBoundary)
			if failureBoundary == "beforePetGrant" then
				error("injected before pet grant")
			end
			addPetAtomic(data, reward, failureBoundary)
			if failureBoundary == "afterPetGrantBeforeAck" then
				error("injected after pet grant before acknowledge")
			end
			acknowledgeAtomic(data, reward, failureBoundary)
		end

		local control = makeData()
		local controlReward = makeReward("reward-1")
		assertEqual(enqueue(control, controlReward), true)
		runBoundary(control, controlReward)
		local expected = snapshot(control)
		assertEqual(expected.pets, 1)
		assertEqual(expected.totalHatches, 1)
		assertEqual(expected.xp, 10)
		assertEqual(expected.indexHatches, 1)
		assertEqual(expected.pending, 0)

		local boundaries = {
			"beforeMarker",
			"afterMarker",
			"afterXpBeforeQuests",
			"beforePetGrant",
			"duringPetGrant",
			"afterPetGrantBeforeAck",
			"duringAcknowledge",
		}
		for _, boundary in ipairs(boundaries) do
			local data = makeData()
			local reward = makeReward("reward-1")
			assertEqual(enqueue(data, reward), true, boundary)
			local ok = pcall(runBoundary, data, reward, boundary)
			assertEqual(ok, false, boundary .. " did not inject a failure")
			assertEqual(#data.pendingRewards, 1, boundary .. " lost the pending reward")
			runBoundary(data, data.pendingRewards[1])
			assertSnapshot(snapshot(data), expected)
			assertEqual(enqueue(data, reward), false, boundary .. " accepted a duplicate")
			assertSnapshot(snapshot(data), expected)
		end
	end

	function tests.saveFailureAfterAcknowledgeCannotReopenProcessedUid()
		local data = makeData()
		local reward = makeReward("reward-1")
		assertEqual(enqueue(data, reward), true)
		grant(data, reward)
		assertEqual(acknowledgeAtomic(data, reward), true)
		local expected = snapshot(data)
		local persisted = nil
		local saveAllowed = false
		local function saveSnapshot()
			if not saveAllowed then
				return false
			end
			persisted = snapshot(data)
			return true
		end
		assertEqual(saveSnapshot(), false)
		assertEqual(persisted, nil)
		assertEqual(enqueue(data, reward), false)
		assertSnapshot(snapshot(data), expected)
		saveAllowed = true
		assertEqual(saveSnapshot(), true)
		assertSnapshot(persisted, expected)
		assertEqual(enqueue(data, reward), false)
		assertSnapshot(snapshot(data), expected)
	end

	function tests.legacyRewardCompletesFullGrantPathAndDuplicateIsQuarantined()
		local data = makeData()
		local legacy = makeReward(nil)
		assertEqual(enqueue(data, legacy), true)
		local migrated = HatchRewardMath.migrateLegacyData(data, PetIndexConfig)
		assertEqual(migrated.rewardsRepaired, 1)
		local repaired = data.pendingRewards[1]
		assertEqual(type(repaired.petUid), "string")
		grant(data, repaired)
		assertEqual(acknowledgeAtomic(data, repaired), true)
		local storedPet = PetCombatMath.findPet(data, repaired.petUid)
		assertEqual(type(storedPet), "table")
		assertEqual(storedPet.uid, repaired.petUid)
		local inventoryRows = {
			{ uid = storedPet.uid, acquiredAt = storedPet.acquiredAt },
			{ uid = "another-pet", acquiredAt = storedPet.acquiredAt },
		}
		local sortOk, sortErr = pcall(function()
			table.sort(inventoryRows, function(left, right)
				if left.acquiredAt == right.acquiredAt then
					return left.uid < right.uid
				end
				return left.acquiredAt < right.acquiredAt
			end)
		end)
		assertEqual(sortOk, true, tostring(sortErr))
		local expected = snapshot(data)
		assertEqual(expected.pets, 1)
		assertEqual(expected.totalHatches, 1)
		assertEqual(expected.xp, 10)
		assertEqual(expected.indexHatches, 1)

		local reintroduced = makeReward(nil)
		assertEqual(enqueue(data, reintroduced), true)
		local duplicateMigration = HatchRewardMath.migrateLegacyData(data, PetIndexConfig)
		assertEqual(duplicateMigration.rewardsQuarantined, 1)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(#data.petIndex.quarantinedRewards, 1)
		assertEqual(data.petIndex.quarantinedRewards[1].reward.petId, "Hamster")
		assertSnapshot(snapshot(data), expected)
		local indexSnapshot = PetIndexMath.getSnapshot(data, EggTiers, PetIndexConfig)
		assertEqual(indexSnapshot.quarantinedRewards, nil)
		assertEqual(indexSnapshot.quarantinedPets, nil)
	end

	function tests.petUidCollisionFailsBeforeIndexMutation()
		local data = makeData()
		data.pets[1] = { uid = "shared-uid", petId = "Frog", acquiredAt = 999 }
		local reward = makeReward("shared-uid")
		assertEqual(enqueue(data, reward), true)
		local ok, err = pcall(recordIndexAtomic, data, reward)
		assertEqual(ok, false)
		assertEqual(string.find(err, "PetUidCollision", 1, true) ~= nil, true)
		assertEqual(data.totalHatches, 0)
		assertEqual(data.xp, 0)
		assertEqual(#data.pets, 1)
		assertEqual(#data.pendingRewards, 1)
		assertEqual(data.petIndex.discovered.Hamster, nil)
		assertEqual(data.petIndex.processedRewards["shared-uid"], nil)
	end

	function tests.v7ToV8MigrationPreservesXpScaleAndLegacyHistory()
		local history = { ["1"] = { unknownFutureField = { keep = true } } }
		local missing = { version = 7, totalHatches = 30, petIndex = { history = history } }
		PlayerDataMath.migrateV8(missing, BossEggConfig)
		assertEqual(missing.xp, 300)
		assertEqual(missing.petIndex.history, history)

		local existing = { version = 7, totalHatches = 999, xp = 40, petIndex = { history = history } }
		PlayerDataMath.migrateV8(existing, BossEggConfig)
		assertEqual(existing.xp, 40)
		assertEqual(existing.petIndex.history, history)

		local large = { version = 7, totalHatches = 1000000 }
		PlayerDataMath.migrateV8(large, BossEggConfig)
		assertEqual(large.xp, 10000000)
		assertEqual(BossEggMath.getLevelStatus(large.xp, BossEggConfig).level, 80)
		assertEqual(large.xp > 34760, true)

		local invalid = { version = 7, totalHatches = -20, petIndex = { history = history } }
		PlayerDataMath.migrateV8(invalid, BossEggConfig)
		assertEqual(invalid.xp, 0)
		assertEqual(invalid.petIndex.history, history)
	end

	function tests.rebirthGuardsPreserveXpMarkersAndLegacyHistory()
		local data = makeData()
		data.totalHatches = 10
		data.xp = 300
		data.pets = { { uid = "keep", petId = "Hamster" } }
		data.petIndex.processedRewards["reward-1"] = true
		local history = { legacy = { unknownFutureField = "keep" } }
		data.petIndex.history = history
		data.pendingRewards = { makeReward("reward-2") }

		local active = RebirthMath.applyRebirth(data, RebirthConfig, GameConfig, true)
		assertEqual(active.ok, false)
		assertEqual(active.reason, "CycleActive")
		assertEqual(data.rebirths, 0)
		assertEqual(data.coins, 500)
		assertEqual(#data.pets, 1)

		local pending = RebirthMath.applyRebirth(data, RebirthConfig, GameConfig, false)
		assertEqual(pending.ok, false)
		assertEqual(pending.reason, "RewardsPending")
		assertEqual(data.rebirths, 0)
		assertEqual(data.xp, 300)
		assertEqual(#data.pets, 1)

		data.pendingRewards = {}
		local applied = RebirthMath.applyRebirth(data, RebirthConfig, GameConfig, false)
		assertEqual(applied.ok, true)
		assertEqual(data.rebirths, 1)
		assertEqual(data.xp, 300)
		assertEqual(data.petIndex.processedRewards["reward-1"], true)
		assertEqual(data.petIndex.history, history)
		assertEqual(data.petIndex.history.legacy.unknownFutureField, "keep")
	end

	function tests.layerGuardsAllowExactlyOneRewardPerLayer()
		local cycle = {
			id = 7,
			currentLayer = 1,
			layers = { { hp = 5 }, { hp = 5 } },
			rewards = { 0, 0 },
		}
		local function attempt(cycleId, layerIndex)
			if cycle.id ~= cycleId or cycle.currentLayer ~= layerIndex then
				return false
			end
			local layer = cycle.layers[layerIndex]
			local remaining, _, broken = BossMath.damageLayer(layer.hp, 5)
			layer.hp = remaining
			if broken then
				cycle.rewards[layerIndex] += 1
				cycle.currentLayer = if layerIndex < #cycle.layers then layerIndex + 1 else nil
			end
			return true
		end

		assertEqual(attempt(7, 1), true)
		assertEqual(attempt(7, 1), false)
		assertEqual(attempt(7, 1), false)
		assertEqual(cycle.rewards[1], 1)
		assertEqual(cycle.rewards[2], 0)
		assertEqual(attempt(6, 2), false)
		assertEqual(cycle.rewards[2], 0)
		assertEqual(attempt(7, 2), true)
		assertEqual(attempt(7, 2), false)
		assertEqual(cycle.rewards[1], 1)
		assertEqual(cycle.rewards[2], 1)
	end

	return tests
end

return StabilityAuditSpec

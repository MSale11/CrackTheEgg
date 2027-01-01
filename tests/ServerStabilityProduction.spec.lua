local ServerStabilityProductionSpec = {}

local function assertTrue(value, message)
	if value ~= true then
		error(message or "Expected true", 2)
	end
end

local function assertFalse(value, message)
	if value ~= false then
		error(message or "Expected false", 2)
	end
end

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function copyValue(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in pairs(value) do
		copy[key] = copyValue(child)
	end
	return copy
end

local function legacyReward(overrides)
	local reward = {
		petId = "Hamster",
		cycleId = 7,
		acquiredAt = 1000,
		tier = 1,
		rarity = "Common",
		variant = "Base",
		compensationShards = 0,
		pityAfter = 0,
	}
	for key, value in pairs(overrides or {}) do
		reward[key] = value
	end
	return reward
end

local function modernReward(uid, overrides)
	local reward = legacyReward(overrides)
	reward.petUid = uid
	return reward
end

function ServerStabilityProductionSpec.run(M, H)
	local DataManager = M.DataManager
	local ReceiptHandler = M.ReceiptHandler
	local HatchPoolService = M.HatchPoolService
	local PetIndexService = M.PetIndexService
	local TeamService = M.TeamService
	local CannonService = M.CannonService
	local PetCombatService = M.PetCombatService
	local QuestService = M.QuestService
	local MonetizationService = M.MonetizationService
	local PetCombatMath = M.PetCombatMath
	local HatchRewardMath = M.HatchRewardMath
	local HatchMath = M.HatchMath
	local EggTiers = M.EggTiers
	local RemoteSchemas = M.RemoteSchemas
	local SchemaValidate = M.SchemaValidate
	local GameConfig = M.GameConfig
	local BossEggConfig = M.BossEggConfig
	local tests = {}

	local function preparePlayer(userId)
		local player = H.player(userId)
		local data = DataManager.loadPlayer(player)
		assertTrue(type(data) == "table", "Load failed: " .. tostring(data))
		TeamService.__testSetStation(userId, { slotModels = {}, slots = {} })
		HatchPoolService.__testSetRemotes({ HatchResult = H.remote("HatchResult") })
		return player, data
	end

	local function enqueuePending(player, reward)
		DataManager.updatePlayerAtomic(player, function(data)
			assertTrue(HatchRewardMath.enqueue(data.pendingRewards, reward, data.petIndex.processedRewards))
		end)
	end

	local function claim(player, presentReveal)
		return HatchPoolService.__testClaimPendingRewards(player, presentReveal == true)
	end

	local function eventCount(name)
		local count = 0
		for _, event in ipairs(H.events) do
			if event.name == name then
				count += 1
			end
		end
		return count
	end

	local function assertSingleAudio(kind)
		assertEqual(eventCount("GameplayAudio"), 1)
		for _, event in ipairs(H.events) do
			if event.name == "GameplayAudio" then
				assertEqual(event.kind, kind)
				return
			end
		end
		error("Missing gameplay audio event", 2)
	end

	local function assertInventoryValid(player)
		local snapshot = TeamService.getInventorySnapshot(player)
		local ok, errs = SchemaValidate.validate(RemoteSchemas.Snapshots.Inventory, snapshot)
		assertTrue(ok, table.concat(errs or {}, "; "))
		return snapshot
	end

	local function equipHamster(player, uid)
		DataManager.updatePlayerAtomic(player, function(data)
			data.slots.unlocked = 1
			table.insert(data.pets, {
				uid = uid,
				petId = "Hamster",
				acquiredAt = 1,
				rarity = "Common",
				tier = 1,
				variant = "Base",
			})
			data.slots.equipped[1] = uid
		end)
	end

	local function setupBoss(player, withArmor, withWeakspot)
		local layerPart = {
			Position = Vector3.new(0, 0, 0),
			Size = Vector3.new(20, 20, 20),
			CFrame = nil,
		}
		local armorPart = {
			Position = Vector3.new(0, 0, 0),
			Size = Vector3.new(2, 2, 2),
			CFrame = nil,
		}
		function armorPart:IsA(className)
			return className == "BasePart"
		end
		function armorPart:GetAttribute(name)
			local values = { ArmorPlate = true, ArmorActive = true, ArmorSurfaceValid = true, ArmorIndex = 1 }
			return values[name]
		end
		local weakspotPart = { Position = Vector3.new(0, 0, 0) }
		function weakspotPart:GetAttribute(name)
			return if name == "WeakspotActive" then true else nil
		end
		local layerModel = { PrimaryPart = layerPart }
		function layerModel:FindFirstChild(name)
			if withWeakspot and (name == "Boss_WeakspotAnchor" or name == "WeakspotVisual_1") then
				return weakspotPart
			end
			return nil
		end
		function layerModel:GetDescendants()
			return withArmor and { armorPart } or {}
		end
		function layerModel:GetAttribute()
			return nil
		end
		local bossModel = {}
		local world = { Parent = true }
		function world:FindFirstChild(name)
			return if name == "EggBoss" then bossModel else nil
		end
		H.remember(TeamService, "getWorld")
		TeamService.getWorld = function()
			return world
		end
		H.remember(TeamService, "isPlayerSeated")
		TeamService.isPlayerSeated = function()
			return true
		end
		H.remember(TeamService, "aimCannon")
		TeamService.aimCannon = function() end
		H.remember(TeamService, "getMuzzlePosition")
		TeamService.getMuzzlePosition = function()
			return Vector3.new(0, 0, 0)
		end
		H.remember(TeamService, "getStationModels")
		TeamService.getStationModels = function()
			return {}
		end
		H.remember(TeamService, "getPetProjectilePosition")
		TeamService.getPetProjectilePosition = function()
			return Vector3.new(0, 0, 100)
		end
		H.remember(GameConfig.Turret, "ShotSoundId")
		GameConfig.Turret.ShotSoundId = ""
		local entry = {
			userId = player.UserId,
			player = player,
			connected = true,
			damage = 0,
			eligible = true,
			pity = 0,
		}
		HatchPoolService.__testSetPoolEntry(player.UserId, entry)
		local boss = {
			cycleId = 9000 + player.UserId,
			tier = 1,
			startedAt = os.clock(),
			participants = { entry },
			combos = {},
			active = true,
			transitioning = false,
			currentLayer = 1,
			layers = { { name = "Layer", hp = 1000, maxHP = 1000, element = "Neutral" } },
			layerModels = { [1] = layerModel },
			weakspotStates = if withWeakspot
				then { [1] = { { directionIndex = 1, hits = 0, active = true, expiresAt = os.clock() + 60 } } }
				else {},
			armorCrackUntil = 0,
			weakspotMarkUntil = 0,
			spinMultiplier = 1,
			totalHP = 1000,
			lobbyDps = 0,
			lobbyLevel = 1,
		}
		HatchPoolService.__testSetBoss(boss)
		HatchPoolService.__testSetRemotes({
			HatchResult = H.remote("HatchResult"),
			StateChanged = H.remote("StateChanged"),
			LayerBroken = H.remote("LayerBroken"),
		})
		return boss, entry
	end

	local function failNextSave(player)
		H.store.failBeforeNext = GameConfig.DataStore.MaxRetries
		assertEqual(DataManager.savePlayer(player), false)
	end

	local function setupFinishBoss(player)
		HatchPoolService.__testClearPool()
		H.remember(GameConfig.Boss, "HatchCelebrationDuration")
		GameConfig.Boss.HatchCelebrationDuration = 1000000
		local entry = {
			userId = player.UserId,
			player = player,
			connected = true,
			damage = 100,
			eligible = true,
			pity = 0,
			rarityLuckBonus = 0,
		}
		HatchPoolService.__testSetPoolEntry(player.UserId, entry)
		HatchPoolService.__testSetBoss({
			cycleId = 7700 + player.UserId,
			tier = 1,
			startedAt = os.clock(),
			participants = { entry },
			combos = {},
			active = true,
			transitioning = false,
			layerModels = {},
		})
		return entry
	end

	local function setRewardContext(player, pity, luck)
		DataManager.updatePlayer(player, function(data)
			data.pity = pity
			data.monetization.rarityLuck = { stacks = luck, expiresAt = os.time() + 900 }
		end)
	end

	local function assertLuckyRoll(pity, luck)
		local lucky = HatchMath.rollRarity(50, pity, luck, EggTiers.Rarities, GameConfig.Hatch)
		local neutral = HatchMath.rollRarity(50, pity, 0, EggTiers.Rarities, GameConfig.Hatch)
		assertEqual(lucky, "Rare")
		assertEqual(neutral, "Common")
		return lucky
	end

	local function recoverAndClaim(player, lockLost)
		if lockLost then
			H.store.lockLostAll = false
			H.store:expireSessions()
		end
		local recovered = DataManager.loadPlayer(player)
		assertTrue(type(recovered) == "table", "Reward recovery load failed")
		TeamService.__testSetStation(player.UserId, { slotModels = {}, slots = {} })
		assertEqual(claim(player, true), true)
		assertEqual(#recovered.pets, 1)
		assertEqual(recovered.pets[1].rarity, "Rare")
		assertEqual(recovered.totalHatches, 1)
		assertEqual(recovered.pity, 18)
		assertEqual(#recovered.pendingRewards, 0)
		assertEqual(eventCount("HatchResult"), 1)
		assertEqual(claim(player, true), true)
		assertEqual(#recovered.pets, 1, "Recovery retry duplicated the pet")
		assertEqual(recovered.totalHatches, 1, "Recovery retry duplicated the hatch")
		assertEqual(eventCount("HatchResult"), 1, "Recovery retry duplicated presentation")
	end

	local function induceMainLockLoss(player)
		local session = DataManager.__testGetSession(player.UserId)
		H.store.lockLostWhen = function(outgoing)
			return outgoing.session ~= nil and outgoing.session.id == session.sessionId
		end
		assertEqual(DataManager.savePlayer(player), false)
		assertEqual(DataManager.__testGetSession(player.UserId).lockLost, true)
	end

	local function deferredCount(userId)
		local envelope = DataManager.__testGetDeferredEnvelope(userId)
		local count = 0
		for _ in pairs(envelope.entitlements) do
			count += 1
		end
		return count, envelope
	end

	local function singleDeferred(userId)
		local count, envelope = deferredCount(userId)
		assertEqual(count, 1)
		for entitlementId, entitlement in pairs(envelope.entitlements) do
			return entitlementId, entitlement
		end
		error("Missing deferred entitlement")
	end

	local function rejoinDeferred(player)
		H.store:expireSessions()
		local recovered = DataManager.loadPlayer(player)
		assertTrue(type(recovered) == "table", "Deferred rejoin failed")
		TeamService.__testSetStation(player.UserId, { slotModels = {}, slots = {} })
		return recovered
	end

	local function prepareDurableDeferred(userId)
		local player, data = preparePlayer(userId)
		setRewardContext(player, 17, 4)
		assertEqual(DataManager.savePlayer(player), true)
		setupFinishBoss(player)
		H.setRandomNumber(0.5)
		induceMainLockLoss(player)
		HatchPoolService.__testFinishHatch()
		local entitlementId = singleDeferred(player.UserId)
		return player, data, entitlementId
	end

	local function makeDeferredEntitlement(userId, entitlementId, acquiredAt)
		return M.RewardRollMath.createEntitlement(
			7700 + userId,
			1,
			{ rewardTier = 1, damageShare = 1, tierPenalty = 0 },
			entitlementId,
			acquiredAt,
			true
		)
	end

	local function makeForeignData(player)
		local key = GameConfig.DataStore.KeyPrefix .. tostring(player.UserId)
		local foreign = copyValue(H.store.data[key])
		foreign.pity = 40
		foreign.xp = 999
		foreign.totalHatches = 7
		foreign.pendingRewards = {}
		foreign.pets = {
			{
				uid = "foreign-pet-" .. tostring(player.UserId),
				petId = "Hamster",
				acquiredAt = 50,
				rarity = "Epic",
				tier = 2,
				variant = "Base",
			},
		}
		foreign.slots.unlocked = 1
		foreign.slots.equipped = { [1] = foreign.pets[1].uid }
		foreign.monetization.rarityLuck = { stacks = 0, expiresAt = 0 }
		foreign.session = { id = "other-server", updatedAt = os.time(), revision = 99 }
		return key, foreign
	end

	local function assertUnrolledDeferred(userId, rolledUid)
		assertTrue(type(rolledUid) == "string" and rolledUid ~= "", "Missing rolled reward UID")
		local entitlementId, entitlement = singleDeferred(userId)
		assertEqual(entitlementId, rolledUid)
		assertEqual(entitlement.pityAfter, nil)
		assertEqual(entitlement.rarity, nil)
		assertEqual(entitlement.petId, nil)
		assertEqual(entitlement.skipReveal, true)
		return entitlementId
	end

	local function assertAuthoritativeDeferredRejoin(player, rolledUid, entitlementId)
		H.setRandomNumber(0.1)
		local recovered = rejoinDeferred(player)
		assertEqual(recovered.pity, 40)
		assertEqual(recovered.xp, 999)
		assertEqual(#recovered.pets, 1)
		assertEqual(recovered.totalHatches, 7)
		assertEqual(#recovered.pendingRewards, 1)
		assertEqual(recovered.pendingRewards[1].petUid, entitlementId)
		assertEqual(recovered.pendingRewards[1].petUid, rolledUid)
		assertEqual(recovered.pendingRewards[1].rarity, "Common")
		assertEqual(recovered.pendingRewards[1].pityAfter, 41)
		assertEqual(deferredCount(player.UserId), 0)
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 0)
		assertEqual(claim(player, true), true)
		assertEqual(recovered.pity, 41)
		assertEqual(recovered.xp, 1009)
		assertEqual(#recovered.pets, 2)
		assertEqual(recovered.totalHatches, 8)
		assertEqual(eventCount("HatchResult"), 1)
		assertEqual(claim(player, true), true)
		assertEqual(recovered.pity, 41)
		assertEqual(recovered.xp, 1009)
		assertEqual(#recovered.pets, 2)
		assertEqual(recovered.totalHatches, 8)
		assertEqual(eventCount("HatchResult"), 1)
	end

	local function preparePendingHandoff(userId, pendingReward, entitlementIds)
		local player, data = preparePlayer(userId)
		DataManager.updatePlayer(player, function(current)
			current.pity = 17
			current.monetization.rarityLuck = { stacks = 0, expiresAt = 0 }
		end)
		enqueuePending(player, pendingReward)
		assertEqual(DataManager.savePlayer(player), true)
		for index, entitlementId in ipairs(entitlementIds) do
			assertEqual(DataManager.deferReward(userId, makeDeferredEntitlement(userId, entitlementId, index)), true)
		end
		return player, data
	end

	function tests.saveCallerWaitsForItsOwnRevision()
		local player = preparePlayer(1001)
		local store = H.store
		DataManager.updatePlayer(player, function(data)
			data.coins = 1
		end)
		store.holdAll = true
		local firstDone = false
		local secondDone = false
		local secondStarted = false
		local firstResult = nil
		local secondResult = nil
		H.spawn(function()
			firstResult = DataManager.savePlayer(player)
			firstDone = true
		end)
		H.runUntil(function()
			return store:pendingHolds() == 1
		end)
		DataManager.updatePlayer(player, function(data)
			data.coins = 2
		end)
		H.spawn(function()
			secondStarted = true
			secondResult = DataManager.savePlayer(player)
			secondDone = true
		end)
		H.runUntil(function()
			return secondStarted
		end)
		store:releaseNext()
		H.runUntil(function()
			return secondDone or (store.calls >= 3 and store:pendingHolds() > 0)
		end)
		local returnedBeforeOwnSave = secondDone and store.calls < 3
		store:releaseAll()
		H.runUntil(function()
			return firstDone and secondDone
		end)
		assertFalse(returnedBeforeOwnSave, "Second caller inherited the first save result")
		assertEqual(firstResult, true)
		assertEqual(secondResult, true)
		assertEqual(store.calls, 3, "Load plus two independent saves")
		assertEqual(store:latest().coins, 2)
		assertEqual(store:latest().session.revision, 2)
		assertEqual(DataManager.__testGetSession(player.UserId).persistedRevision, 2)
	end

	function tests.receiptDoesNotGrantWhenSessionDisappearsDuringSave()
		local player = preparePlayer(1002)
		local offer = M.MonetizationConfig.Offers.ServerLuckBoost
		H.remember(offer, "StoreId")
		offer.StoreId = 990002
		ReceiptHandler.init()
		local store = H.store
		local writesBefore = #store.writes
		store.holdAll = true
		local decision = nil
		local done = false
		H.spawn(function()
			decision = game:GetService("MarketplaceService").ProcessReceipt({
				PlayerId = player.UserId,
				ProductId = offer.StoreId,
				ReceiptId = "receipt-missing-session",
			})
			done = true
		end)
		H.runUntil(function()
			return store:pendingHolds() == 1
		end)
		DataManager.__testRemoveSession(player.UserId)
		store:releaseAll()
		H.runUntil(function()
			return done
		end)
		assertEqual(decision, Enum.ProductPurchaseDecision.NotProcessedYet)
		assertEqual(eventCount("PurchaseGranted"), 0)
		assertEqual(#store.writes, writesBefore, "A removed session must not be written as a successful save")
	end

	function tests.finishHatchDoesNotClaimFailedRewardSave()
		local player, data = preparePlayer(1003)
		HatchPoolService.__testSetBoss({
			cycleId = 77,
			tier = 1,
			startedAt = os.clock(),
			participants = {
				{ userId = player.UserId, player = player, connected = true, damage = 100, eligible = true },
			},
			combos = {},
			active = true,
			transitioning = false,
			layerModels = {},
		})
		H.store.failBeforeNext = GameConfig.DataStore.MaxRetries
		HatchPoolService.__testFinishHatch()
		assertEqual(#data.pets, 0)
		assertEqual(data.totalHatches, 0)
		assertEqual(#data.pendingRewards, 1, "Failed durable enqueue retains the local pending reward")
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 1)
		assertEqual(eventCount("HatchResult"), 0)
		local session = DataManager.__testGetSession(player.UserId)
		assertEqual(session.saveFailed, true)
		local ok = pcall(DataManager.updatePlayer, player, function() end)
		assertFalse(ok, "Mutation continued after save failure")
	end

	function tests.finishHatchAfterSaveFailurePreservesLuckyOfflineReward()
		local player, data = preparePlayer(3001)
		setRewardContext(player, 17, 4)
		assertLuckyRoll(17, 4)
		setupFinishBoss(player)
		H.setRandomNumber(0.5)
		failNextSave(player)
		HatchPoolService.__testFinishHatch()
		assertEqual(#data.pets, 0)
		assertEqual(data.totalHatches, 0)
		assertEqual(#data.pendingRewards, 0)
		local offline = DataManager.__testGetOfflineRewards(player.UserId)
		assertEqual(#offline, 1, "Pre-existing save failure skipped queueReward")
		assertEqual(offline[1].rarity, "Rare", "Rarity luck fell back to a neutral roll")
		assertEqual(offline[1].pityAfter, 18)
		assertEqual(eventCount("HatchResult"), 0)
		recoverAndClaim(player, false)
	end

	function tests.finishHatchAfterLockLossDefersRollUntilAuthoritativeRejoin()
		local player, data = preparePlayer(3002)
		setRewardContext(player, 17, 4)
		assertLuckyRoll(17, 4)
		assertEqual(DataManager.savePlayer(player), true)
		setupFinishBoss(player)
		H.setRandomNumber(0.5)
		induceMainLockLoss(player)
		HatchPoolService.__testFinishHatch()
		assertEqual(#data.pets, 0)
		assertEqual(data.totalHatches, 0)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 0)
		local entitlementId, entitlement = singleDeferred(player.UserId)
		assertEqual(entitlement.entitlementId, entitlementId)
		assertEqual(entitlement.pityAfter, nil)
		assertEqual(entitlement.rarity, nil)
		assertEqual(entitlement.petId, nil)
		assertEqual(entitlement.skipReveal, true)
		assertEqual(eventCount("HatchResult"), 0)

		local recovered = rejoinDeferred(player)
		assertEqual(recovered.pity, 17)
		assertEqual(#recovered.pendingRewards, 1)
		assertEqual(recovered.pendingRewards[1].petUid, entitlementId)
		assertEqual(recovered.pendingRewards[1].rarity, "Rare")
		assertEqual(recovered.pendingRewards[1].pityAfter, 18)
		assertEqual(deferredCount(player.UserId), 0)
		assertEqual(claim(player, true), true)
		assertEqual(recovered.pity, 18)
		assertEqual(#recovered.pets, 1)
		assertEqual(recovered.totalHatches, 1)
		assertEqual(recovered.xp, 10)
		assertEqual(eventCount("HatchResult"), 1)
		assertEqual(claim(player, true), true)
		assertEqual(#recovered.pets, 1)
		assertEqual(recovered.totalHatches, 1)
		assertEqual(eventCount("HatchResult"), 1)
	end

	function tests.healthyFinishHatchStillGrantsExactlyOneLuckyReward()
		local player, data = preparePlayer(3003)
		setRewardContext(player, 17, 4)
		assertLuckyRoll(17, 4)
		setupFinishBoss(player)
		H.setRandomNumber(0.5)
		HatchPoolService.__testFinishHatch()
		assertEqual(#data.pets, 1)
		assertEqual(data.pets[1].rarity, "Rare")
		assertEqual(data.totalHatches, 1)
		assertEqual(data.pity, 18)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 0)
		assertEqual(eventCount("HatchResult"), 1)
	end

	function tests.healthyCycleNearMarkerLimitAvoidsSnapshotCopies()
		local player, data = preparePlayer(3998)
		DataManager.updatePlayer(player, function(current)
			for index = 1, 4095 do
				current.petIndex.processedRewards["benchmark-" .. tostring(index)] = true
			end
			current.petIndex.processedRewardCount = 4095
		end)
		local calculationCalls = 0
		local snapshotCalls = 0
		H.remember(DataManager, "getCalculationData")
		H.remember(DataManager, "getDataSnapshot")
		local originalCalculation = DataManager.getCalculationData
		local originalSnapshot = DataManager.getDataSnapshot
		DataManager.getCalculationData = function(...)
			calculationCalls += 1
			return originalCalculation(...)
		end
		DataManager.getDataSnapshot = function(...)
			snapshotCalls += 1
			return originalSnapshot(...)
		end
		local entry = setupFinishBoss(player)
		H.setRandomNumber(0.1)
		local startedAt = H.realClock()
		local entries = HatchPoolService.__testBuildEntries()
		HatchPoolService.__testCountCyclePets(entries)
		HatchPoolService.__testGetLobbyDps(entries)
		HatchPoolService.__testGetLobbyLevel(entries)
		entry.damage = 100
		HatchPoolService.__testFinishHatch()
		local elapsed = H.realClock() - startedAt
		assertEqual(calculationCalls, 5)
		assertEqual(snapshotCalls, 0)
		assertEqual(data.petIndex.processedRewardCount, 4096)
		assertEqual(#data.pets, 1)
		assertEqual(data.totalHatches, 1)
		assertEqual(data.xp, 10)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(eventCount("HatchResult"), 1)
		print(string.format(
			"HEALTHY_CYCLE_READ_BENCHMARK markers=4095 calculation_calls=%d snapshot_calls=%d cycle_wall_seconds=%.6f",
			calculationCalls,
			snapshotCalls,
			elapsed
		))
	end

	function tests.lockLostHandoffUsesNewerDurableStateWithoutRegression()
		local player, data = preparePlayer(3005)
		setRewardContext(player, 17, 4)
		assertEqual(DataManager.savePlayer(player), true)
		setupFinishBoss(player)
		H.setRandomNumber(0.5)
		local key = GameConfig.DataStore.KeyPrefix .. tostring(player.UserId)
		local durable = copyValue(H.store.data[key])
		durable.pity = 40
		durable.xp = 999
		durable.totalHatches = 7
		durable.cannon.caliber = 3
		durable.cannon.fireRate = 2
		durable.pets = {
			{
				uid = "durable-pet",
				petId = "Hamster",
				acquiredAt = 50,
				rarity = "Epic",
				tier = 2,
				variant = "Base",
			},
		}
		durable.slots.unlocked = 1
		durable.slots.equipped = { [1] = "durable-pet" }
		durable.monetization.rarityLuck = { stacks = 0, expiresAt = 0 }
		durable.session = { id = "other-server", updatedAt = os.time(), revision = 99 }
		H.store.data[key] = durable
		induceMainLockLoss(player)
		local entries = { { userId = player.UserId, player = player } }
		assertEqual(HatchPoolService.__testGetLobbyDps(entries), 0, "Stale scaling DPS was used")
		assertEqual(HatchPoolService.__testCountCyclePets(entries), 0, "Stale pets were used")
		HatchPoolService.__testFinishHatch()
		assertEqual(#data.pets, 0)
		assertEqual(#data.pendingRewards, 0)
		local entitlementId, entitlement = singleDeferred(player.UserId)
		assertEqual(entitlement.pityAfter, nil)
		assertEqual(entitlement.rarity, nil)

		local recovered = rejoinDeferred(player)
		local authoritativeDps = HatchPoolService.__testGetLobbyDps(entries)
		assertTrue(authoritativeDps > 25, "Authoritative scaling was not loaded")
		assertEqual(recovered.pity, 40)
		assertEqual(recovered.xp, 999)
		assertEqual(#recovered.pets, 1)
		assertEqual(recovered.totalHatches, 7)
		assertEqual(#recovered.pendingRewards, 1)
		assertEqual(recovered.pendingRewards[1].petUid, entitlementId)
		assertEqual(recovered.pendingRewards[1].rarity, "Common")
		assertEqual(recovered.pendingRewards[1].pityAfter, 41)
		assertEqual(deferredCount(player.UserId), 0)
		assertEqual(claim(player, true), true)
		assertEqual(recovered.pity, 41, "Durable pity regressed")
		assertEqual(recovered.xp, 1009)
		assertEqual(#recovered.pets, 2)
		assertEqual(recovered.totalHatches, 8)
		assertEqual(eventCount("HatchResult"), 1)
		assertEqual(claim(player, true), true)
		assertEqual(recovered.pity, 41)
		assertEqual(recovered.xp, 1009)
		assertEqual(#recovered.pets, 2)
		assertEqual(recovered.totalHatches, 8)
		assertEqual(eventCount("HatchResult"), 1)
	end

	function tests.deferredAcknowledgementFailureRetriesWithoutDuplicate()
		local player, data, entitlementId = prepareDurableDeferred(3006)
		H.store.failBeforeWhen = function(outgoing)
			return outgoing.version == GameConfig.DataStore.DeferredVersion
				and outgoing.entitlements ~= nil
				and next(outgoing.entitlements) == nil
		end
		local recovered = rejoinDeferred(player)
		assertEqual(#recovered.pendingRewards, 1)
		assertEqual(recovered.pendingRewards[1].rarity, "Rare")
		assertEqual(recovered.pendingRewards[1].pityAfter, 18)
		assertEqual(DataManager.__testGetDeferredAcks(player.UserId)[entitlementId], true)
		assertEqual(deferredCount(player.UserId), 1)
		assertEqual(#data.pets, 0)
		H.store.failBeforeWhen = nil
		local retried = DataManager.loadPlayer(player)
		assertTrue(type(retried) == "table")
		assertEqual(#retried.pendingRewards, 1)
		assertEqual(deferredCount(player.UserId), 0)
		assertEqual(claim(player, true), true)
		assertEqual(#retried.pets, 1)
		assertEqual(retried.totalHatches, 1)
		assertEqual(retried.xp, 10)
		assertEqual(eventCount("HatchResult"), 1)
		assertEqual(claim(player, true), true)
		assertEqual(#retried.pets, 1)
		assertEqual(eventCount("HatchResult"), 1)
	end

	function tests.deferredMainSaveFailureRetainsEntitlementForRetry()
		local player, data, entitlementId = prepareDurableDeferred(3007)
		H.store.failBeforeWhen = function(outgoing)
			return outgoing.session ~= nil and outgoing.session.revision ~= nil
		end
		H.store:expireSessions()
		local recovered = DataManager.loadPlayer(player)
		assertEqual(recovered, nil)
		local session = DataManager.__testGetSession(player.UserId)
		assertEqual(session.saveFailed, true)
		assertEqual(#session.data.pendingRewards, 1)
		assertEqual(deferredCount(player.UserId), 1)
		assertEqual(#data.pets, 0)
		H.store.failBeforeWhen = nil
		local retried = DataManager.loadPlayer(player)
		assertTrue(type(retried) == "table")
		assertEqual(#retried.pendingRewards, 1)
		assertEqual(retried.pendingRewards[1].petUid, entitlementId)
		assertEqual(deferredCount(player.UserId), 0)
		assertEqual(claim(player, true), true)
		assertEqual(#retried.pets, 1)
		assertEqual(retried.totalHatches, 1)
		assertEqual(retried.xp, 10)
		assertEqual(claim(player, true), true)
		assertEqual(#retried.pets, 1)
		assertEqual(retried.totalHatches, 1)
	end

	function tests.deferredWriteFailureRetainsMemoryUntilRetry()
		local player, data = preparePlayer(3008)
		setRewardContext(player, 17, 4)
		assertEqual(DataManager.savePlayer(player), true)
		setupFinishBoss(player)
		H.setRandomNumber(0.5)
		induceMainLockLoss(player)
		H.store.failBeforeWhen = function(outgoing)
			return outgoing.version == GameConfig.DataStore.DeferredVersion
		end
		HatchPoolService.__testFinishHatch()
		local entitlementId, entitlement = singleDeferred(player.UserId)
		assertEqual(entitlement.pityAfter, nil)
		assertEqual(DataManager.__testGetDeferredMemory(player.UserId)[entitlementId] ~= nil, true)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 0)
		H.store.failBeforeWhen = nil
		local recovered = rejoinDeferred(player)
		assertEqual(#recovered.pendingRewards, 1)
		assertEqual(recovered.pendingRewards[1].petUid, entitlementId)
		assertEqual(recovered.pendingRewards[1].rarity, "Rare")
		assertEqual(recovered.pendingRewards[1].pityAfter, 18)
		assertEqual(deferredCount(player.UserId), 0)
		assertEqual(claim(player, true), true)
		assertEqual(#recovered.pets, 1)
		assertEqual(recovered.totalHatches, 1)
		assertEqual(claim(player, true), true)
		assertEqual(#recovered.pets, 1)
	end

	function tests.studioMemoryDeferredHandoffDoesNotClaimDurablePersistence()
		H.setStudio(true)
		DataManager.__testSetStore(nil)
		local player, data = preparePlayer(3011)
		setRewardContext(player, 17, 4)
		setupFinishBoss(player)
		H.setRandomNumber(0.5)
		DataManager.__testGetSession(player.UserId).lockLost = true
		HatchPoolService.__testFinishHatch()
		local entitlementId, entitlement = singleDeferred(player.UserId)
		assertEqual(entitlement.pityAfter, nil)
		assertEqual(DataManager.__testGetDeferredMemory(player.UserId)[entitlementId] ~= nil, true)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(#data.pets, 0)
		assertEqual(eventCount("HatchResult"), 0)
		local recovered = rejoinDeferred(player)
		assertEqual(#recovered.pendingRewards, 1)
		assertEqual(recovered.pendingRewards[1].petUid, entitlementId)
		assertEqual(recovered.pendingRewards[1].rarity, "Common")
		assertEqual(recovered.pendingRewards[1].pityAfter, 1)
		assertEqual(deferredCount(player.UserId), 0)
		assertEqual(next(DataManager.__testGetDeferredMemory(player.UserId)), nil)
		assertEqual(claim(player, true), true)
		assertEqual(#recovered.pets, 1)
		assertEqual(recovered.totalHatches, 1)
		assertEqual(recovered.xp, 10)
		assertEqual(recovered.pity, 1)
		assertEqual(eventCount("HatchResult"), 1)
		assertEqual(claim(player, true), true)
		assertEqual(#recovered.pets, 1)
		assertEqual(eventCount("HatchResult"), 1)
	end

	function tests.readOnlyFinishHatchDefersWithoutLocalRoll()
		local player, data = preparePlayer(3009)
		setRewardContext(player, 17, 4)
		assertEqual(DataManager.savePlayer(player), true)
		setupFinishBoss(player)
		H.setRandomNumber(0.5)
		DataManager.__testGetSession(player.UserId).readOnly = true
		HatchPoolService.__testFinishHatch()
		local _, entitlement = singleDeferred(player.UserId)
		assertEqual(entitlement.pityAfter, nil)
		assertEqual(entitlement.rarity, nil)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(#data.pets, 0)
		assertEqual(eventCount("HatchResult"), 0)
	end

	function tests.releasingFinishHatchDefersWithoutLocalRoll()
		local player, data = preparePlayer(3010)
		setRewardContext(player, 17, 4)
		assertEqual(DataManager.savePlayer(player), true)
		setupFinishBoss(player)
		H.setRandomNumber(0.5)
		DataManager.__testGetSession(player.UserId).releasing = true
		HatchPoolService.__testFinishHatch()
		local _, entitlement = singleDeferred(player.UserId)
		assertEqual(entitlement.pityAfter, nil)
		assertEqual(entitlement.rarity, nil)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(#data.pets, 0)
		assertEqual(eventCount("HatchResult"), 0)
	end

	function tests.inFlightLockLossBeforeWriteDefersSameUid()
		local player, data = preparePlayer(4001)
		setRewardContext(player, 17, 4)
		assertEqual(DataManager.savePlayer(player), true)
		local key, foreign = makeForeignData(player)
		H.store.data[key] = foreign
		setupFinishBoss(player)
		H.setRandomNumber(0.5)
		H.remember(DataManager, "queueReward")
		local originalQueue = DataManager.queueReward
		local rolledUid = nil
		DataManager.queueReward = function(userId, reward)
			rolledUid = reward.petUid
			return originalQueue(userId, reward)
		end
		HatchPoolService.__testFinishHatch()
		local offline = DataManager.__testGetOfflineRewards(player.UserId)
		assertEqual(
			#offline,
			0,
			"In-flight lock loss created offline roll "
				.. tostring(offline[1] and offline[1].rarity)
				.. "/"
				.. tostring(offline[1] and offline[1].pityAfter)
		)
		local entitlementId = assertUnrolledDeferred(player.UserId, rolledUid)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(#data.pets, 0)
		assertEqual(eventCount("HatchResult"), 0)
		assertAuthoritativeDeferredRejoin(player, rolledUid, entitlementId)
	end

	function tests.inFlightLockLossAfterWriteDefersSameUid()
		local player, data = preparePlayer(4002)
		setRewardContext(player, 17, 4)
		assertEqual(DataManager.savePlayer(player), true)
		local key, foreign = makeForeignData(player)
		setupFinishBoss(player)
		H.setRandomNumber(0.5)
		local sessionId = DataManager.__testGetSession(player.UserId).sessionId
		H.remember(DataManager, "queueReward")
		local originalQueue = DataManager.queueReward
		local rolledUid = nil
		DataManager.queueReward = function(userId, reward)
			rolledUid = reward.petUid
			return originalQueue(userId, reward)
		end
		H.store.lockLostAfterWhen = function(outgoing)
			if
				outgoing.session ~= nil
				and outgoing.session.id == sessionId
				and type(outgoing.pendingRewards) == "table"
				and #outgoing.pendingRewards > 0
			then
				H.store.data[key] = foreign
				return true
			end
			return false
		end
		HatchPoolService.__testFinishHatch()
		assertEqual(H.store.data[key].pity, 40)
		assertEqual(#H.store.data[key].pendingRewards, 0)
		local offline = DataManager.__testGetOfflineRewards(player.UserId)
		assertEqual(
			#offline,
			0,
			"After-write lock loss created offline roll "
				.. tostring(offline[1] and offline[1].rarity)
				.. "/"
				.. tostring(offline[1] and offline[1].pityAfter)
		)
		local entitlementId = assertUnrolledDeferred(player.UserId, rolledUid)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(#data.pets, 0)
		assertEqual(eventCount("HatchResult"), 0)
		assertAuthoritativeDeferredRejoin(player, rolledUid, entitlementId)
	end

	function tests.readOnlyAfterHealthyRollDefersInsteadOfOfflineReward()
		local player, data = preparePlayer(4003)
		setRewardContext(player, 17, 4)
		assertEqual(DataManager.savePlayer(player), true)
		setupFinishBoss(player)
		H.setRandomNumber(0.5)
		H.remember(DataManager, "queueReward")
		local originalQueue = DataManager.queueReward
		local rolledUid = nil
		DataManager.queueReward = function(userId, reward)
			rolledUid = reward.petUid
			DataManager.__testGetSession(userId).readOnly = true
			return originalQueue(userId, reward)
		end
		HatchPoolService.__testFinishHatch()
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 0)
		assertUnrolledDeferred(player.UserId, rolledUid)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(#data.pets, 0)
		assertEqual(eventCount("HatchResult"), 0)
	end

	function tests.releasingAfterHealthyRollDefersInsteadOfOfflineReward()
		local player, data = preparePlayer(4004)
		setRewardContext(player, 17, 4)
		assertEqual(DataManager.savePlayer(player), true)
		setupFinishBoss(player)
		H.setRandomNumber(0.5)
		H.remember(DataManager, "queueReward")
		local originalQueue = DataManager.queueReward
		local rolledUid = nil
		DataManager.queueReward = function(userId, reward)
			rolledUid = reward.petUid
			DataManager.__testGetSession(userId).releasing = true
			return originalQueue(userId, reward)
		end
		HatchPoolService.__testFinishHatch()
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 0)
		assertUnrolledDeferred(player.UserId, rolledUid)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(#data.pets, 0)
		assertEqual(eventCount("HatchResult"), 0)
	end

	function tests.deferredHandoffMigratesPendingBeforeRollingAndUsesPendingPity()
		local legacy = legacyReward({
			petId = "Frog",
			cycleId = 3,
			acquiredAt = 50,
			rarity = "Rare",
			tier = 2,
			pityAfter = 18,
		})
		local player = preparePendingHandoff(4005, legacy, { "deferred-pity-single" })
		local calls = {}
		H.remember(HatchRewardMath, "migrateLegacyData")
		H.remember(M.RewardRollMath, "roll")
		local originalMigrate = HatchRewardMath.migrateLegacyData
		local originalRoll = M.RewardRollMath.roll
		HatchRewardMath.migrateLegacyData = function(...)
			table.insert(calls, "migrate")
			return originalMigrate(...)
		end
		M.RewardRollMath.roll = function(...)
			table.insert(calls, "roll")
			return originalRoll(...)
		end
		H.setRandomNumber(0.1)
		local recovered = DataManager.loadPlayer(player)
		assertTrue(type(recovered) == "table")
		assertEqual(#recovered.pendingRewards, 2)
		local actualPity = recovered.pendingRewards[2] and recovered.pendingRewards[2].pityAfter
		assertTrue(
			calls[1] == "migrate" and calls[2] == "roll" and actualPity == 19,
			"order=" .. table.concat(calls, ",") .. " pityAfter=" .. tostring(actualPity)
		)
		assertTrue(type(recovered.pendingRewards[1].petUid) == "string")
		assertEqual(recovered.pendingRewards[2].petUid, "deferred-pity-single")
		assertEqual(recovered.pendingRewards[2].rarity, "Common")
		assertEqual(deferredCount(player.UserId), 0)
		assertEqual(claim(player, true), true)
		assertEqual(recovered.pity, 19)
		assertEqual(#recovered.pets, 2)
		assertEqual(recovered.totalHatches, 2)
		assertEqual(recovered.xp, 20)
		assertEqual(eventCount("HatchResult"), 2)
		assertEqual(claim(player, true), true)
		assertEqual(recovered.pity, 19)
		assertEqual(#recovered.pets, 2)
		assertEqual(eventCount("HatchResult"), 2)
	end

	function tests.deferredHandoffChainsMultipleEntitlementsAndRetry()
		local player = preparePendingHandoff(
			4006,
			modernReward("pending-existing", { pityAfter = 18 }),
			{ "deferred-pity-a", "deferred-pity-b" }
		)
		local rollCalls = 0
		H.remember(M.RewardRollMath, "roll")
		local originalRoll = M.RewardRollMath.roll
		M.RewardRollMath.roll = function(...)
			rollCalls += 1
			return originalRoll(...)
		end
		H.store.failBeforeWhen = function(outgoing)
			return outgoing.version == GameConfig.DataStore.DeferredVersion
				and outgoing.entitlements ~= nil
				and next(outgoing.entitlements) == nil
		end
		H.setRandomNumber(0.1)
		local recovered = DataManager.loadPlayer(player)
		assertTrue(type(recovered) == "table")
		assertEqual(#recovered.pendingRewards, 3)
		local pitySequence = string.format(
			"%s/%s/%s",
			tostring(recovered.pendingRewards[1].pityAfter),
			tostring(recovered.pendingRewards[2].pityAfter),
			tostring(recovered.pendingRewards[3].pityAfter)
		)
		assertEqual(pitySequence, "18/19/20")
		assertEqual(rollCalls, 2)
		assertEqual(deferredCount(player.UserId), 2)
		H.store.failBeforeWhen = nil
		local retried = DataManager.loadPlayer(player)
		assertTrue(type(retried) == "table")
		assertEqual(rollCalls, 2)
		assertEqual(deferredCount(player.UserId), 0)
		assertEqual(#retried.pendingRewards, 3)
		assertEqual(retried.pendingRewards[1].pityAfter, 18)
		assertEqual(retried.pendingRewards[2].pityAfter, 19)
		assertEqual(retried.pendingRewards[3].pityAfter, 20)
		assertEqual(claim(player, true), true)
		assertEqual(retried.pity, 20)
		assertEqual(#retried.pets, 3)
		assertEqual(retried.totalHatches, 3)
		assertEqual(retried.xp, 30)
		assertEqual(eventCount("HatchResult"), 3)
		assertEqual(claim(player, true), true)
		assertEqual(retried.pity, 20)
		assertEqual(#retried.pets, 3)
		assertEqual(retried.totalHatches, 3)
		assertEqual(eventCount("HatchResult"), 3)
	end

	function tests.lockLossBeforeGrantStopsAllLocalMutations()
		local player, data = preparePlayer(1004)
		enqueuePending(player, modernReward("lock-before-grant"))
		assertEqual(DataManager.savePlayer(player), true)
		H.remember(PetIndexService, "recordHatch")
		local indexCalls = 0
		local originalRecord = PetIndexService.recordHatch
		PetIndexService.recordHatch = function(...)
			indexCalls += 1
			return originalRecord(...)
		end
		H.store.lockLostAll = true
		local result = claim(player, true)
		assertEqual(result, false)
		assertEqual(indexCalls, 0)
		assertEqual(#data.pets, 0)
		assertEqual(data.totalHatches, 0)
		assertEqual(#data.pendingRewards, 1)
		assertEqual(eventCount("HatchResult"), 0)
		assertEqual(DataManager.__testGetSession(player.UserId).lockLost, true)
		assertFalse(pcall(DataManager.updatePlayer, player, function() end))
		assertEqual(claim(player, true), false)
		assertEqual(indexCalls, 0, "Retry granted from a discarded local session")
	end

	function tests.lockLossBeforeAcknowledgeRecoversWithoutDuplicate()
		local player, data = preparePlayer(1005)
		enqueuePending(player, modernReward("lock-before-ack"))
		H.store.lockLostWhen = function(outgoing)
			return #outgoing.pets == 1 and #outgoing.pendingRewards == 0
		end
		local result = claim(player, true)
		assertEqual(result, false)
		assertEqual(DataManager.__testGetSession(player.UserId).lockLost, true)
		assertEqual(#H.store:latest().pendingRewards, 1, "Durable grant remains pending for retry")
		assertEqual(#H.store:latest().pets, 1)
		assertEqual(eventCount("HatchResult"), 0, "Presentation preceded durable acknowledgement")
		H.remember(PetIndexService, "recordHatch")
		local indexCalls = 0
		local originalRecord = PetIndexService.recordHatch
		PetIndexService.recordHatch = function(...)
			indexCalls += 1
			return originalRecord(...)
		end
		assertEqual(claim(player, true), false)
		assertEqual(indexCalls, 0)
		DataManager.__testRemoveSession(player.UserId)
		H.store.lockLostWhen = nil
		H.store:expireSessions()
		local rejoined = DataManager.loadPlayer(player)
		assertEqual(#rejoined.pets, 1)
		assertEqual(#rejoined.pendingRewards, 1)
		assertEqual(claim(player, true), true)
		assertEqual(#rejoined.pets, 1)
		assertEqual(rejoined.totalHatches, 1)
		assertEqual(#rejoined.pendingRewards, 0)
		assertEqual(eventCount("HatchResult"), 1)
		assertInventoryValid(player)
	end

	function tests.interruptionAfterGrantSaveIsIdempotentOnRejoin()
		local player, data = preparePlayer(1006)
		enqueuePending(player, modernReward("crash-after-grant"))
		H.remember(DataManager, "savePlayer")
		local originalSave = DataManager.savePlayer
		local injected = false
		DataManager.savePlayer = function(target)
			local result = originalSave(target)
			local current = DataManager.getData(target)
			if result and not injected and #current.pets == 1 and #current.pendingRewards == 1 then
				injected = true
				error("Injected interruption after grant save")
			end
			return result
		end
		local result = claim(player, true)
		assertEqual(result, false)
		assertTrue(injected)
		assertEqual(#H.store:latest().pets, 1)
		assertEqual(#H.store:latest().pendingRewards, 1)
		assertEqual(eventCount("HatchResult"), 0)
		DataManager.savePlayer = originalSave
		DataManager.__testRemoveSession(player.UserId)
		H.store:expireSessions()
		local rejoined = DataManager.loadPlayer(player)
		local xp = rejoined.xp
		assertEqual(claim(player, true), true)
		assertEqual(#rejoined.pets, 1)
		assertEqual(rejoined.totalHatches, 1)
		assertEqual(rejoined.xp, xp)
		assertEqual(#rejoined.pendingRewards, 0)
		assertEqual(eventCount("HatchResult"), 1)
	end

	function tests.legacyRewardFullPathAndReintroduction()
		local player, data = preparePlayer(1007)
		enqueuePending(player, legacyReward())
		assertEqual(claim(player, false), true)
		assertEqual(#data.pets, 1)
		local uid = data.pets[1].uid
		assertEqual(type(uid), "string")
		assertTrue(uid ~= "")
		assertTrue(PetCombatMath.findPet(data, uid) ~= nil)
		assertEqual(data.totalHatches, 1)
		assertTrue(data.xp > 0)
		assertEqual(data.petIndex.processedRewards[uid], true)
		assertEqual(#data.pendingRewards, 0)
		local snapshot = assertInventoryValid(player)
		assertEqual(snapshot.pets[1].uid, uid)
		local xp = data.xp
		assertEqual(DataManager.releasePlayer(player), true)
		local rejoined = DataManager.loadPlayer(player)
		TeamService.__testSetStation(player.UserId, { slotModels = {}, slots = {} })
		assertEqual(claim(player, false), true)
		assertEqual(#rejoined.pets, 1)
		assertEqual(rejoined.totalHatches, 1)
		assertEqual(rejoined.xp, xp)
		assertEqual(#rejoined.pendingRewards, 0)
		assertEqual(assertInventoryValid(player).pets[1].uid, uid)
	end

	function tests.legacyRepairWithoutPendingRewardIsDurable()
		local player, data = preparePlayer(1008)
		DataManager.updatePlayerAtomic(player, function(current)
			table.insert(current.pets, {
				uid = "",
				petId = "Frog",
				acquiredAt = 75,
				rarity = "Rare",
				tier = 2,
				variant = "Base",
			})
			current.slots.unlocked = 1
			current.slots.equipped[1] = ""
		end)
		assertEqual(claim(player, false), true)
		local uid = data.pets[1].uid
		assertTrue(type(uid) == "string" and uid ~= "")
		assertEqual(data.slots.equipped[1], uid)
		assertEqual(assertInventoryValid(player).pets[1].slotIndex, 1)
		assertEqual(H.store:latest().pets[1].uid, uid, "Repair was not saved without a reward grant")
		assertEqual(H.store:latest().slots.equipped[1], uid)
	end

	function tests.legacyCollisionsAndAmbiguityRemainStoredOnlyQuarantine()
		local collisionPlayer, collisionData = preparePlayer(1009)
		local legacy = legacyReward({ petId = "Frog", acquiredAt = 50 })
		local collisionUid = HatchRewardMath.getLegacyUid(legacy, M.PetIndexConfig)
		DataManager.updatePlayerAtomic(collisionPlayer, function(current)
			table.insert(current.pets, {
				uid = collisionUid,
				petId = "Hamster",
				acquiredAt = 999,
				rarity = "Common",
				tier = 1,
				variant = "Base",
			})
			table.insert(current.pendingRewards, copyValue(legacy))
		end)
		assertEqual(claim(collisionPlayer, false), true)
		assertEqual(#collisionData.pets, 1)
		assertEqual(collisionData.totalHatches, 0)
		assertEqual(#collisionData.pendingRewards, 0)
		assertEqual(#collisionData.petIndex.quarantinedRewards, 1)
		assertEqual(collisionData.petIndex.quarantinedRewards[1].reason, "LegacyRewardUidCollision")
		assertEqual(H.store:latest().petIndex.quarantinedRewards[1].reward.petId, "Frog")
		assertInventoryValid(collisionPlayer)

		local ambiguousPlayer, ambiguousData = preparePlayer(1010)
		DataManager.updatePlayerAtomic(ambiguousPlayer, function(current)
			table.insert(current.pendingRewards, copyValue(legacy))
			table.insert(current.pendingRewards, copyValue(legacy))
		end)
		assertEqual(claim(ambiguousPlayer, false), true)
		assertEqual(#ambiguousData.pets, 0)
		assertEqual(ambiguousData.totalHatches, 0)
		assertEqual(#ambiguousData.pendingRewards, 0)
		assertEqual(#ambiguousData.petIndex.quarantinedRewards, 2)
		assertEqual(ambiguousData.petIndex.quarantinedRewards[1].reason, "AmbiguousLegacyReward")
		assertEqual(#H.store:latest().petIndex.quarantinedRewards, 2)
		assertInventoryValid(ambiguousPlayer)
	end

	function tests.actualLoadPreservesV7HistoryAndExistingXp()
		local missingPlayer = H.player(1011)
		local history = { legacy = { unknownFutureField = { keep = true } } }
		H.store.data[GameConfig.DataStore.KeyPrefix .. tostring(missingPlayer.UserId)] = {
			version = 7,
			totalHatches = 3,
			pets = {},
			pendingRewards = {},
			petIndex = { history = copyValue(history) },
		}
		local missing = DataManager.loadPlayer(missingPlayer)
		assertEqual(missing.version, GameConfig.Version)
		assertEqual(missing.xp, 30)
		assertEqual(missing.petIndex.history.legacy.unknownFutureField.keep, true)
		assertEqual(DataManager.savePlayer(missingPlayer), true)
		assertEqual(H.store:latest().petIndex.history.legacy.unknownFutureField.keep, true)

		local existingPlayer = H.player(1012)
		H.store.data[GameConfig.DataStore.KeyPrefix .. tostring(existingPlayer.UserId)] = {
			version = 7,
			totalHatches = 999,
			xp = 40,
			pets = {},
			pendingRewards = {},
			petIndex = { history = copyValue(history) },
		}
		local existing = DataManager.loadPlayer(existingPlayer)
		assertEqual(existing.xp, 40)
		assertEqual(existing.petIndex.history.legacy.unknownFutureField.keep, true)
	end

	function tests.actualLoadRejectsXpOverflowWithoutOverwritingLegacyData()
		local player = H.player(9005)
		local key = GameConfig.DataStore.KeyPrefix .. tostring(player.UserId)
		H.store.data[key] = {
			version = 7,
			totalHatches = 1e308,
			coins = 123,
			pets = {},
			pendingRewards = {},
			petIndex = { history = { legacy = { keep = true } } },
		}
		local loaded = DataManager.loadPlayer(player)
		assertTrue(loaded ~= nil)
		local session = DataManager.__testGetSession(player.UserId)
		assertTrue(session ~= nil)
		assertEqual(session.readOnly, true)
		assertEqual(DataManager.savePlayer(player), false)
		assertEqual(H.store.data[key].version, 7)
		assertEqual(H.store.data[key].totalHatches, 1e308)
		assertEqual(H.store.data[key].xp, nil)
		assertEqual(H.store.data[key].coins, 123)
		assertEqual(H.store.data[key].session, nil)
		assertEqual(H.store.data[key].petIndex.history.legacy.keep, true)
	end

	function tests.rewardAndReleaseRemainFifoAfterRelease()
		local player = preparePlayer(1013)
		local store = H.store
		store.holdAll = true
		local releaseDone = false
		local releaseResult = nil
		H.spawn(function()
			releaseResult = DataManager.releasePlayer(player)
			releaseDone = true
		end)
		H.runUntil(function()
			return store:pendingHolds() == 1
		end)
		local rewardDone = false
		local rewardResult = nil
		H.spawn(function()
			rewardResult = DataManager.queueReward(player.UserId, modernReward("after-release"))
			rewardDone = true
		end)
		H.runSteps(3)
		store.holdAll = false
		store:releaseAll()
		H.runUntil(function()
			return releaseDone and rewardDone
		end)
		assertEqual(releaseResult, true)
		assertEqual(rewardResult, true)
		assertEqual(DataManager.__testGetSession(player.UserId), nil)
		assertEqual(#store:latest().pendingRewards, 1)
		assertEqual(store:latest().session, nil)
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 0)
	end

	function tests.failedFinalSaveAndRejoinCancelOrphanRetry()
		local player = preparePlayer(1014)
		local store = H.store
		store.failBeforeNext = GameConfig.DataStore.MaxRetries
		assertEqual(DataManager.releasePlayer(player), false)
		local session = DataManager.__testGetSession(player.UserId)
		assertTrue(session ~= nil)
		assertEqual(session.orphaned, true)
		assertEqual(session.saveFailed, true)
		assertEqual(store:latest().session.id, session.sessionId, "Failed final save removed the durable lock")
		local rejoined = DataManager.loadPlayer(player)
		assertTrue(rejoined ~= nil)
		assertEqual(session.orphaned, false)
		assertEqual(DataManager.savePlayer(player), true)
		assertEqual(session.saveFailed, false)
		local retryCount = session.releaseRetryCount
		H.runSteps(2)
		assertEqual(DataManager.__testGetSession(player.UserId), session)
		assertEqual(session.orphaned, false)
		assertEqual(session.releaseRetryCount, retryCount)
	end

	function tests.failedLockReleaseRetainsSessionAndReportsFailure()
		local player = preparePlayer(1015)
		local store = H.store
		local finalSaveSeen = false
		store.failBeforeWhen = function(outgoing)
			if finalSaveSeen and outgoing.session == nil then
				return true
			end
			if outgoing.session and outgoing.session.id then
				finalSaveSeen = true
			end
			return false
		end
		assertEqual(DataManager.releasePlayer(player), false)
		local session = DataManager.__testGetSession(player.UserId)
		assertTrue(session ~= nil)
		assertEqual(session.releasing, false)
		assertEqual(store:latest().session.id, session.sessionId)
	end

	function tests.afterWriteFailureRetainsPendingAndRetriesExactlyOnce()
		local player, data = preparePlayer(1016)
		enqueuePending(player, modernReward("after-write"))
		H.store.failAfterNext = GameConfig.DataStore.MaxRetries
		assertEqual(claim(player, true), false)
		assertEqual(#data.pets, 0)
		assertEqual(data.totalHatches, 0)
		assertEqual(#data.pendingRewards, 1)
		assertEqual(#H.store:latest().pendingRewards, 1, "Ambiguous after-write outcome lost the durable pending reward")
		assertEqual(#H.store:latest().pets, 0)
		assertEqual(eventCount("HatchResult"), 0)
		assertEqual(DataManager.__testGetSession(player.UserId).saveFailed, true)
		assertEqual(claim(player, true), true)
		assertEqual(#data.pets, 1)
		assertEqual(data.totalHatches, 1)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(#H.store:latest().pendingRewards, 0)
		assertEqual(eventCount("HatchResult"), 1)
	end

	function tests.offlineRewardCopyClearsOnlyAfterConfirmedMerge()
		local player = H.player(1017)
		H.store.failBeforeNext = GameConfig.DataStore.MaxRetries
		assertEqual(DataManager.queueReward(player.UserId, modernReward("offline-recovery")), false)
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 1)
		local data = DataManager.loadPlayer(player)
		assertEqual(#data.pendingRewards, 1)
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 1, "Merge consumed the only recovery copy before save")
		H.store.failBeforeNext = GameConfig.DataStore.MaxRetries
		assertEqual(DataManager.savePlayer(player), false)
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 1)
		assertEqual(DataManager.savePlayer(player), true)
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 0)
		assertEqual(#H.store:latest().pendingRewards, 1)
	end

	function tests.rejoinMergesRewardCachedAfterFailedRelease()
		local player, data = preparePlayer(1018)
		H.store.failBeforeNext = GameConfig.DataStore.MaxRetries
		assertEqual(DataManager.releasePlayer(player), false)
		assertEqual(DataManager.queueReward(player.UserId, modernReward("release-recovery")), false)
		assertEqual(#data.pendingRewards, 0)
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 1)
		local rejoined = DataManager.loadPlayer(player)
		assertTrue(rejoined ~= nil)
		assertEqual(#rejoined.pendingRewards, 1)
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 0)
		assertEqual(DataManager.__testGetSession(player.UserId).orphaned, false)
		TeamService.__testSetStation(player.UserId, { slotModels = {}, slots = {} })
		HatchPoolService.__testSetRemotes({ HatchResult = H.remote("HatchResult") })
		assertEqual(claim(player, true), true)
		assertEqual(#rejoined.pets, 1)
		assertEqual(rejoined.totalHatches, 1)
		assertEqual(#rejoined.pendingRewards, 0)
	end

	function tests.rewardBeforeReleaseIsDurableBeforeLockRelease()
		local player = preparePlayer(1019)
		local store = H.store
		store.holdAll = true
		local rewardDone = false
		local rewardResult = nil
		H.spawn(function()
			rewardResult = DataManager.queueReward(player.UserId, modernReward("before-release"))
			rewardDone = true
		end)
		H.runUntil(function()
			return store:pendingHolds() == 1
		end)
		local releaseDone = false
		local releaseResult = nil
		H.spawn(function()
			releaseResult = DataManager.releasePlayer(player)
			releaseDone = true
		end)
		H.runSteps(3)
		store.holdAll = false
		store:releaseAll()
		H.runUntil(function()
			return rewardDone and releaseDone
		end)
		assertEqual(rewardResult, true)
		assertEqual(releaseResult, true)
		assertEqual(#store:latest().pendingRewards, 1)
		assertEqual(store:latest().session, nil)
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 0)
	end

	function tests.receiptSaveFailureRollsBackWithoutPurchaseGranted()
		local player, data = preparePlayer(1020)
		local offer = M.MonetizationConfig.Offers.ServerLuckBoost
		H.remember(offer, "StoreId")
		offer.StoreId = 990020
		ReceiptHandler.init()
		H.store.failBeforeNext = GameConfig.DataStore.MaxRetries
		local decision = game:GetService("MarketplaceService").ProcessReceipt({
			PlayerId = player.UserId,
			ProductId = offer.StoreId,
			ReceiptId = "receipt-save-failure",
		})
		assertEqual(decision, Enum.ProductPurchaseDecision.NotProcessedYet)
		assertEqual(eventCount("PurchaseGranted"), 0)
		assertEqual(data.processedReceipts["receipt-save-failure"], nil)
		assertEqual(data.monetization.serverLuck.stacks, 0)
		assertEqual(H.store:latest().processedReceipts["receipt-save-failure"], nil)
		assertEqual(DataManager.__testGetSession(player.UserId).saveFailed, false)
	end

	function tests.staleSessionCannotOverwriteOfflineRewardAfterLockExpiry()
		local player, data = preparePlayer(1021)
		local session = DataManager.__testGetSession(player.UserId)
		local key = GameConfig.DataStore.KeyPrefix .. tostring(player.UserId)
		H.store.data[key].session.updatedAt = os.time() - GameConfig.DataStore.SessionTimeout - 1
		DataManager.__testRemoveSession(player.UserId)
		assertEqual(DataManager.queueReward(player.UserId, modernReward("offline-fencing")), true)
		local offlineClearedLock = H.store:latest().session == nil
		assertEqual(#H.store:latest().pendingRewards, 1)
		DataManager.__testSetSession(player.UserId, session)
		assertEqual(DataManager.savePlayer(player), false)
		assertEqual(session.lockLost, true)
		assertTrue(offlineClearedLock, "Expired lock was not cleared by the offline write")
		assertEqual(#H.store:latest().pendingRewards, 1, "Stale session overwrote the offline reward")
		assertEqual(H.store:latest().pendingRewards[1].petUid, "offline-fencing")
		assertEqual(#data.pendingRewards, 0)
		assertFalse(pcall(DataManager.updatePlayer, player, function() end))
	end

	function tests.queuedRewardBeforeReleaseIsDurable()
		local player = preparePlayer(2001)
		local store = H.store
		DataManager.updatePlayer(player, function(data)
			data.coins = 1
		end)
		store.holdAll = true
		local saveDone = false
		H.spawn(function()
			DataManager.savePlayer(player)
			saveDone = true
		end)
		H.runUntil(function()
			return store:pendingHolds() == 1
		end)
		local rewardDone = false
		local rewardResult = nil
		H.spawn(function()
			rewardResult = DataManager.queueReward(player.UserId, modernReward("queued-before-release"))
			rewardDone = true
		end)
		H.runSteps(3)
		local releaseDone = false
		local releaseResult = nil
		H.spawn(function()
			releaseResult = DataManager.releasePlayer(player)
			releaseDone = true
		end)
		H.runSteps(3)
		assertEqual(DataManager.__testGetSession(player.UserId).releasing, true)
		store.holdAll = false
		store:releaseAll()
		H.runUntil(function()
			return saveDone and rewardDone and releaseDone
		end)
		assertEqual(rewardResult, true, "Older queued reward was rejected by the newer release")
		assertEqual(releaseResult, true)
		assertEqual(#store:latest().pendingRewards, 1)
		assertEqual(store:latest().pendingRewards[1].petUid, "queued-before-release")
		assertEqual(store:latest().session, nil)
		assertEqual(#DataManager.__testGetOfflineRewards(player.UserId), 0)
	end

	function tests.cannonFireAfterSaveFailureDoesNotMutateBoss()
		local player = preparePlayer(2002)
		local boss, entry = setupBoss(player, false)
		H.remember(HatchPoolService, "recordShot")
		local shotCalls = 0
		local originalRecord = HatchPoolService.recordShot
		HatchPoolService.recordShot = function(...)
			shotCalls += 1
			return originalRecord(...)
		end
		failNextSave(player)
		pcall(CannonService.__testFire, player, { aimPosition = Vector3.new(0, 0, 0) }, false)
		assertEqual(shotCalls, 0)
		assertEqual(boss.layers[1].hp, 1000)
		assertEqual(entry.damage, 0)
	end

	function tests.directShotAfterLockLossDoesNotMutateBoss()
		local player = preparePlayer(2003)
		local boss, entry = setupBoss(player, false)
		H.store.lockLostAll = true
		assertEqual(DataManager.savePlayer(player), false)
		pcall(HatchPoolService.recordShot, player, 10, 1, false, false, Vector3.new(0, 0, 0), false)
		assertEqual(boss.layers[1].hp, 1000)
		assertEqual(entry.damage, 0)
	end

	function tests.weakspotShotAfterLockLossDoesNotMutateState()
		local player = preparePlayer(2011)
		local boss, entry = setupBoss(player, false, true)
		H.store.lockLostAll = true
		assertEqual(DataManager.savePlayer(player), false)
		pcall(HatchPoolService.recordShot, player, 10, 1, true, nil, Vector3.new(0, 0, 0), false)
		assertEqual(boss.weakspotStates[1][1].hits, 0)
		assertEqual(boss.combos[player.UserId], nil)
		assertEqual(boss.layers[1].hp, 1000)
		assertEqual(entry.damage, 0)
	end

	function tests.healthyCannonShotReachesRealBoss()
		local player = preparePlayer(2004)
		local boss, entry = setupBoss(player, false)
		H.remember(HatchPoolService, "recordShot")
		local shotCalls = 0
		local originalRecord = HatchPoolService.recordShot
		HatchPoolService.recordShot = function(...)
			shotCalls += 1
			return originalRecord(...)
		end
		local ok = pcall(CannonService.__testFire, player, { aimPosition = Vector3.new(0, 0, 0) }, false)
		assertTrue(ok)
		assertEqual(shotCalls, 1)
		assertTrue(boss.layers[1].hp < 1000)
		assertTrue(entry.damage > 0)
		assertTrue(HatchPoolService.__testGetActualDps(player, os.clock()) > 0)
	end

	function tests.actualDpsUsesDealtDamageAndExpires()
		local player = preparePlayer(2020)
		local boss, entry = setupBoss(player, false)
		local ok, dealt = HatchPoolService.recordShot(player, 100, 1, false, false, Vector3.new(0, 0, 0), false)
		assertTrue(ok)
		assertTrue(dealt > 0)
		local window = GameConfig.DamageMeter.WindowSeconds
		local actualDps = HatchPoolService.__testGetActualDps(player, os.clock())
		assertTrue(math.abs(actualDps - dealt / window) < 0.000001)
		H.advance(window + 0.1)
		assertEqual(HatchPoolService.__testGetActualDps(player, os.clock()), 0)
		assertTrue(entry.damage > 0)
		assertEqual(boss.lobbyDps, 0)
	end

	local function firePetHeartbeat(player)
		PetCombatService.init()
		H.advance(1)
		game:GetService("RunService").Heartbeat:Fire()
		H.advance(1)
		game:GetService("RunService").Heartbeat:Fire()
		H.runSteps(50)
	end

	function tests.acceptedShellHitPlaysOneImpact()
		local player = preparePlayer(2030)
		local boss, entry = setupBoss(player, false)
		local ok, dealt = HatchPoolService.recordShot(player, 100, 1, false, nil, Vector3.new(0, 0, 0), false)
		assertTrue(ok)
		assertTrue(dealt > 0)
		assertTrue(boss.layers[1].hp < 1000)
		assertTrue(entry.damage > 0)
		assertSingleAudio("Impact")
	end

	function tests.cryoShellHitPlaysOneCrystalPing()
		local player = preparePlayer(2031)
		local boss = setupBoss(player, false)
		boss.layers[1].element = "Cryo"
		local ok, dealt = HatchPoolService.recordShot(player, 100, 1, false, nil, Vector3.new(0, 0, 0), false)
		assertTrue(ok)
		assertTrue(dealt > 0)
		assertSingleAudio("Crystal")
	end

	function tests.acceptedWeakspotOnCryoPlaysOnlyChime()
		local player = preparePlayer(2032)
		local boss = setupBoss(player, false, true)
		boss.layers[1].element = "Cryo"
		local ok, dealt, weakspot = HatchPoolService.recordShot(
			player,
			100,
			1,
			true,
			nil,
			Vector3.new(0, 0, 0),
			false
		)
		assertTrue(ok)
		assertTrue(dealt > 0)
		assertTrue(weakspot)
		assertSingleAudio("Weakspot")
	end

	function tests.healthyPetHitPlaysOneImpact()
		local player = preparePlayer(2033)
		equipHamster(player, "pet-audio-healthy")
		local boss, entry = setupBoss(player, false)
		firePetHeartbeat(player)
		assertTrue(boss.layers[1].hp < 1000)
		assertTrue(entry.damage > 0)
		assertSingleAudio("Impact")
	end

	function tests.finishHatchPlaysOneFanfare()
		local player = preparePlayer(2034)
		setupFinishBoss(player)
		HatchPoolService.__testFinishHatch()
		assertSingleAudio("Hatch")
	end

	function tests.rejectedShellHitPlaysNoAudio()
		local player = preparePlayer(2035)
		local boss, entry = setupBoss(player, false)
		H.store.lockLostAll = true
		assertEqual(DataManager.savePlayer(player), false)
		pcall(HatchPoolService.recordShot, player, 100, 1, false, nil, Vector3.new(0, 0, 0), false)
		assertEqual(boss.layers[1].hp, 1000)
		assertEqual(entry.damage, 0)
		assertEqual(eventCount("GameplayAudio"), 0)
	end

	function tests.petHeartbeatAfterSaveFailureDoesNotScheduleImpact()
		local player = preparePlayer(2005)
		equipHamster(player, "pet-heartbeat-locked")
		local boss, entry = setupBoss(player, false)
		H.remember(HatchPoolService, "recordPetShot")
		local impactCalls = 0
		local originalRecord = HatchPoolService.recordPetShot
		HatchPoolService.recordPetShot = function(...)
			impactCalls += 1
			return originalRecord(...)
		end
		failNextSave(player)
		firePetHeartbeat(player)
		assertEqual(impactCalls, 0)
		assertEqual(boss.layers[1].hp, 1000)
		assertEqual(entry.damage, 0)
	end

	function tests.healthyPetHeartbeatReachesRealImpact()
		local player = preparePlayer(2006)
		equipHamster(player, "pet-heartbeat-healthy")
		local boss, entry = setupBoss(player, false)
		H.remember(HatchPoolService, "recordPetShot")
		local impactCalls = 0
		local originalRecord = HatchPoolService.recordPetShot
		HatchPoolService.recordPetShot = function(...)
			impactCalls += 1
			return originalRecord(...)
		end
		firePetHeartbeat(player)
		assertEqual(impactCalls, 1)
		assertTrue(boss.layers[1].hp < 1000)
		assertTrue(entry.damage > 0)
		assertTrue(HatchPoolService.__testGetActualDps(player, os.clock()) > 0)
	end

	function tests.inFlightPetShotAfterLockLossDoesNotMutateBoss()
		local player = preparePlayer(2007)
		equipHamster(player, "pet-inflight-locked")
		local boss, entry = setupBoss(player, false)
		H.store.lockLostAll = true
		assertEqual(DataManager.savePlayer(player), false)
		pcall(
			HatchPoolService.recordPetShot,
			player,
			"pet-inflight-locked",
			1,
			boss.cycleId,
			1,
			Vector3.new(0, 0, 0)
		)
		assertEqual(boss.layers[1].hp, 1000)
		assertEqual(entry.damage, 0)
	end

	function tests.armorBlockAfterSaveFailureDoesNotResetCombo()
		local player = preparePlayer(2008)
		local boss = setupBoss(player, true)
		boss.combos[player.UserId] = { count = 2, lastHitAt = os.clock() }
		failNextSave(player)
		pcall(HatchPoolService.recordArmorBlock, player, Vector3.new(0, 0, 0))
		assertTrue(boss.combos[player.UserId] ~= nil)
		assertEqual(boss.combos[player.UserId].count, 2)
	end

	function tests.questSnapshotAfterLockLossDoesNotNormalizeData()
		local player, data = preparePlayer(2009)
		DataManager.updatePlayer(player, function(current)
			current.quests = nil
		end)
		H.store.lockLostAll = true
		assertEqual(DataManager.savePlayer(player), false)
		pcall(QuestService.__testGetSnapshot, player)
		assertEqual(data.quests, nil)
	end

	function tests.monetizationReadAfterSaveFailureDoesNotNormalizeData()
		local player, data = preparePlayer(2010)
		DataManager.updatePlayer(player, function(current)
			current.monetization = nil
		end)
		failNextSave(player)
		local multiplier = MonetizationService.getDamageMultiplier(player)
		assertEqual(multiplier, 1)
		assertEqual(data.monetization, nil)
	end

	function tests.snapshotLuckReadsAfterSaveFailureDoNotNormalizeData()
		local player, data = preparePlayer(3004)
		DataManager.updatePlayer(player, function(current)
			current.monetization = {}
		end)
		failNextSave(player)
		assertEqual(MonetizationService.getServerLuckBonus(), 0)
		assertEqual(MonetizationService.getRarityLuckBonus(player), 0)
		assertEqual(next(data.monetization), nil, "Snapshot normalization mutated the locked live data")
	end

	local function setupMixedLobby(firstId, secondId)
		local first = preparePlayer(firstId)
		local second = preparePlayer(secondId)
		DataManager.updatePlayer(first, function(data)
			data.xp = 0
			data.cannon.caliber = 1
			data.cannon.fireRate = 1
			data.pets = {}
			data.slots.equipped = {}
		end)
		local offer = M.MonetizationConfig.Offers.DamageBoost
		H.remember(offer, "StoreId")
		offer.StoreId = 990300 + secondId
		DataManager.updatePlayer(second, function(data)
			data.xp = 1200
			data.cannon.caliber = 3
			data.cannon.fireRate = 2
			data.slots.unlocked = 2
			data.pets = {
				{
					uid = "mixed-shatter-" .. tostring(secondId),
					petId = "Hamster",
					acquiredAt = 1,
					rarity = "Common",
					tier = 1,
					variant = "Base",
					trait = "Shatter",
				},
				{
					uid = "mixed-overclock-" .. tostring(secondId),
					petId = "Hamster",
					acquiredAt = 2,
					rarity = "Common",
					tier = 1,
					variant = "Base",
					trait = "Overclock",
				},
			}
			data.slots.equipped = {
				[1] = "mixed-shatter-" .. tostring(secondId),
				[2] = "mixed-overclock-" .. tostring(secondId),
			}
			data.monetization.passes.DamageBoost = true
			data.monetization.passStoreIds.DamageBoost = offer.StoreId
			data.monetization.serverLuck = { stacks = 2, expiresAt = os.time() + 900 }
		end)
		local entries = {
			{ userId = first.UserId, player = first },
			{ userId = second.UserId, player = second },
		}
		return second, entries
	end

	local function readMixedScaling(entries)
		return {
			dps = HatchPoolService.__testGetLobbyDps(entries),
			level = HatchPoolService.__testGetLobbyLevel(entries),
			pets = HatchPoolService.__testCountCyclePets(entries),
			luck = MonetizationService.getServerLuckBonus(),
			shatter = HatchPoolService.__testGetShatterMultiplier(),
		}
	end

	local function assertHealthyMixedScaling(scaling)
		assertTrue(scaling.dps > 0)
		assertTrue(scaling.level > 1)
		assertEqual(scaling.pets, 2)
		assertEqual(scaling.luck, 2)
		assertTrue(math.abs(scaling.shatter - 1.12) < 0.000001)
	end

	local function assertMixedScalingEqual(actual, expected)
		assertEqual(actual.dps, expected.dps, "Locked player was removed from lobby DPS")
		assertEqual(actual.level, expected.level, "Locked player was removed from lobby level")
		assertEqual(actual.pets, expected.pets, "Locked player was removed from pet scaling")
		assertEqual(actual.luck, expected.luck, "Locked player was removed from server luck")
		assertEqual(actual.shatter, expected.shatter, "Locked player was removed from Shatter scaling")
	end

	function tests.mixedLobbyScalingSurvivesSaveFailure()
		local locked, entries = setupMixedLobby(3101, 3102)
		local expected = readMixedScaling(entries)
		assertHealthyMixedScaling(expected)
		failNextSave(locked)
		assertMixedScalingEqual(readMixedScaling(entries), expected)
	end

	local function assertLockedMixedScalingExcluded(actual, healthy)
		assertTrue(actual.dps > 0)
		assertTrue(actual.dps < healthy.dps, "Locked player was not removed from lobby DPS")
		assertEqual(actual.level, 1)
		assertEqual(actual.pets, 0)
		assertEqual(actual.luck, 0)
		assertEqual(actual.shatter, 1)
	end

	function tests.mixedLobbyScalingExcludesLockLostInput()
		local locked, entries = setupMixedLobby(3111, 3112)
		local expected = readMixedScaling(entries)
		assertHealthyMixedScaling(expected)
		H.store.lockLostAll = true
		assertEqual(DataManager.savePlayer(locked), false)
		assertLockedMixedScalingExcluded(readMixedScaling(entries), expected)
	end

	function tests.mixedLobbyScalingExcludesReadOnlyInput()
		local locked, entries = setupMixedLobby(3121, 3122)
		local expected = readMixedScaling(entries)
		assertHealthyMixedScaling(expected)
		DataManager.__testGetSession(locked.UserId).readOnly = true
		assertLockedMixedScalingExcluded(readMixedScaling(entries), expected)
	end

	function tests.mixedLobbyScalingExcludesReleasingInput()
		local locked, entries = setupMixedLobby(3131, 3132)
		local expected = readMixedScaling(entries)
		assertHealthyMixedScaling(expected)
		DataManager.__testGetSession(locked.UserId).releasing = true
		assertLockedMixedScalingExcluded(readMixedScaling(entries), expected)
	end

	return tests
end

return ServerStabilityProductionSpec

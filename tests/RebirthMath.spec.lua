local RebirthMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error(string.format("expected %s, got %s", tostring(expected), tostring(actual)), 2)
	end
end

local function assertNear(actual, expected)
	if math.abs(actual - expected) > 0.00001 then
		error(string.format("expected %.5f, got %.5f", expected, actual), 2)
	end
end

local function makeData()
	return {
		coins = 500,
		totalHatches = 10,
		totalLayerBreaks = 12,
		totalQuestClaims = 4,
		rebirths = 0,
		pets = { { uid = "pet-1", petId = "StarterPup", variant = "Void", trait = "Volt" } },
		traitItems = { Volt = 2 },
		rarityShards = { Common = 40 },
		slots = { unlocked = 6, equipped = { ["1"] = "pet-1" } },
		cannon = { caliber = 4, fireRate = 3, shellBreaker = 2, autoFire = 1 },
		eggs = { BasicEgg = 9, WaterEgg = 2 },
		submittedEggId = "WaterEgg",
		autoRefill = false,
		shards = 120,
		gems = 7,
		highestEggTier = 4,
		pity = { BasicEgg = 12 },
		consumables = { LuckBoost = 2 },
		serverLuckUntil = 12345,
		starterPackClaimed = true,
		starterLuckUntil = 12345,
		tierShield = 2,
		pityCharm = 1,
		monetization = {
			passes = { TeamSlots = true },
			passStoreIds = { TeamSlots = 123 },
		},
		processedReceipts = { ["receipt-1"] = true },
		pendingRewards = {},
		petIndex = {
			discovered = { StarterPup = { firstAcquiredAt = 1, hatchCount = 2 } },
			progress = { StarterPup = true },
			claimed = { Discover1 = true },
			roundHatches = 10,
			history = {},
			processedRewards = {},
		},
		quests = {
			Normal = { progress = { hatch = 25 }, claimed = { NormalHatch25 = true } },
		},
	}
end

function RebirthMathSpec.run(RebirthMath, RebirthConfig, GameConfig)
	local tests = {}

	function tests.requirementsScaleAndStopAtCap()
		local data = makeData()
		local first = RebirthMath.getStatus(data, RebirthConfig, false)
		assertEqual(first.requiredHatches, 10)
		assertEqual(first.coinCost, 500)
		assertEqual(first.canRebirth, true)
		data.rebirths = 1
		data.totalHatches = 20
		data.coins = 1000
		local second = RebirthMath.getStatus(data, RebirthConfig, false)
		assertEqual(second.requiredHatches, 20)
		assertEqual(second.coinCost, 1000)
		assertEqual(second.canRebirth, true)
		data.rebirths = RebirthConfig.MaxRebirths
		local capped = RebirthMath.getStatus(data, RebirthConfig, false)
		assertEqual(capped.maxReached, true)
		assertEqual(capped.canRebirth, false)
		assertEqual(capped.reason, "MaxRebirth")
	end

	function tests.bonusMultipliersScaleAndCap()
		assertNear(RebirthMath.getDamageMultiplier(0, RebirthConfig), 1)
		assertNear(RebirthMath.getCoinMultiplier(0, RebirthConfig), 1)
		assertNear(RebirthMath.getDamageMultiplier(1, RebirthConfig), 1.10)
		assertNear(RebirthMath.getCoinMultiplier(1, RebirthConfig), 1.05)
		assertNear(RebirthMath.getDamageMultiplier(10, RebirthConfig), 2.0)
		assertNear(RebirthMath.getCoinMultiplier(10, RebirthConfig), 1.5)
		assertNear(RebirthMath.getDamageMultiplier(12, RebirthConfig), 2.0)
		assertNear(RebirthMath.getCoinMultiplier(12, RebirthConfig), 1.5)
	end

	function tests.statusRejectsCycleRewardsAndMissingRequirements()
		local data = makeData()
		assertEqual(RebirthMath.getStatus(data, RebirthConfig, true).reason, "CycleActive")
		data.pendingRewards = { { petId = "StarterPup" } }
		assertEqual(RebirthMath.getStatus(data, RebirthConfig, false).reason, "RewardsPending")
		data.pendingRewards = {}
		data.totalHatches = 9
		assertEqual(RebirthMath.getStatus(data, RebirthConfig, false).reason, "HatchesRequired")
		data.totalHatches = 10
		data.coins = 499
		assertEqual(RebirthMath.getStatus(data, RebirthConfig, false).reason, "NotEnoughCoins")
	end

	function tests.applyResetsOnlyApprovedFields()
		local data = makeData()
		local result = RebirthMath.applyRebirth(data, RebirthConfig, GameConfig, false)
		assertEqual(result.ok, true)
		assertEqual(result.applied, true)
		assertEqual(data.rebirths, 1)
		assertEqual(data.coins, 0)
		assertEqual(#data.pets, 0)
		assertEqual(data.traitItems.Volt, nil)
		assertEqual(data.rarityShards.Common, 40)
		assertEqual(data.slots.unlocked, 6)
		assertEqual(data.slots.equipped[1], nil)
		assertEqual(data.cannon.caliber, 1)
		assertEqual(data.cannon.fireRate, 1)
		assertEqual(data.cannon.shellBreaker, 1)
		assertEqual(data.cannon.autoFire, 0)
		assertEqual(data.eggs[GameConfig.StarterEggId], GameConfig.StartingEggs)
		assertEqual(data.eggs.WaterEgg, nil)
		assertEqual(data.submittedEggId, GameConfig.StarterEggId)
		assertEqual(data.autoRefill, true)
		assertEqual(data.shards, 120)
		assertEqual(data.gems, 7)
		assertEqual(data.totalHatches, 10)
		assertEqual(data.totalLayerBreaks, 12)
		assertEqual(data.totalQuestClaims, 4)
		assertEqual(data.highestEggTier, 4)
		assertEqual(data.pity.BasicEgg, 12)
		assertEqual(data.consumables.LuckBoost, 2)
		assertEqual(data.serverLuckUntil, 12345)
		assertEqual(data.starterPackClaimed, true)
		assertEqual(data.starterLuckUntil, 12345)
		assertEqual(data.tierShield, 2)
		assertEqual(data.pityCharm, 1)
		assertEqual(data.monetization.passes.TeamSlots, true)
		assertEqual(data.monetization.passStoreIds.TeamSlots, 123)
		assertEqual(data.processedReceipts["receipt-1"], true)
		assertEqual(data.petIndex.discovered.StarterPup.hatchCount, 2)
		assertEqual(data.petIndex.progress.StarterPup, nil)
		assertEqual(data.petIndex.claimed.Discover1, nil)
		assertEqual(data.petIndex.roundHatches, 0)
		assertEqual(data.quests.Normal.progress.hatch, 25)
		assertEqual(data.quests.Normal.claimed.NormalHatch25, true)
		assertNear(result.damageMultiplier, 1.10)
		assertNear(result.coinMultiplier, 1.05)
	end

	function tests.secondImmediateRequestDoesNotApplyTwice()
		local data = makeData()
		data.totalHatches = 100
		data.coins = 10000
		assertEqual(RebirthMath.applyRebirth(data, RebirthConfig, GameConfig, false).ok, true)
		local second = RebirthMath.applyRebirth(data, RebirthConfig, GameConfig, false)
		assertEqual(second.ok, false)
		assertEqual(second.reason, "NotEnoughCoins")
		assertEqual(data.rebirths, 1)
	end

	function tests.activeCycleDoesNotMutateData()
		local data = makeData()
		local pets = data.pets
		local result = RebirthMath.applyRebirth(data, RebirthConfig, GameConfig, true)
		assertEqual(result.ok, false)
		assertEqual(result.reason, "CycleActive")
		assertEqual(data.pets, pets)
		assertEqual(data.rebirths, 0)
		assertEqual(data.coins, 500)
		assertEqual(data.cannon.caliber, 4)
	end

	function tests.invalidDataDoesNotMutate()
		assertEqual(RebirthMath.applyRebirth(nil, RebirthConfig, GameConfig, false).reason, "InvalidData")
		local data = makeData()
		data.slots = nil
		local result = RebirthMath.applyRebirth(data, RebirthConfig, GameConfig, false)
		assertEqual(result.ok, false)
		assertEqual(result.reason, "InvalidData")
		assertEqual(data.rebirths, 0)
		assertEqual(data.coins, 500)
	end

	function tests.archiveFailurePreventsEveryResetMutation()
		local data = makeData()
		local result = RebirthMath.applyRebirth(data, RebirthConfig, GameConfig, false, function()
			return { ok = false, reason = "InvalidData" }
		end)
		assertEqual(result.ok, false)
		assertEqual(result.reason, "ArchiveFailed")
		assertEqual(data.rebirths, 0)
		assertEqual(data.coins, 500)
		assertEqual(#data.pets, 1)
		assertEqual(data.petIndex.roundHatches, 10)
		assertEqual(data.petIndex.progress.StarterPup, true)
	end

	return tests
end

return RebirthMathSpec

local BossEggMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertNear(actual, expected, tolerance, message)
	if math.abs(actual - expected) > (tolerance or 0.000001) then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function BossEggMathSpec.run(BossEggMath, BossEggConfig)
	local tests = {}

	function tests.levelStatusUsesHatchXpCurveAndCaps()
		local initial = BossEggMath.getLevelStatus(0, BossEggConfig)
		assertEqual(initial.level, 1)
		assertEqual(initial.levelXp, 0)
		assertEqual(initial.nextLevelXp, 50)
		local data = { xp = 0 }
		for _ = 1, 5 do
			BossEggMath.addHatchXp(data, BossEggConfig)
		end
		assertEqual(data.xp, 50)
		local second = BossEggMath.getLevelStatus(data.xp, BossEggConfig)
		assertEqual(second.level, 2)
		assertEqual(second.levelXp, 0)
		assertEqual(second.nextLevelXp, 60)
		local beforeTen = BossEggMath.getLevelStatus(809, BossEggConfig)
		assertEqual(beforeTen.level, 9)
		assertEqual(beforeTen.levelXp, 129)
		assertEqual(beforeTen.nextLevelXp, 130)
		local ten = BossEggMath.getLevelStatus(810, BossEggConfig)
		assertEqual(ten.level, 10)
		assertEqual(ten.levelXp, 0)
		assertEqual(ten.nextLevelXp, 140)
		local maximum = BossEggMath.getLevelStatus(34760, BossEggConfig)
		assertEqual(maximum.level, 80)
		assertEqual(maximum.maxReached, true)
		assertEqual(maximum.nextLevelXp, 0)
	end

	function tests.hatchXpAddsTenAndHandlesInvalidData()
		local data = { xp = -5 }
		local status = BossEggMath.addHatchXp(data, BossEggConfig)
		assertEqual(data.xp, 10)
		assertEqual(status.level, 1)
		assertEqual(status.levelXp, 10)
		assertEqual(BossEggMath.addHatchXp(nil, BossEggConfig), nil)
		assertEqual(BossEggMath.getLevelStatus(math.huge, BossEggConfig).xp, 0)
	end

	function tests.levelOneProbabilitiesAndRollBoundaries()
		local probabilities = BossEggMath.getTierProbabilities(1, 0, BossEggConfig)
		local expected = { 0.90, 0.08, 0.02, 0, 0, 0, 0, 0 }
		local sum = 0
		for tier = 1, 8 do
			assertNear(probabilities[tier], expected[tier], 0.00000001, "Tier " .. tostring(tier))
			sum += probabilities[tier]
		end
		assertNear(sum, 1)
		assertEqual(BossEggMath.rollTier(0, 1, 0, BossEggConfig), 1)
		assertEqual(BossEggMath.rollTier(89.999999, 1, 0, BossEggConfig), 1)
		assertEqual(BossEggMath.rollTier(90, 1, 0, BossEggConfig), 2)
		assertEqual(BossEggMath.rollTier(97.999999, 1, 0, BossEggConfig), 2)
		assertEqual(BossEggMath.rollTier(98, 1, 0, BossEggConfig), 3)
		assertEqual(BossEggMath.rollTier(100, 1, 0, BossEggConfig), 3)
	end

	function tests.levelRowsAreCompleteAndInterpolated()
		for _, row in ipairs(BossEggConfig.PlayerLevel.Rows) do
			assertEqual(#row.Weights, 8)
			local sum = 0
			for _, weight in ipairs(row.Weights) do
				sum += weight
			end
			assertNear(sum, 100, 0.00000001, "Level " .. tostring(row.Level))
		end
		local midpoint = BossEggMath.getTierProbabilities(3, 0, BossEggConfig)
		assertNear(midpoint[1], 0.80)
		assertNear(midpoint[2], 0.14)
		assertNear(midpoint[3], 0.05)
		assertNear(midpoint[4], 0.01)
		local below = BossEggMath.getTierProbabilities(-10, 0, BossEggConfig)
		local above = BossEggMath.getTierProbabilities(999, 0, BossEggConfig)
		assertNear(below[1], 0.90)
		assertNear(above[1], 0.02)
		assertNear(above[8], 0.10)
	end

	function tests.trimmedLobbyLevelHandlesOutliers()
		assertEqual(BossEggMath.getTrimmedLobbyLevel({}, BossEggConfig), 1)
		assertEqual(BossEggMath.getTrimmedLobbyLevel({ 80 }, BossEggConfig), 80)
		assertEqual(BossEggMath.getTrimmedLobbyLevel({ 1, 80 }, BossEggConfig), 40.5)
		assertEqual(BossEggMath.getTrimmedLobbyLevel({ 1, 40, 80 }, BossEggConfig), 40)
		assertEqual(BossEggMath.getTrimmedLobbyLevel({ 1, 1, 1, 80 }, BossEggConfig), 1)
		assertEqual(BossEggMath.getTrimmedLobbyLevel({ 1, 20, 40, 80 }, BossEggConfig), 30)
		assertEqual(BossEggMath.getTrimmedLobbyLevel({ 1, "invalid", 80 }, BossEggConfig), 40.5)
	end

	function tests.luckRaisesHigherTierWeightsAndCapsAtFour()
		local base = BossEggMath.getTierProbabilities(80, 0, BossEggConfig)
		local boosted = BossEggMath.getTierProbabilities(80, 1, BossEggConfig)
		assert(boosted[1] < base[1])
		assert(boosted[8] > base[8])
		local capped = BossEggMath.getTierProbabilities(80, 99, BossEggConfig)
		local atCap = BossEggMath.getTierProbabilities(80, 4, BossEggConfig)
		for tier = 1, 8 do
			assertNear(capped[tier], atCap[tier])
		end
		local negative = BossEggMath.getTierProbabilities(80, -10, BossEggConfig)
		for tier = 1, 8 do
			assertNear(negative[tier], base[tier])
		end
	end

	function tests.safetyCapUses180SecondBudgetAndTierOneFallback()
		local scaledHP = { 2400, 6000, 15000, 36000, 80000, 160000, 320000, 640000 }
		assertEqual(BossEggMath.getSafetyTierCap(25, scaledHP, BossEggConfig), 1)
		assertEqual(BossEggMath.getSafetyTierCap(50, scaledHP, BossEggConfig), 2)
		assertEqual(BossEggMath.getSafetyTierCap(100, scaledHP, BossEggConfig), 3)
		assertEqual(BossEggMath.getSafetyTierCap(100000, scaledHP, BossEggConfig), 8)
		assertEqual(BossEggMath.getSafetyTierCap(0, scaledHP, BossEggConfig), 1)
		assertEqual(BossEggMath.getSafetyTierCap(100, nil, BossEggConfig), 1)
		assertEqual(BossEggMath.isTierSafe(1, 0, nil, BossEggConfig), true)
		assertEqual(BossEggMath.isTierSafe(2, 0, scaledHP, BossEggConfig), false)
		assertEqual(BossEggMath.isTierSafe(2, 50, scaledHP, BossEggConfig), true)
		assertEqual(BossEggMath.isTierSafe(3, 50, scaledHP, BossEggConfig), false)
	end

	function tests.safeProbabilitiesRemoveUnsafeTiersAndRenormalize()
		local scaledHP = { 2400, 6000, 15000 }
		local probabilities = BossEggMath.getTierProbabilities(1, 0, BossEggConfig)
		local safe = BossEggMath.getSafeTierProbabilities(probabilities, 50, scaledHP, BossEggConfig)
		assertNear(safe[1], 0.90 / 0.98)
		assertNear(safe[2], 0.08 / 0.98)
		assertEqual(safe[3], 0)
		assertNear(safe[1] + safe[2] + safe[3], 1)
		assertEqual(BossEggMath.rollWeightedTier(99, safe), 2)
		local fallback = BossEggMath.getSafeTierProbabilities(probabilities, 0, scaledHP, BossEggConfig)
		assertEqual(fallback[1], 1)
		assertEqual(fallback[2], 0)
		assertEqual(BossEggMath.rollWeightedTier(50, nil), 1)
	end

	function tests.recoveryLowersOnlyAfterConfiguredSlowCycles()
		local tier, applied = BossEggMath.applyRecoveryTier(4, 1, BossEggConfig)
		assertEqual(tier, 4)
		assertEqual(applied, false)
		tier, applied = BossEggMath.applyRecoveryTier(4, 2, BossEggConfig)
		assertEqual(tier, 3)
		assertEqual(applied, true)
		tier, applied = BossEggMath.applyRecoveryTier(1, 2, BossEggConfig)
		assertEqual(tier, 1)
		assertEqual(applied, true)
	end

	function tests.rewardTierUsesDamageShareThresholds()
		local full = BossEggMath.getRewardTier(8, 100, 1000, BossEggConfig)
		assertEqual(full.eligible, true)
		assertEqual(full.rewardTier, 8)
		assertEqual(full.tierPenalty, 0)
		assertNear(full.damageShare, 0.10)
		local minusOne = BossEggMath.getRewardTier(8, 50, 1000, BossEggConfig)
		assertEqual(minusOne.rewardTier, 7)
		assertEqual(minusOne.tierPenalty, 1)
		local minusTwo = BossEggMath.getRewardTier(8, 10, 1000, BossEggConfig)
		assertEqual(minusTwo.rewardTier, 6)
		assertEqual(minusTwo.tierPenalty, 2)
		local minusThree = BossEggMath.getRewardTier(8, 1, 1000, BossEggConfig)
		assertEqual(minusThree.rewardTier, 5)
		assertEqual(minusThree.tierPenalty, 3)
		assertNear(minusThree.damageShare, 0.001)
	end

	function tests.rewardTierHandlesBoundariesZeroDamageAndMinimumTier()
		assertEqual(BossEggMath.getRewardTier(8, 99.999, 1000, BossEggConfig).tierPenalty, 1)
		assertEqual(BossEggMath.getRewardTier(8, 49.999, 1000, BossEggConfig).tierPenalty, 2)
		assertEqual(BossEggMath.getRewardTier(8, 9.999, 1000, BossEggConfig).tierPenalty, 3)
		local zero = BossEggMath.getRewardTier(8, 0, 1000, BossEggConfig)
		assertEqual(zero.eligible, false)
		assertEqual(zero.rewardTier, nil)
		assertEqual(BossEggMath.getRewardTier(8, 10, 0, BossEggConfig).eligible, false)
		assertEqual(BossEggMath.getRewardTier(1, 1, 1000, BossEggConfig).rewardTier, 1)
		assertEqual(BossEggMath.getRewardTier(99, 100, 1000, BossEggConfig).rewardTier, 8)
	end

	return tests
end

return BossEggMathSpec

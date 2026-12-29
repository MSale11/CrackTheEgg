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

	function tests.baseDistributionIsLinearAndSummedToOne()
		local expected = { 0.80, 0.05, 0.042857142857, 0.035714285714, 0.028571428571, 0.021428571429, 0.014285714286, 0.007142857143 }
		local probabilities = BossEggMath.getTierProbabilities(0, BossEggConfig)
		local sum = 0
		for tier = 1, 8 do
			assertNear(probabilities[tier], expected[tier], 0.00000001, "Tier " .. tostring(tier))
			sum += probabilities[tier]
			if tier > 1 then
				assert(probabilities[tier] < probabilities[tier - 1])
			end
		end
		assertNear(sum, 1)
	end

	function tests.rollTierUsesExactBaseBoundaries()
		assertEqual(BossEggMath.rollTier(0, 0, BossEggConfig), 1)
		assertEqual(BossEggMath.rollTier(79.999999, 0, BossEggConfig), 1)
		assertEqual(BossEggMath.rollTier(80, 0, BossEggConfig), 2)
		assertEqual(BossEggMath.rollTier(85, 0, BossEggConfig), 3)
		assertEqual(BossEggMath.rollTier(99.999999, 0, BossEggConfig), 8)
	end

	function tests.luckRaisesOnlyHigherTierWeightsAndCapsAtFour()
		local base = BossEggMath.getTierProbabilities(0, BossEggConfig)
		local boosted = BossEggMath.getTierProbabilities(1, BossEggConfig)
		assertNear(boosted[1], 80 / 120)
		assertNear(boosted[2], 10 / 120)
		assert(boosted[1] < base[1])
		assert(boosted[8] > base[8])
		local capped = BossEggMath.getTierProbabilities(99, BossEggConfig)
		local atCap = BossEggMath.getTierProbabilities(4, BossEggConfig)
		for tier = 1, 8 do
			assertNear(capped[tier], atCap[tier])
		end
		assertNear(atCap[1], 80 / 180)
		assertNear(BossEggMath.getTierProbabilities(-10, BossEggConfig)[1], base[1])
	end

	function tests.dpsCapUsesSixtySecondScaledHpBudget()
		local scaledHP = { 2400, 6000, 15000, 36000, 80000, 160000, 320000, 640000 }
		assertEqual(BossEggMath.getDpsTierCap(100, scaledHP, BossEggConfig), 2)
		assertEqual(BossEggMath.getDpsTierCap(99.999, scaledHP, BossEggConfig), 1)
		assertEqual(BossEggMath.getDpsTierCap(250, scaledHP, BossEggConfig), 3)
		assertEqual(BossEggMath.getDpsTierCap(100000, scaledHP, BossEggConfig), 8)
	end

	function tests.dpsCapHandlesInvalidInputsAndConfiguredTargetTime()
		local scaledHP = { 2400, 6000, 15000 }
		assertEqual(BossEggMath.getDpsTierCap(0, scaledHP, BossEggConfig), 1)
		assertEqual(BossEggMath.getDpsTierCap(-10, scaledHP, BossEggConfig), 1)
		assertEqual(BossEggMath.getDpsTierCap(0 / 0, scaledHP, BossEggConfig), 1)
		assertEqual(BossEggMath.getDpsTierCap(math.huge, scaledHP, BossEggConfig), 1)
		assertEqual(BossEggMath.getDpsTierCap(100, nil, BossEggConfig), 1)
		local longer = { DpsTargetSeconds = 120, MaxTier = 3 }
		assertEqual(BossEggMath.getDpsTierCap(100, scaledHP, longer), 2)
		assertEqual(BossEggMath.getDpsTierCap(250, scaledHP, longer), 3)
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

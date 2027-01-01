local RewardRollMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function entitlement()
	return {
		version = 1,
		entitlementId = "reward-uid-1",
		cycleId = 77,
		bossTier = 2,
		tier = 1,
		damageShare = 0.5,
		tierPenalty = 0,
		acquiredAt = 1234,
		skipReveal = true,
	}
end

local function randomWithNumbers(numbers)
	local remaining = { table.unpack(numbers) }
	return {
		NextNumber = function()
			assert(#remaining > 0, "Missing random number")
			return table.remove(remaining, 1)
		end,
		NextInteger = function(_, minimum, _)
			return minimum
		end,
	}
end

function RewardRollMathSpec.run(RewardRollMath)
	local tests = {}

	function tests.rollUsesAuthoritativePityAndActiveLuck()
		local data = {
			pity = 0,
			monetization = {
				rarityLuck = { stacks = 1, expiresAt = os.time() + 1000 },
			},
		}
		local lucky = RewardRollMath.roll(entitlement(), data, randomWithNumbers({ 0.5, 0.5 }))
		assertEqual(lucky.rarity, "Rare")
		assertEqual(lucky.pityAfter, 1)
		assertEqual(lucky.petUid, "reward-uid-1")
		assertEqual(lucky.petId, "Hamster")
		assertEqual(lucky.variant, "Base")
		assertEqual(lucky.acquiredAt, 1234)
		assertEqual(lucky.skipReveal, true)
		data.monetization.rarityLuck.stacks = 0
		local unlucky = RewardRollMath.roll(entitlement(), data, randomWithNumbers({ 0.5, 0.5 }))
		assertEqual(unlucky.rarity, "Common")
	end

	function tests.pityOverrideChainsWithoutFallingBackToStaleData()
		local data = { pity = 17, monetization = {} }
		local first = RewardRollMath.roll(entitlement(), data, randomWithNumbers({ 0.1, 0.5 }), 40)
		assertEqual(first.rarity, "Common")
		assertEqual(first.pityAfter, 41)
		local second = RewardRollMath.roll(entitlement(), data, randomWithNumbers({ 0.1, 0.5 }), first.pityAfter)
		assertEqual(second.pityAfter, 42)
	end

	function tests.invalidEntitlementsAreRejected()
		local valid = entitlement()
		assertEqual(RewardRollMath.isValidEntitlement(valid), true)
		local invalidValues = {
			{ key = "version", value = 2 },
			{ key = "entitlementId", value = "" },
			{ key = "cycleId", value = math.huge },
			{ key = "bossTier", value = 0 },
			{ key = "bossTier", value = 9 },
			{ key = "tier", value = 1.5 },
			{ key = "acquiredAt", value = math.huge },
			{ key = "damageShare", value = math.huge },
		}
		for _, case in ipairs(invalidValues) do
			local candidate = entitlement()
			candidate[case.key] = case.value
			assertEqual(RewardRollMath.isValidEntitlement(candidate), false, case.key)
			assertEqual(pcall(RewardRollMath.roll, candidate, { pity = 0 }, randomWithNumbers({ 0.1, 0.5 })), false)
		end
	end

	return tests
end

return RewardRollMathSpec

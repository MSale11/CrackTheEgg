local PlayerDataMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function PlayerDataMathSpec.run(PlayerDataMath)
	local tests = {}

	function tests.v7DeletesEggsAndRetiredProductFields()
		local data = {
			eggs = { BasicEgg = 3, GalaxyEgg = 2 },
			submittedEggId = "GalaxyEgg",
			autoRefill = true,
			tierShield = 2,
			pityCharm = 1,
			serverLuckUntil = 1000,
			starterPackClaimed = true,
			starterLuckUntil = 1000,
		}
		PlayerDataMath.migrateV7(data)
		assertEqual(data.eggs, nil)
		assertEqual(data.submittedEggId, nil)
		assertEqual(data.autoRefill, nil)
		assertEqual(data.tierShield, nil)
		assertEqual(data.pityCharm, nil)
		assertEqual(data.serverLuckUntil, nil)
		assertEqual(data.starterPackClaimed, nil)
		assertEqual(data.starterLuckUntil, nil)
	end

	function tests.v7PreservesPetsRewardsAndCurrentMonetization()
		local pets = { { uid = "pet-1", petId = "Hamster" } }
		local pendingRewards = { { petUid = "reward-1", petId = "Frog", tier = 4 } }
		local monetization = {
			teamSlotsPurchased = 2,
			serverLuck = { expiresAt = 2000, stacks = 2 },
			rarityLuck = { expiresAt = 3000, stacks = 1 },
		}
		local data = { pets = pets, pendingRewards = pendingRewards, monetization = monetization, coins = 500 }
		PlayerDataMath.migrateV7(data)
		assertEqual(data.pets, pets)
		assertEqual(data.pendingRewards, pendingRewards)
		assertEqual(data.monetization, monetization)
		assertEqual(data.coins, 500)
		PlayerDataMath.migrateV7(data)
		assertEqual(data.pets, pets)
		assertEqual(data.pendingRewards, pendingRewards)
	end

	function tests.invalidDataIsSafe()
		assertEqual(PlayerDataMath.migrateV7(nil), nil)
		assertEqual(PlayerDataMath.migrateV7("invalid"), "invalid")
	end

	return tests
end

return PlayerDataMathSpec

local PlayerDataMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function PlayerDataMathSpec.run(PlayerDataMath, BossEggConfig)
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

	function tests.v8DerivesXpFromLifetimeHatchesWithoutTouchingEconomy()
		local history = { ["1"] = { unknownFutureField = { keep = true } } }
		local pets = { { uid = "pet-1", petId = "Hamster" } }
		local pendingRewards = { { petUid = "reward-1", petId = "Frog" } }
		local data = {
			version = 7,
			totalHatches = 30,
			shards = 120,
			gems = 7,
			pets = pets,
			pendingRewards = pendingRewards,
			petIndex = { history = history },
		}
		PlayerDataMath.migrateV8(data, BossEggConfig)
		assertEqual(data.xp, 300)
		assertEqual(data.shards, 120)
		assertEqual(data.gems, 7)
		assertEqual(data.pets, pets)
		assertEqual(data.pendingRewards, pendingRewards)
		assertEqual(data.petIndex.history, history)
		PlayerDataMath.migrateV8(data, BossEggConfig)
		assertEqual(data.xp, 300)
	end

	function tests.v8PreservesExistingXpAndNormalizesInvalidValues()
		local current = { version = 8, xp = 120, totalHatches = 999 }
		PlayerDataMath.migrateV8(current, BossEggConfig)
		assertEqual(current.xp, 120)
		local existing = { version = 7, xp = 40, totalHatches = 999 }
		PlayerDataMath.migrateV8(existing, BossEggConfig)
		assertEqual(existing.xp, 40)
		local invalid = { version = 8, xp = -5 }
		PlayerDataMath.migrateV8(invalid, BossEggConfig)
		assertEqual(invalid.xp, 0)
	end

	function tests.v8RejectsXpOverflowWithoutMutatingLegacyData()
		local data = {
			version = 7,
			totalHatches = 1e308,
			coins = 91,
			petIndex = { history = { legacy = { keep = true } } },
		}
		local ok, err = pcall(PlayerDataMath.migrateV8, data, BossEggConfig)
		assertEqual(ok, false)
		assertEqual(string.find(err, "InvalidLegacyXpOverflow", 1, true) ~= nil, true)
		assertEqual(data.xp, nil)
		assertEqual(data.totalHatches, 1e308)
		assertEqual(data.coins, 91)
		assertEqual(data.petIndex.history.legacy.keep, true)

		for _, totalHatches in ipairs({ math.huge, -math.huge }) do
			local nonFinite = { version = 7, totalHatches = totalHatches, coins = 17 }
			local nonFiniteOk, nonFiniteErr = pcall(PlayerDataMath.migrateV8, nonFinite, BossEggConfig)
			assertEqual(nonFiniteOk, false)
			assertEqual(string.find(nonFiniteErr, "InvalidLegacyXpOverflow", 1, true) ~= nil, true)
			assertEqual(nonFinite.xp, nil)
			assertEqual(nonFinite.totalHatches, totalHatches)
			assertEqual(nonFinite.coins, 17)
		end
	end

	function tests.atomicMutationRollsBackNestedEffectsAndPreservesLegacyFields()
		local data = {
			xp = 10,
			pets = {},
			petIndex = {
				processedRewards = {},
				history = { legacy = { unknownFutureField = "keep" } },
			},
		}
		local ok, err = PlayerDataMath.updateAtomic(data, function(current)
			current.xp = 999
			current.petIndex.processedRewards["reward-1"] = true
			table.insert(current.pets, { uid = "reward-1", petId = "Hamster" })
			current.newPartialField = true
			error("injected mutation failure")
		end)
		assertEqual(ok, false)
		assertEqual(string.find(err, "injected mutation failure", 1, true) ~= nil, true)
		assertEqual(data.xp, 10)
		assertEqual(#data.pets, 0)
		assertEqual(data.petIndex.processedRewards["reward-1"], nil)
		assertEqual(data.newPartialField, nil)
		assertEqual(data.petIndex.history.legacy.unknownFutureField, "keep")
	end

	function tests.atomicMutationCommitsSuccessAndValidatesInputs()
		local data = { xp = 10, nested = { value = 1 } }
		local ok, result = PlayerDataMath.updateAtomic(data, function(current)
			current.xp = 20
			current.nested.value = 2
			return "committed"
		end)
		assertEqual(ok, true)
		assertEqual(result, "committed")
		assertEqual(data.xp, 20)
		assertEqual(data.nested.value, 2)
		assertEqual(PlayerDataMath.updateAtomic(nil, function() end), false)
		assertEqual(PlayerDataMath.updateAtomic(data, nil), false)
	end

	function tests.invalidDataIsSafe()
		assertEqual(PlayerDataMath.migrateV7(nil), nil)
		assertEqual(PlayerDataMath.migrateV7("invalid"), "invalid")
		assertEqual(PlayerDataMath.migrateV8(nil, BossEggConfig), nil)
		assertEqual(PlayerDataMath.migrateV8("invalid", BossEggConfig), "invalid")
	end

	return tests
end

return PlayerDataMathSpec

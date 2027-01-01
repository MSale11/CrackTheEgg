local GameConfig = require("../src/shared/GameConfig")
local EggTiers = require("../src/shared/EggTiers")
local BossMath = require("../src/shared/BossMath")
local BossEggConfig = require("../src/shared/BossEggConfig")
local BossEggMath = require("../src/shared/BossEggMath")
local CannonConfig = require("../src/shared/CannonConfig")
local ComboMath = require("../src/shared/ComboMath")
local PetCombatMath = require("../src/shared/PetCombatMath")
local TraitConfig = require("../src/shared/TraitConfig")
local RebirthConfig = require("../src/shared/RebirthConfig")
local RebirthMath = require("../src/shared/RebirthMath")
local FusionMath = require("../src/shared/FusionMath")

local function encodeJson(value)
	local valueType = type(value)
	if valueType == "nil" then
		return "null"
	elseif valueType == "boolean" then
		return tostring(value)
	elseif valueType == "number" then
		if value ~= value or value == math.huge or value == -math.huge then
			return "null"
		end
		if value % 1 == 0 then
			return string.format("%.0f", value)
		end
		local formatted = string.format("%.10f", value)
		formatted = formatted:gsub("0+$", ""):gsub("%.$", "")
		if formatted == "-0" or formatted == "" then
			return "0"
		end
		return formatted
	elseif valueType == "string" then
		local escaped = value:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\b", "\\b"):gsub("\f", "\\f"):gsub("\n", "\\n"):gsub("\r", "\\r"):gsub("\t", "\\t")
		escaped = escaped:gsub("%c", function(character)
			return string.format("\\u%04x", string.byte(character))
		end)
		return '"' .. escaped .. '"'
	elseif valueType ~= "table" then
		return "null"
	end
	local parts = {}
	if #value > 0 or next(value) == nil then
		for _, child in ipairs(value) do
			table.insert(parts, encodeJson(child))
		end
		return "[" .. table.concat(parts, ",") .. "]"
	end
	local keys = {}
	for key in pairs(value) do
		table.insert(keys, tostring(key))
	end
	table.sort(keys)
	for _, key in ipairs(keys) do
		table.insert(parts, encodeJson(key) .. ":" .. encodeJson(value[key]))
	end
	return "{" .. table.concat(parts, ",") .. "}"
end

local function sum(values)
	local total = 0
	for _, value in ipairs(values) do
		total += value
	end
	return total
end

local function divide(numerator, denominator)
	if not numerator or not denominator or denominator == 0 then
		return nil
	end
	local result = numerator / denominator
	if result ~= result or result == math.huge or result == -math.huge then
		return nil
	end
	return result
end

local function findPetExtremes()
	local weakestId = nil
	local strongestId = nil
	local weakestDps = math.huge
	local strongestDps = -math.huge
	for petId, definition in pairs(EggTiers.Pets) do
		local dps = tonumber(definition.BaseDPS) or 0
		if definition.Legacy ~= true and dps > 0 then
			if dps < weakestDps or (dps == weakestDps and (not weakestId or petId < weakestId)) then
				weakestDps = dps
				weakestId = petId
			end
			if dps > strongestDps or (dps == strongestDps and (not strongestId or petId < strongestId)) then
				strongestDps = dps
				strongestId = petId
			end
		end
	end
	return weakestId, strongestId
end

local weakestPetId, strongestPetId = findPetExtremes()

local function makePlayerData(petId, petCount, strength)
	local data = {
		pets = {},
		slots = { unlocked = GameConfig.Slots.MaxSlots, equipped = {} },
		rebirths = 0,
		monetization = { teamSlotsPurchased = 0 },
	}
	for index = 1, petCount do
		local uid = string.format("%s-%d", strength, index)
		local pet = {
			uid = uid,
			petId = petId,
			tier = if strength == "strong" then BossEggConfig.MaxTier else 1,
			rarity = if strength == "strong" then "Godly" else "Common",
			variant = if strength == "strong" then "Rainbow" else "Base",
		}
		table.insert(data.pets, pet)
		data.slots.equipped[index] = uid
	end
	return data
end

local function getPetDps(petId, petCount, strength)
	if petCount == 0 then
		return 0
	end
	local data = makePlayerData(petId, petCount, strength)
	return PetCombatMath.calculateEquippedDps(data, EggTiers.Pets, GameConfig, TraitConfig)
end

local function getMaximumCombo()
	local combo = 0
	local maximum = GameConfig.Boss.Combo.MaxMultiplier
	while ComboMath.getDamageMultiplier(combo, GameConfig.Boss.Combo) < maximum do
		combo += 1
	end
	return combo
end

local maximumCombo = getMaximumCombo()
local manualBaseDps = CannonConfig.getDps(1, 1)

local function getModeStats(mode, petDps)
	if mode == "manual0" then
		return {
			cannonDps = manualBaseDps,
			petDps = petDps,
			combo = 0,
		}
	elseif mode == "manual20" then
		return {
			cannonDps = manualBaseDps
				* CannonConfig.WeakspotMultiplier
				* ComboMath.getDamageMultiplier(maximumCombo, GameConfig.Boss.Combo),
			petDps = petDps * (1 + GameConfig.Boss.WeakspotTeamCritBonus),
			combo = maximumCombo,
		}
	elseif mode == "auto0" then
		return { cannonDps = 0, petDps = petDps, combo = 0 }
	elseif mode == "auto6" then
		local stats = CannonConfig.getAutoFireStats(
			1,
			1,
			CannonConfig.getAutoFireDamageMultiplier(6),
			CannonConfig.getAutoFireSpeedMultiplier(6)
		)
		return {
			cannonDps = divide(stats.Damage, stats.Cooldown) or 0,
			petDps = petDps,
			combo = 0,
		}
	end
	error("Unknown mode " .. tostring(mode))
end

local function getSpawnModel(playerCount, petCount, lobbyLevel, nominalLobbyDps)
	local scaledHpByTier = {}
	for tier = 1, BossEggConfig.MaxTier do
		local tierConfig = EggTiers.getTier(tier)
		scaledHpByTier[tier] = BossMath.getTotalHP(tierConfig.BaseHP, playerCount, GameConfig.Boss, petCount)
	end
	local probabilities = BossEggMath.getTierProbabilities(lobbyLevel, 0, BossEggConfig)
	local safeProbabilities = BossEggMath.getSafeTierProbabilities(
		probabilities,
		nominalLobbyDps,
		scaledHpByTier,
		BossEggConfig
	)
	local finalProbabilities = {}
	local rerollProbability = 0
	for tier = 1, BossEggConfig.MaxTier do
		finalProbabilities[tier] = 0
	end
	for rolledTier = 1, BossEggConfig.MaxTier do
		local probability = probabilities[rolledTier] or 0
		if probability > 0 then
			if BossEggMath.isTierSafe(rolledTier, nominalLobbyDps, scaledHpByTier, BossEggConfig) then
				finalProbabilities[rolledTier] += probability
			else
				rerollProbability += probability
				for safeTier = 1, BossEggConfig.MaxTier do
					finalProbabilities[safeTier] += probability * (safeProbabilities[safeTier] or 0)
				end
			end
		end
	end
	return {
		scaledHpByTier = scaledHpByTier,
		baseProbabilities = probabilities,
		probabilities = finalProbabilities,
		safetyRerollProbability = rerollProbability,
		safetyTierCap = BossEggMath.getSafetyTierCap(nominalLobbyDps, scaledHpByTier, BossEggConfig),
	}
end

local function solveStationary(transition)
	local matrix = {}
	local rhs = { 0, 0, 1 }
	for row = 1, 3 do
		matrix[row] = {}
		for column = 1, 3 do
			if row < 3 then
				matrix[row][column] = transition[column][row] - if row == column then 1 else 0
			else
				matrix[row][column] = 1
			end
		end
	end
	for column = 1, 3 do
		local pivot = column
		for row = column + 1, 3 do
			if math.abs(matrix[row][column]) > math.abs(matrix[pivot][column]) then
				pivot = row
			end
		end
		if math.abs(matrix[pivot][column]) < 0.000000000001 then
			return nil
		end
		matrix[column], matrix[pivot] = matrix[pivot], matrix[column]
		rhs[column], rhs[pivot] = rhs[pivot], rhs[column]
		local divisor = matrix[column][column]
		for index = column, 3 do
			matrix[column][index] /= divisor
		end
		rhs[column] /= divisor
		for row = 1, 3 do
			if row ~= column then
				local factor = matrix[row][column]
				for index = column, 3 do
					matrix[row][index] -= factor * matrix[column][index]
				end
				rhs[row] -= factor * rhs[column]
			end
		end
	end
	return rhs
end

local function getCycleMetrics(spawnModel, nominalLobbyDps, effectiveLobbyDps, playerCount)
	if effectiveLobbyDps <= 0 then
		local expectedHP = 0
		local rewardTierDistribution = {}
		for tier = 1, BossEggConfig.MaxTier do
			expectedHP += (spawnModel.probabilities[tier] or 0) * spawnModel.scaledHpByTier[tier]
			rewardTierDistribution[tier] = 0
		end
		return {
			expectedHP = expectedHP,
			nominalClearSeconds = divide(expectedHP, nominalLobbyDps),
			effectiveClearSeconds = nil,
			effectiveCycleSeconds = nil,
			slowCycleProbability = nil,
			recoveryStartProbability = nil,
			safetyRerollProbability = spawnModel.safetyRerollProbability,
			safetyTierCap = spawnModel.safetyTierCap,
			lobbyLayerCoinsPerSecond = nil,
			lobbyLayerCoinsPerCycleSecond = nil,
			lobbyLayerShardsPerSecond = nil,
			lobbyLayerShardsPerCycleSecond = nil,
			rewardTierDistribution = rewardTierDistribution,
			stationaryRecoveryStates = { 1, 0, 0 },
		}
	end
	local transition = {
		{ 0, 0, 0 },
		{ 0, 0, 0 },
		{ 0, 0, 0 },
	}
	local clearByStateAndTier = {}
	local slowByStateAndTier = {}
	local finalTierByStateAndTier = {}
	for state = 0, 2 do
		clearByStateAndTier[state] = {}
		slowByStateAndTier[state] = {}
		finalTierByStateAndTier[state] = {}
		for tier = 1, BossEggConfig.MaxTier do
			local probability = spawnModel.probabilities[tier] or 0
			local finalTier = tier
			if state == 2 then
				finalTier = BossEggMath.applyRecoveryTier(tier, BossEggConfig.RecoverySlowCycles, BossEggConfig)
			end
			finalTierByStateAndTier[state][tier] = finalTier
			local clearSeconds = divide(spawnModel.scaledHpByTier[finalTier], effectiveLobbyDps)
			local slow = clearSeconds == nil or clearSeconds > BossEggConfig.RecoverySeconds
			clearByStateAndTier[state][tier] = clearSeconds
			slowByStateAndTier[state][tier] = slow
			local nextState = 0
			if slow then
				nextState = if state == 2 then 1 else state + 1
			end
			transition[state + 1][nextState + 1] += probability
		end
	end
	local stationary = solveStationary(transition)
	if not stationary then
		error("Stationary recovery model is singular")
	end
	local expectedClearSeconds = 0
	local expectedHP = 0
	local expectedCoins = 0
	local expectedShards = 0
	local slowProbability = 0
	local finiteClear = true
	local rewardTierDistribution = {}
	for tier = 1, BossEggConfig.MaxTier do
		rewardTierDistribution[tier] = 0
	end
	for state = 0, 2 do
		for tier = 1, BossEggConfig.MaxTier do
			local probability = stationary[state + 1] * (spawnModel.probabilities[tier] or 0)
			if probability > 0 then
				local finalTier = finalTierByStateAndTier[state][tier]
				local clearSeconds = clearByStateAndTier[state][tier]
				if clearSeconds == nil then
					finiteClear = false
				else
					expectedClearSeconds += probability * clearSeconds
				end
				expectedHP += probability * spawnModel.scaledHpByTier[finalTier]
				local tierConfig = EggTiers.getTier(finalTier)
				expectedCoins += probability * sum(tierConfig.LayerCoinRewards)
				expectedShards += probability * sum(tierConfig.LayerShardRewards)
				if slowByStateAndTier[state][tier] then
					slowProbability += probability
				end
				if effectiveLobbyDps > 0 then
					local reward = BossEggMath.getRewardTier(finalTier, 1, playerCount, BossEggConfig)
					if reward.eligible and reward.rewardTier then
						rewardTierDistribution[reward.rewardTier] += probability
					end
				end
			end
		end
	end
	local expectedCycleSeconds = if finiteClear
		then expectedClearSeconds + GameConfig.Boss.HatchCelebrationDuration
		else nil
	return {
		expectedHP = expectedHP,
		nominalClearSeconds = divide(expectedHP, nominalLobbyDps),
		effectiveClearSeconds = if finiteClear then expectedClearSeconds else nil,
		effectiveCycleSeconds = expectedCycleSeconds,
		slowCycleProbability = slowProbability,
		recoveryStartProbability = stationary[3],
		safetyRerollProbability = spawnModel.safetyRerollProbability,
		safetyTierCap = spawnModel.safetyTierCap,
		lobbyLayerCoinsPerSecond = if finiteClear then divide(expectedCoins, expectedClearSeconds) else nil,
		lobbyLayerCoinsPerCycleSecond = if finiteClear then divide(expectedCoins, expectedCycleSeconds) else nil,
		lobbyLayerShardsPerSecond = if finiteClear then divide(expectedShards, expectedClearSeconds) else nil,
		lobbyLayerShardsPerCycleSecond = if finiteClear then divide(expectedShards, expectedCycleSeconds) else nil,
		rewardTierDistribution = rewardTierDistribution,
		stationaryRecoveryStates = stationary,
	}
end

local function buildScenario(id, playerCount, lobbyLevel, petCountPerPlayer, strength, mode)
	local petId = if strength == "strong" then strongestPetId else weakestPetId
	local basePetDps = getPetDps(petId, petCountPerPlayer, strength)
	local modeStats = getModeStats(mode, basePetDps)
	local nominalPerPlayer = manualBaseDps + basePetDps
	local effectivePerPlayer = modeStats.cannonDps + modeStats.petDps
	local nominalLobbyDps = playerCount * nominalPerPlayer
	local effectiveLobbyDps = playerCount * effectivePerPlayer
	local totalPetCount = playerCount * petCountPerPlayer
	local spawnModel = getSpawnModel(playerCount, totalPetCount, lobbyLevel, nominalLobbyDps)
	local metrics = getCycleMetrics(spawnModel, nominalLobbyDps, effectiveLobbyDps, playerCount)
	return {
		id = id,
		players = playerCount,
		level = lobbyLevel,
		petsPerPlayer = petCountPerPlayer,
		petCount = totalPetCount,
		petStrength = strength,
		petId = if petCountPerPlayer > 0 then petId else nil,
		mode = mode,
		combo = modeStats.combo,
		nominalDpsPerPlayer = nominalPerPlayer,
		effectiveCannonDpsPerPlayer = modeStats.cannonDps,
		effectivePetDpsPerPlayer = modeStats.petDps,
		nominalLobbyDps = nominalLobbyDps,
		effectiveLobbyDps = effectiveLobbyDps,
		cannonDamageShare = divide(playerCount * modeStats.cannonDps, effectiveLobbyDps) or 0,
		petDamageShare = divide(playerCount * modeStats.petDps, effectiveLobbyDps) or 0,
		damageSharePerPlayer = if effectiveLobbyDps > 0 then 1 / playerCount else 0,
		expectedHP = metrics.expectedHP,
		nominalClearSeconds = metrics.nominalClearSeconds,
		effectiveClearSeconds = metrics.effectiveClearSeconds,
		effectiveCycleSeconds = metrics.effectiveCycleSeconds,
		safetyTierCap = metrics.safetyTierCap,
		safetyRerollProbability = metrics.safetyRerollProbability,
		slowCycleProbability = metrics.slowCycleProbability,
		recoveryStartProbability = metrics.recoveryStartProbability,
		lobbyLayerCoinsPerSecond = metrics.lobbyLayerCoinsPerSecond,
		lobbyLayerCoinsPerCycleSecond = metrics.lobbyLayerCoinsPerCycleSecond,
		lobbyLayerShardsPerSecond = metrics.lobbyLayerShardsPerSecond,
		lobbyLayerShardsPerCycleSecond = metrics.lobbyLayerShardsPerCycleSecond,
		rewardTierDistribution = metrics.rewardTierDistribution,
		stationaryRecoveryStates = metrics.stationaryRecoveryStates,
	}
end

local function buildMixedScenario(id, lobbyLevel, petCountPerPlayer, strength, modes)
	local petId = if strength == "strong" then strongestPetId else weakestPetId
	local basePetDps = getPetDps(petId, petCountPerPlayer, strength)
	local playerCount = #modes
	local nominalPerPlayer = manualBaseDps + basePetDps
	local nominalLobbyDps = playerCount * nominalPerPlayer
	local effectiveLobbyDps = 0
	local groupsByMode = {}
	local groupOrder = {}
	for _, mode in ipairs(modes) do
		local stats = getModeStats(mode, basePetDps)
		local effectivePerPlayer = stats.cannonDps + stats.petDps
		effectiveLobbyDps += effectivePerPlayer
		if not groupsByMode[mode] then
			groupsByMode[mode] = { mode = mode, count = 0, stats = stats, effectivePerPlayer = effectivePerPlayer }
			table.insert(groupOrder, mode)
		end
		groupsByMode[mode].count += 1
	end
	local spawnModel = getSpawnModel(playerCount, playerCount * petCountPerPlayer, lobbyLevel, nominalLobbyDps)
	local metrics = getCycleMetrics(spawnModel, nominalLobbyDps, effectiveLobbyDps, playerCount)
	local groups = {}
	for _, mode in ipairs(groupOrder) do
		local group = groupsByMode[mode]
		local sharePerPlayer = divide(group.effectivePerPlayer, effectiveLobbyDps) or 0
		local distribution = {}
		for tier = 1, BossEggConfig.MaxTier do
			distribution[tier] = 0
		end
		if sharePerPlayer > 0 then
			for state = 0, 2 do
				for tier = 1, BossEggConfig.MaxTier do
					local probability = metrics.stationaryRecoveryStates[state + 1] * (spawnModel.probabilities[tier] or 0)
					local finalTier = tier
					if state == 2 then
						finalTier = BossEggMath.applyRecoveryTier(tier, BossEggConfig.RecoverySlowCycles, BossEggConfig)
					end
					local totalDamage = effectiveLobbyDps
					local reward = BossEggMath.getRewardTier(finalTier, group.effectivePerPlayer, totalDamage, BossEggConfig)
					if reward.eligible and reward.rewardTier then
						distribution[reward.rewardTier] += probability
					end
				end
			end
		end
		table.insert(groups, {
			mode = mode,
			count = group.count,
			combo = group.stats.combo,
			effectiveDpsPerPlayer = group.effectivePerPlayer,
			damageSharePerPlayer = sharePerPlayer,
			damageShareGroup = sharePerPlayer * group.count,
			rewardTierDistribution = distribution,
		})
	end
	return {
		id = id,
		players = playerCount,
		level = lobbyLevel,
		petsPerPlayer = petCountPerPlayer,
		petStrength = strength,
		petId = if petCountPerPlayer > 0 then petId else nil,
		nominalLobbyDps = nominalLobbyDps,
		effectiveLobbyDps = effectiveLobbyDps,
		expectedHP = metrics.expectedHP,
		nominalClearSeconds = metrics.nominalClearSeconds,
		effectiveClearSeconds = metrics.effectiveClearSeconds,
		effectiveCycleSeconds = metrics.effectiveCycleSeconds,
		safetyRerollProbability = metrics.safetyRerollProbability,
		slowCycleProbability = metrics.slowCycleProbability,
		recoveryStartProbability = metrics.recoveryStartProbability,
		groups = groups,
	}
end

local function buildJoinLeaveScenario(id, initialPlayers, finalPlayers, lobbyLevel, petCountPerPlayer, strength)
	local petId = if strength == "strong" then strongestPetId else weakestPetId
	local petDps = getPetDps(petId, petCountPerPlayer, strength)
	local dpsPerPlayer = manualBaseDps + petDps
	local nominalLobbyDps = initialPlayers * dpsPerPlayer
	local spawnModel = getSpawnModel(initialPlayers, initialPlayers * petCountPerPlayer, lobbyLevel, nominalLobbyDps)
	local rows = {}
	for tier = 1, BossEggConfig.MaxTier do
		local probability = spawnModel.probabilities[tier] or 0
		if probability > 0 then
			local tierConfig = EggTiers.getTier(tier)
			local layers, totalHP = BossMath.createLayers(
				tierConfig.BaseHP,
				tierConfig.LayerWeights,
				initialPlayers,
				GameConfig.Boss,
				initialPlayers * petCountPerPlayer
			)
			local firstLayerHP = layers[1].hp
			local remainingHP = totalHP - firstLayerHP
			local firstSeconds = divide(firstLayerHP, initialPlayers * dpsPerPlayer) or 0
			local remainingSeconds = divide(remainingHP, finalPlayers * dpsPerPlayer)
			local clearSeconds = if remainingSeconds then firstSeconds + remainingSeconds else nil
			local initialDamage = 0
			local otherDamage = 0
			if finalPlayers > initialPlayers then
				initialDamage = firstLayerHP + remainingHP / finalPlayers
				otherDamage = remainingHP / finalPlayers
			else
				initialDamage = firstLayerHP / initialPlayers + remainingHP
				otherDamage = firstLayerHP / initialPlayers
			end
			local initialReward = BossEggMath.getRewardTier(tier, initialDamage, totalHP, BossEggConfig)
			local otherReward = BossEggMath.getRewardTier(tier, otherDamage, totalHP, BossEggConfig)
			table.insert(rows, {
				id = id,
				initialPlayers = initialPlayers,
				finalPlayers = finalPlayers,
				level = lobbyLevel,
				petsPerPlayer = petCountPerPlayer,
				petStrength = strength,
				tier = tier,
				probability = probability,
				hp = totalHP,
				firstLayerHP = firstLayerHP,
				clearSeconds = clearSeconds,
				slow = clearSeconds == nil or clearSeconds > BossEggConfig.RecoverySeconds,
				initialDamageShare = divide(initialDamage, totalHP) or 0,
				otherDamageShare = divide(otherDamage, totalHP) or 0,
				initialRewardTier = initialReward.rewardTier,
				otherRewardTier = otherReward.rewardTier,
				initialEligible = initialReward.eligible,
				otherEligible = otherReward.eligible,
			})
		end
	end
	return rows
end

local scenarios = {}
for _, playerCount in ipairs({ 1, 2, 4, 8 }) do
	for _, lobbyLevel in ipairs({ 1, 80 }) do
		for _, petCount in ipairs({ 0, 1, GameConfig.Slots.MaxSlots }) do
			for _, strength in ipairs({ "weak", "strong" }) do
				for _, mode in ipairs({ "manual0", "manual20", "auto0", "auto6" }) do
					local id = string.format(
						"p%d_l%d_pets%d_%s_%s",
						playerCount,
						lobbyLevel,
						petCount,
						strength,
						mode
					)
					table.insert(scenarios, buildScenario(id, playerCount, lobbyLevel, petCount, strength, mode))
				end
			end
		end
	end
end

local mixedScenarios = {
	buildMixedScenario("mixed_1manual20_7auto0_no_pets_l1", 1, 0, "weak", {
		"manual20",
		"auto0",
		"auto0",
		"auto0",
		"auto0",
		"auto0",
		"auto0",
		"auto0",
	}),
	buildMixedScenario("mixed_1manual20_7auto0_strong10_l80", 80, 10, "strong", {
		"manual20",
		"auto0",
		"auto0",
		"auto0",
		"auto0",
		"auto0",
		"auto0",
		"auto0",
	}),
	buildMixedScenario("mixed_4manual0_4auto6_weak1_l10", 10, 1, "weak", {
		"manual0",
		"manual0",
		"manual0",
		"manual0",
		"auto6",
		"auto6",
		"auto6",
		"auto6",
	}),
	buildMixedScenario("mixed_4manual20_4auto0_strong10_l80", 80, 10, "strong", {
		"manual20",
		"manual20",
		"manual20",
		"manual20",
		"auto0",
		"auto0",
		"auto0",
		"auto0",
	}),
}

local joinLeaveRows = {}
for _, row in ipairs(buildJoinLeaveScenario("join_1_to_8_no_pets_l1", 1, 8, 1, 0, "weak")) do
	table.insert(joinLeaveRows, row)
end
for _, row in ipairs(buildJoinLeaveScenario("leave_8_to_1_no_pets_l1", 8, 1, 1, 0, "weak")) do
	table.insert(joinLeaveRows, row)
end
for _, row in ipairs(buildJoinLeaveScenario("join_1_to_8_strong10_l80", 1, 8, 80, 10, "strong")) do
	table.insert(joinLeaveRows, row)
end
for _, row in ipairs(buildJoinLeaveScenario("leave_8_to_1_strong10_l80", 8, 1, 80, 10, "strong")) do
	table.insert(joinLeaveRows, row)
end

local autoTurret = {}
local cumulativeCost = 0
local previousDps = 0
for level = 0, CannonConfig.MaxLevels.AutoFire do
	local incrementalCost = 0
	if level > 0 then
		incrementalCost = CannonConfig.getUpgradeCost("AutoFire", level - 1) or 0
		if level > 1 then
			incrementalCost += CannonConfig.getUpgradeCost("AutoFireSpeed", level - 1) or 0
		end
	end
	cumulativeCost += incrementalCost
	local baseDps = 0
	local maximumDps = 0
	if level > 0 then
		local baseStats = CannonConfig.getAutoFireStats(
			1,
			1,
			CannonConfig.getAutoFireDamageMultiplier(level),
			CannonConfig.getAutoFireSpeedMultiplier(level)
		)
		local maximumStats = CannonConfig.getAutoFireStats(
			CannonConfig.MaxLevels.Caliber,
			CannonConfig.MaxLevels.FireRate,
			CannonConfig.getAutoFireDamageMultiplier(level),
			CannonConfig.getAutoFireSpeedMultiplier(level)
		)
		baseDps = divide(baseStats.Damage, baseStats.Cooldown) or 0
		maximumDps = divide(maximumStats.Damage, maximumStats.Cooldown) or 0
	end
	table.insert(autoTurret, {
		level = level,
		damageMultiplier = CannonConfig.getAutoFireDamageMultiplier(level),
		speedMultiplier = if level > 0 then CannonConfig.getAutoFireSpeedMultiplier(level) else 0,
		incrementalCost = incrementalCost,
		cumulativeCost = cumulativeCost,
		baseAutoDps = baseDps,
		maximumAutoDps = maximumDps,
		baseManualDps = manualBaseDps,
		maximumManualDps = CannonConfig.getDps(CannonConfig.MaxLevels.Caliber, CannonConfig.MaxLevels.FireRate),
		incrementalDps = baseDps - previousDps,
		incrementalCostPerDps = divide(incrementalCost, baseDps - previousDps),
	})
	previousDps = baseDps
end

local xpCurve = {}
local cumulativeXp = 0
for level = 1, BossEggConfig.PlayerLevel.MaxLevel do
	if level > 1 then
		cumulativeXp += BossEggMath.getLevelRequirement(level - 1, BossEggConfig)
	end
	if level == 1 or level == 2 or level == 5 or level == 10 or level == 20 or level == 40 or level == 60 or level == 80 then
		local nextRequirement = BossEggMath.getLevelRequirement(level, BossEggConfig)
		table.insert(xpCurve, {
			level = level,
			cumulativeXp = cumulativeXp,
			cumulativeHatches = divide(cumulativeXp, BossEggConfig.PlayerLevel.XpPerHatch) or 0,
			nextLevelXp = if level < BossEggConfig.PlayerLevel.MaxLevel then nextRequirement else 0,
			nextLevelHatches = if level < BossEggConfig.PlayerLevel.MaxLevel
				then divide(nextRequirement, BossEggConfig.PlayerLevel.XpPerHatch)
			else 0,
		})
	end
end

local tierProbabilities = {}
for _, row in ipairs(BossEggConfig.PlayerLevel.Rows) do
	table.insert(tierProbabilities, {
		level = row.Level,
		probabilities = BossEggMath.getTierProbabilities(row.Level, 0, BossEggConfig),
	})
end

local rewardTiers = {}
for _, share in ipairs({ 0, 0.001, 0.009999, 0.01, 0.049999, 0.05, 0.099999, 0.1, 1 }) do
	local reward = BossEggMath.getRewardTier(8, share, 1, BossEggConfig)
	table.insert(rewardTiers, {
		inputShare = share,
		damageShare = reward.damageShare,
		eligible = reward.eligible,
		tierPenalty = reward.tierPenalty,
		rewardTier = reward.rewardTier,
	})
end

local highSpeedCombo = 0
while ComboMath.getSpinMultiplier(highSpeedCombo, GameConfig.Boss.Combo) < GameConfig.Boss.Combo.HighSpeedThreshold do
	highSpeedCombo += 1
end
local armorCombos = {}
for _, combo in ipairs({ 0, 1, 5, highSpeedCombo, maximumCombo }) do
	table.insert(armorCombos, {
		combo = combo,
		armorPlateCount = ComboMath.getArmorPlateCount(combo, GameConfig.Boss),
		spinMultiplier = ComboMath.getSpinMultiplier(combo, GameConfig.Boss.Combo),
		damageMultiplier = ComboMath.getDamageMultiplier(combo, GameConfig.Boss.Combo),
		scope = "lobby",
	})
end

local rebirthProgression = {}
for rebirths = 0, RebirthConfig.MaxRebirths do
	table.insert(rebirthProgression, {
		rebirths = rebirths,
		requiredHatches = RebirthConfig.BaseHatchRequirement + RebirthConfig.HatchRequirementStep * rebirths,
		coinCost = RebirthConfig.BaseCoinCost + RebirthConfig.CoinCostStep * rebirths,
		damageMultiplier = RebirthMath.getDamageMultiplier(rebirths, RebirthConfig),
		coinMultiplier = RebirthMath.getCoinMultiplier(rebirths, RebirthConfig),
		maxReached = rebirths >= RebirthConfig.MaxRebirths,
	})
end

local soloReference = nil
for _, row in ipairs(scenarios) do
	if row.id == "p1_l1_pets0_weak_manual0" then
		soloReference = row
		break
	end
end
local tierOneCoins = sum(EggTiers.getTier(1).LayerCoinRewards)
local slotTwoCost = GameConfig.Slots.UnlockCosts[2] or 0
local constantClearsToSlotTwo = if soloReference and soloReference.effectiveClearSeconds and tierOneCoins > 0
	then math.ceil(slotTwoCost / tierOneCoins)
else nil
local constantSecondsToSlotTwo = if constantClearsToSlotTwo and soloReference and soloReference.effectiveClearSeconds
	then constantClearsToSlotTwo * soloReference.effectiveClearSeconds
		+ (constantClearsToSlotTwo - 1) * GameConfig.Boss.HatchCelebrationDuration
else nil
local onboarding = {
	firstHatchClearSeconds = soloReference and soloReference.effectiveClearSeconds or nil,
	slotTwoCost = slotTwoCost,
	constantScenarioTierOneCoinsPerClear = tierOneCoins,
	constantScenarioClearsToSlotTwo = constantClearsToSlotTwo,
	constantScenarioSecondsToSlotTwo = constantSecondsToSlotTwo,
	actualOnboardingSeconds = "UNVERIFIED",
}

local baseToGold = FusionMath.getRequiredCount(GameConfig, "Base")
local goldToDiamond = FusionMath.getRequiredCount(GameConfig, "Gold")
local diamondToRainbow = FusionMath.getRequiredCount(GameConfig, "Diamond")
local fusionBaseline = {
	baseToGold = baseToGold,
	goldToDiamond = goldToDiamond,
	diamondToRainbow = diamondToRainbow,
	basePetsPerDiamond = baseToGold * goldToDiamond,
	basePetsPerRainbow = baseToGold * goldToDiamond * diamondToRainbow,
	equippedPetsAccepted = false,
	mixedPetIdsOrVariantsAccepted = false,
	resultTier = "highest consumed tier",
	resultRarity = "lowest consumed rarity",
	traitRetainedOnlyWhenAllMatch = true,
}

local output = {
	configVersion = GameConfig.Version,
	model = "deterministic analytical baseline using current Luau functions",
	assumptions = {
		"no Rebirth, traits, monetization, luck, shell breaker, armor crack or element bonus",
		"manual0 and manual20 assume every shot hits; manual20 assumes every shot is a weakspot hit at maximum combo",
		"auto0 is AFK without automatic cannon fire; auto6 uses matched level-six damage and speed",
		"pet damage is continuous at calculated DPS; projectile travel, rotation, misses and armor blocks are not simulated",
		"clear seconds are probability-weighted analytical values, not Roblox engine measurements",
		"per-clear-second currency excludes celebration; per-cycle-second currency adds the configured celebration duration",
		"constant-scenario slot-two onboarding ignores pet changes after the first hatch and is not a progression forecast",
		"recovery uses a three-state Markov model for zero, one and two consecutive slow cycles",
		"null clear, slow and recovery values at zero effective DPS mean that no cycle finishes",
		"null incremental cost per DPS means that the level adds no DPS",
	},
	unverified = {
		"real aim quality and weakspot hit rate",
		"per-player armor block rate and griefing frequency",
		"last-hit player share for layer coins, shards and quest progress",
		"actual Roblox clear times, safety rerolls, recovery frequency and reward distribution",
		"actual onboarding time to first hatch and slot two with changing pets",
		"join, leave, rejoin, disconnect and DataStore timing",
		"studio, device, multiplayer and FPS behavior",
	},
	maximumCombo = maximumCombo,
	highSpeedCombo = highSpeedCombo,
	weakestPetId = weakestPetId,
	strongestPetId = strongestPetId,
	scenarios = scenarios,
	mixedScenarios = mixedScenarios,
	joinLeave = joinLeaveRows,
	autoTurret = autoTurret,
	rebirthProgression = rebirthProgression,
	onboarding = onboarding,
	fusionBaseline = fusionBaseline,
	xpCurve = xpCurve,
	tierProbabilities = tierProbabilities,
	rewardTiers = rewardTiers,
	armorCombos = armorCombos,
}

print(encodeJson(output))

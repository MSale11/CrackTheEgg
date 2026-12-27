local BossMath = {}

local function round(value)
	return math.floor(value + 0.5)
end

function BossMath.scaleHP(baseHP, playerCount, config)
	local count = math.clamp(math.floor(tonumber(playerCount) or 1), 1, config.MaxPlayerCount)
	return baseHP * (1 + config.PlayerScale * math.max(0, count - 1))
end

function BossMath.createLayers(baseHP, layerWeights, playerCount, config)
	local totalHP = round(BossMath.scaleHP(baseHP, playerCount, config))
	assert(totalHP >= #layerWeights, "Base HP must provide at least 1 HP per layer")
	local layers = {}
	local assignedHP = 0
	local cumulativeWeight = 0

	for index, weight in ipairs(layerWeights) do
		cumulativeWeight += weight
		local cumulativeHP = if index == #layerWeights then totalHP else round(totalHP * cumulativeWeight)
		local hp = cumulativeHP - assignedHP
		assignedHP = cumulativeHP
		layers[index] = {
			index = index,
			name = string.format("ShellLayer_%d", index),
			hp = hp,
			maxHP = hp,
		}
	end

	return layers, totalHP
end

function BossMath.damageLayer(hp, amount)
	local safeHP = math.max(0, tonumber(hp) or 0)
	local safeAmount = math.max(0, tonumber(amount) or 0)
	local dealt = math.min(safeHP, safeAmount)
	local remaining = safeHP - dealt
	return remaining, dealt, remaining <= 0
end

function BossMath.armorCrackMultiplier(now, armorCrackUntil, config)
	return if now < armorCrackUntil then config.ArmorCrackMultiplier else 1
end

function BossMath.elementMultiplier(attackerElement, defenderElement, config)
	if attackerElement == "Neutral" or attackerElement == "Void" then
		return 1
	end
	if defenderElement == "Neutral" or defenderElement == "Void" then
		return 1
	end
	return if config.StrongAgainst[attackerElement] == defenderElement then config.AdvantageMultiplier else 1
end

return BossMath

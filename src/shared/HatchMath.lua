local HatchMath = {}

local function round(value)
  return math.floor(value + 0.5)
end

local function clampTier(tier, config)
  return math.clamp(round(tonumber(tier) or config.MinTier), config.MinTier, config.MaxTier)
end

function HatchMath.calculatePool(entries, config)
  local count = #entries
  if count == 0 then
    return {
      averageTier = 0,
      weightedTier = 0,
      effectiveTier = config.MinTier,
      weights = {},
      compensation = {},
      totalDamage = 0,
      fallback = true,
    }
  end

  local totalDamage = 0
  local tierSum = 0
  local normalizedTiers = {}
  local normalizedDamage = {}

  for index, entry in ipairs(entries) do
    local damage = math.max(0, tonumber(entry.damage) or 0)
    local tier = clampTier(entry.tier, config)
    normalizedTiers[index] = tier
    normalizedDamage[index] = damage
    totalDamage += damage
    tierSum += tier
  end

  local rawWeights = {}
  local rawWeightSum = 0
  local weightedTierSum = 0

  for index in ipairs(entries) do
    local damageShare = if totalDamage > 0 then normalizedDamage[index] / totalDamage else 1 / count
    local weight = config.DamageWeight * damageShare + config.ParticipationWeight * (1 / count)
    rawWeights[index] = weight
    rawWeightSum += weight
    weightedTierSum += weight * normalizedTiers[index]
  end

  local weights = {}
  local weightedTier = if rawWeightSum > 0 then weightedTierSum / rawWeightSum else tierSum / count
  local effectiveTier = clampTier(round(weightedTier), config)
  local compensation = {}

  for index, entry in ipairs(entries) do
    local userId = tostring(entry.userId)
    weights[userId] = if rawWeightSum > 0 then rawWeights[index] / rawWeightSum else 1 / count
    local difference = normalizedTiers[index] - effectiveTier
    if difference >= 1 then
      compensation[userId] = {
        shards = difference * config.DownAverageShardsPerTier,
        pity = config.DownAveragePity,
      }
    end
  end

  return {
    averageTier = tierSum / count,
    weightedTier = weightedTier,
    effectiveTier = effectiveTier,
    weights = weights,
    compensation = compensation,
    totalDamage = totalDamage,
    fallback = false,
  }
end

function HatchMath.rollRarity(roll, pity, luckBonus, rarities, config)
  local hardPityRank = 0
  for index, rarity in ipairs(rarities) do
    if rarity.Id == config.HardPityRarity then
      hardPityRank = index
      break
    end
  end

  local softPityRolls = math.max(0, pity - config.SoftPityStart + 1)
  local luckMultiplier = 1 + math.max(0, luckBonus) + softPityRolls * config.SoftPityLuckPerRoll
  local totalWeight = 0
  local weights = {}

  for index, rarity in ipairs(rarities) do
    local weight = rarity.Weight
    if pity >= config.HardPity and hardPityRank > 0 and index < hardPityRank then
      weight = 0
    elseif rarity.Id ~= "Common" then
      weight *= luckMultiplier
    end
    weights[index] = weight
    totalWeight += weight
  end

  assert(totalWeight > 0, "Rarity table has no positive weight")
  local target = math.clamp(roll, 0, 100) / 100 * totalWeight
  local cumulative = 0
  for index, rarity in ipairs(rarities) do
    cumulative += weights[index]
    if target < cumulative then
      return rarity.Id
    end
  end

  return rarities[#rarities].Id
end

function HatchMath.nextPity(pity, rarityId, rarities, config)
  local hardPityRank = 0
  local rarityRank = 0
  for index, rarity in ipairs(rarities) do
    if rarity.Id == config.HardPityRarity then
      hardPityRank = index
    end
    if rarity.Id == rarityId then
      rarityRank = index
    end
  end
  if hardPityRank > 0 and rarityRank >= hardPityRank then
    return 0
  end
  return pity + 1
end

return HatchMath

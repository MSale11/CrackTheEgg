local HatchMath = {}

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
  for index, weight in ipairs(weights) do
    cumulative += weight
    if target < cumulative then
      return rarities[index].Id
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

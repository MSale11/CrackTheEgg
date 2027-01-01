local BossEggMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

local function normalizeCount(value)
  return math.max(0, math.floor(finiteNumber(value) or 0))
end

local function normalizeLuck(luck, config)
  local maximum = math.max(0, finiteNumber(config.MaxServerLuck) or 0)
  return math.clamp(finiteNumber(luck) or 0, 0, maximum)
end

local function normalizeTier(tier, config)
  local maximum = math.max(1, math.floor(finiteNumber(config.MaxTier) or 1))
  return math.clamp(math.floor(finiteNumber(tier) or 1), 1, maximum)
end

local function getPlayerLevelConfig(config)
  if type(config) ~= "table" or type(config.PlayerLevel) ~= "table" then
    return nil
  end
  return config.PlayerLevel
end

local function getMaxLevel(config)
  local playerLevel = getPlayerLevelConfig(config)
  return math.max(1, math.floor(finiteNumber(playerLevel and playerLevel.MaxLevel) or 1))
end

function BossEggMath.getLevelRequirement(level, config)
  local playerLevel = getPlayerLevelConfig(config)
  if not playerLevel then
    return 0
  end
  local normalizedLevel = math.clamp(math.floor(finiteNumber(level) or 1), 1, getMaxLevel(config))
  local base = math.max(0, finiteNumber(playerLevel.BaseXpRequirement) or 0)
  local step = math.max(0, finiteNumber(playerLevel.XpRequirementStep) or 0)
  return base + step * (normalizedLevel - 1)
end

function BossEggMath.getLevelStatus(xp, config)
  local playerLevel = getPlayerLevelConfig(config)
  local totalXp = normalizeCount(xp)
  if not playerLevel then
    return { xp = totalXp, level = 1, levelXp = 0, nextLevelXp = 0, maxReached = false }
  end
  local maximum = getMaxLevel(config)
  local level = 1
  local remaining = totalXp
  while level < maximum do
    local required = BossEggMath.getLevelRequirement(level, config)
    if remaining < required then
      break
    end
    remaining -= required
    level += 1
  end
  return {
    xp = totalXp,
    level = level,
    levelXp = remaining,
    nextLevelXp = if level < maximum then BossEggMath.getLevelRequirement(level, config) else 0,
    maxReached = level >= maximum,
  }
end

function BossEggMath.addHatchXp(data, config)
  local playerLevel = getPlayerLevelConfig(config)
  if type(data) ~= "table" or not playerLevel then
    return nil
  end
  data.xp = normalizeCount(data.xp) + normalizeCount(playerLevel.XpPerHatch)
  return BossEggMath.getLevelStatus(data.xp, config)
end

function BossEggMath.getTrimmedLobbyLevel(levels, config)
  local maximum = getMaxLevel(config)
  local normalized = {}
  if type(levels) ~= "table" then
    return 1
  end
  for _, value in ipairs(levels) do
    local level = finiteNumber(value)
    if level then
      table.insert(normalized, math.clamp(math.floor(level or 0), 1, maximum))
    end
  end
  table.sort(normalized)
  local count = #normalized
  if count == 0 then
    return 1
  end
  if count <= 2 then
    local total = 0
    for _, level in ipairs(normalized) do
      total += level
    end
    return total / count
  end
  if count == 3 then
    return normalized[2]
  end
  local total = 0
  for index = 2, count - 1 do
    total += normalized[index]
  end
  return total / (count - 2)
end

function BossEggMath.getTierWeights(lobbyLevel, luck, config)
  local playerLevel = getPlayerLevelConfig(config)
  local rows = playerLevel and playerLevel.Rows
  local maximum = math.max(1, math.floor(finiteNumber(config.MaxTier) or 1))
  if type(rows) ~= "table" or #rows == 0 then
    local fallback = {}
    for tier = 1, maximum do
      fallback[tier] = if tier == 1 then 1 else 0
    end
    return fallback
  end
  local level = math.clamp(finiteNumber(lobbyLevel) or 1, 1, getMaxLevel(config))
  local lower = rows[1]
  local upper = rows[#rows]
  if level <= rows[1].Level then
    upper = rows[1]
  elseif level >= rows[#rows].Level then
    lower = rows[#rows]
  else
    for index = 1, #rows - 1 do
      if level >= rows[index].Level and level <= rows[index + 1].Level then
        lower = rows[index]
        upper = rows[index + 1]
        break
      end
    end
  end
  local fraction = if upper.Level == lower.Level then 0 else (level - lower.Level) / (upper.Level - lower.Level)
  local luckMultiplier = 1 + normalizeLuck(luck, config)
  local weights = {}
  for tier = 1, maximum do
    local lowerWeight = math.max(0, finiteNumber(lower.Weights[tier]) or 0)
    local upperWeight = math.max(0, finiteNumber(upper.Weights[tier]) or 0)
    local weight = lowerWeight + (upperWeight - lowerWeight) * fraction
    weights[tier] = if tier == 1 then weight else weight * luckMultiplier
  end
  return weights
end

function BossEggMath.getTierProbabilities(lobbyLevel, luck, config)
  local weights = BossEggMath.getTierWeights(lobbyLevel, luck, config)
  local total = 0
  for _, weight in ipairs(weights) do
    total += math.max(0, finiteNumber(weight) or 0)
  end
  local probabilities = {}
  for tier, weight in ipairs(weights) do
    probabilities[tier] = if total > 0 then math.max(0, weight) / total else 0
  end
  if total <= 0 then
    probabilities[1] = 1
  end
  return probabilities
end

function BossEggMath.rollWeightedTier(roll, probabilities)
  if type(probabilities) ~= "table" then
    return 1
  end
  local total = 0
  local lastPositive = 1
  for tier, probability in ipairs(probabilities) do
    local weight = math.max(0, finiteNumber(probability) or 0)
    total += weight
    if weight > 0 then
      lastPositive = tier
    end
  end
  if total <= 0 then
    return 1
  end
  local target = math.clamp(finiteNumber(roll) or 0, 0, 100) / 100 * total
  local cumulative = 0
  for tier, probability in ipairs(probabilities) do
    cumulative += math.max(0, finiteNumber(probability) or 0)
    if target < cumulative then
      return tier
    end
  end
  return lastPositive
end

function BossEggMath.rollTier(roll, lobbyLevel, luck, config)
  return BossEggMath.rollWeightedTier(roll, BossEggMath.getTierProbabilities(lobbyLevel, luck, config))
end

local function getSafetyBudget(totalDps, config)
  local dps = math.max(0, finiteNumber(totalDps) or 0)
  local targetSeconds = math.max(0, finiteNumber(config.SafetyTargetSeconds) or 0)
  return dps * targetSeconds
end

function BossEggMath.getSafetyTierCap(totalDps, scaledHpByTier, config)
  local maximum = math.max(1, math.floor(finiteNumber(config.MaxTier) or 1))
  local budget = getSafetyBudget(totalDps, config)
  local cap = 1
  if type(scaledHpByTier) ~= "table" or budget <= 0 then
    return cap
  end
  for tier = 2, maximum do
    local hp = finiteNumber(scaledHpByTier[tier])
    if hp and hp > 0 and hp <= budget then
      cap = tier
    end
  end
  return math.clamp(cap, 1, maximum)
end

function BossEggMath.isTierSafe(tier, totalDps, scaledHpByTier, config)
  local normalizedTier = normalizeTier(tier, config)
  if normalizedTier == 1 then
    return true
  end
  if type(scaledHpByTier) ~= "table" then
    return false
  end
  local hp = finiteNumber(scaledHpByTier[normalizedTier])
  return hp ~= nil and hp > 0 and hp <= getSafetyBudget(totalDps, config)
end

function BossEggMath.getSafeTierProbabilities(probabilities, totalDps, scaledHpByTier, config)
  local safe = {}
  local total = 0
  if type(probabilities) ~= "table" then
    return { 1 }
  end
  for tier, probability in ipairs(probabilities) do
    local weight = math.max(0, finiteNumber(probability) or 0)
    if weight > 0 and BossEggMath.isTierSafe(tier, totalDps, scaledHpByTier, config) then
      safe[tier] = weight
      total += weight
    else
      safe[tier] = 0
    end
  end
  if total <= 0 then
    safe[1] = 1
    return safe
  end
  for tier in ipairs(safe) do
    safe[tier] /= total
  end
  return safe
end

function BossEggMath.applyRecoveryTier(tier, slowCycles, config)
  local normalizedTier = normalizeTier(tier, config)
  local required = normalizeCount(config.RecoverySlowCycles)
  if required > 0 and normalizeCount(slowCycles) >= required then
    return math.max(1, normalizedTier - 1), true
  end
  return normalizedTier, false
end

function BossEggMath.getRewardTier(bossTier, damage, totalDamage, config)
  local safeBossTier = normalizeTier(bossTier, config)
  local safeDamage = math.max(0, finiteNumber(damage) or 0)
  local safeTotalDamage = math.max(0, finiteNumber(totalDamage) or 0)
  local damageShare = if safeTotalDamage > 0 then math.clamp(safeDamage / safeTotalDamage, 0, 1) else 0
  local eligible = safeDamage > 0 and safeTotalDamage > 0
  local tierPenalty = 0
  if eligible then
    tierPenalty = config.RewardDamageTiers[#config.RewardDamageTiers].TierPenalty
    for _, band in ipairs(config.RewardDamageTiers) do
      if damageShare >= band.MinDamageShare then
        tierPenalty = band.TierPenalty
        break
      end
    end
  end
  return {
    eligible = eligible,
    damageShare = damageShare,
    tierPenalty = tierPenalty,
    rewardTier = if eligible
      then math.clamp(safeBossTier - tierPenalty, 1, math.floor(finiteNumber(config.MaxTier) or 1))
      else nil,
  }
end

return BossEggMath

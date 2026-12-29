local BossEggMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

local function normalizeLuck(luck, config)
  local maximum = math.max(0, finiteNumber(config.MaxServerLuck) or 0)
  return math.clamp(finiteNumber(luck) or 0, 0, maximum)
end

local function normalizeTier(tier, config)
  local maximum = math.max(1, math.floor(finiteNumber(config.MaxTier) or 1))
  return math.clamp(math.floor(finiteNumber(tier) or 1), 1, maximum)
end

function BossEggMath.getTierWeights(luck, config)
  local normalizedLuck = normalizeLuck(luck, config)
  local weights = {}
  for tier, baseWeight in ipairs(config.BaseTierWeights) do
    weights[tier] = if tier == 1 then baseWeight else baseWeight * (1 + normalizedLuck)
  end
  return weights
end

function BossEggMath.getTierProbabilities(luck, config)
  local weights = BossEggMath.getTierWeights(luck, config)
  local totalWeight = 0
  for _, weight in ipairs(weights) do
    totalWeight += weight
  end
  local probabilities = {}
  for tier, weight in ipairs(weights) do
    probabilities[tier] = if totalWeight > 0 then weight / totalWeight else 0
  end
  return probabilities
end

function BossEggMath.rollTier(roll, luck, config)
  local weights = BossEggMath.getTierWeights(luck, config)
  local totalWeight = 0
  for _, weight in ipairs(weights) do
    totalWeight += weight
  end
  assert(totalWeight > 0, "Boss egg tier table has no positive weight")
  local safeRoll = math.clamp(finiteNumber(roll) or 0, 0, 100)
  local target = safeRoll / 100 * totalWeight
  local cumulative = 0
  for tier, weight in ipairs(weights) do
    cumulative += weight
    if target < cumulative then
      return tier
    end
  end
  return #weights
end

function BossEggMath.getDpsTierCap(totalDps, scaledHpByTier, config)
  local dps = math.max(0, finiteNumber(totalDps) or 0)
  local targetSeconds = math.max(0, finiteNumber(config.DpsTargetSeconds) or 0)
  local maximum = math.max(1, math.floor(finiteNumber(config.MaxTier) or 1))
  local budget = dps * targetSeconds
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

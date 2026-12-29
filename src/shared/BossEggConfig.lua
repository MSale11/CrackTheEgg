return {
  MaxTier = 8,
  MaxServerLuck = 4,
  DpsTargetSeconds = 60,
  BaseTierWeights = {
    80,
    5,
    30 / 7,
    25 / 7,
    20 / 7,
    15 / 7,
    10 / 7,
    5 / 7,
  },
  RewardDamageTiers = {
    { MinDamageShare = 0.10, TierPenalty = 0 },
    { MinDamageShare = 0.05, TierPenalty = 1 },
    { MinDamageShare = 0.01, TierPenalty = 2 },
    { MinDamageShare = 0, TierPenalty = 3 },
  },
}

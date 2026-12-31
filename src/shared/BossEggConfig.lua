return {
  MaxTier = 8,
  MaxServerLuck = 4,
  SafetyTargetSeconds = 180,
  RecoverySeconds = 240,
  RecoverySlowCycles = 2,
  PlayerLevel = {
    MaxLevel = 80,
    XpPerHatch = 10,
    BaseXpRequirement = 50,
    XpRequirementStep = 10,
    Rows = {
      { Level = 1, Weights = { 90, 8, 2, 0, 0, 0, 0, 0 } },
      { Level = 5, Weights = { 70, 20, 8, 2, 0, 0, 0, 0 } },
      { Level = 10, Weights = { 50, 25, 15, 7, 3, 0, 0, 0 } },
      { Level = 20, Weights = { 25, 25, 20, 15, 10, 5, 0, 0 } },
      { Level = 40, Weights = { 10, 15, 20, 20, 15, 10, 6, 4 } },
      { Level = 60, Weights = { 5, 10, 15, 20, 20, 15, 10, 5 } },
      { Level = 80, Weights = { 2, 5, 10, 15, 20, 20, 18, 10 } },
    },
  },
  RewardDamageTiers = {
    { MinDamageShare = 0.10, TierPenalty = 0 },
    { MinDamageShare = 0.05, TierPenalty = 1 },
    { MinDamageShare = 0.01, TierPenalty = 2 },
    { MinDamageShare = 0, TierPenalty = 3 },
  },
}

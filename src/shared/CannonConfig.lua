local CannonConfig = {
  BaseDamage = 10,
  CaliberGrowth = 1.18,
  BaseCooldown = 0.4,
  CooldownReduction = 0.02,
  MinCooldown = 0.125,
  WeakspotMultiplier = 2.0,
  ShellBreakerBonusPerLevel = 0.15,

  MaxLevels = {
    Caliber = 15,
    FireRate = 15,
    ShellBreaker = 5,
    AutoFire = 6,
    AutoFireSpeed = 6,
  },

  UpgradeCosts = {
    Caliber = { Base = 100, Exponent = 1.35 },
    FireRate = { Base = 150, Exponent = 1.35 },
    ShellBreaker = { Base = 200, Exponent = 1.45 },
    AutoFire = { Levels = { 100, 200, 400, 800, 1600, 3200 } },
    AutoFireSpeed = { Levels = { 100, 200, 400, 800, 1600, 3200 } },
  },

  AutoFireDamageMultipliers = { 0.5, 0.56, 0.62, 0.68, 0.74, 0.8 },
  AutoFireSpeedMultipliers = { 0.5, 0.56, 0.62, 0.68, 0.74, 0.8 },

  EvolutionStages = {
    {
      Id = "Bronze",
      Name = "Bronze",
      MinLevel = 1,
      MaxLevel = 4,
      BodyColor = { R = 0.69, G = 0.41, B = 0.19 },
      GlowColor = { R = 1, G = 0.55, B = 0.2 },
      BodyMaterial = "Metal",
      LightBrightness = 0.8,
      LightRange = 12,
    },
    {
      Id = "Stahl",
      Name = "Steel",
      MinLevel = 5,
      MaxLevel = 9,
      BodyColor = { R = 0.42, G = 0.48, B = 0.55 },
      GlowColor = { R = 0.65, G = 0.85, B = 1 },
      BodyMaterial = "Metal",
      LightBrightness = 1.4,
      LightRange = 16,
    },
    {
      Id = "Plasma",
      Name = "Plasma",
      MinLevel = 10,
      MaxLevel = 14,
      BodyColor = { R = 0.08, G = 0.16, B = 0.28 },
      GlowColor = { R = 0.1, G = 0.9, B = 1 },
      BodyMaterial = "SmoothPlastic",
      LightBrightness = 2.6,
      LightRange = 22,
    },
    {
      Id = "Void",
      Name = "Void",
      MinLevel = 15,
      MaxLevel = 15,
      BodyColor = { R = 0.12, G = 0.03, B = 0.2 },
      GlowColor = { R = 0.65, G = 0.2, B = 1 },
      BodyMaterial = "Neon",
      LightBrightness = 4,
      LightRange = 28,
    },
  },
}

local function clampLevel(level, maxLevel)
  return math.clamp(math.floor(tonumber(level) or 1), 1, maxLevel)
end

function CannonConfig.getEvolutionStage(level)
  local safeLevel = clampLevel(level, CannonConfig.MaxLevels.Caliber)
  for index = #CannonConfig.EvolutionStages, 1, -1 do
    local stage = CannonConfig.EvolutionStages[index]
    if safeLevel >= stage.MinLevel then
      return stage
    end
  end
  return CannonConfig.EvolutionStages[1]
end

function CannonConfig.getDamage(level)
  local safeLevel = clampLevel(level, CannonConfig.MaxLevels.Caliber)
  return CannonConfig.BaseDamage * (CannonConfig.CaliberGrowth ^ (safeLevel - 1))
end

function CannonConfig.getCooldown(level)
  local safeLevel = clampLevel(level, CannonConfig.MaxLevels.FireRate)
  return math.max(
    CannonConfig.MinCooldown,
    CannonConfig.BaseCooldown - (safeLevel - 1) * CannonConfig.CooldownReduction
  )
end

function CannonConfig.getDps(caliberLevel, fireRateLevel)
  return CannonConfig.getDamage(caliberLevel) / CannonConfig.getCooldown(fireRateLevel)
end

function CannonConfig.getShellBreakerMultiplier(level, layerIndex)
  local safeLevel = clampLevel(level, CannonConfig.MaxLevels.ShellBreaker)
  if layerIndex > 2 then
    return 1
  end
  return 1 + (safeLevel - 1) * CannonConfig.ShellBreakerBonusPerLevel
end

local function normalizeAutoFireLevel(level, maxLevel)
  return math.clamp(math.floor(tonumber(level) or 0), 0, maxLevel)
end

function CannonConfig.getAutoFireDamageMultiplier(level)
  local safeLevel = normalizeAutoFireLevel(level, CannonConfig.MaxLevels.AutoFire)
  return if safeLevel == 0 then 0 else CannonConfig.AutoFireDamageMultipliers[safeLevel]
end

function CannonConfig.getAutoFireSpeedMultiplier(level)
  local safeLevel = normalizeAutoFireLevel(level, CannonConfig.MaxLevels.AutoFireSpeed)
  return CannonConfig.AutoFireSpeedMultipliers[math.max(1, safeLevel)]
end

function CannonConfig.getAutoFireStats(caliberLevel, fireRateLevel, damageMultiplier, speedMultiplier)
  local damage = tonumber(damageMultiplier) or 0
  local speed = tonumber(speedMultiplier) or CannonConfig.AutoFireSpeedMultipliers[1]
  assert(damage > 0, "AutoFire damage multiplier must be positive")
  assert(speed > 0, "AutoFire speed multiplier must be positive")
  return {
    Damage = CannonConfig.getDamage(caliberLevel) * damage,
    Cooldown = CannonConfig.getCooldown(fireRateLevel) / speed,
  }
end

function CannonConfig.getUpgradeLockReason(upgrade, currentLevel, autoFireLevel)
  if upgrade == "AutoFireSpeed" then
    if normalizeAutoFireLevel(autoFireLevel, CannonConfig.MaxLevels.AutoFire) < 1 then
      return "AutoFireRequired"
    end
    if normalizeAutoFireLevel(currentLevel, CannonConfig.MaxLevels.AutoFireSpeed) < 1 then
      return "AutoFireRequired"
    end
  end
  return nil
end

function CannonConfig.migrateData(data)
  if type(data) ~= "table" then
    return data
  end
  if type(data.cannon) ~= "table" then
    data.cannon = {}
  end
  local damageLevel = normalizeAutoFireLevel(data.cannon.autoFire, CannonConfig.MaxLevels.AutoFire)
  local speedLevel = normalizeAutoFireLevel(data.cannon.autoFireSpeed, CannonConfig.MaxLevels.AutoFireSpeed)
  data.cannon.autoFire = damageLevel
  data.cannon.autoFireSpeed = if damageLevel == 0 then 0 else math.max(1, speedLevel)
  return data
end

function CannonConfig.shouldAutoFire(autoFire, seated)
  return (tonumber(autoFire) or 0) > 0 and seated ~= true
end

function CannonConfig.getUpgradeCost(upgrade, currentLevel)
  local maxLevel = CannonConfig.MaxLevels[upgrade]
  local costConfig = CannonConfig.UpgradeCosts[upgrade]
  if not maxLevel or not costConfig then
    return nil
  end
  if currentLevel >= maxLevel then
    return nil
  end
  if type(costConfig.Levels) == "table" then
    return costConfig.Levels[math.floor(currentLevel) + 1]
  end
  return math.floor(costConfig.Base * (currentLevel ^ costConfig.Exponent) + 0.5)
end

return CannonConfig

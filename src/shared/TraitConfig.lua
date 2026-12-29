local TraitConfig = {
  HatchChance = 0.10,
  Order = { "Splitter", "Shatter", "Volt", "Greed", "Overclock" },
  Traits = {
    Splitter = {
      DisplayName = "Splitter",
      Description = "50% splash damage in 4 Studs; +50% to the primary target without a secondary target.",
      SplashMultiplier = 0.5,
      SplashRadius = 4,
    },
    Shatter = {
      DisplayName = "Shatter",
      Description = "+12% team damage per equipped Shatter Pet, up to +24%.",
      TeamDamageBonus = 0.12,
      TeamDamageCap = 0.24,
    },
    Volt = {
      DisplayName = "Volt",
      Description = "One chain target in 8 Studs with 60% damage; +60% to the primary target without a secondary target.",
      ChainTargets = 1,
      ChainRadius = 8,
      ChainMultiplier = 0.6,
    },
    Greed = {
      DisplayName = "Greed",
      Description = "+20% Coins from Layer Breaks; does not stack per player.",
      CoinMultiplier = 1.2,
    },
    Overclock = {
      DisplayName = "Overclock",
      Description = "+25% attack speed and DPS with unchanged damage per projectile.",
      TempoMultiplier = 1.25,
    },
  },
}

function TraitConfig.isValidTrait(traitId)
  return traitId == nil or TraitConfig.Traits[traitId] ~= nil
end

function TraitConfig.rollTrait(chanceRoll, indexRoll)
  if
    type(chanceRoll) ~= "number"
    or chanceRoll ~= chanceRoll
    or chanceRoll < 0
    or chanceRoll >= TraitConfig.HatchChance
  then
    return nil
  end
  local index = tonumber(indexRoll)
  if not index or index < 1 or index > #TraitConfig.Order or index % 1 ~= 0 then
    return nil
  end
  return TraitConfig.Order[index]
end

return TraitConfig

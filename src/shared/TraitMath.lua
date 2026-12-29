local TraitMath = {}

function TraitMath.getShatterMultiplier(count, traitConfig)
  local definition = traitConfig.Traits.Shatter
  local bonus = math.min(definition.TeamDamageCap, math.max(0, tonumber(count) or 0) * definition.TeamDamageBonus)
  return 1 + bonus
end

function TraitMath.getCoinMultiplier(hasGreed, traitConfig)
  if hasGreed then
    return traitConfig.Traits.Greed.CoinMultiplier
  end
  return 1
end

function TraitMath.getBonusTargets(traitId, primaryId, targets, traitConfig)
  local definition = traitConfig.Traits[traitId]
  if not definition or type(targets) ~= "table" then
    return {}
  end
  local radius = nil
  local multiplier = nil
  local maxTargets = 0
  if traitId == "Splitter" then
    radius = definition.SplashRadius
    multiplier = definition.SplashMultiplier
    maxTargets = math.huge
  elseif traitId == "Volt" then
    radius = definition.ChainRadius
    multiplier = definition.ChainMultiplier
    maxTargets = definition.ChainTargets
  else
    return {}
  end
  local primary = nil
  for _, target in ipairs(targets) do
    if type(target) == "table" and target.id == primaryId then
      primary = target
      break
    end
  end
  if not primary then
    return {}
  end
  local secondary = {}
  for _, target in ipairs(targets) do
    local distance = type(target) == "table" and tonumber(target.distance) or nil
    if type(target) == "table" and target.id ~= primaryId and distance and distance >= 0 and distance <= radius then
      table.insert(secondary, target)
    end
  end
  table.sort(secondary, function(left, right)
    if left.distance == right.distance then
      return left.id < right.id
    end
    return left.distance < right.distance
  end)
  if #secondary > 0 then
    local result = {}
    for index = 1, math.min(maxTargets, #secondary) do
      table.insert(result, {
        target = secondary[index],
        multiplier = multiplier,
        fallback = false,
      })
    end
    return result
  end
  return {
    {
      target = primary,
      multiplier = multiplier,
      fallback = true,
    },
  }
end

return TraitMath

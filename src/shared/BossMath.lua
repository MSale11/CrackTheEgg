local BossMath = {}

local function round(value)
  return math.floor(value + 0.5)
end

function BossMath.scaleHP(baseHP, playerCount, config)
  local count = math.clamp(math.floor(tonumber(playerCount) or 1), 1, config.MaxPlayerCount)
  return baseHP * (1 + config.PlayerScale * math.max(0, count - 1))
end

function BossMath.scaleHPWithPets(baseHP, playerCount, petCount, config)
  local pets = math.clamp(math.floor(tonumber(petCount) or 0), 0, config.MaxPetCount)
  local petMultiplier = 1 + config.PetHPScale * pets
  return BossMath.scaleHP(baseHP, playerCount, config) * config.HPMultiplier * petMultiplier
end

function BossMath.getTotalHP(baseHP, playerCount, config, petCount)
  return round(BossMath.scaleHPWithPets(baseHP, playerCount, petCount, config))
end

function BossMath.getLayerScale(index, layerCount, config)
  local count = math.max(1, math.floor(tonumber(layerCount) or 1))
  local safeIndex = math.clamp(math.floor(tonumber(index) or 1), 1, count)
  local baseScale = tonumber(config.BaseLayerScale) or 3
  local minimumScale = math.max(0.01, tonumber(config.MinLayerScale) or 0.8)
  local preferredStep = math.max(0, tonumber(config.LayerScaleStep) or 0)
  local step = if count > 1 then math.max(0, math.min(preferredStep, (baseScale - minimumScale) / (count - 1))) else 0
  return math.max(minimumScale, baseScale - (safeIndex - 1) * step)
end

function BossMath.createLayers(baseHP, layerWeights, playerCount, config, petCount)
  local totalHP = BossMath.getTotalHP(baseHP, playerCount, config, petCount)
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

local function isFiniteNumber(value)
  local number = tonumber(value)
  return number ~= nil and number == number and math.abs(number) < math.huge
end

function BossMath.isFiniteVector(value)
  if value == nil then
    return false
  end
  local ok, result = pcall(function()
    return isFiniteNumber(value.X) and isFiniteNumber(value.Y) and isFiniteNumber(value.Z)
  end)
  return ok and result == true
end

function BossMath.isAimOnLayer(aimPosition, layerPosition, layerSize, tolerance, layerCFrame)
  if
    not BossMath.isFiniteVector(aimPosition)
    or not BossMath.isFiniteVector(layerPosition)
    or not BossMath.isFiniteVector(layerSize)
  then
    return false
  end
  local localAim = aimPosition
  local localCenter = layerPosition
  if layerCFrame ~= nil then
    local aimOk, transformedAim = pcall(function()
      return layerCFrame:PointToObjectSpace(aimPosition)
    end)
    local centerOk, transformedCenter = pcall(function()
      return layerCFrame:PointToObjectSpace(layerPosition)
    end)
    if
      not aimOk
      or not centerOk
      or not BossMath.isFiniteVector(transformedAim)
      or not BossMath.isFiniteVector(transformedCenter)
    then
      return false
    end
    localAim = transformedAim
    localCenter = transformedCenter
  end
  local extra = math.max(0, tonumber(tolerance) or 0)
  local radiusX = math.max(0.01, math.abs(layerSize.X) / 2 + extra)
  local radiusY = math.max(0.01, math.abs(layerSize.Y) / 2 + extra)
  local radiusZ = math.max(0.01, math.abs(layerSize.Z) / 2 + extra)
  local x = (localAim.X - localCenter.X) / radiusX
  local y = (localAim.Y - localCenter.Y) / radiusY
  local z = (localAim.Z - localCenter.Z) / radiusZ
  return x * x + y * y + z * z <= 1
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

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

function BossMath.getWeakspotRadius(nativeRadius, scale)
  local native = math.max(0.01, tonumber(nativeRadius) or 0.4)
  local factor = math.max(0.01, tonumber(scale) or 1)
  return native * factor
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

function BossMath.getEllipsoidSurface(direction, shellSize)
  if not BossMath.isFiniteVector(direction) or not BossMath.isFiniteVector(shellSize) then
    return nil
  end
  local radiusX = math.abs(tonumber(shellSize.X) or 0)
  local radiusY = math.abs(tonumber(shellSize.Y) or 0)
  local radiusZ = math.abs(tonumber(shellSize.Z) or 0)
  local directionLength = math.sqrt(direction.X * direction.X + direction.Y * direction.Y + direction.Z * direction.Z)
  if radiusX <= 0 or radiusY <= 0 or radiusZ <= 0 or not isFiniteNumber(directionLength) or directionLength <= 0 then
    return nil
  end
  radiusX /= 2
  radiusY /= 2
  radiusZ /= 2
  local x = direction.X / directionLength
  local y = direction.Y / directionLength
  local z = direction.Z / directionLength
  local denominator = (x / radiusX) ^ 2 + (y / radiusY) ^ 2 + (z / radiusZ) ^ 2
  if not isFiniteNumber(denominator) or denominator <= 0 then
    return nil
  end
  local distance = 1 / math.sqrt(denominator)
  local position = { X = x * distance, Y = y * distance, Z = z * distance }
  local normal = {
    X = position.X / (radiusX * radiusX),
    Y = position.Y / (radiusY * radiusY),
    Z = position.Z / (radiusZ * radiusZ),
  }
  local normalLength = math.sqrt(normal.X * normal.X + normal.Y * normal.Y + normal.Z * normal.Z)
  if not isFiniteNumber(normalLength) or normalLength <= 0 then
    return nil
  end
  normal.X /= normalLength
  normal.Y /= normalLength
  normal.Z /= normalLength
  return { Position = position, Normal = normal }
end

function BossMath.isInSpawnCap(position, shellSize, capFraction)
  if not BossMath.isFiniteVector(position) or not BossMath.isFiniteVector(shellSize) then
    return true
  end
  local height = math.abs(tonumber(shellSize.Y) or 0)
  local vertical = math.abs(tonumber(position.Y) or 0)
  local fraction = tonumber(capFraction) or 0
  if height <= 0 or not isFiniteNumber(fraction) then
    return true
  end
  fraction = math.clamp(fraction, 0, 0.5)
  if fraction == 0 then
    return false
  end
  return vertical >= height * (0.5 - fraction)
end

function BossMath.getSpawnSurface(direction, shellSize, capFraction)
  local surface = BossMath.getEllipsoidSurface(direction, shellSize)
  if not surface or BossMath.isInSpawnCap(surface.Position, shellSize, capFraction) then
    return nil
  end
  return surface
end

function BossMath.isOutsideWeakspotEquator(position, shellSize, halfBandFraction)
  if not BossMath.isFiniteVector(position) or not BossMath.isFiniteVector(shellSize) then
    return true
  end
  local height = math.abs(tonumber(shellSize.Y) or 0)
  local vertical = math.abs(tonumber(position.Y) or 0)
  local fraction = tonumber(halfBandFraction) or 0.25
  if height <= 0 or not isFiniteNumber(fraction) then
    return true
  end
  fraction = math.clamp(fraction, 0, 0.5)
  return vertical > height * fraction
end

function BossMath.getWeakspotSpawnSurface(direction, shellSize, halfBandFraction)
  local surface = BossMath.getEllipsoidSurface(direction, shellSize)
  if not surface or BossMath.isOutsideWeakspotEquator(surface.Position, shellSize, halfBandFraction) then
    return nil
  end
  return surface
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

function BossMath.isAimOnArmor(aimPosition, armorPosition, armorSize, tolerance, armorCFrame)
  if
    not BossMath.isFiniteVector(aimPosition)
    or not BossMath.isFiniteVector(armorPosition)
    or not BossMath.isFiniteVector(armorSize)
  then
    return false
  end
  local localAim = aimPosition
  local localCenter = armorPosition
  if armorCFrame ~= nil then
    local aimOk, transformedAim = pcall(function()
      return armorCFrame:PointToObjectSpace(aimPosition)
    end)
    local centerOk, transformedCenter = pcall(function()
      return armorCFrame:PointToObjectSpace(armorPosition)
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
  local radiusX = math.max(0.01, math.abs(armorSize.X) / 2 + extra)
  local radiusY = math.max(0.01, math.abs(armorSize.Y) / 2 + extra)
  local radiusZ = math.max(0.01, math.abs(armorSize.Z) / 2 + extra)
  return math.abs(localAim.X - localCenter.X) <= radiusX
    and math.abs(localAim.Y - localCenter.Y) <= radiusY
    and math.abs(localAim.Z - localCenter.Z) <= radiusZ
end

function BossMath.getArmorHit(aimPosition, armorPlates, tolerance)
  for _, plate in ipairs(armorPlates or {}) do
    if
      type(plate) == "table"
      and BossMath.isAimOnArmor(aimPosition, plate.Position, plate.Size, tolerance, plate.CFrame)
    then
      return plate
    end
  end
  return nil
end

function BossMath.getPetTargetOffset(slotIndex, layerSize, config)
  local settings = config and config.TargetLowerThird or {}
  local index = math.max(1, math.floor(tonumber(slotIndex) or 1))
  local angle = index * 2.399963
  local width = math.abs(tonumber(layerSize and layerSize.X) or 0)
  local height = math.abs(tonumber(layerSize and layerSize.Y) or 0)
  local depth = math.abs(tonumber(layerSize and layerSize.Z) or 0)
  local centerY = math.max(0, tonumber(settings.CenterY) or 0.30)
  local spreadY = math.max(0, tonumber(settings.SpreadY) or 0.06)
  local vertical = math.clamp(centerY + math.sin(angle) * spreadY, 1 / 6, 0.5)
  return {
    X = math.cos(angle) * width * math.max(0, tonumber(settings.RadiusX) or 0.18),
    Y = -height * vertical,
    Z = depth * math.max(0, tonumber(settings.DepthZ) or 0.20),
  }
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

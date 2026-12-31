local FormationMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

function FormationMath.getSlotOffset(slotIndex, config)
  if type(config) ~= "table" then
    return nil
  end
  local rawIndex = tonumber(slotIndex)
  local maxSlots = math.floor(tonumber(config.MaxSlots) or 0)
  local index = math.floor(rawIndex or 0)
  if not rawIndex or rawIndex ~= index or maxSlots < 1 or index < 1 or index > maxSlots then
    return nil
  end
  local visualScale = finiteNumber(config.VisualScale) or 1
  local radiusX = finiteNumber(config.FormationRadiusX)
  local radiusZ = finiteNumber(config.FormationRadiusZ)
  if radiusX ~= nil or radiusZ ~= nil then
    if not radiusX or not radiusZ or radiusX < 0 or radiusZ < 0 or visualScale < 0 then
      return nil
    end
    local angle = math.rad(18 + (index - 1) * 360 / maxSlots)
    return {
      X = math.sin(angle) * radiusX,
      Y = 0.15 * visualScale,
      Z = math.cos(angle) * radiusZ,
    }
  end
  local columnSpacing = finiteNumber(config.ColumnSpacing) or 0
  return {
    X = ((index - 1) - (maxSlots - 1) / 2) * columnSpacing,
    Y = 0.15 * visualScale,
    Z = finiteNumber(config.FormationZOffset) or 0,
  }
end

function FormationMath.getRowWidth(config)
  if type(config) ~= "table" then
    return 0
  end
  local maxSlots = math.max(0, math.floor(tonumber(config.MaxSlots) or 0))
  if maxSlots == 0 then
    return 0
  end
  local visualScale = math.max(0, finiteNumber(config.VisualScale) or 0)
  local radiusX = finiteNumber(config.FormationRadiusX)
  local radiusZ = finiteNumber(config.FormationRadiusZ)
  if radiusX ~= nil or radiusZ ~= nil then
    if not radiusX or not radiusZ or radiusX < 0 or radiusZ < 0 then
      return 0
    end
    return 2 * (radiusX + 0.82 * visualScale)
  end
  local columnSpacing = math.max(0, finiteNumber(config.ColumnSpacing) or 0)
  return (maxSlots - 1) * columnSpacing + 1.64 * visualScale
end

function FormationMath.getPetTargetMaximum(minTier)
  local tier = finiteNumber(minTier)
  if not tier or tier < 1 or tier % 1 ~= 0 then
    return nil
  end
  return 1.6 + (tier - 1) * 0.18
end

function FormationMath.getPetFinalMaximum(minTier, scale)
  local targetMaximum = FormationMath.getPetTargetMaximum(minTier)
  local factor = finiteNumber(scale)
  if not targetMaximum or not factor or factor < 0 then
    return nil
  end
  return targetMaximum * factor
end

function FormationMath.getImportedPetScale(nativeMaximum, minTier, scale)
  local maximum = finiteNumber(nativeMaximum)
  local factor = finiteNumber(scale)
  local targetMaximum = FormationMath.getPetTargetMaximum(minTier)
  if not maximum or maximum <= 0 or not factor or factor < 0 or not targetMaximum then
    return nil
  end
  return factor * targetMaximum / maximum
end

function FormationMath.getCanonicalPetScale(currentScale, nativeMaximum, minTier, scale)
  local current = finiteNumber(currentScale)
  local relative = FormationMath.getImportedPetScale(nativeMaximum, minTier, scale)
  if not current or current <= 0 or not relative or relative <= 0 then
    return nil
  end
  return current * relative
end

function FormationMath.getPetCenterOffset(primaryHeight, slotsConfig)
  local height = finiteNumber(primaryHeight)
  if not height or height < 0 or type(slotsConfig) ~= "table" then
    return nil
  end
  local visualScale = finiteNumber(slotsConfig.VisualScale) or 1
  if visualScale < 0 then
    return nil
  end
  local socketLift = finiteNumber(slotsConfig.SocketPetLift)
  if slotsConfig.SocketPetLift ~= nil then
    if not socketLift or socketLift < 0 then
      return nil
    end
    return height / 2 + socketLift * visualScale
  end
  local lift = finiteNumber(slotsConfig.PetLift) or 0
  if lift < 0 then
    return nil
  end
  return height / 2 + (0.25 + lift) * visualScale
end

function FormationMath.getPodiumRadius(slotsConfig)
  if type(slotsConfig) ~= "table" then
    return nil
  end
  local visualScale = finiteNumber(slotsConfig.VisualScale)
  if visualScale == nil then
    visualScale = 1
  end
  if visualScale < 0 then
    return nil
  end
  return 0.82 * visualScale
end

function FormationMath.getSocketOverhangLimit(slotsConfig)
  if type(slotsConfig) ~= "table" then
    return nil
  end
  local radius = FormationMath.getPodiumRadius(slotsConfig)
  local overhang = finiteNumber(slotsConfig.SocketPetOverhang)
  if radius == nil or overhang == nil or overhang < 0 then
    return nil
  end
  return radius * overhang
end

function FormationMath.getSocketWidthLimit(slotsConfig)
  local radius = FormationMath.getPodiumRadius(slotsConfig)
  local overhang = FormationMath.getSocketOverhangLimit(slotsConfig)
  if radius == nil or overhang == nil then
    return nil
  end
  return 2 * (radius + overhang)
end

function FormationMath.getSocketOverhang(finalMaximum, slotsConfig)
  local maximum = finiteNumber(finalMaximum)
  local radius = FormationMath.getPodiumRadius(slotsConfig)
  if maximum == nil or maximum < 0 or radius == nil then
    return nil
  end
  return math.max(0, (maximum - 2 * radius) / 2)
end

function FormationMath.getMinimumNeighborDistance(slotsConfig)
  if type(slotsConfig) ~= "table" then
    return nil
  end
  local maxSlots = math.floor(tonumber(slotsConfig.MaxSlots) or 0)
  local radiusX = finiteNumber(slotsConfig.FormationRadiusX)
  local radiusZ = finiteNumber(slotsConfig.FormationRadiusZ)
  if maxSlots < 2 or radiusX == nil or radiusZ == nil or radiusX < 0 or radiusZ < 0 then
    return nil
  end
  local minimum = math.huge
  for index = 1, maxSlots do
    local first = FormationMath.getSlotOffset(index, slotsConfig)
    local second = FormationMath.getSlotOffset((index % maxSlots) + 1, slotsConfig)
    if first == nil or second == nil then
      return nil
    end
    local deltaX = second.X - first.X
    local deltaZ = second.Z - first.Z
    minimum = math.min(minimum, math.sqrt(deltaX * deltaX + deltaZ * deltaZ))
  end
  return minimum
end

function FormationMath.getSocketHologramTransparency(equippedUid)
  return if equippedUid == nil then 0.35 else 1
end

function FormationMath.getStationGap(stationConfig, slotsConfig)
  if type(stationConfig) ~= "table" then
    return 0
  end
  return (tonumber(stationConfig.ColumnSpacing) or 0) - FormationMath.getRowWidth(slotsConfig)
end

return FormationMath

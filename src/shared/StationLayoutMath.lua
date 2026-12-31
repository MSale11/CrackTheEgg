local StationLayoutMath = {}

local serviceDefinitions = {
  { Id = "Leaderboard", Config = "Leaderboards", Width = 54, Depth = 38, OffsetZ = -6, Rotated = false },
  { Id = "Fusion", Config = "FusionStation", Width = 34, Depth = 42, OffsetZ = -6, Rotated = false },
  {
    Id = "Marketplace",
    Config = "Marketplace",
    Width = 52,
    Depth = 42,
    OffsetZ = -6,
    Rotated = false,
    ScaleProperty = "VisualScale",
  },
  { Id = "Recycle", Config = "RecycleStation", Width = 36, Depth = 42, OffsetZ = -6, Rotated = false },
  { Id = "Rebirth", Config = "RebirthStation", Width = 34, Depth = 44, OffsetZ = -6, Rotated = false },
  { Id = "PetIndex", Config = "PetIndexStation", Width = 32, Depth = 42, OffsetZ = -6, Rotated = false },
}

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

local function makeFootprint(id, kind, centerX, centerZ, uxX, uxZ, uzX, uzZ, halfWidth, halfDepth)
  return {
    Id = id,
    Kind = kind,
    CenterX = centerX,
    CenterZ = centerZ,
    UxX = uxX,
    UxZ = uxZ,
    UzX = uzX,
    UzZ = uzZ,
    HalfWidth = halfWidth,
    HalfDepth = halfDepth,
  }
end

function StationLayoutMath.getRingPosition(ring, angleDeg)
  if type(ring) ~= "table" then
    return nil
  end
  local radius = tonumber(ring.Radius)
  local angle = tonumber(angleDeg)
  if not radius or radius <= 0 or not angle then
    return nil
  end
  local radians = math.rad(angle)
  return {
    X = (tonumber(ring.CenterX) or 0) + radius * math.cos(radians),
    Y = tonumber(ring.Y) or 0,
    Z = (tonumber(ring.CenterZ) or 0) + radius * math.sin(radians),
  }
end

function StationLayoutMath.getPlayerOrigin(index, config)
  if type(config) ~= "table" then
    return nil
  end
  local rawIndex = tonumber(index)
  if not rawIndex or rawIndex < 0 or rawIndex ~= math.floor(rawIndex) then
    return nil
  end
  if type(config.ColumnPositions) == "table" then
    local column = rawIndex % 4
    local row = math.floor(rawIndex / 4)
    local x = tonumber(config.ColumnPositions[column + 1])
    local z = type(config.RowOffsets) == "table" and tonumber(config.RowOffsets[row + 1]) or nil
    if not x or not z then
      return nil
    end
    return {
      X = x,
      Y = tonumber(config.PlatformY) or 0,
      Z = z,
    }
  end
  local column = rawIndex % 2
  local row = math.floor(rawIndex / 2)
  local z = nil
  if type(config.RowOffsets) == "table" then
    z = tonumber(config.RowOffsets[row + 1])
    if z == nil then
      return nil
    end
  else
    z = (row - 1.5) * (tonumber(config.RowSpacing) or 0) + (tonumber(config.CenterZ) or 0)
  end
  local columnSpacing = tonumber(config.ColumnSpacing) or 0
  if type(config.ColumnSpacings) == "table" then
    columnSpacing = tonumber(config.ColumnSpacings[row + 1]) or columnSpacing
  end
  return {
    X = (column - 0.5) * columnSpacing,
    Y = 0,
    Z = z,
  }
end

function StationLayoutMath.getServiceFootprints(config)
  if type(config) ~= "table" then
    return {}
  end
  local footprints = {}
  for _, definition in ipairs(serviceDefinitions) do
    local section = config[definition.Config]
    local position = type(section) == "table" and section.Position or nil
    local x = position and finiteNumber(position.X) or nil
    local z = position and finiteNumber(position.Z) or nil
    if x and z then
      local uxX, uxZ, uzX, uzZ = 1, 0, 0, 1
      local rotationY = nil
      if type(section) == "table" then
        rotationY = finiteNumber(section.RotationY)
      end
      if rotationY ~= nil then
        local radians = math.rad(rotationY)
        uxX = math.cos(radians)
        uxZ = -math.sin(radians)
        uzX = math.sin(radians)
        uzZ = math.cos(radians)
      elseif definition.Rotated then
        local length = math.sqrt(x * x + z * z)
        if length > 0 then
          uzX = x / length
          uzZ = z / length
          uxX = uzZ
          uxZ = -uzX
        end
      end
      local centerX = x + uzX * definition.OffsetZ
      local centerZ = z + uzZ * definition.OffsetZ
      local scale = 1
      if definition.ScaleProperty then
        scale = finiteNumber(section[definition.ScaleProperty]) or 1
        if scale <= 0 then
          scale = 1
        end
      end
      table.insert(
        footprints,
        makeFootprint(
          definition.Id,
          "Service",
          centerX,
          centerZ,
          uxX,
          uxZ,
          uzX,
          uzZ,
          definition.Width * scale / 2,
          definition.Depth * scale / 2
        )
      )
    end
  end
  return footprints
end

function StationLayoutMath.getTerraceFootprint(config)
  local terrace = type(config) == "table" and config.MainTerrace or nil
  if type(terrace) ~= "table" then
    return nil
  end
  local centerX = finiteNumber(terrace.CenterX) or 0
  local centerZ = finiteNumber(terrace.CenterZ)
  local width = finiteNumber(terrace.Width)
  local depth = finiteNumber(terrace.Depth)
  if not centerZ or not width or width <= 0 or not depth or depth <= 0 then
    return nil
  end
  return makeFootprint("PlayerTerrace", "MainStructure", centerX, centerZ, 1, 0, 0, 1, width / 2, depth / 2)
end

function StationLayoutMath.getMainStructureFootprints(config)
  local terrace = type(config) == "table" and config.MainTerrace or nil
  local terraceFootprint = StationLayoutMath.getTerraceFootprint(config)
  if type(terrace) ~= "table" or not terraceFootprint then
    return {}
  end
  local centerX = terraceFootprint.CenterX
  local frontZ = terraceFootprint.CenterZ + terraceFootprint.HalfDepth
  local centerWidth = finiteNumber(terrace.CenterStairWidth)
  local centerRun = finiteNumber(terrace.CenterStairRun)
  local sideOffsetX = finiteNumber(terrace.SideStairOffsetX)
  local sideWidth = finiteNumber(terrace.SideStairWidth)
  local sideRun = finiteNumber(terrace.SideStairRun)
  local fountainX = finiteNumber(terrace.FountainX)
  local fountainZ = finiteNumber(terrace.FountainZ)
  local fountainRadius = finiteNumber(terrace.FountainRadius)
  local spawnX = finiteNumber(terrace.SpawnX)
  local spawnZ = finiteNumber(terrace.SpawnZ)
  local spawnSize = finiteNumber(terrace.SpawnSize)
  if
    not centerWidth
    or centerWidth <= 0
    or not centerRun
    or centerRun <= 0
    or not sideOffsetX
    or sideOffsetX < 0
    or not sideWidth
    or sideWidth <= 0
    or not sideRun
    or sideRun <= 0
    or not fountainX
    or not fountainZ
    or not fountainRadius
    or fountainRadius <= 0
    or not spawnX
    or not spawnZ
    or not spawnSize
    or spawnSize <= 0
  then
    return {}
  end
  local footprints = {
    makeFootprint("Fountain", "MainStructure", fountainX, fountainZ, 1, 0, 0, 1, fountainRadius, fountainRadius),
    makeFootprint(
      "CenterStairs",
      "MainStructure",
      centerX,
      frontZ + centerRun / 2,
      1,
      0,
      0,
      1,
      centerWidth / 2,
      centerRun / 2
    ),
    makeFootprint("StarterSpawn", "MainStructure", spawnX, spawnZ, 1, 0, 0, 1, spawnSize / 2, spawnSize / 2),
  }
  for _, side in ipairs({ -1, 1 }) do
    table.insert(
      footprints,
      makeFootprint(
        if side > 0 then "RightStairs" else "LeftStairs",
        "MainStructure",
        centerX + side * sideOffsetX,
        frontZ + sideRun / 2,
        1,
        0,
        0,
        1,
        sideWidth / 2,
        sideRun / 2
      )
    )
  end
  return footprints
end

function StationLayoutMath.getPlayerFrame(index, config, bossPosition)
  local origin = StationLayoutMath.getPlayerOrigin(index, config)
  if not origin or type(bossPosition) ~= "table" then
    return nil
  end
  local targetX = finiteNumber(bossPosition.X)
  local targetZ = finiteNumber(bossPosition.Z)
  if not targetX or not targetZ then
    return nil
  end
  local deltaX = targetX - origin.X
  local deltaZ = targetZ - origin.Z
  local length = math.sqrt(deltaX * deltaX + deltaZ * deltaZ)
  if length <= 0 then
    return nil
  end
  local forwardX = deltaX / length
  local forwardZ = deltaZ / length
  return {
    X = origin.X,
    Y = origin.Y,
    Z = origin.Z,
    ForwardX = forwardX,
    ForwardZ = forwardZ,
    RightX = -forwardZ,
    RightZ = forwardX,
  }
end

function StationLayoutMath.getFormationPosition(frame, offset)
  if type(frame) ~= "table" or type(offset) ~= "table" then
    return nil
  end
  local x = finiteNumber(offset.X)
  local y = finiteNumber(offset.Y)
  local z = finiteNumber(offset.Z)
  if not x or not y or not z then
    return nil
  end
  return {
    X = frame.X + frame.RightX * x + frame.ForwardX * z,
    Y = frame.Y + y,
    Z = frame.Z + frame.RightZ * x + frame.ForwardZ * z,
  }
end

function StationLayoutMath.getConsolePosition(frame, config)
  if type(config) ~= "table" or type(config.Slots) ~= "table" or type(config.Turret) ~= "table" then
    return nil
  end
  local radiusZ = finiteNumber(config.Slots.FormationRadiusZ) or 0
  local forwardOffset = finiteNumber(config.Turret.ConsoleForwardOffset) or 0
  local consoleScale = finiteNumber(config.Turret.ConsoleVisualScale) or 1
  return StationLayoutMath.getFormationPosition(frame, {
    X = 0,
    Y = 0.55 * consoleScale,
    Z = radiusZ + forwardOffset,
  })
end

function StationLayoutMath.getPlayerFootprints(config, formationMath)
  if
    type(config) ~= "table"
    or type(config.Station) ~= "table"
    or type(config.Slots) ~= "table"
    or type(config.Boss) ~= "table"
    or type(config.Turret) ~= "table"
    or type(formationMath) ~= "table"
    or type(formationMath.getSlotOffset) ~= "function"
  then
    return {}
  end
  local slots = config.Slots
  local visualScale = math.max(0, finiteNumber(slots.VisualScale) or 0)
  local podiumHalf = 0.82 * visualScale
  local consoleScale = math.max(0, finiteNumber(config.Turret.ConsoleVisualScale) or 1)
  local turretHalfWidth = math.max(0, finiteNumber(config.Turret.FootprintHalfWidth) or 3.2)
  local turretHalfDepth = math.max(0, finiteNumber(config.Turret.FootprintHalfDepth) or 6.5)
  local maxSlots = math.max(0, math.floor(tonumber(slots.MaxSlots) or 0))
  local maxPlayers = math.max(0, math.floor(tonumber(config.MaxPlayers) or 0))
  local footprints = {}
  local function insertFootprint(id, kind, playerIndex, center, frame, halfWidth, halfDepth)
    local footprint = makeFootprint(
      id,
      kind,
      center.X,
      center.Z,
      frame.RightX,
      frame.RightZ,
      frame.ForwardX,
      frame.ForwardZ,
      halfWidth,
      halfDepth
    )
    footprint.PlayerIndex = playerIndex
    table.insert(footprints, footprint)
  end
  for index = 0, maxPlayers - 1 do
    local frame = StationLayoutMath.getPlayerFrame(index, config.Station, config.Boss.Position)
    if frame then
      for slotIndex = 1, maxSlots do
        local offset = formationMath.getSlotOffset(slotIndex, slots)
        local center = offset and StationLayoutMath.getFormationPosition(frame, offset) or nil
        if not center then
          return {}
        end
        insertFootprint(
          "Player_" .. index .. "_Slot_" .. slotIndex,
          "Slot",
          index,
          center,
          frame,
          podiumHalf,
          podiumHalf
        )
      end
      local consoleCenter = StationLayoutMath.getConsolePosition(frame, config)
      local turretCenter = StationLayoutMath.getFormationPosition(frame, { X = 0, Y = 0, Z = 0 })
      if not consoleCenter or not turretCenter then
        return {}
      end
      insertFootprint(
        "Player_" .. index .. "_Console",
        "Console",
        index,
        consoleCenter,
        frame,
        0.9 * consoleScale,
        0.7 * consoleScale
      )
      insertFootprint(
        "Player_" .. index .. "_Turret",
        "Turret",
        index,
        turretCenter,
        frame,
        turretHalfWidth,
        turretHalfDepth
      )
    end
  end
  return footprints
end

function StationLayoutMath.getNatureFootprints(config)
  if type(config) ~= "table" or type(config.Placements) ~= "table" then
    return {}
  end
  local footprints = {}
  for _, placement in ipairs(config.Placements) do
    local x = finiteNumber(placement.X)
    local z = finiteNumber(placement.Z)
    local scale = finiteNumber(placement.Scale)
    local width = finiteNumber(placement.Width)
    local depth = finiteNumber(placement.Depth)
    if x and z and scale and scale > 0 and width and width > 0 and depth and depth > 0 then
      local radians = math.rad(tonumber(placement.RotationY) or 0)
      local cosine = math.cos(radians)
      local sine = math.sin(radians)
      table.insert(
        footprints,
        makeFootprint(
          tostring(placement.Id),
          "Nature",
          x,
          z,
          cosine,
          -sine,
          sine,
          cosine,
          width * scale / 2,
          depth * scale / 2
        )
      )
    end
  end
  return footprints
end

function StationLayoutMath.getCorners(footprint)
  if type(footprint) ~= "table" then
    return {}
  end
  local corners = {}
  for _, side in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
    local xOffset = side[1] * footprint.HalfWidth
    local zOffset = side[2] * footprint.HalfDepth
    table.insert(corners, {
      X = footprint.CenterX + footprint.UxX * xOffset + footprint.UzX * zOffset,
      Z = footprint.CenterZ + footprint.UxZ * xOffset + footprint.UzZ * zOffset,
    })
  end
  return corners
end

local function dot(first, second)
  return first.X * second.X + first.Z * second.Z
end

local function getAxes(footprint)
  return {
    { X = footprint.UxX, Z = footprint.UxZ },
    { X = footprint.UzX, Z = footprint.UzZ },
  }
end

local function getProjection(corners, axis)
  local minimum = math.huge
  local maximum = -math.huge
  for _, corner in ipairs(corners) do
    local projection = dot(corner, axis)
    minimum = math.min(minimum, projection)
    maximum = math.max(maximum, projection)
  end
  return minimum, maximum
end

function StationLayoutMath.overlaps(first, second)
  if type(first) ~= "table" or type(second) ~= "table" then
    return false
  end
  local firstCorners = StationLayoutMath.getCorners(first)
  local secondCorners = StationLayoutMath.getCorners(second)
  for _, axis in ipairs(getAxes(first)) do
    local firstMin, firstMax = getProjection(firstCorners, axis)
    local secondMin, secondMax = getProjection(secondCorners, axis)
    if firstMax <= secondMin + 0.0000001 or secondMax <= firstMin + 0.0000001 then
      return false
    end
  end
  for _, axis in ipairs(getAxes(second)) do
    local firstMin, firstMax = getProjection(firstCorners, axis)
    local secondMin, secondMax = getProjection(secondCorners, axis)
    if firstMax <= secondMin + 0.0000001 or secondMax <= firstMin + 0.0000001 then
      return false
    end
  end
  return true
end

local function subtract(first, second)
  return { X = first.X - second.X, Z = first.Z - second.Z }
end

local function length(vector)
  return math.sqrt(dot(vector, vector))
end

local function pointSegmentDistance(point, startPoint, endPoint)
  local segment = subtract(endPoint, startPoint)
  local denominator = dot(segment, segment)
  if denominator <= 0.000000000001 then
    return length(subtract(point, startPoint))
  end
  local relative = subtract(point, startPoint)
  local t = math.max(0, math.min(1, dot(relative, segment) / denominator))
  local closest = { X = startPoint.X + segment.X * t, Z = startPoint.Z + segment.Z * t }
  return length(subtract(point, closest))
end

local function segmentDistance(firstStart, firstEnd, secondStart, secondEnd)
  return math.min(
    pointSegmentDistance(firstStart, secondStart, secondEnd),
    pointSegmentDistance(firstEnd, secondStart, secondEnd),
    pointSegmentDistance(secondStart, firstStart, firstEnd),
    pointSegmentDistance(secondEnd, firstStart, firstEnd)
  )
end

function StationLayoutMath.getDistance(first, second)
  if StationLayoutMath.overlaps(first, second) then
    return 0
  end
  local firstCorners = StationLayoutMath.getCorners(first)
  local secondCorners = StationLayoutMath.getCorners(second)
  local minimum = math.huge
  for firstIndex = 1, 4 do
    local firstStart = firstCorners[firstIndex]
    local firstEnd = firstCorners[firstIndex % 4 + 1]
    for secondIndex = 1, 4 do
      local secondStart = secondCorners[secondIndex]
      local secondEnd = secondCorners[secondIndex % 4 + 1]
      minimum = math.min(minimum, segmentDistance(firstStart, firstEnd, secondStart, secondEnd))
    end
  end
  return minimum
end

function StationLayoutMath.getMinimumClearance(firstGroup, secondGroup)
  local minimum = nil
  for _, first in ipairs(firstGroup or {}) do
    for _, second in ipairs(secondGroup or {}) do
      local distance = StationLayoutMath.getDistance(first, second)
      if not minimum or distance < minimum.Distance then
        minimum = { Distance = distance, FirstId = first.Id, SecondId = second.Id }
      end
    end
  end
  return minimum
end

function StationLayoutMath.getMaximumRadius(footprints)
  local maximum = 0
  for _, footprint in ipairs(footprints or {}) do
    for _, corner in ipairs(StationLayoutMath.getCorners(footprint)) do
      maximum = math.max(maximum, math.sqrt(corner.X * corner.X + corner.Z * corner.Z))
    end
  end
  return maximum
end

return StationLayoutMath

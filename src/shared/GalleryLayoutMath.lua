local GalleryLayoutMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

local function getAngle(index, config)
  if type(config) ~= "table" or type(config.Angles) ~= "table" then
    return nil
  end
  local rawIndex = tonumber(index)
  if not rawIndex or rawIndex < 1 or rawIndex ~= math.floor(rawIndex) then
    return nil
  end
  local angle = finiteNumber(config.Angles[rawIndex])
  if not angle then
    return nil
  end
  return rawIndex, angle
end

local function getDimensions(config)
  if type(config) ~= "table" then
    return nil
  end
  local orbitRadius = finiteNumber(config.OrbitRadius)
  local platformRadius = finiteNumber(config.PlatformRadius)
  if not orbitRadius or not platformRadius or orbitRadius <= 0 or platformRadius <= 0 then
    return nil
  end
  return {
    OrbitRadius = orbitRadius,
    PlatformRadius = platformRadius,
    PlatformTopY = finiteNumber(config.PlatformTopY) or 0,
  }
end

function GalleryLayoutMath.getIsland(index, config)
  local rawIndex, angle = getAngle(index, config)
  local dimensions = getDimensions(config)
  if not rawIndex or not angle or not dimensions then
    return nil
  end
  local radians = math.rad(angle)
  return {
    Index = rawIndex,
    Angle = angle,
    X = math.cos(radians) * dimensions.OrbitRadius,
    Y = dimensions.PlatformTopY,
    Z = math.sin(radians) * dimensions.OrbitRadius,
    Radius = dimensions.PlatformRadius,
    OrbitRadius = dimensions.OrbitRadius,
  }
end

function GalleryLayoutMath.getBridge(index, config, mainRadius)
  if type(config) ~= "table" then
    return nil
  end
  local island = GalleryLayoutMath.getIsland(index, config)
  local main = finiteNumber(mainRadius)
  local overlap = finiteNumber(config.BridgeOverlap)
  local width = finiteNumber(config.BridgeWidth)
  local thickness = finiteNumber(config.BridgeThickness)
  if
    not island
    or not main
    or not overlap
    or not width
    or not thickness
    or main <= 0
    or width <= 0
    or thickness <= 0
    or overlap < 0
    or overlap >= island.Radius
    or island.Radius >= island.OrbitRadius
  then
    return nil
  end
  local startRadius = main - overlap
  local endRadius = island.OrbitRadius - island.Radius + overlap
  if startRadius <= 0 or endRadius <= startRadius then
    return nil
  end
  local centerRadius = (startRadius + endRadius) / 2
  local radians = math.rad(island.Angle)
  local cosine = math.cos(radians)
  local sine = math.sin(radians)
  return {
    Index = island.Index,
    Angle = island.Angle,
    StartRadius = startRadius,
    EndRadius = endRadius,
    CenterRadius = centerRadius,
    Length = endRadius - startRadius,
    Width = width,
    Thickness = thickness,
    TopY = island.Y,
    Start = { X = cosine * startRadius, Y = island.Y, Z = sine * startRadius },
    Finish = { X = cosine * endRadius, Y = island.Y, Z = sine * endRadius },
    Center = { X = cosine * centerRadius, Y = island.Y - thickness / 2, Z = sine * centerRadius },
  }
end

function GalleryLayoutMath.getBridgeFootprint(index, config, mainRadius)
  local bridge = GalleryLayoutMath.getBridge(index, config, mainRadius)
  if not bridge then
    return nil
  end
  local radians = math.rad(bridge.Angle)
  return {
    Id = string.format("GalleryBridge_%02d", bridge.Index),
    Kind = "Bridge",
    CenterX = bridge.Center.X,
    CenterZ = bridge.Center.Z,
    UxX = math.sin(radians),
    UxZ = -math.cos(radians),
    UzX = math.cos(radians),
    UzZ = math.sin(radians),
    HalfWidth = bridge.Width / 2,
    HalfDepth = bridge.Length / 2,
  }
end

function GalleryLayoutMath.getAngularDistance(first, second)
  local firstAngle = finiteNumber(first)
  local secondAngle = finiteNumber(second)
  if not firstAngle or not secondAngle then
    return nil
  end
  return math.abs((firstAngle - secondAngle + 180) % 360 - 180)
end

function GalleryLayoutMath.isInEggGap(angle, config)
  if type(config) ~= "table" then
    return false
  end
  local distance = GalleryLayoutMath.getAngularDistance(angle, config.EggGapCenterAngle)
  local halfAngle = finiteNumber(config.EggGapHalfAngle)
  if not distance or not halfAngle or halfAngle < 0 then
    return false
  end
  return distance < halfAngle
end

return GalleryLayoutMath

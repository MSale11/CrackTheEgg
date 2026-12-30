local PortraitMath = {}

local DEFAULT_DIRECTION = { 0.35, 0.18, 1 }
local DEFAULT_FIELD_OF_VIEW = 32
local DEFAULT_MARGIN = 0.82
local DEFAULT_MINIMUM_DISTANCE = 1.5
local FACE_HEIGHT_OFFSET = 0.18
local FACE_FORWARD_OFFSET = 0.24

PortraitMath.CameraDirection = DEFAULT_DIRECTION

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

local function dot(first, second)
  return first[1] * second[1] + first[2] * second[2] + first[3] * second[3]
end

local function cross(first, second)
  return {
    first[2] * second[3] - first[3] * second[2],
    first[3] * second[1] - first[1] * second[3],
    first[1] * second[2] - first[2] * second[1],
  }
end

local function normalize(vector)
  if type(vector) ~= "table" then
    return nil
  end
  local x = finiteNumber(vector[1])
  local y = finiteNumber(vector[2])
  local z = finiteNumber(vector[3])
  if x == nil or y == nil or z == nil then
    return nil
  end
  local length = math.sqrt(x * x + y * y + z * z)
  if length <= 0.000001 then
    return nil
  end
  return { x / length, y / length, z / length }
end

function PortraitMath.getFaceFocusOffset(size)
  if type(size) ~= "table" then
    return nil
  end
  local y = finiteNumber(size[2])
  local z = finiteNumber(size[3])
  if y == nil or y <= 0 or z == nil or z <= 0 then
    return nil
  end
  return { 0, y * FACE_HEIGHT_OFFSET, z * FACE_FORWARD_OFFSET }
end

function PortraitMath.getCameraDistance(size, direction, fieldOfView, aspectRatio, margin, minimumDistance, focusOffset)
  if type(size) ~= "table" then
    return nil
  end
  local dimensions = {}
  local maximumAxis = 0
  for axis = 1, 3 do
    local value = finiteNumber(size[axis])
    if value == nil or value < 0 then
      return nil
    end
    dimensions[axis] = value
    maximumAxis = math.max(maximumAxis, value)
  end
  if maximumAxis <= 0 then
    return nil
  end
  local fov = if fieldOfView == nil then DEFAULT_FIELD_OF_VIEW else finiteNumber(fieldOfView)
  local aspect = if aspectRatio == nil then 1 else finiteNumber(aspectRatio)
  local safeMargin = if margin == nil then DEFAULT_MARGIN else finiteNumber(margin)
  local minimum = if minimumDistance == nil then DEFAULT_MINIMUM_DISTANCE else finiteNumber(minimumDistance)
  if fov == nil or fov <= 0 or fov >= 179 or aspect == nil or aspect <= 0 then
    return nil
  end
  if safeMargin == nil or safeMargin <= 0 or safeMargin > 1 or minimum == nil or minimum < 0 then
    return nil
  end
  local cameraDirection = normalize(if direction == nil then DEFAULT_DIRECTION else direction)
  if cameraDirection == nil then
    return nil
  end
  local shiftedFocus = nil
  if focusOffset ~= nil then
    if type(focusOffset) ~= "table" then
      return nil
    end
    local x = finiteNumber(focusOffset[1])
    local y = finiteNumber(focusOffset[2])
    local z = finiteNumber(focusOffset[3])
    if x == nil or y == nil or z == nil then
      return nil
    end
    shiftedFocus = { x, y, z }
  end
  local forward = { -cameraDirection[1], -cameraDirection[2], -cameraDirection[3] }
  local right = cross(forward, { 0, 1, 0 })
  if math.sqrt(dot(right, right)) <= 0.000001 then
    right = { 1, 0, 0 }
  else
    local normalizedRight = normalize(right)
    if not normalizedRight then
      return nil
    end
    right = normalizedRight
  end
  local up = normalize(cross(right, forward))
  if up == nil then
    return nil
  end
  local verticalTangent = math.tan(math.rad(fov) / 2)
  local horizontalTangent = verticalTangent * aspect
  local nearPadding = math.max(0.05, maximumAxis * 0.01)
  local distance = minimum
  for _, xSign in ipairs({ -1, 1 }) do
    for _, ySign in ipairs({ -1, 1 }) do
      for _, zSign in ipairs({ -1, 1 }) do
        local corner = {
          xSign * dimensions[1] / 2,
          ySign * dimensions[2] / 2,
          zSign * dimensions[3] / 2,
        }
        if shiftedFocus then
          corner[1] -= shiftedFocus[1]
          corner[2] -= shiftedFocus[2]
          corner[3] -= shiftedFocus[3]
        end
        local x = dot(corner, right)
        local y = dot(corner, up)
        local z = dot(corner, cameraDirection)
        local horizontalDistance = z + math.abs(x) / (safeMargin * horizontalTangent)
        local verticalDistance = z + math.abs(y) / (safeMargin * verticalTangent)
        distance = math.max(distance, horizontalDistance, verticalDistance, z + nearPadding)
      end
    end
  end
  return distance
end

return PortraitMath

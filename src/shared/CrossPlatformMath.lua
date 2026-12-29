local CrossPlatformMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

function CrossPlatformMath.isWeakspotAssistActive(
  screenX,
  screenY,
  viewportX,
  viewportY,
  onScreen,
  maxNormalizedDistance
)
  local x = finiteNumber(screenX)
  local y = finiteNumber(screenY)
  local width = finiteNumber(viewportX) or 0
  local height = finiteNumber(viewportY) or 0
  local maximum = finiteNumber(maxNormalizedDistance)
  if not x or not y or not maximum or onScreen ~= true or width <= 0 or height <= 0 or maximum < 0 then
    return false
  end
  local deltaX = x - width / 2
  local deltaY = y - height / 2
  local normalizedDistance = math.sqrt(deltaX * deltaX + deltaY * deltaY) / math.min(width, height)
  return normalizedDistance <= maximum
end

local worldDirections = {
  Up = true,
  Right = true,
  Down = true,
  Left = true,
}

function CrossPlatformMath.getWorldAction(direction, mapping)
  if type(direction) ~= "string" or type(mapping) ~= "table" or not worldDirections[direction] then
    return nil
  end
  local action = mapping[direction]
  if type(action) ~= "string" or action == "" then
    return nil
  end
  return action
end

function CrossPlatformMath.shouldHandleWorldDPad(gamepadEnabled, menuOpen, gameProcessed, seated)
  return gamepadEnabled == true and menuOpen ~= true and gameProcessed ~= true and seated ~= true
end

return CrossPlatformMath

local WeakspotVisualMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if number == nil or number ~= number or math.abs(number) == math.huge then
    return nil
  end
  return number
end

function WeakspotVisualMath.getLifetimeFraction(remaining, lifetime)
  local duration = finiteNumber(lifetime) or 8
  local value = finiteNumber(remaining) or 0
  if duration <= 0 then
    return 0
  end
  return math.clamp(value / duration, 0, 1)
end

function WeakspotVisualMath.getPulseScale(now, index, amplitude, speed)
  local time = finiteNumber(now)
  local slot = finiteNumber(index)
  local amount = finiteNumber(amplitude)
  local rate = finiteNumber(speed)
  if time == nil or slot == nil or amount == nil or rate == nil then
    return 1
  end
  return 1 + math.max(0, amount) * math.sin(time * math.max(0, rate) + slot)
end

return WeakspotVisualMath

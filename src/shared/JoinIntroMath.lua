local JoinIntroMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

local function smoothstep(value)
  local time = math.clamp(value, 0, 1)
  return time * time * (3 - 2 * time)
end

function JoinIntroMath.getPanAlpha(elapsed, duration)
  local time = finiteNumber(elapsed)
  local total = finiteNumber(duration)
  if not time or not total or total <= 0 then
    return 0
  end
  return smoothstep(time / total)
end

function JoinIntroMath.getBlendWeight(elapsed, config)
  local time = finiteNumber(elapsed)
  if not time or type(config) ~= "table" then
    return 0
  end
  local duration = finiteNumber(config.Duration)
  if not duration or duration <= 0 or time <= 0 or time >= duration then
    return 0
  end
  local maximum = finiteNumber(config.MaxWeight) or 1
  if maximum <= 0 then
    return 0
  end
  local blendIn = finiteNumber(config.BlendInDuration) or 0
  local blendOut = finiteNumber(config.BlendOutDuration) or 0
  local inWeight = if blendIn > 0 then smoothstep(time / blendIn) else 1
  local outWeight = if blendOut > 0 then smoothstep((duration - time) / blendOut) else 1
  return math.clamp(math.min(inWeight, outWeight) * maximum, 0, maximum)
end

function JoinIntroMath.exceedsLookThreshold(value, threshold)
  local magnitude = finiteNumber(value)
  local limit = finiteNumber(threshold)
  return magnitude ~= nil and limit ~= nil and magnitude >= limit
end

function JoinIntroMath.shouldCancel(menuOpen, seated, juiceActive, inputReceived)
  return menuOpen == true or seated == true or juiceActive == true or inputReceived == true
end

return JoinIntroMath

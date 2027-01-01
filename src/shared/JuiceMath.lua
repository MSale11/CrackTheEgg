local JuiceMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

function JuiceMath.getLayerStyle(element, config)
  if type(config) ~= "table" or type(config.LayerStyles) ~= "table" then
    return nil
  end
  return config.LayerStyles[element] or config.LayerStyles.Neutral
end

function JuiceMath.getShakeOffset(elapsed, config)
  local time = finiteNumber(elapsed)
  if not time or time < 0 or type(config) ~= "table" then
    return nil
  end
  local duration = finiteNumber(config.ShakeDuration)
  if not duration or duration <= 0 or time >= duration then
    return nil
  end
  local remaining = 1 - time / duration
  local frequency = finiteNumber(config.ShakeFrequency) or 1
  local position = finiteNumber(config.ShakePosition) or 0
  local angle = finiteNumber(config.ShakeAngle) or 0
  return {
    X = math.sin(time * frequency) * position * remaining,
    Y = math.cos(time * frequency * 0.83) * position * 0.6 * remaining,
    Z = math.sin(time * frequency * 0.61) * position * 0.4 * remaining,
    Pitch = math.sin(time * frequency * 0.73) * angle * remaining,
    Yaw = math.cos(time * frequency * 0.91) * angle * remaining,
    Roll = math.sin(time * frequency * 0.57) * angle * 0.5 * remaining,
  }
end

function JuiceMath.getZoomWeight(elapsed, duration, maxWeight)
  local time = finiteNumber(elapsed)
  local total = finiteNumber(duration)
  local maximum = finiteNumber(maxWeight)
  if not time or not total or not maximum or total <= 0 or maximum <= 0 or time < 0 or time >= total then
    return 0
  end
  return math.sin(math.pi * time / total) * maximum
end

function JuiceMath.getDebrisVelocity(index, count, config)
  local rawIndex = finiteNumber(index) or 0
  local rawCount = finiteNumber(count) or 0
  if
    rawCount <= 0
    or rawIndex < 1
    or rawIndex > rawCount
    or rawIndex ~= math.floor(rawIndex)
    or rawCount ~= math.floor(rawCount)
    or type(config) ~= "table"
  then
    return nil
  end
  local angle = (rawIndex - 1) * math.pi * 2 / rawCount
  local speed = (finiteNumber(config.DebrisSpeed) or 0) * (0.75 + 0.25 * ((rawIndex % 3) / 2))
  local upSpeed = (finiteNumber(config.DebrisUpSpeed) or 0) + (rawIndex % 2) * (finiteNumber(config.DebrisUpStep) or 0)
  return {
    X = math.cos(angle) * speed,
    Y = upSpeed,
    Z = math.sin(angle) * speed,
    AngularX = math.sin(angle) * 8,
    AngularY = math.cos(angle) * 10,
    AngularZ = math.sin(angle * 0.5) * 6,
  }
end

function JuiceMath.formatInteger(value)
  local number = math.floor(finiteNumber(value) or 0)
  local negative = number < 0
  local digits = tostring(math.abs(number))
  local groups = {}
  while #digits > 3 do
    table.insert(groups, 1, string.sub(digits, -3))
    digits = string.sub(digits, 1, -4)
  end
  table.insert(groups, 1, digits)
  return (if negative then "-" else "") .. table.concat(groups, ",")
end

function JuiceMath.formatDamageText(amount, kind)
  local value = finiteNumber(amount)
  if not value or value <= 0 then
    return nil
  end
  local rounded = math.floor(value + 0.5)
  local numberText = if rounded > 0 then JuiceMath.formatInteger(rounded) else string.format("%.1f", value)
  return if kind == "Weakspot" then "CRIT! " .. numberText else numberText
end

function JuiceMath.isEffectActive(menuOpen, now, expiresAt)
  return menuOpen ~= true and finiteNumber(now) ~= nil and finiteNumber(expiresAt) ~= nil and now < expiresAt
end

function JuiceMath.getHitSoundKind(kind, element)
  if kind == "Weakspot" then
    return "Weakspot"
  end
  if element == "Cryo" then
    return "Crystal"
  end
  return "Impact"
end

return JuiceMath

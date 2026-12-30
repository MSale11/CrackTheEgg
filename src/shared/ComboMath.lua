local ComboMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if number == nil or number ~= number or math.abs(number) == math.huge then
    return nil
  end
  return number
end

local function resetSeconds(config)
  return math.max(0, finiteNumber(config.ResetSeconds) or 3)
end

local function maxMultiplier(config)
  return math.max(1, finiteNumber(config.MaxMultiplier) or 3.5)
end

function ComboMath.normalizeCombo(value)
  return math.max(0, math.floor(finiteNumber(value) or 0))
end

function ComboMath.isActive(entry, now, config)
  if type(entry) ~= "table" then
    return false
  end
  local currentTime = finiteNumber(now)
  local lastHitAt = finiteNumber(entry.lastHitAt)
  if not currentTime or not lastHitAt or ComboMath.normalizeCombo(entry.count) <= 0 then
    return false
  end
  return currentTime >= lastHitAt and currentTime - lastHitAt < resetSeconds(config)
end

function ComboMath.getActiveCombo(entry, now, config)
  if not ComboMath.isActive(entry, now, config) then
    return 0
  end
  return ComboMath.normalizeCombo(entry.count)
end

function ComboMath.recordHit(entry, now, config)
  local currentTime = finiteNumber(now) or 0
  return {
    count = ComboMath.getActiveCombo(entry, currentTime, config) + 1,
    lastHitAt = currentTime,
  }
end

function ComboMath.getHighestActiveCombo(entries, now, config)
  local highest = 0
  for _, entry in pairs(entries or {}) do
    if type(entry) == "table" and entry.connected ~= false then
      highest = math.max(highest, ComboMath.getActiveCombo(entry, now, config))
    end
  end
  return highest
end

function ComboMath.getTimeRemaining(entry, now, config)
  if not ComboMath.isActive(entry, now, config) then
    return 0
  end
  return math.max(0, resetSeconds(config) - (finiteNumber(now) - entry.lastHitAt))
end

function ComboMath.getRemainingFraction(remaining, config, durationSeconds)
  local duration = finiteNumber(durationSeconds) or resetSeconds(config)
  if duration <= 0 then
    return 0
  end
  return math.clamp((finiteNumber(remaining) or 0) / duration, 0, 1)
end

function ComboMath.getSpinMultiplier(combo, config)
  local step = math.max(0, finiteNumber(config.SpinPerCombo) or 0.08)
  return math.clamp(1 + ComboMath.normalizeCombo(combo) * step, 1, maxMultiplier(config))
end

function ComboMath.getDamageMultiplier(combo, config)
  local step = math.max(0, finiteNumber(config.DamagePerCombo) or 0.125)
  return math.clamp(1 + ComboMath.normalizeCombo(combo) * step, 1, maxMultiplier(config))
end

function ComboMath.getArmorPlateCount(combo, config)
  local base = math.max(0, math.floor(finiteNumber(config.ArmorBaseCount) or 3))
  local maximum = math.max(base, math.floor(finiteNumber(config.ArmorMaxCount) or 8))
  return math.clamp(base + ComboMath.normalizeCombo(combo), base, maximum)
end

function ComboMath.smoothMultiplier(current, target, deltaTime, config)
  local safeCurrent = finiteNumber(current) or 1
  local safeTarget = finiteNumber(target) or 1
  local safeDelta = math.max(0, finiteNumber(deltaTime) or 0)
  local rate = math.max(0, finiteNumber(config.SmoothingRate) or 10)
  if safeDelta == 0 or rate == 0 then
    return safeCurrent
  end
  local alpha = math.clamp(1 - math.exp(-rate * safeDelta), 0, 1)
  return math.lerp(safeCurrent, safeTarget, alpha)
end

function ComboMath.smoothFraction(current, target, deltaTime, config)
  local safeCurrent = math.clamp(finiteNumber(current) or 0, 0, 1)
  local safeTarget = math.clamp(finiteNumber(target) or 0, 0, 1)
  local safeDelta = math.max(0, finiteNumber(deltaTime) or 0)
  local rate = math.max(0, finiteNumber(config.SmoothingRate) or 10)
  if safeDelta == 0 or rate == 0 then
    return safeCurrent
  end
  local alpha = math.clamp(1 - math.exp(-rate * safeDelta), 0, 1)
  return math.lerp(safeCurrent, safeTarget, alpha)
end

function ComboMath.getViewportBottomOffset(elementHeight, bottomMargin)
  return math.max(0, finiteNumber(elementHeight) or 0) + math.max(0, finiteNumber(bottomMargin) or 0)
end

function ComboMath.getComboBarWidth(viewportWidth, widthScale, minWidth, maxWidth)
  local maximum = math.max(0, finiteNumber(maxWidth) or 640)
  local minimum = math.min(maximum, math.max(0, finiteNumber(minWidth) or 340))
  local width = math.max(0, finiteNumber(viewportWidth) or 0) * (finiteNumber(widthScale) or 0.46)
  return math.clamp(width, minimum, maximum)
end

function ComboMath.getAbsoluteFitDelta(
  actualX,
  actualY,
  actualWidth,
  actualHeight,
  targetCenterX,
  targetBottomY,
  deadzone
)
  local centerX = (finiteNumber(actualX) or 0) + (finiteNumber(actualWidth) or 0) / 2
  local bottomY = (finiteNumber(actualY) or 0) + (finiteNumber(actualHeight) or 0)
  local deltaX = (finiteNumber(targetCenterX) or centerX) - centerX
  local deltaY = (finiteNumber(targetBottomY) or bottomY) - bottomY
  local threshold = math.max(0, finiteNumber(deadzone) or 0.5)
  return if math.abs(deltaX) > threshold then deltaX else 0, if math.abs(deltaY) > threshold then deltaY else 0
end

function ComboMath.shouldShowHud(combo, remaining, seated, active, interfaceSuspended, hudVisible)
  return ComboMath.normalizeCombo(combo) > 0
    and (finiteNumber(remaining) or 0) > 0
    and seated == true
    and active == true
    and interfaceSuspended ~= true
    and hudVisible ~= false
end

function ComboMath.canBuildCombo(automatic, isWeakspot, applyTeamTraits)
  return automatic ~= true and isWeakspot == true and applyTeamTraits ~= false
end

function ComboMath.canBenefitFromDamage(automatic, applyTeamTraits)
  return automatic ~= true and applyTeamTraits ~= false
end

function ComboMath.isHighSpeed(spinMultiplier, config)
  local threshold = finiteNumber(config.HighSpeedThreshold) or 2
  return (finiteNumber(spinMultiplier) or 1) >= threshold
end

function ComboMath.isTrailSpeed(spinMultiplier, config)
  local threshold = finiteNumber(config.TrailSpeedThreshold) or 1.2
  return (finiteNumber(spinMultiplier) or 1) > threshold
end

function ComboMath.getPlaybackSpeed(spinMultiplier, config)
  local maximum = math.max(1, finiteNumber(config.MaxPlaybackSpeed) or maxMultiplier(config))
  return math.clamp(finiteNumber(spinMultiplier) or 1, 1, maximum)
end

function ComboMath.formatComboText(combo, damageMultiplier, spinMultiplier)
  return string.format(
    "COMBO x%d  •  %.1fx DMG  •  ⚡ %.1fx SPIN",
    ComboMath.normalizeCombo(combo),
    finiteNumber(damageMultiplier) or 1,
    finiteNumber(spinMultiplier) or 1
  )
end

function ComboMath.formatComboRichText(combo, damageMultiplier, spinMultiplier)
  return string.format(
    '<font color="#FFD84D">COMBO x%d</font> <font color="#FFF3C4">•</font> <font color="#FFC93C">%.1fx DMG</font> <font color="#FFF3C4">•</font> <font color="#FFE047">⚡ %.1fx SPIN</font>',
    ComboMath.normalizeCombo(combo),
    finiteNumber(damageMultiplier) or 1,
    finiteNumber(spinMultiplier) or 1
  )
end

return ComboMath

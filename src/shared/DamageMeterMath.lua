local DamageMeterMath = {}

local DEFAULT_WINDOW_SECONDS = 5

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

local function normalizeWindow(windowSeconds)
  local window = finiteNumber(windowSeconds)
  if not window or window <= 0 then
    return DEFAULT_WINDOW_SECONDS
  end
  return window
end

function DamageMeterMath.prune(samples, now, windowSeconds)
  if type(samples) ~= "table" then
    return {}
  end
  local timestamp = finiteNumber(now)
  if not timestamp then
    return samples
  end
  local cutoff = timestamp - normalizeWindow(windowSeconds)
  local writeIndex = 1
  for readIndex = 1, #samples do
    local sample = samples[readIndex]
    local sampleTime = if type(sample) == "table" then finiteNumber(sample.time) else nil
    local damage = if type(sample) == "table" then finiteNumber(sample.damage) else nil
    if sampleTime and damage and damage > 0 and sampleTime > cutoff and sampleTime <= timestamp then
      samples[writeIndex] = sample
      writeIndex += 1
    end
  end
  for index = #samples, writeIndex, -1 do
    samples[index] = nil
  end
  return samples
end

function DamageMeterMath.record(samples, amount, now, windowSeconds)
  local result = if type(samples) == "table" then samples else {}
  local damage = finiteNumber(amount)
  local timestamp = finiteNumber(now)
  if not damage or damage <= 0 or not timestamp then
    return result
  end
  DamageMeterMath.prune(result, timestamp, windowSeconds)
  table.insert(result, { time = timestamp, damage = damage })
  return result
end

function DamageMeterMath.getDps(samples, now, windowSeconds)
  local timestamp = finiteNumber(now)
  if type(samples) ~= "table" or not timestamp then
    return 0
  end
  local window = normalizeWindow(windowSeconds)
  DamageMeterMath.prune(samples, timestamp, window)
  local totalDamage = 0
  for _, sample in ipairs(samples) do
    totalDamage += sample.damage
  end
  local dps = totalDamage / window
  return finiteNumber(dps) or 0
end

return DamageMeterMath

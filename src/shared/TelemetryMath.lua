local TelemetryMath = {}

local blockedKeys = {
  authorization = true,
  cookie = true,
  displayname = true,
  password = true,
  receiptid = true,
  robloxsecurity = true,
  secret = true,
  token = true,
}

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

function TelemetryMath.sanitizeFields(fields)
  local clean = {}
  if type(fields) ~= "table" then
    return clean
  end
  for key, value in pairs(fields) do
    if type(key) == "string" and key:match("^[A-Za-z][A-Za-z0-9_]*$") and not blockedKeys[key:lower()] then
      local valueType = type(value)
      if valueType == "string" or valueType == "boolean" or (valueType == "number" and finiteNumber(value) ~= nil) then
        clean[key] = value
      end
    end
  end
  return clean
end

function TelemetryMath.buildPayload(event, timestamp, fields)
  if type(event) ~= "string" or not event:match("^[a-z][a-z0-9_]*$") then
    return nil
  end
  local normalizedTimestamp = finiteNumber(timestamp)
  if not normalizedTimestamp then
    return nil
  end
  local payload = TelemetryMath.sanitizeFields(fields)
  payload.event = event
  payload.timestamp = normalizedTimestamp
  return payload
end

function TelemetryMath.markFirst(seen, event)
  if type(seen) ~= "table" or type(event) ~= "string" or event == "" then
    return false
  end
  if seen[event] == true then
    return false
  end
  seen[event] = true
  return true
end

function TelemetryMath.evaluateFtue(joinedAt, completedAt, targetSeconds)
  local joined = finiteNumber(joinedAt)
  local completed = finiteNumber(completedAt)
  local target = finiteNumber(targetSeconds)
  if not joined or not completed or not target or target <= 0 or completed < joined then
    return nil
  end
  local elapsed = completed - joined
  return {
    elapsedSeconds = elapsed,
    withinTarget = elapsed <= target,
  }
end

function TelemetryMath.getFunnelProgress(seen, steps)
  if type(seen) ~= "table" or type(steps) ~= "table" then
    return { completed = 0, total = 0, nextEvent = nil }
  end
  local completed = 0
  local nextEvent = nil
  for _, event in ipairs(steps) do
    if seen[event] == true then
      completed += 1
    elseif not nextEvent then
      nextEvent = event
    end
  end
  return {
    completed = completed,
    total = #steps,
    nextEvent = nextEvent,
  }
end

return TelemetryMath

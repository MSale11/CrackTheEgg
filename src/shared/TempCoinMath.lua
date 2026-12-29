local TempCoinMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

local function positiveInteger(value)
  local number = finiteNumber(value)
  if not number or number <= 0 or number % 1 ~= 0 then
    return nil
  end
  return number
end

function TempCoinMath.isAuthorized(config, userId, creatorId, isStudio)
  if type(config) ~= "table" or config.Enabled ~= true then
    return false
  end
  local playerId = finiteNumber(userId)
  if isStudio == true and playerId and playerId < 0 and playerId % 1 == 0 then
    return true
  end
  local ownerId = positiveInteger(creatorId)
  return playerId ~= nil and ownerId ~= nil and playerId > 0 and playerId % 1 == 0 and playerId == ownerId
end

function TempCoinMath.grant(config, data)
  if type(config) ~= "table" or type(data) ~= "table" or config.Enabled ~= true then
    return { ok = false, reason = "InvalidData" }
  end
  local amount = positiveInteger(config.CoinsPerClick)
  local current = finiteNumber(data.coins)
  if not amount or not current or current < 0 or current % 1 ~= 0 then
    return { ok = false, reason = "InvalidData" }
  end
  local updated = current + amount
  if not finiteNumber(updated) then
    return { ok = false, reason = "InvalidData" }
  end
  data.coins = updated
  return { ok = true, granted = amount, coins = updated }
end

return TempCoinMath

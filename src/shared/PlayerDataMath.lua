local PlayerDataMath = {}

local function normalizeCount(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return 0
  end
  return math.max(0, math.floor(number))
end

function PlayerDataMath.migrateV7(data)
  if type(data) ~= "table" then
    return data
  end
  data.eggs = nil
  data.submittedEggId = nil
  data.autoRefill = nil
  data.tierShield = nil
  data.pityCharm = nil
  data.serverLuckUntil = nil
  data.starterPackClaimed = nil
  data.starterLuckUntil = nil
  return data
end

function PlayerDataMath.migrateV8(data, config)
  if type(data) ~= "table" then
    return data
  end
  local playerLevel = type(config) == "table" and type(config.PlayerLevel) == "table" and config.PlayerLevel or nil
  local xpPerHatch = normalizeCount(playerLevel and playerLevel.XpPerHatch)
  local version = tonumber(data.version) or 0
  if version < 8 and data.xp == nil then
    data.xp = normalizeCount(data.totalHatches) * xpPerHatch
  end
  data.xp = normalizeCount(data.xp)
  return data
end

function PlayerDataMath.deepCopy(value)
  if type(value) ~= "table" then
    return value
  end
  local copy = {}
  for key, child in pairs(value) do
    copy[key] = PlayerDataMath.deepCopy(child)
  end
  return copy
end

local function restoreData(data, backup)
  for key in pairs(data) do
    data[key] = nil
  end
  for key, value in pairs(backup) do
    data[key] = value
  end
end

function PlayerDataMath.updateAtomic(data, mutator)
  if type(data) ~= "table" or type(mutator) ~= "function" then
    return false, "InvalidAtomicMutation"
  end
  local backup = PlayerDataMath.deepCopy(data)
  local ok, result = pcall(mutator, data)
  if not ok then
    restoreData(data, backup)
    return false, result
  end
  return true, result
end

return PlayerDataMath

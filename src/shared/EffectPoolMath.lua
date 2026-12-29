local EffectPoolMath = {}

local function removeIdentity(collection, entry)
  for index, candidate in ipairs(collection) do
    if candidate == entry then
      table.remove(collection, index)
      return true
    end
  end
  return false
end

function EffectPoolMath.newPool(limit)
  local normalized = tonumber(limit)
  if not normalized or normalized < 1 or normalized ~= math.floor(normalized) then
    return nil
  end
  return {
    Limit = normalized,
    Total = 0,
    NextId = 0,
    Active = {},
    Available = {},
  }
end

function EffectPoolMath.release(pool, entry, generation, onRelease)
  if type(pool) ~= "table" or type(entry) ~= "table" or entry.Active ~= true then
    return false
  end
  if generation ~= nil and entry.Generation ~= generation then
    return false
  end
  if not removeIdentity(pool.Active, entry) then
    return false
  end
  entry.Active = false
  entry.Generation += 1
  if type(onRelease) == "function" then
    onRelease(entry)
  end
  table.insert(pool.Available, entry)
  return true
end

function EffectPoolMath.acquire(pool, callbacks)
  if type(pool) ~= "table" then
    return nil
  end
  callbacks = if type(callbacks) == "table" then callbacks else {}
  local entry = table.remove(pool.Available)
  if not entry and #pool.Active >= pool.Limit then
    local oldest = pool.Active[1]
    EffectPoolMath.release(pool, oldest, nil, callbacks.recycle)
    entry = table.remove(pool.Available)
  end
  if not entry then
    if pool.Total >= pool.Limit then
      return nil
    end
    pool.NextId += 1
    pool.Total += 1
    entry = {
      Id = pool.NextId,
      Generation = 0,
      Active = false,
    }
    if type(callbacks.create) == "function" then
      callbacks.create(entry)
    end
  end
  entry.Active = true
  entry.Generation += 1
  table.insert(pool.Active, entry)
  return entry
end

function EffectPoolMath.discard(pool, entry)
  if type(pool) ~= "table" or type(entry) ~= "table" or entry.Retired == true then
    return false
  end
  local wasActive = removeIdentity(pool.Active, entry)
  local wasAvailable = removeIdentity(pool.Available, entry)
  if not wasActive and not wasAvailable then
    return false
  end
  entry.Active = false
  entry.Retired = true
  entry.Generation += 1
  pool.Total = math.max(0, pool.Total - 1)
  return true
end

return EffectPoolMath

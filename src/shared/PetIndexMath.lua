local PetIndexMath = {}

local function normalizeCount(value, defaultValue)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return defaultValue
  end
  return math.max(0, math.floor(number))
end

local function countKeys(value)
  local count = 0
  for _ in pairs(value) do
    count += 1
  end
  return count
end

local function getRewardCount(value)
  local number = tonumber(value)
  if
    not number
    or number ~= number
    or number == math.huge
    or number == -math.huge
    or number < 0
    or number ~= math.floor(number)
  then
    return nil
  end
  return number
end

function PetIndexMath.getPetIds(eggTiers)
  local petIds = {}
  if type(eggTiers) == "table" and type(eggTiers.Pets) == "table" then
    for petId in pairs(eggTiers.Pets) do
      if type(petId) == "string" then
        table.insert(petIds, petId)
      end
    end
  end
  table.sort(petIds)
  return petIds
end

function PetIndexMath.getActivePetIds(eggTiers)
  local petIds = {}
  for _, petId in ipairs(PetIndexMath.getPetIds(eggTiers)) do
    local definition = eggTiers.Pets[petId]
    if definition and definition.Legacy ~= true then
      table.insert(petIds, petId)
    end
  end
  return petIds
end

local function countActiveProgress(index, eggTiers)
  local count = 0
  for petId, value in pairs(index.progress) do
    local definition = eggTiers.Pets[petId]
    if value == true and definition and definition.Legacy ~= true then
      count += 1
    end
  end
  return count
end

function PetIndexMath.getMilestone(config, milestoneId)
  if type(config) ~= "table" or type(config.Milestones) ~= "table" then
    return nil
  end
  for _, milestone in ipairs(config.Milestones) do
    if milestone.Id == milestoneId then
      return milestone
    end
  end
  return nil
end

local function copyValue(value)
  if type(value) ~= "table" then
    return value
  end
  local copy = {}
  for key, child in pairs(value) do
    copy[key] = copyValue(child)
  end
  return copy
end

local function normalizeDiscovered(value, eggTiers)
  local discovered = {}
  if type(value) ~= "table" then
    return discovered
  end
  for petId, entry in pairs(value) do
    if eggTiers.Pets[petId] then
      local firstAcquiredAt = 0
      local hatchCount = 1
      if type(entry) == "table" then
        firstAcquiredAt = normalizeCount(entry.firstAcquiredAt, 0)
        hatchCount = math.max(1, normalizeCount(entry.hatchCount, 1))
      end
      discovered[petId] = {
        firstAcquiredAt = firstAcquiredAt,
        hatchCount = hatchCount,
      }
    end
  end
  return discovered
end

local function normalizeProgress(value, discovered)
  local progress = {}
  if type(value) ~= "table" then
    return progress
  end
  for petId, entry in pairs(value) do
    if entry == true and discovered[petId] then
      progress[petId] = true
    end
  end
  return progress
end

local function normalizeClaimed(value, config)
  local claimed = {}
  if type(value) ~= "table" then
    return claimed
  end
  for milestoneId, entry in pairs(value) do
    if entry == true and PetIndexMath.getMilestone(config, milestoneId) then
      claimed[milestoneId] = true
    end
  end
  return claimed
end

local function normalizeHistory(value, eggTiers, config)
  local history = {}
  if type(value) ~= "table" then
    return history
  end
  local maximum = if type(config) == "table" then normalizeCount(config.MaxHistory, 10) else 10
  for key, entry in pairs(value) do
    local rebirth = normalizeCount(tonumber(key), 0)
    if rebirth >= 1 and rebirth <= maximum and type(entry) == "table" then
      local discovered = normalizeDiscovered(entry.discovered, eggTiers)
      history[tostring(rebirth)] = {
        rebirth = rebirth,
        completedAt = normalizeCount(entry.completedAt, 0),
        roundHatches = normalizeCount(entry.roundHatches, 0),
        discovered = discovered,
        progress = normalizeProgress(entry.progress, discovered),
        claimed = normalizeClaimed(entry.claimed, config),
      }
    end
  end
  return history
end

local function normalizeIndex(index, eggTiers, config)
  local normalized = {
    discovered = {},
    progress = {},
    claimed = {},
    history = {},
    processedRewards = {},
    roundHatches = 0,
  }
  if type(index) ~= "table" or type(eggTiers) ~= "table" or type(eggTiers.Pets) ~= "table" then
    return normalized
  end
  normalized.discovered = normalizeDiscovered(index.discovered, eggTiers)
  normalized.progress = normalizeProgress(index.progress, normalized.discovered)
  normalized.claimed = normalizeClaimed(index.claimed, config)
  normalized.history = normalizeHistory(index.history, eggTiers, config)
  normalized.roundHatches = normalizeCount(index.roundHatches, 0)
  if type(index.processedRewards) == "table" then
    for rewardUid, value in pairs(index.processedRewards) do
      if type(rewardUid) == "string" and rewardUid ~= "" and value == true then
        normalized.processedRewards[rewardUid] = true
      end
    end
  end
  return normalized
end

function PetIndexMath.ensureData(data, eggTiers, config)
  if type(data) ~= "table" then
    return nil
  end
  data.petIndex = normalizeIndex(data.petIndex, eggTiers, config)
  return data.petIndex
end

function PetIndexMath.getRewardText(milestone)
  local parts = {}
  if (tonumber(milestone.Coins) or 0) > 0 then
    table.insert(parts, string.format("%d Coins", milestone.Coins))
  end
  if (tonumber(milestone.Shards) or 0) > 0 then
    table.insert(parts, string.format("%d Shards", milestone.Shards))
  end
  if (tonumber(milestone.Gems) or 0) > 0 then
    table.insert(parts, string.format("%d Gems", milestone.Gems))
  end
  for _, reward in ipairs(milestone.EggRewards or {}) do
    if (tonumber(reward.Count) or 0) > 0 then
      table.insert(parts, string.format("%d %s", reward.Count, reward.Id))
    end
  end
  if #parts == 0 then
    return "Keine Belohnung"
  end
  return table.concat(parts, " + ")
end

local function buildIndexView(index, eggTiers, config, allowClaim)
  local petIds = PetIndexMath.getPetIds(eggTiers)
  local pets = {}
  for _, petId in ipairs(petIds) do
    local definition = eggTiers.Pets[petId]
    local discovered = index.discovered[petId]
    table.insert(pets, {
      petId = petId,
      displayName = definition.DisplayName or petId,
      element = definition.Element or "Neutral",
      discovered = discovered ~= nil,
      firstAcquiredAt = discovered and discovered.firstAcquiredAt or nil,
      hatchCount = discovered and discovered.hatchCount or 0,
      progressDiscovered = index.progress[petId] == true and definition.Legacy ~= true,
      legacy = definition.Legacy == true,
    })
  end
  local collectionCount = countKeys(index.discovered)
  local progressCount = countActiveProgress(index, eggTiers)
  local total = #petIds
  local progressTotal = #PetIndexMath.getActivePetIds(eggTiers)
  local milestones = {}
  for _, milestone in ipairs(config.Milestones or {}) do
    local claimed = index.claimed[milestone.Id] == true
    local unlocked = progressCount >= (tonumber(milestone.RequiredUnique) or math.huge)
    table.insert(milestones, {
      id = milestone.Id,
      name = milestone.Name or milestone.Id,
      requiredUnique = milestone.RequiredUnique,
      rewardText = PetIndexMath.getRewardText(milestone),
      unlocked = unlocked,
      claimed = claimed,
      canClaim = allowClaim and unlocked and not claimed,
    })
  end
  return {
    collectionCount = collectionCount,
    collectionTotal = total,
    collectionPercent = if total > 0 then math.floor(100 * collectionCount / total + 0.5) else 0,
    progressCount = progressCount,
    progressTotal = progressTotal,
    progressPercent = if progressTotal > 0 then math.floor(100 * progressCount / progressTotal + 0.5) else 0,
    pets = pets,
    milestones = milestones,
  }
end

function PetIndexMath.getSnapshot(data, eggTiers, config)
  local index = PetIndexMath.ensureData(data, eggTiers, config)
  if not index or type(eggTiers) ~= "table" or type(eggTiers.Pets) ~= "table" or type(config) ~= "table" then
    return { ok = false, reason = "InvalidData" }
  end
  local snapshot = buildIndexView(index, eggTiers, config, true)
  snapshot.ok = true
  snapshot.rebirths = normalizeCount(data.rebirths, 0)
  snapshot.roundHatches = normalizeCount(index.roundHatches, 0)
  snapshot.history = {}
  local rebirthNumbers = {}
  for key in pairs(index.history) do
    table.insert(rebirthNumbers, tonumber(key))
  end
  table.sort(rebirthNumbers)
  for _, rebirth in ipairs(rebirthNumbers) do
    local history = index.history[tostring(rebirth)]
    local view = buildIndexView(history, eggTiers, config, false)
    view.rebirth = history.rebirth
    view.completedAt = history.completedAt
    view.roundHatches = history.roundHatches
    table.insert(snapshot.history, view)
  end
  return snapshot
end

local function buildHatchResult(index, petId, eggTiers)
  local discovered = index.discovered[petId]
  return {
    ok = true,
    petId = petId,
    newCollectionEntry = false,
    newProgressEntry = false,
    hatchCount = discovered and discovered.hatchCount or 0,
    collectionCount = countKeys(index.discovered),
    progressCount = countActiveProgress(index, eggTiers),
    collectionTotal = #PetIndexMath.getPetIds(eggTiers),
    progressTotal = #PetIndexMath.getActivePetIds(eggTiers),
  }
end

function PetIndexMath.recordHatch(data, petId, acquiredAt, eggTiers, config, rewardUid)
  local index = PetIndexMath.ensureData(data, eggTiers, config)
  if not index or type(eggTiers) ~= "table" or type(eggTiers.Pets) ~= "table" then
    return { ok = false, reason = "InvalidData" }
  end
  if type(petId) ~= "string" or not eggTiers.Pets[petId] then
    return { ok = false, reason = "UnknownPet" }
  end
  local hasRewardUid = type(rewardUid) == "string" and rewardUid ~= ""
  if hasRewardUid and index.processedRewards[rewardUid] == true then
    local duplicate = buildHatchResult(index, petId, eggTiers)
    duplicate.duplicate = true
    return duplicate
  end
  local timestamp = normalizeCount(acquiredAt, 0)
  local existing = index.discovered[petId]
  local newCollectionEntry = existing == nil
  if newCollectionEntry then
    index.discovered[petId] = {
      firstAcquiredAt = timestamp,
      hatchCount = 1,
    }
  else
    existing.hatchCount += 1
    if existing.firstAcquiredAt <= 0 and timestamp > 0 then
      existing.firstAcquiredAt = timestamp
    end
  end
  local active = eggTiers.Pets[petId].Legacy ~= true
  local newProgressEntry = active and index.progress[petId] ~= true
  if active then
    index.progress[petId] = true
  end
  index.roundHatches += 1
  if hasRewardUid then
    index.processedRewards[rewardUid] = true
  end
  local result = buildHatchResult(index, petId, eggTiers)
  result.newCollectionEntry = newCollectionEntry
  result.newProgressEntry = newProgressEntry
  result.duplicate = false
  return result
end

function PetIndexMath.archiveRebirth(data, completedAt, eggTiers, config)
  local index = PetIndexMath.ensureData(data, eggTiers, config)
  if not index or type(eggTiers) ~= "table" or type(eggTiers.Pets) ~= "table" or type(config) ~= "table" then
    return { ok = false, reason = "InvalidData" }
  end
  local rebirth = normalizeCount(data.rebirths, 0) + 1
  local maximum = normalizeCount(config.MaxHistory, 10)
  if rebirth < 1 or rebirth > maximum then
    return { ok = false, reason = "MaxHistory" }
  end
  local key = tostring(rebirth)
  if index.history[key] then
    return { ok = true, rebirth = rebirth, duplicate = true }
  end
  index.history[key] = {
    rebirth = rebirth,
    completedAt = normalizeCount(completedAt, 0),
    roundHatches = normalizeCount(index.roundHatches, 0),
    discovered = copyValue(index.discovered),
    progress = copyValue(index.progress),
    claimed = copyValue(index.claimed),
  }
  return { ok = true, rebirth = rebirth, duplicate = false }
end

function PetIndexMath.claimReward(data, milestoneId, eggTiers, config)
  local index = PetIndexMath.ensureData(data, eggTiers, config)
  if not index or type(data.eggs) ~= "table" or type(eggTiers) ~= "table" or type(eggTiers.Eggs) ~= "table" then
    return { ok = false, reason = "InvalidData" }
  end
  local milestone = PetIndexMath.getMilestone(config, milestoneId)
  if not milestone then
    return { ok = false, reason = "UnknownMilestone" }
  end
  if index.claimed[milestoneId] then
    return { ok = false, reason = "AlreadyClaimed" }
  end
  local progressCount = countActiveProgress(index, eggTiers)
  local requiredUnique = getRewardCount(milestone.RequiredUnique)
  if not requiredUnique then
    return { ok = false, reason = "InvalidReward" }
  end
  if progressCount < requiredUnique then
    return {
      ok = false,
      reason = "MilestoneLocked",
      requiredUnique = requiredUnique,
      progressCount = progressCount,
    }
  end
  local coins = getRewardCount(milestone.Coins)
  local shards = getRewardCount(milestone.Shards)
  local gems = getRewardCount(milestone.Gems)
  if not coins or not shards or not gems then
    return { ok = false, reason = "InvalidReward" }
  end
  local eggRewards = {}
  for _, reward in ipairs(milestone.EggRewards or {}) do
    local count = getRewardCount(reward.Count)
    if type(reward.Id) ~= "string" or not eggTiers.Eggs[reward.Id] or not count or count < 1 then
      return { ok = false, reason = "InvalidReward" }
    end
    table.insert(eggRewards, { Id = reward.Id, Count = count })
  end
  index.claimed[milestoneId] = true
  data.coins = normalizeCount(data.coins, 0) + coins
  data.shards = normalizeCount(data.shards, 0) + shards
  data.gems = normalizeCount(data.gems, 0) + gems
  for _, reward in ipairs(eggRewards) do
    data.eggs[reward.Id] = normalizeCount(data.eggs[reward.Id], 0) + reward.Count
  end
  return {
    ok = true,
    milestoneId = milestoneId,
    rewardText = PetIndexMath.getRewardText(milestone),
    coins = coins,
    shards = shards,
    gems = gems,
    eggRewards = eggRewards,
    progressCount = progressCount,
  }
end

return PetIndexMath

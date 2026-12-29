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

local function normalizeIndex(index, eggTiers, config)
  local normalized = {
    discovered = {},
    progress = {},
    claimed = {},
  }
  if type(index) ~= "table" or type(eggTiers) ~= "table" or type(eggTiers.Pets) ~= "table" then
    return normalized
  end
  local discovered = if type(index.discovered) == "table" then index.discovered else {}
  for petId, entry in pairs(discovered) do
    if eggTiers.Pets[petId] then
      local firstAcquiredAt = 0
      local hatchCount = 1
      if type(entry) == "table" then
        firstAcquiredAt = normalizeCount(entry.firstAcquiredAt, 0)
        hatchCount = math.max(1, normalizeCount(entry.hatchCount, 1))
      end
      normalized.discovered[petId] = {
        firstAcquiredAt = firstAcquiredAt,
        hatchCount = hatchCount,
      }
    end
  end
  local progress = if type(index.progress) == "table" then index.progress else {}
  for petId, value in pairs(progress) do
    if value == true and normalized.discovered[petId] then
      normalized.progress[petId] = true
    end
  end
  local claimed = if type(index.claimed) == "table" then index.claimed else {}
  for milestoneId, value in pairs(claimed) do
    if value == true and PetIndexMath.getMilestone(config, milestoneId) then
      normalized.claimed[milestoneId] = true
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

function PetIndexMath.getSnapshot(data, eggTiers, config)
  local index = PetIndexMath.ensureData(data, eggTiers, config)
  if not index or type(eggTiers) ~= "table" or type(eggTiers.Pets) ~= "table" or type(config) ~= "table" then
    return { ok = false, reason = "InvalidData" }
  end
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
      canClaim = unlocked and not claimed,
    })
  end
  return {
    ok = true,
    rebirths = normalizeCount(data.rebirths, 0),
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

function PetIndexMath.recordHatch(data, petId, acquiredAt, eggTiers, config)
  local index = PetIndexMath.ensureData(data, eggTiers, config)
  if not index or type(eggTiers) ~= "table" or type(eggTiers.Pets) ~= "table" then
    return { ok = false, reason = "InvalidData" }
  end
  if type(petId) ~= "string" or not eggTiers.Pets[petId] then
    return { ok = false, reason = "UnknownPet" }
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
  return {
    ok = true,
    petId = petId,
    newCollectionEntry = newCollectionEntry,
    newProgressEntry = newProgressEntry,
    hatchCount = index.discovered[petId].hatchCount,
    collectionCount = countKeys(index.discovered),
    progressCount = countActiveProgress(index, eggTiers),
    collectionTotal = #PetIndexMath.getPetIds(eggTiers),
    progressTotal = #PetIndexMath.getActivePetIds(eggTiers),
  }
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

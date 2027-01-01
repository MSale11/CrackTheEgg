local HatchRewardMath = {}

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

local function hasRewardUid(reward)
  return type(reward) == "table" and type(reward.petUid) == "string" and reward.petUid ~= ""
end

local function hasPetUid(pet)
  return type(pet) == "table" and type(pet.uid) == "string" and pet.uid ~= ""
end

local function needsUidRepair(value, pet)
  if type(value) ~= "table" then
    return false
  end
  local uid = if pet then value.uid else value.petUid
  return uid == nil or uid == ""
end

local function isSameReward(left, right)
  if type(left) ~= "table" or type(right) ~= "table" then
    return false
  end
  if hasRewardUid(left) and hasRewardUid(right) then
    return left.petUid == right.petUid
  end
  if type(left.petId) ~= "string" or left.petId ~= right.petId then
    return false
  end
  if left.cycleId ~= nil or right.cycleId ~= nil then
    return left.cycleId == right.cycleId and left.acquiredAt == right.acquiredAt
  end
  return left.acquiredAt ~= nil and left.acquiredAt == right.acquiredAt
end

local function isValidReward(reward)
  if type(reward) ~= "table" or type(reward.petId) ~= "string" or reward.petId == "" then
    return false
  end
  return hasRewardUid(reward) or type(reward.acquiredAt) == "number"
end

local function finiteNumber(value)
  local number = tonumber(value)
  if number == nil or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

local function appendIdentityField(parts, key, value)
  local encoded = type(value) .. ":" .. tostring(value)
  table.insert(parts, key .. "=" .. tostring(#encoded) .. ":" .. encoded)
end

local function hashIdentity(value, seed, multiplier)
  local hash = seed
  for index = 1, #value do
    hash = bit32.band(hash * multiplier + string.byte(value, index), 0xffffffff)
  end
  return hash
end

function HatchRewardMath.hasRewardUid(reward)
  return hasRewardUid(reward)
end

function HatchRewardMath.getLegacyUid(reward, config)
  if type(reward) ~= "table" or type(reward.petId) ~= "string" or reward.petId == "" then
    return nil
  end
  local acquiredAt = finiteNumber(reward.acquiredAt)
  if not acquiredAt then
    return nil
  end
  local parts = {}
  appendIdentityField(parts, "petId", reward.petId)
  appendIdentityField(parts, "acquiredAt", string.format("%.17g", acquiredAt))
  appendIdentityField(parts, "rarity", reward.rarity or "Common")
  appendIdentityField(parts, "tier", string.format("%.17g", finiteNumber(reward.tier) or 1))
  appendIdentityField(parts, "variant", reward.variant or "Base")
  appendIdentityField(parts, "trait", reward.trait or "")
  local identity = table.concat(parts, "|")
  local first = hashIdentity(identity, 5381, 33)
  local second = hashIdentity(identity, 52711, 65599)
  local prefix = type(config) == "table" and type(config.LegacyUidPrefix) == "string" and config.LegacyUidPrefix
    or "legacy-v1"
  return string.format("%s-%08x%08x", prefix, first, second)
end

local function ensureStorage(data)
  if type(data) ~= "table" then
    return nil
  end
  if type(data.petIndex) ~= "table" then
    data.petIndex = {}
  end
  local index = data.petIndex
  if type(index.processedRewards) ~= "table" then
    index.processedRewards = {}
  end
  if type(index.quarantinedRewards) ~= "table" then
    index.quarantinedRewards = {}
  end
  if type(index.quarantinedPets) ~= "table" then
    index.quarantinedPets = {}
  end
  return index
end

local function collectUsedUids(data)
  local used = {}
  if type(data.pets) == "table" then
    for _, pet in ipairs(data.pets) do
      if hasPetUid(pet) then
        used[pet.uid] = true
      end
    end
  end
  if type(data.pendingRewards) == "table" then
    for _, reward in ipairs(data.pendingRewards) do
      if hasRewardUid(reward) then
        used[reward.petUid] = true
      end
    end
  end
  return used
end

local function quarantinePet(data, index, petIndex, reason)
  local pet = table.remove(data.pets, index)
  table.insert(petIndex.quarantinedPets, {
    reason = reason,
    pet = copyValue(pet),
  })
end

local function quarantineReward(data, index, petIndex, reason)
  local reward = table.remove(data.pendingRewards, index)
  table.insert(petIndex.quarantinedRewards, {
    reason = reason,
    reward = copyValue(reward),
  })
end

local function remapEquipment(data, repairs, ambiguous)
  if type(data.slots) ~= "table" or type(data.slots.equipped) ~= "table" then
    return
  end
  for slotIndex, equippedUid in pairs(data.slots.equipped) do
    if not ambiguous[equippedUid] and repairs[equippedUid] ~= nil then
      data.slots.equipped[slotIndex] = repairs[equippedUid]
    end
  end
end

function HatchRewardMath.migrateLegacyData(data, config)
  local result = {
    petsRepaired = 0,
    petsQuarantined = 0,
    rewardsRepaired = 0,
    rewardsQuarantined = 0,
  }
  local petIndex = ensureStorage(data)
  if not petIndex or type(data.pets) ~= "table" or type(data.pendingRewards) ~= "table" then
    return result
  end

  local usedUids = collectUsedUids(data)
  local legacyBases = {}
  local equipmentRepairs = {}
  local equipmentRepairCounts = {}
  local petIndexInInventory = 1
  while petIndexInInventory <= #data.pets do
    local pet = data.pets[petIndexInInventory]
    if hasPetUid(pet) then
      petIndexInInventory += 1
    elseif not needsUidRepair(pet, true) then
      quarantinePet(data, petIndexInInventory, petIndex, "InvalidLegacyPetUid")
      result.petsQuarantined += 1
    else
      local baseUid = HatchRewardMath.getLegacyUid(pet, config)
      if not baseUid then
        quarantinePet(data, petIndexInInventory, petIndex, "InvalidLegacyPetIdentity")
        result.petsQuarantined += 1
      elseif
        petIndex.processedRewards[baseUid] == true
        or (usedUids[baseUid] == true and legacyBases[baseUid] ~= true)
      then
        quarantinePet(data, petIndexInInventory, petIndex, "LegacyPetUidCollision")
        result.petsQuarantined += 1
      else
        local newUid = baseUid
        local suffix = 2
        while usedUids[newUid] == true or petIndex.processedRewards[newUid] == true do
          newUid = string.format("%s-%d", baseUid, suffix)
          suffix += 1
        end
        local oldUid = pet.uid
        pet.uid = newUid
        usedUids[newUid] = true
        legacyBases[baseUid] = true
        if oldUid ~= nil then
          equipmentRepairs[oldUid] = newUid
          equipmentRepairCounts[oldUid] = (equipmentRepairCounts[oldUid] or 0) + 1
        end
        result.petsRepaired += 1
        petIndexInInventory += 1
      end
    end
  end

  local ambiguousEquipment = {}
  for oldUid, count in pairs(equipmentRepairCounts) do
    if count > 1 then
      ambiguousEquipment[oldUid] = true
      equipmentRepairs[oldUid] = nil
    end
  end
  remapEquipment(data, equipmentRepairs, ambiguousEquipment)

  local baseCounts = {}
  for _, reward in ipairs(data.pendingRewards) do
    if needsUidRepair(reward, false) then
      local baseUid = HatchRewardMath.getLegacyUid(reward, config)
      if baseUid then
        baseCounts[baseUid] = (baseCounts[baseUid] or 0) + 1
      end
    end
  end

  local rewardIndex = 1
  while rewardIndex <= #data.pendingRewards do
    local reward = data.pendingRewards[rewardIndex]
    if hasRewardUid(reward) then
      rewardIndex += 1
    elseif not needsUidRepair(reward, false) then
      quarantineReward(data, rewardIndex, petIndex, "InvalidLegacyRewardUid")
      result.rewardsQuarantined += 1
    else
      local baseUid = HatchRewardMath.getLegacyUid(reward, config)
      if not baseUid then
        quarantineReward(data, rewardIndex, petIndex, "InvalidLegacyRewardIdentity")
        result.rewardsQuarantined += 1
      elseif baseCounts[baseUid] and baseCounts[baseUid] > 1 then
        quarantineReward(data, rewardIndex, petIndex, "AmbiguousLegacyReward")
        result.rewardsQuarantined += 1
      elseif petIndex.processedRewards[baseUid] == true then
        quarantineReward(data, rewardIndex, petIndex, "LegacyRewardAlreadyProcessed")
        result.rewardsQuarantined += 1
      elseif usedUids[baseUid] == true then
        quarantineReward(data, rewardIndex, petIndex, "LegacyRewardUidCollision")
        result.rewardsQuarantined += 1
      else
        reward.petUid = baseUid
        usedUids[baseUid] = true
        legacyBases[baseUid] = true
        result.rewardsRepaired += 1
        rewardIndex += 1
      end
    end
  end

  return result
end

function HatchRewardMath.findIndex(pendingRewards, reward)
  if type(pendingRewards) ~= "table" or not isValidReward(reward) then
    return nil
  end
  for index, candidate in ipairs(pendingRewards) do
    if isSameReward(candidate, reward) then
      return index
    end
  end
  return nil
end

function HatchRewardMath.enqueue(pendingRewards, reward, processedRewards)
  if type(pendingRewards) ~= "table" or not isValidReward(reward) then
    return false
  end
  if hasRewardUid(reward) and type(processedRewards) == "table" and processedRewards[reward.petUid] == true then
    return false
  end
  if HatchRewardMath.findIndex(pendingRewards, reward) then
    return false
  end
  table.insert(pendingRewards, copyValue(reward))
  return true
end

function HatchRewardMath.acknowledge(data, reward)
  if type(data) ~= "table" or type(data.pendingRewards) ~= "table" then
    return false
  end
  local index = HatchRewardMath.findIndex(data.pendingRewards, reward)
  if not index then
    return false
  end
  table.remove(data.pendingRewards, index)
  return true
end

return HatchRewardMath

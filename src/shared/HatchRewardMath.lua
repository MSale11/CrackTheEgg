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

function HatchRewardMath.enqueue(pendingRewards, reward)
  if type(pendingRewards) ~= "table" or not isValidReward(reward) then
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
  if hasRewardUid(reward) and type(data.petIndex) == "table" then
    local processed = data.petIndex.processedRewards
    if type(processed) == "table" then
      processed[reward.petUid] = nil
    end
  end
  return true
end

return HatchRewardMath

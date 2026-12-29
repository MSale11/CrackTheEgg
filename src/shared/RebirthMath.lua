local RebirthMath = {}

local function normalizeCount(value)
  return math.max(0, math.floor(tonumber(value) or 0))
end

local function getBonusCount(rebirths, config)
  return math.min(config.BonusCapRebirths, normalizeCount(rebirths))
end

function RebirthMath.getDamageMultiplier(rebirths, config)
  return 1 + getBonusCount(rebirths, config) * config.DamageBonusPerRebirth
end

function RebirthMath.getCoinMultiplier(rebirths, config)
  return 1 + getBonusCount(rebirths, config) * config.CoinBonusPerRebirth
end

function RebirthMath.getStatus(data, config, cycleInProgress)
  if type(data) ~= "table" or type(config) ~= "table" then
    return { ok = false, reason = "InvalidData" }
  end
  local rebirths = normalizeCount(data.rebirths)
  local totalHatches = normalizeCount(data.totalHatches)
  local coins = normalizeCount(data.coins)
  local pendingRewards = if type(data.pendingRewards) == "table" then #data.pendingRewards else 0
  local requiredHatches = config.BaseHatchRequirement + config.HatchRequirementStep * rebirths
  local coinCost = config.BaseCoinCost + config.CoinCostStep * rebirths
  local status = {
    ok = true,
    rebirths = rebirths,
    totalHatches = totalHatches,
    coins = coins,
    requiredHatches = requiredHatches,
    coinCost = coinCost,
    damageMultiplier = RebirthMath.getDamageMultiplier(rebirths, config),
    coinMultiplier = RebirthMath.getCoinMultiplier(rebirths, config),
    nextDamageMultiplier = RebirthMath.getDamageMultiplier(rebirths + 1, config),
    nextCoinMultiplier = RebirthMath.getCoinMultiplier(rebirths + 1, config),
    cycleInProgress = cycleInProgress == true,
    hasPendingRewards = pendingRewards > 0,
    maxReached = rebirths >= config.MaxRebirths,
    canRebirth = false,
  }
  local reason = nil
  if status.maxReached then
    reason = "MaxRebirth"
  elseif status.cycleInProgress then
    reason = "CycleActive"
  elseif status.hasPendingRewards then
    reason = "RewardsPending"
  elseif totalHatches < requiredHatches then
    reason = "HatchesRequired"
  elseif coins < coinCost then
    reason = "NotEnoughCoins"
  end
  status.reason = reason
  status.canRebirth = reason == nil
  return status
end

function RebirthMath.applyRebirth(data, config, gameConfig, cycleInProgress, beforeReset)
  local status = RebirthMath.getStatus(data, config, cycleInProgress)
  if not status.ok then
    return status
  end
  if not status.canRebirth then
    return {
      ok = false,
      reason = status.reason,
      requiredHatches = status.requiredHatches,
      coinCost = status.coinCost,
    }
  end
  if type(gameConfig) ~= "table" or type(data.slots) ~= "table" or type(data.cannon) ~= "table" then
    return { ok = false, reason = "InvalidData" }
  end
  if beforeReset ~= nil then
    local archiveOk, archiveResult = pcall(beforeReset, data)
    if not archiveOk or (type(archiveResult) == "table" and archiveResult.ok == false) then
      return { ok = false, reason = "ArchiveFailed" }
    end
  end
  local unlockedSlots = normalizeCount(data.slots.unlocked)
  data.rebirths = status.rebirths + 1
  data.coins = 0
  data.pets = {}
  data.traitItems = {}
  data.slots.unlocked = unlockedSlots
  data.slots.equipped = {}
  data.cannon = {
    caliber = 1,
    fireRate = 1,
    shellBreaker = 1,
    autoFire = 0,
  }
  data.eggs = {
    [gameConfig.StarterEggId] = gameConfig.StartingEggs,
  }
  data.submittedEggId = gameConfig.StarterEggId
  data.autoRefill = true
  local petIndex = if type(data.petIndex) == "table" then data.petIndex else { discovered = {} }
  petIndex.progress = {}
  petIndex.claimed = {}
  petIndex.roundHatches = 0
  data.petIndex = petIndex
  return {
    ok = true,
    applied = true,
    rebirths = data.rebirths,
    damageMultiplier = RebirthMath.getDamageMultiplier(data.rebirths, config),
    coinMultiplier = RebirthMath.getCoinMultiplier(data.rebirths, config),
  }
end

return RebirthMath

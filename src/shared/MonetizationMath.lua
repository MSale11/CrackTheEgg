local MonetizationMath = {}

local function normalizeCount(value)
  return math.max(0, math.floor(tonumber(value) or 0))
end

local function isConfigured(offer)
  return type(offer) == "table" and type(offer.StoreId) == "number" and offer.StoreId > 0 and offer.StoreId % 1 == 0
end

local function getPassOwnership(data, offerId)
  if type(data) ~= "table" or type(data.monetization) ~= "table" or type(data.monetization.passes) ~= "table" then
    return false
  end
  return data.monetization.passes[offerId] == true
end

function MonetizationMath.isConfigured(offer)
  return isConfigured(offer)
end

function MonetizationMath.isPassOwned(data, offerId)
  return getPassOwnership(data, offerId)
end

function MonetizationMath.getDamageMultiplier(passOwned, config)
  return if passOwned == true then config.Effects.DoubleDamageMultiplier else 1
end

function MonetizationMath.getCoinMultiplier(passOwned, config)
  return if passOwned == true then config.Effects.DoubleCoinsMultiplier else 1
end

function MonetizationMath.getShellBreakerMultiplier(passOwned, config)
  return if passOwned == true then config.Effects.SuperCannonShellBreakerMultiplier else 1
end

function MonetizationMath.getWeakspotRadius(baseRadius, passOwned, config)
  local radius = math.max(0, tonumber(baseRadius) or 0)
  return if passOwned == true then radius * config.Effects.SuperCannonWeakspotRadiusMultiplier else radius
end

function MonetizationMath.shouldAutoRefill(data, passOwned)
  return passOwned == true or (type(data) == "table" and data.autoRefill == true)
end

function MonetizationMath.getLuckBonus(data, serverLuckUntil, now, config)
  local timestamp = tonumber(now) or 0
  local personalUntil = type(data) == "table" and tonumber(data.starterLuckUntil) or 0
  local legacyUntil = type(data) == "table" and tonumber(data.serverLuckUntil) or 0
  local serverUntil = tonumber(serverLuckUntil) or 0
  if personalUntil > timestamp or legacyUntil > timestamp or serverUntil > timestamp then
    return config.Effects.LuckBonus
  end
  return 0
end

function MonetizationMath.applyTeamSlotPass(data, passOwned, storeId)
  if type(data) ~= "table" or type(data.slots) ~= "table" then
    return { ok = false, reason = "InvalidData", changed = false }
  end
  if type(data.monetization) ~= "table" then
    data.monetization = { passes = {}, passStoreIds = {} }
  end
  if type(data.monetization.passes) ~= "table" then
    data.monetization.passes = {}
  end
  if type(data.monetization.passStoreIds) ~= "table" then
    data.monetization.passStoreIds = {}
  end
  local enabled = passOwned == true
  local changed = data.monetization.passes.TeamSlots ~= enabled or data.monetization.passStoreIds.TeamSlots ~= storeId
  data.monetization.passes.TeamSlots = enabled
  data.monetization.passStoreIds.TeamSlots = storeId
  return { ok = true, changed = changed, passSlotsUnlocked = enabled }
end

function MonetizationMath.evaluateDownAverageProtection(data, submittedTier, effectiveTier, config)
  local submitted = normalizeCount(submittedTier)
  local effective = normalizeCount(effectiveTier)
  local result = {
    rewardTier = effective,
    pityBonus = 0,
    consumeTierShield = false,
    consumePityCharm = false,
  }
  if type(data) ~= "table" or submitted == 0 or effective == 0 or submitted - effective < 1 then
    return result
  end
  if normalizeCount(data.tierShield) > 0 then
    result.rewardTier = submitted
    result.consumeTierShield = true
  elseif normalizeCount(data.pityCharm) > 0 then
    result.pityBonus = config.Effects.PityCharmPity
    result.consumePityCharm = true
  end
  return result
end

function MonetizationMath.applyDownAverageProtection(data, protection)
  if type(data) ~= "table" or type(protection) ~= "table" then
    return { ok = false, reason = "InvalidData" }
  end
  if protection.consumeTierShield and normalizeCount(data.tierShield) > 0 then
    data.tierShield -= 1
  elseif protection.consumePityCharm and normalizeCount(data.pityCharm) > 0 then
    data.pityCharm -= 1
  else
    return { ok = false, reason = "ConsumableUnavailable" }
  end
  return { ok = true }
end

function MonetizationMath.createStarterPet(config, uid, acquiredAt)
  if type(uid) ~= "string" or uid == "" then
    return nil
  end
  local starter = config.StarterPet
  return {
    uid = uid,
    petId = starter.PetId,
    rarity = starter.Rarity,
    tier = starter.Tier,
    variant = starter.Variant,
    acquiredAt = tonumber(acquiredAt) or 0,
  }
end

function MonetizationMath.applyStarterPack(data, pet, now, gameConfig, config, availableSlots)
  if type(data) ~= "table" or type(pet) ~= "table" or data.starterPackClaimed == true then
    return { ok = false, reason = "AlreadyClaimed", changed = false }
  end
  if type(data.pets) ~= "table" or type(data.slots) ~= "table" or type(data.slots.equipped) ~= "table" then
    return { ok = false, reason = "InvalidData", changed = false }
  end
  for _, existing in ipairs(data.pets) do
    if type(existing) == "table" and existing.uid == pet.uid then
      return { ok = false, reason = "DuplicatePet", changed = false }
    end
  end
  data.starterPackClaimed = true
  data.starterLuckUntil =
    math.max(tonumber(data.starterLuckUntil) or 0, (tonumber(now) or 0) + config.Effects.StarterLuckDuration)
  table.insert(data.pets, pet)
  data.slots.unlocked = math.clamp(normalizeCount(data.slots.unlocked), 1, gameConfig.Slots.MaxSlots)
  local assignedSlot = nil
  local slots = availableSlots
  if type(slots) ~= "table" then
    slots = {}
    for slotIndex = 1, data.slots.unlocked do
      table.insert(slots, slotIndex)
    end
  end
  for _, slotIndex in ipairs(slots) do
    if not data.slots.equipped[slotIndex] then
      data.slots.equipped[slotIndex] = pet.uid
      assignedSlot = slotIndex
      break
    end
  end
  return { ok = true, changed = true, petUid = pet.uid, slotIndex = assignedSlot }
end

function MonetizationMath.isOfferVisible(offer, state)
  if type(offer) ~= "table" then
    return false
  end
  local context = offer.Context
  if context == nil then
    return true
  end
  if type(state) ~= "table" then
    return false
  end
  if context == "SlotContext" then
    return state.lockedSlot == true or state.inventoryFull == true
  elseif context == "TierWarning" then
    return state.tierWarning == true
  end
  return false
end

function MonetizationMath.getOfferStatus(offer, state, owned)
  if not isConfigured(offer) then
    return { ok = false, reason = "NotConfigured", visible = MonetizationMath.isOfferVisible(offer, state) }
  end
  if not MonetizationMath.isOfferVisible(offer, state) then
    return { ok = false, reason = "ContextRequired", visible = false }
  end
  if owned == true then
    return { ok = false, reason = "AlreadyOwned", visible = true }
  end
  return { ok = true, visible = true }
end

return MonetizationMath

local MonetizationMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

local function normalizeCount(value)
  return math.max(0, math.floor(finiteNumber(value) or 0))
end

local function isConfigured(offer)
  return type(offer) == "table" and type(offer.StoreId) == "number" and offer.StoreId > 0 and offer.StoreId % 1 == 0
end

local function getPassOwnership(data, offerId)
  return type(data) == "table"
    and type(data.monetization) == "table"
    and type(data.monetization.passes) == "table"
    and data.monetization.passes[offerId] == true
end

function MonetizationMath.isConfigured(offer)
  return isConfigured(offer)
end

function MonetizationMath.isPassOwned(data, offerId)
  return getPassOwnership(data, offerId)
end

function MonetizationMath.getDamageMultiplier(individualOwned, bundleOwned, config)
  return if individualOwned == true or bundleOwned == true then config.Effects.DamageMultiplier else 1
end

function MonetizationMath.getCoinMultiplier(individualOwned, bundleOwned, config)
  return if individualOwned == true or bundleOwned == true then config.Effects.CoinMultiplier else 1
end

function MonetizationMath.getAutoFireDamageMultiplier(masteryOwned, baseMultiplier, config)
  return if masteryOwned == true then config.Effects.AutoTurretMasteryMultiplier else baseMultiplier
end

function MonetizationMath.normalizeLuckEntry(value, now, cap)
  local maximum = math.max(0, normalizeCount(cap))
  local timestamp = finiteNumber(now) or 0
  local expiresAt = if type(value) == "table" then math.max(0, finiteNumber(value.expiresAt) or 0) else 0
  local stacks = if type(value) == "table" then normalizeCount(value.stacks) else 0
  return {
    expiresAt = expiresAt,
    stacks = if expiresAt > timestamp then math.min(maximum, stacks) else 0,
  }
end

function MonetizationMath.getLuckStacks(value, now, cap)
  return MonetizationMath.normalizeLuckEntry(value, now, cap).stacks
end

function MonetizationMath.getLuckRemaining(value, now)
  local expiresAt = if type(value) == "table" then finiteNumber(value.expiresAt) or 0 else 0
  return math.max(0, expiresAt - (finiteNumber(now) or 0))
end

function MonetizationMath.addLuckPurchase(value, now, duration, cap)
  local timestamp = finiteNumber(now) or 0
  local maximum = math.max(0, normalizeCount(cap))
  local current = MonetizationMath.normalizeLuckEntry(value, timestamp, maximum)
  local remaining = MonetizationMath.getLuckRemaining(current, timestamp)
  return {
    expiresAt = timestamp + remaining + math.max(0, finiteNumber(duration) or 0),
    stacks = math.min(maximum, current.stacks + 1),
  }
end

function MonetizationMath.combineLuck(entries, now, cap)
  local maximum = math.max(0, normalizeCount(cap))
  local total = 0
  for _, entry in pairs(entries or {}) do
    total += MonetizationMath.getLuckStacks(entry, now, maximum)
  end
  return math.min(maximum, total)
end

function MonetizationMath.ensureData(data, config, now)
  if type(data) ~= "table" then
    return nil
  end
  if type(data.monetization) ~= "table" then
    data.monetization = {}
  end
  local monetization = data.monetization
  if type(monetization.passes) ~= "table" then
    monetization.passes = {}
  end
  if type(monetization.passStoreIds) ~= "table" then
    monetization.passStoreIds = {}
  end
  local purchased = normalizeCount(monetization.teamSlotsPurchased)
  if monetization.passes.TeamSlots == true then
    purchased = config.Effects.TeamSlotCount
  end
  monetization.teamSlotsPurchased = math.min(config.Effects.TeamSlotCount, purchased)
  for offerId in pairs(monetization.passes) do
    local offer = config.Offers[offerId]
    if not offer or offer.Kind ~= "Pass" then
      monetization.passes[offerId] = nil
      monetization.passStoreIds[offerId] = nil
    end
  end
  for offerId in pairs(monetization.passStoreIds) do
    local offer = config.Offers[offerId]
    if not offer or offer.Kind ~= "Pass" then
      monetization.passStoreIds[offerId] = nil
    end
  end
  monetization.serverLuck =
    MonetizationMath.normalizeLuckEntry(monetization.serverLuck, now, config.Effects.ServerLuckCap)
  monetization.rarityLuck =
    MonetizationMath.normalizeLuckEntry(monetization.rarityLuck, now, config.Effects.RarityLuckCap)
  return monetization
end

function MonetizationMath.isOfferVisible(offer, _state)
  return type(offer) == "table" and type(offer.Id) == "string"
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
  if type(offer.TeamSlotIndex) == "number" then
    local teamStatus = type(state) == "table"
        and type(state.teamSlotStatus) == "table"
        and state.teamSlotStatus[offer.TeamSlotIndex]
      or nil
    return {
      ok = type(teamStatus) == "table" and teamStatus.ok == true,
      reason = if type(teamStatus) == "table" then teamStatus.reason else "TeamSlotSequence",
      visible = true,
    }
  end
  if type(state) == "table" and offer.BundleCategory ~= nil and state.bundleOwned == true then
    return { ok = false, reason = "IncludedInBundle", visible = true }
  end
  if
    type(state) == "table"
    and offer.Id == "CombatBundle"
    and state.coinBoostOwned == true
    and state.damageBoostOwned == true
  then
    return { ok = false, reason = "BundleRedundant", visible = true }
  end
  return { ok = true, visible = true }
end

return MonetizationMath

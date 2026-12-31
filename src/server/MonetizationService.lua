local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local CannonConfig = require(Shared.CannonConfig)
local MonetizationConfig = require(Shared.MonetizationConfig)
local MonetizationMath = require(Shared.MonetizationMath)
local PetCombatMath = require(Shared.PetCombatMath)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local RemoteValidation = require(script.Parent.RemoteValidation)

local MonetizationService = {
  Changed = Instance.new("BindableEvent"),
}

local remotes = {}
local initialized = false
local lastRefreshAt = {}
local lastPromptAt = {}
local promptInFlight = {}

local function getData(player)
  local ok, data = pcall(DataManager.getData, player)
  if not ok or type(data) ~= "table" then
    return nil
  end
  MonetizationMath.ensureData(data, MonetizationConfig, os.time())
  return data
end

local function getReadData(player)
  local ok, data = pcall(DataManager.getData, player)
  if not ok then
    ok, data = pcall(DataManager.getDataSnapshot, player)
  end
  if not ok or type(data) ~= "table" then
    return nil
  end
  MonetizationMath.ensureData(data, MonetizationConfig, os.time())
  return data
end

local function getOffer(offerId)
  return MonetizationConfig.getOffer(offerId)
end

local function isPassOwnedInData(data, offer)
  if not offer or offer.Kind ~= "Pass" or not MonetizationMath.isConfigured(offer) or not data then
    return false
  end
  local monetization = data.monetization
  return type(monetization) == "table"
    and monetization.passes[offer.Id] == true
    and monetization.passStoreIds[offer.Id] == offer.StoreId
end

local function isPassOwned(player, offerId)
  return isPassOwnedInData(getData(player), getOffer(offerId))
end

local function computeServerLuckBonus()
  local entries = {}
  for _, player in ipairs(Players:GetPlayers()) do
    local data = getReadData(player)
    if data then
      table.insert(entries, data.monetization.serverLuck)
    end
  end
  return MonetizationMath.combineLuck(entries, os.time(), MonetizationConfig.Effects.ServerLuckCap)
end

local function computeRarityLuckBonus(player, data)
  local resolved = data or getReadData(player)
  if not resolved then
    return 0
  end
  return MonetizationMath.getLuckStacks(
    resolved.monetization.rarityLuck,
    os.time(),
    MonetizationConfig.Effects.RarityLuckCap
  )
end

local function getContext(data)
  local teamSlotStatus = {}
  for purchaseIndex = 1, MonetizationConfig.Effects.TeamSlotCount do
    teamSlotStatus[purchaseIndex] = PetCombatMath.getTeamSlotPurchaseStatus(
      data,
      purchaseIndex,
      GameConfig.Slots.MaxSlots,
      GameConfig.Slots.PassSlots
    )
  end
  local available = PetCombatMath.getAvailableSlots(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
  return {
    bundleOwned = isPassOwnedInData(data, getOffer("CombatBundle")),
    coinBoostOwned = isPassOwnedInData(data, getOffer("CoinBoost")),
    damageBoostOwned = isPassOwnedInData(data, getOffer("DamageBoost")),
    teamSlotStatus = teamSlotStatus,
    availableSlotCount = #available,
    equippedCount = PetCombatMath.countEquippedPets(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots),
  }
end

local function getOwned(data, offer)
  if offer.Kind == "Pass" then
    return isPassOwnedInData(data, offer)
  end
  if type(offer.TeamSlotIndex) == "number" then
    return PetCombatMath.getTeamSlotsPurchased(data) >= offer.TeamSlotIndex
  end
  return false
end

local function getCatalog(player)
  local data = getData(player)
  if not data then
    return { ok = false, reason = "DataUnavailable", offers = {} }
  end
  local now = os.time()
  local context = getContext(data)
  local offers = {}
  for _, offerId in ipairs(MonetizationConfig.OfferOrder) do
    local offer = getOffer(offerId)
    if offer then
      local owned = getOwned(data, offer)
      local status = MonetizationMath.getOfferStatus(offer, context, owned)
      local count = nil
      if type(offer.TeamSlotIndex) == "number" then
        count = PetCombatMath.getTeamSlotsPurchased(data)
      elseif offer.Id == "ServerLuckBoost" then
        count =
          MonetizationMath.getLuckStacks(data.monetization.serverLuck, now, MonetizationConfig.Effects.ServerLuckCap)
      elseif offer.Id == "RarityLuckBoost" then
        count = computeRarityLuckBonus(player, data)
      end
      table.insert(offers, {
        id = offer.Id,
        kind = offer.Kind,
        name = offer.Name,
        description = offer.Description,
        priceRobux = offer.PriceRobux,
        configured = MonetizationMath.isConfigured(offer),
        owned = owned,
        visible = status.visible,
        available = status.ok,
        reason = status.reason,
        context = offer.Context,
        count = count,
      })
    end
  end
  return {
    ok = true,
    offers = offers,
    context = context,
    serverLuckRemaining = MonetizationMath.getLuckRemaining(data.monetization.serverLuck, now),
    serverLuckStacks = computeServerLuckBonus(),
    serverLuckCap = MonetizationConfig.Effects.ServerLuckCap,
    rarityLuckRemaining = MonetizationMath.getLuckRemaining(data.monetization.rarityLuck, now),
    rarityLuckStacks = computeRarityLuckBonus(player, data),
    rarityLuckCap = MonetizationConfig.Effects.RarityLuckCap,
  }
end

local function notifyChanged(player)
  if player then
    MonetizationService.Changed:Fire(player)
    if remotes.MonetizationChanged then
      remotes.MonetizationChanged:FireClient(player)
    end
  else
    MonetizationService.Changed:Fire()
    if remotes.MonetizationChanged then
      remotes.MonetizationChanged:FireAllClients()
    end
  end
end

local function refreshPlayer(player, force, bypassThrottle)
  local userId = player.UserId
  local now = os.clock()
  local lastRefresh = lastRefreshAt[userId]
  if promptInFlight[userId] then
    return false
  end
  if not force and lastRefresh and now - lastRefresh < MonetizationConfig.OwnershipCacheSeconds then
    return false
  end
  if force and not bypassThrottle and lastRefresh and now - lastRefresh < 1 then
    return false
  end
  local ownership = {}
  local changed = false
  local data = getData(player)
  if not data then
    return false
  end
  lastRefreshAt[userId] = now
  for _, offerId in ipairs(MonetizationConfig.OfferOrder) do
    local offer = getOffer(offerId)
    if offer and offer.Kind == "Pass" then
      local owned = false
      if MonetizationMath.isConfigured(offer) then
        local ok, result = pcall(function()
          return MarketplaceService:UserOwnsGamePassAsync(player.UserId, offer.StoreId)
        end)
        if ok then
          owned = result == true
        else
          warn("[Monetization] Pass verification failed closed for " .. offerId)
        end
      end
      ownership[offerId] = { owned = owned, storeId = offer.StoreId }
      local previousOwned = data.monetization.passes[offerId] == true
      local previousStoreId = data.monetization.passStoreIds[offerId]
      if previousOwned ~= owned or previousStoreId ~= offer.StoreId then
        changed = true
      end
    end
  end
  if changed then
    DataManager.updatePlayer(player, function(current)
      MonetizationMath.ensureData(current, MonetizationConfig, os.time())
      for offerId, entry in pairs(ownership) do
        current.monetization.passes[offerId] = entry.owned
        current.monetization.passStoreIds[offerId] = entry.storeId
      end
      PetCombatMath.normalizeEquipment(current, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
    end)
    task.spawn(DataManager.savePlayer, player)
    notifyChanged(player)
  end
  return true
end

local function promptPurchase(player, payload)
  if not RemoteValidation.validate(player, "PromptMonetizationPurchase", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  local userId = player.UserId
  if promptInFlight[userId] then
    return { ok = false, reason = "PromptInFlight" }
  end
  local now = os.clock()
  local lastPrompt = lastPromptAt[userId]
  if lastPrompt and now - lastPrompt < MonetizationConfig.PromptCooldownSeconds then
    return { ok = false, reason = "Cooldown" }
  end
  local offer = getOffer(payload.offerId)
  if not offer or (offer.Kind ~= "Product" and offer.Kind ~= "Pass") then
    return { ok = false, reason = "UnknownOffer" }
  end
  local data = getData(player)
  if not data then
    return { ok = false, reason = "DataUnavailable" }
  end
  local context = getContext(data)
  local status = MonetizationMath.getOfferStatus(offer, context, getOwned(data, offer))
  if not status.ok then
    return { ok = false, reason = status.reason }
  end
  lastPromptAt[userId] = now
  promptInFlight[userId] = true
  local ok, err = pcall(function()
    remotes.MonetizationPrompt:FireClient(player, {
      offerId = offer.Id,
      kind = offer.Kind,
      storeId = offer.StoreId,
    })
  end)
  promptInFlight[userId] = nil
  if not ok then
    warn("[Monetization] Prompt failed for " .. offer.Id .. ": " .. tostring(err))
    return { ok = false, reason = "PromptFailed" }
  end
  return { ok = true, prompted = true, offerId = offer.Id, kind = offer.Kind }
end

local function requestCatalog(player, payload)
  if not RemoteValidation.validate(player, "RequestMonetizationCatalog", payload) then
    return { ok = false, reason = "InvalidPayload", offers = {} }
  end
  return getCatalog(player)
end

local function refreshCatalog(player, payload)
  if not RemoteValidation.validate(player, "RefreshMonetization", payload) then
    return { ok = false, reason = "InvalidPayload", offers = {} }
  end
  refreshPlayer(player, true)
  return getCatalog(player)
end

function MonetizationService.isPassOwned(player, offerId)
  return isPassOwned(player, offerId)
end

function MonetizationService.getDamageMultiplier(player, data)
  local resolved = data or getData(player)
  return MonetizationMath.getDamageMultiplier(
    isPassOwnedInData(resolved, getOffer("DamageBoost")),
    isPassOwnedInData(resolved, getOffer("CombatBundle")),
    MonetizationConfig
  )
end

function MonetizationService.getCoinMultiplier(player)
  local data = getData(player)
  return MonetizationMath.getCoinMultiplier(
    isPassOwnedInData(data, getOffer("CoinBoost")),
    isPassOwnedInData(data, getOffer("CombatBundle")),
    MonetizationConfig
  )
end

function MonetizationService.getAutoFireDamageMultiplier(player, autoFireLevel)
  return MonetizationMath.getAutoFireDamageMultiplier(
    isPassOwned(player, "AutoTurretMastery"),
    CannonConfig.getAutoFireDamageMultiplier(autoFireLevel),
    MonetizationConfig
  )
end

function MonetizationService.getServerLuckBonus()
  return computeServerLuckBonus()
end

function MonetizationService.getRarityLuckBonus(player, data)
  return computeRarityLuckBonus(player, data)
end

function MonetizationService.notifyChanged(player)
  notifyChanged(player)
end

function MonetizationService.notifyPurchase(player, offerId)
  local data = getData(player)
  local offer = getOffer(offerId)
  if not data or not offer then
    return
  end
  if offerId == "ServerLuckBoost" then
    if remotes.Notice then
      remotes.Notice:FireAllClients({
        code = "ServerLuckBoost",
        message = string.format(
          "Boss Egg Luck for the next spawn: +%d/+%d. Your purchase adds 15 minutes.",
          computeServerLuckBonus(),
          MonetizationConfig.Effects.ServerLuckCap
        ),
      })
    end
    notifyChanged(nil)
    return
  end
  if offerId == "RarityLuckBoost" and remotes.Notice then
    remotes.Notice:FireClient(player, {
      code = "RarityLuckBoost",
      message = string.format(
        "Personal Rarity Luck: +%d/+%d. Your purchase adds 15 minutes.",
        computeRarityLuckBonus(player, data),
        MonetizationConfig.Effects.RarityLuckCap
      ),
    })
  elseif type(offer.TeamSlotIndex) == "number" and remotes.Notice then
    remotes.Notice:FireClient(player, {
      code = "TeamSlotPurchased",
      message = "The next locked Team Slot has been unlocked.",
    })
  end
  notifyChanged(player)
end

function MonetizationService.refreshPlayer(player, force, bypassThrottle)
  return refreshPlayer(player, force == true, bypassThrottle == true)
end

function MonetizationService.getCatalog(player)
  return getCatalog(player)
end

function MonetizationService.init()
  if initialized then
    return
  end
  initialized = true
  remotes.RequestMonetizationCatalog = Remotes.get("RequestMonetizationCatalog")
  remotes.PromptMonetizationPurchase = Remotes.get("PromptMonetizationPurchase")
  remotes.RefreshMonetization = Remotes.get("RefreshMonetization")
  remotes.MonetizationChanged = Remotes.get("MonetizationChanged")
  remotes.MonetizationPrompt = Remotes.get("MonetizationPrompt")
  remotes.Notice = Remotes.get("Notice")
  remotes.RequestMonetizationCatalog.OnServerInvoke = function(player, payload)
    local ok, result = pcall(requestCatalog, player, payload)
    if ok then
      return result
    end
    warn("[Monetization] Catalog rejected: " .. tostring(result))
    return { ok = false, reason = "Unavailable", offers = {} }
  end
  remotes.PromptMonetizationPurchase.OnServerInvoke = function(player, payload)
    local ok, result = pcall(promptPurchase, player, payload)
    if ok then
      return result
    end
    promptInFlight[player.UserId] = nil
    warn("[Monetization] Prompt rejected: " .. tostring(result))
    return { ok = false, reason = "Unavailable" }
  end
  remotes.RefreshMonetization.OnServerInvoke = function(player, payload)
    local ok, result = pcall(refreshCatalog, player, payload)
    if ok then
      return result
    end
    warn("[Monetization] Refresh rejected: " .. tostring(result))
    return { ok = false, reason = "Unavailable", offers = {} }
  end
  MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, purchasedPassId, purchaseSuccess)
    if purchaseSuccess ~= true then
      return
    end
    for _, offerId in ipairs(MonetizationConfig.OfferOrder) do
      local offer = getOffer(offerId)
      if
        offer
        and offer.Kind == "Pass"
        and MonetizationMath.isConfigured(offer)
        and offer.StoreId == purchasedPassId
      then
        refreshPlayer(player, true, true)
        break
      end
    end
  end)
  Players.PlayerRemoving:Connect(function(player)
    lastRefreshAt[player.UserId] = nil
    lastPromptAt[player.UserId] = nil
    promptInFlight[player.UserId] = nil
    task.defer(function()
      notifyChanged(nil)
    end)
  end)
  local lastLobbyLuck = nil
  task.spawn(function()
    while true do
      task.wait(1)
      local currentLuck = computeServerLuckBonus()
      if lastLobbyLuck ~= nil and currentLuck ~= lastLobbyLuck then
        notifyChanged(nil)
      end
      lastLobbyLuck = currentLuck
    end
  end)
end

return MonetizationService

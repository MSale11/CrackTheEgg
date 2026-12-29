local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local MonetizationConfig = require(Shared.MonetizationConfig)
local MonetizationMath = require(Shared.MonetizationMath)
local PetCombatMath = require(Shared.PetCombatMath)
local DataManager = require(script.Parent.DataManager)
local HatchPoolService = require(script.Parent.HatchPoolService)
local TeamService = require(script.Parent.TeamService)
local TelemetryService = require(script.Parent.TelemetryService)
local MonetizationService = require(script.Parent.MonetizationService)

local ReceiptHandler = {}
local receiptInFlight = {}

local function getProduct(productId)
  return MonetizationConfig.getProductByStoreId(productId)
end

local function getProductName(productId)
  local offer = getProduct(productId)
  return offer and offer.Id or nil
end

local function receiptDecision(userId, productId, productName, decision, reason)
  TelemetryService.recordReceipt(userId, productId, productName, decision, reason)
  return decision
end

local function snapshotData(data)
  return {
    starterPackClaimed = data.starterPackClaimed == true,
    starterLuckUntil = tonumber(data.starterLuckUntil) or 0,
    unlockedSlots = tonumber(data.slots and data.slots.unlocked) or 0,
  }
end

local function rollback(player, receipt, previous, productName, mutation)
  local ok, saved = pcall(function()
    DataManager.updatePlayer(player, function(current)
      if type(current.processedReceipts) ~= "table" then
        current.processedReceipts = {}
      end
      current.processedReceipts[receipt.ReceiptId] = nil
      if not mutation or not mutation.granted then
        return
      end
      if productName == "StarterPack" then
        if mutation.petUid then
          for index = #current.pets, 1, -1 do
            local pet = current.pets[index]
            if type(pet) == "table" and pet.uid == mutation.petUid then
              table.remove(current.pets, index)
            end
          end
          for slotIndex, equippedUid in pairs(current.slots.equipped) do
            if equippedUid == mutation.petUid then
              current.slots.equipped[slotIndex] = nil
            end
          end
        end
        current.starterPackClaimed = previous.starterPackClaimed
        current.starterLuckUntil = previous.starterLuckUntil
        if (tonumber(current.slots.unlocked) or 0) == mutation.unlockedSlots then
          current.slots.unlocked = previous.unlockedSlots
        end
      elseif productName == "TierShield" then
        current.tierShield = math.max(0, (tonumber(current.tierShield) or 0) - 1)
      elseif productName == "PityCharm" then
        current.pityCharm = math.max(0, (tonumber(current.pityCharm) or 0) - 1)
      end
    end)
    return DataManager.savePlayer(player)
  end)
  return ok and saved == true
end

local function processReceiptInternal(receipt)
  if type(receipt) ~= "table" or type(receipt.ReceiptId) ~= "string" or receipt.ReceiptId == "" then
    return receiptDecision(0, 0, nil, Enum.ProductPurchaseDecision.NotProcessedYet, "InvalidReceipt")
  end
  local playerId = tonumber(receipt.PlayerId)
  local productId = tonumber(receipt.ProductId)
  if not playerId or not productId then
    return receiptDecision(0, 0, nil, Enum.ProductPurchaseDecision.NotProcessedYet, "InvalidReceipt")
  end
  local player = Players:GetPlayerByUserId(playerId)
  if not player then
    return receiptDecision(playerId, productId, nil, Enum.ProductPurchaseDecision.NotProcessedYet, "PlayerNotFound")
  end
  local offer = getProduct(productId)
  local productName = getProductName(productId)
  if not offer then
    return receiptDecision(
      receipt.PlayerId,
      receipt.ProductId,
      nil,
      Enum.ProductPurchaseDecision.NotProcessedYet,
      "UnknownProduct"
    )
  end
  local dataOk, data = pcall(DataManager.getData, player)
  if not dataOk then
    return receiptDecision(
      receipt.PlayerId,
      receipt.ProductId,
      productName,
      Enum.ProductPurchaseDecision.NotProcessedYet,
      "PlayerNotFound"
    )
  end
  if type(data.processedReceipts) ~= "table" then
    data.processedReceipts = {}
  end
  if data.processedReceipts[receipt.ReceiptId] then
    return receiptDecision(
      receipt.PlayerId,
      receipt.ProductId,
      productName,
      Enum.ProductPurchaseDecision.PurchaseGranted,
      "AlreadyProcessed"
    )
  end
  if productName == "InstantCoreCrack" then
    local contextOk, contextReason = HatchPoolService.validateReceiptDamage(player)
    if not contextOk then
      return receiptDecision(
        receipt.PlayerId,
        receipt.ProductId,
        productName,
        Enum.ProductPurchaseDecision.NotProcessedYet,
        contextReason
      )
    end
  end

  local previous = snapshotData(data)
  local mutation = { ok = true, reason = nil, alreadyClaimed = false }
  local mutationOk, mutationErr = pcall(function()
    DataManager.updatePlayer(player, function(current)
      if type(current.processedReceipts) ~= "table" then
        current.processedReceipts = {}
      end
      current.processedReceipts[receipt.ReceiptId] = true
      if productName == "StarterPack" then
        if current.starterPackClaimed == true then
          mutation.alreadyClaimed = true
          return
        end
        local pet = MonetizationMath.createStarterPet(MonetizationConfig, HttpService:GenerateGUID(false), os.time())
        local previousUnlocked = tonumber(current.slots.unlocked) or 0
        if previousUnlocked < 1 then
          current.slots.unlocked = 1
        end
        local available =
          PetCombatMath.getAvailableSlots(current, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
        local result =
          MonetizationMath.applyStarterPack(current, pet, os.time(), GameConfig, MonetizationConfig, available)
        if not result.ok then
          mutation.ok = false
          mutation.reason = result.reason
          current.slots.unlocked = previousUnlocked
          current.processedReceipts[receipt.ReceiptId] = nil
          return
        end
        mutation.petUid = result.petUid
        mutation.unlockedSlots = tonumber(current.slots.unlocked) or 0
        mutation.granted = true
      elseif productName == "TierShield" then
        current.tierShield += 1
        mutation.granted = true
      elseif productName == "PityCharm" then
        current.pityCharm += 1
        mutation.granted = true
      end
    end)
  end)
  if not mutationOk then
    local rolledBack = rollback(player, receipt, previous, productName, mutation)
    if not rolledBack then
      warn("[Receipt] Rollback failed for " .. productName)
    end
    warn("[Receipt] Product mutation failed for " .. productName .. ": " .. tostring(mutationErr))
    return receiptDecision(
      receipt.PlayerId,
      receipt.ProductId,
      productName,
      Enum.ProductPurchaseDecision.NotProcessedYet,
      "Unavailable"
    )
  end
  if not mutation.ok then
    return receiptDecision(
      receipt.PlayerId,
      receipt.ProductId,
      productName,
      Enum.ProductPurchaseDecision.NotProcessedYet,
      mutation.reason or "Unavailable"
    )
  end

  local saveOk, saved = pcall(DataManager.savePlayer, player)
  if not saveOk or saved ~= true then
    local rolledBack = rollback(player, receipt, previous, productName, mutation)
    if not rolledBack then
      warn("[Receipt] Rollback failed for " .. productName)
    end
    return receiptDecision(
      receipt.PlayerId,
      receipt.ProductId,
      productName,
      Enum.ProductPurchaseDecision.NotProcessedYet,
      "SaveFailed"
    )
  end

  if productName == "InstantCoreCrack" then
    local applyOk, applied =
      pcall(HatchPoolService.applyReceiptDamage, player, MonetizationConfig.Effects.InstantCoreCrackDamage)
    if not applyOk or not applied then
      if not applyOk then
        warn("[Receipt] Instant Core-Crack failed: " .. tostring(applied))
      end
      local rolledBack = rollback(player, receipt, previous, productName, mutation)
      return receiptDecision(
        receipt.PlayerId,
        receipt.ProductId,
        productName,
        Enum.ProductPurchaseDecision.NotProcessedYet,
        if rolledBack then (if applyOk then "ContextRequired" else "Unavailable") else "SaveFailed"
      )
    end
  elseif productName == "ServerLuckBoost" then
    local activatedOk, activatedErr = pcall(MonetizationService.activateServerLuck, player)
    if not activatedOk then
      warn("[Receipt] Server luck activation failed: " .. tostring(activatedErr))
    end
  elseif productName == "StarterPack" and not mutation.alreadyClaimed then
    local refreshedOk, refreshedErr = pcall(function()
      TeamService.refreshPlayerFormation(player)
      TeamService.applyCannonEvolution(player, DataManager.getData(player).cannon.caliber)
    end)
    if not refreshedOk then
      warn("[Receipt] Starter Pack presentation failed: " .. tostring(refreshedErr))
    end
  end
  if productName ~= "InstantCoreCrack" then
    MonetizationService.notifyChanged(player)
  end
  if mutation.alreadyClaimed then
    return receiptDecision(
      receipt.PlayerId,
      receipt.ProductId,
      productName,
      Enum.ProductPurchaseDecision.PurchaseGranted,
      "AlreadyClaimed"
    )
  end
  return receiptDecision(
    receipt.PlayerId,
    receipt.ProductId,
    productName,
    Enum.ProductPurchaseDecision.PurchaseGranted,
    nil
  )
end

local function processReceipt(receipt)
  local userId = type(receipt) == "table" and tonumber(receipt.PlayerId) or 0
  local productId = type(receipt) == "table" and tonumber(receipt.ProductId) or 0
  if receiptInFlight[userId] then
    return receiptDecision(userId, productId, nil, Enum.ProductPurchaseDecision.NotProcessedYet, "ReceiptInFlight")
  end
  receiptInFlight[userId] = true
  local ok, decision = pcall(processReceiptInternal, receipt)
  receiptInFlight[userId] = nil
  if not ok then
    warn("[Receipt] Receipt processing failed: " .. tostring(decision))
    return receiptDecision(userId, productId, nil, Enum.ProductPurchaseDecision.NotProcessedYet, "Unavailable")
  end
  return decision
end

function ReceiptHandler.init()
  MarketplaceService.ProcessReceipt = processReceipt
  Players.PlayerRemoving:Connect(function(player)
    receiptInFlight[player.UserId] = nil
  end)
end

return ReceiptHandler

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local MonetizationConfig = require(Shared.MonetizationConfig)
local MonetizationMath = require(Shared.MonetizationMath)
local PetCombatMath = require(Shared.PetCombatMath)
local DataManager = require(script.Parent.DataManager)
local TelemetryService = require(script.Parent.TelemetryService)
local MonetizationService = require(script.Parent.MonetizationService)

local ReceiptHandler = {}
local receiptInFlight = {}

local function getProduct(productId)
  return MonetizationConfig.getProductByStoreId(productId)
end

local function receiptDecision(userId, productId, productName, decision, reason)
  TelemetryService.recordReceipt(userId, productId, productName, decision, reason)
  return decision
end

local function copyLuck(value)
  return {
    expiresAt = tonumber(value and value.expiresAt) or 0,
    stacks = tonumber(value and value.stacks) or 0,
  }
end

local function snapshotData(data)
  return {
    teamSlotsPurchased = tonumber(data.monetization and data.monetization.teamSlotsPurchased) or 0,
    serverLuck = copyLuck(data.monetization and data.monetization.serverLuck),
    rarityLuck = copyLuck(data.monetization and data.monetization.rarityLuck),
  }
end

local function rollback(player, receipt, previous)
  local ok, saved = pcall(function()
    DataManager.updatePlayerForRollback(player, function(current)
      MonetizationMath.ensureData(current, MonetizationConfig, os.time())
      current.processedReceipts[receipt.ReceiptId] = nil
      current.monetization.teamSlotsPurchased = previous.teamSlotsPurchased
      current.monetization.serverLuck = copyLuck(previous.serverLuck)
      current.monetization.rarityLuck = copyLuck(previous.rarityLuck)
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
  local productName = offer and offer.Id or nil
  if not offer then
    return receiptDecision(
      receipt.PlayerId,
      receipt.ProductId,
      nil,
      Enum.ProductPurchaseDecision.NotProcessedYet,
      "UnknownProduct"
    )
  end
  local mutationBlock = DataManager.getMutationBlockReason(player)
  if mutationBlock then
    return receiptDecision(
      receipt.PlayerId,
      receipt.ProductId,
      productName,
      Enum.ProductPurchaseDecision.NotProcessedYet,
      mutationBlock
    )
  end
  local dataOk, data = pcall(DataManager.getData, player)
  if not dataOk or type(data) ~= "table" then
    return receiptDecision(
      receipt.PlayerId,
      receipt.ProductId,
      productName,
      Enum.ProductPurchaseDecision.NotProcessedYet,
      "PlayerNotFound"
    )
  end
  MonetizationMath.ensureData(data, MonetizationConfig, os.time())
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

  local previous = snapshotData(data)
  local mutation = { ok = true, reason = nil, granted = false }
  local mutationOk, mutationErr = pcall(function()
    DataManager.updatePlayer(player, function(current)
      MonetizationMath.ensureData(current, MonetizationConfig, os.time())
      if type(current.processedReceipts) ~= "table" then
        current.processedReceipts = {}
      end
      if type(offer.TeamSlotIndex) == "number" then
        local result = PetCombatMath.purchaseTeamSlot(
          current,
          offer.TeamSlotIndex,
          GameConfig.Slots.MaxSlots,
          GameConfig.Slots.PassSlots
        )
        if not result.ok then
          mutation.ok = false
          mutation.reason = result.reason
          return
        end
      elseif offer.Id == "ServerLuckBoost" then
        current.monetization.serverLuck = MonetizationMath.addLuckPurchase(
          current.monetization.serverLuck,
          os.time(),
          MonetizationConfig.Effects.ServerLuckDuration,
          MonetizationConfig.Effects.ServerLuckCap
        )
      elseif offer.Id == "RarityLuckBoost" then
        current.monetization.rarityLuck = MonetizationMath.addLuckPurchase(
          current.monetization.rarityLuck,
          os.time(),
          MonetizationConfig.Effects.RarityLuckDuration,
          MonetizationConfig.Effects.RarityLuckCap
        )
      else
        mutation.ok = false
        mutation.reason = "UnknownProduct"
        return
      end
      current.processedReceipts[receipt.ReceiptId] = true
      mutation.granted = true
    end)
  end)
  if not mutationOk then
    local rolledBack = rollback(player, receipt, previous)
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
    local rolledBack = rollback(player, receipt, previous)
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

  MonetizationService.notifyPurchase(player, productName)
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

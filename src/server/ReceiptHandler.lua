local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local DataManager = require(script.Parent.DataManager)
local HatchPoolService = require(script.Parent.HatchPoolService)
local TelemetryService = require(script.Parent.TelemetryService)

local ReceiptHandler = {}

local function getProductName(productId)
	for name, configuredId in pairs(GameConfig.Products) do
		if configuredId > 0 and configuredId == productId then
			return name
		end
	end
	return nil
end

local function receiptDecision(userId, productId, productName, decision, reason)
	TelemetryService.recordReceipt(userId, productId, productName, decision, reason)
	return decision
end

local function processReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return receiptDecision(receipt.PlayerId, receipt.ProductId, nil, Enum.ProductPurchaseDecision.NotProcessedYet, "PlayerNotFound")
	end
	local productName = getProductName(receipt.ProductId)
	if not productName then
		return receiptDecision(receipt.PlayerId, receipt.ProductId, nil, Enum.ProductPurchaseDecision.NotProcessedYet, "UnknownProduct")
	end
	local data = DataManager.getData(player)
	if data.processedReceipts[receipt.ReceiptId] then
		return receiptDecision(receipt.PlayerId, receipt.ProductId, productName, Enum.ProductPurchaseDecision.PurchaseGranted, "AlreadyProcessed")
	end

	local previous = {
		tierShield = data.tierShield,
		pityCharm = data.pityCharm,
		pity = data.pity,
		serverLuckUntil = data.serverLuckUntil,
	}
	DataManager.updatePlayer(player, function(current)
		current.processedReceipts[receipt.ReceiptId] = true
		if productName == "TierShield" then
			current.tierShield += 1
		elseif productName == "PityCharm" then
			current.pityCharm += 1
			current.pity += GameConfig.ProductEffects.PityCharmPity
		elseif productName == "ServerLuckBoost" then
			current.serverLuckUntil = os.time() + GameConfig.ProductEffects.ServerLuckDuration
		end
	end)

	if not DataManager.savePlayer(player) then
		DataManager.updatePlayer(player, function(current)
			current.processedReceipts[receipt.ReceiptId] = nil
			current.tierShield = previous.tierShield
			current.pityCharm = previous.pityCharm
			current.pity = previous.pity
			current.serverLuckUntil = previous.serverLuckUntil
		end)
		return receiptDecision(receipt.PlayerId, receipt.ProductId, productName, Enum.ProductPurchaseDecision.NotProcessedYet, "SaveFailed")
	end

	if productName == "InstantCoreCrack" then
		HatchPoolService.applyReceiptDamage(player, GameConfig.ProductEffects.InstantCoreCrackDamage)
	end
	return receiptDecision(receipt.PlayerId, receipt.ProductId, productName, Enum.ProductPurchaseDecision.PurchaseGranted, nil)
end

function ReceiptHandler.init()
	MarketplaceService.ProcessReceipt = processReceipt
end

return ReceiptHandler

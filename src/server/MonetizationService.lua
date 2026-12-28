local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local MonetizationConfig = require(Shared.MonetizationConfig)
local MonetizationMath = require(Shared.MonetizationMath)
local PetCombatMath = require(Shared.PetCombatMath)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)

local MonetizationService = {
	Changed = Instance.new("BindableEvent"),
}

local remotes = {}
local initialized = false
local lastRefreshAt = {}
local lastPromptAt = {}
local promptInFlight = {}
local serverLuckUntil = 0
local contextProvider = nil

local function getData(player)
	local ok, data = pcall(DataManager.getData, player)
	if not ok or type(data) ~= "table" then
		return nil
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
	return data
end

local function getOffer(offerId)
	return MonetizationConfig.getOffer(offerId)
end

local function isNearMarketplace(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	local world = workspace:FindFirstChild("ColossusHatch-World")
	local marketplace = world and world:FindFirstChild("Marketplace")
	local counter = marketplace and marketplace:FindFirstChild("MarketplaceCounter", true)
	local position = counter and counter:IsA("BasePart") and counter.Position or nil
	if not position then
		local configured = GameConfig.Marketplace.Position
		position = Vector3.new(configured.X, configured.Y, configured.Z)
	end
	return (root.Position - position).Magnitude <= GameConfig.Marketplace.PromptDistance + 2
end

local function getContext(player, data)
	local available = PetCombatMath.getAvailableSlots(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
	local equippedCount = PetCombatMath.countEquippedPets(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
	local progressionUnlocked = math.clamp(math.floor(tonumber(data.slots.unlocked) or 0), 0, GameConfig.Slots.MaxSlots)
	local nextSlot = progressionUnlocked + 1
	local lockedSlot = nextSlot <= GameConfig.Slots.MaxSlots
		and not PetCombatMath.isSlotUnlocked(data, nextSlot, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
	local inventoryFull = #available > 0 and equippedCount >= #available and #data.pets > equippedCount
	local tierWarning = false
	if contextProvider then
		local ok, context = pcall(contextProvider, player)
		if ok and type(context) == "table" then
			tierWarning = context.tierWarning == true
		end
	end
	return {
		lockedSlot = lockedSlot,
		inventoryFull = inventoryFull,
		tierWarning = tierWarning,
		availableSlotCount = #available,
		equippedCount = equippedCount,
	}
end

local function isPassOwned(player, offerId)
	local offer = getOffer(offerId)
	if not offer or offer.Kind ~= "Pass" or not MonetizationMath.isConfigured(offer) then
		return false
	end
	local data = getData(player)
	if not data or type(data.monetization) ~= "table" then
		return false
	end
	return data.monetization.passes[offerId] == true
		and data.monetization.passStoreIds[offerId] == offer.StoreId
end

local function getOwned(player, data, offer)
	if offer.Kind == "Pass" then
		return isPassOwned(player, offer.Id)
	end
	if offer.Id == "StarterPack" then
		return data.starterPackClaimed == true
	end
	return false
end

local function getCatalog(player)
	local data = getData(player)
	if not data then
		return { ok = false, reason = "DataUnavailable", offers = {} }
	end
	local context = getContext(player, data)
	local offers = {}
	for _, offerId in ipairs(MonetizationConfig.OfferOrder) do
		local offer = getOffer(offerId)
		if offer then
			local owned = getOwned(player, data, offer)
			local status = MonetizationMath.getOfferStatus(offer, context, owned)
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
				count = if offer.Id == "TierShield" then data.tierShield elseif offer.Id == "PityCharm" then data.pityCharm else nil,
			})
		end
	end
	return {
		ok = true,
		offers = offers,
		context = context,
		serverLuckRemaining = math.max(0, serverLuckUntil - os.time()),
		starterLuckRemaining = math.max(0, (tonumber(data.starterLuckUntil) or 0) - os.time()),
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
	local valid, reason = Remotes.validateRequest(player, payload, "PromptMonetizationPurchase")
	if not valid then
		return { ok = false, reason = reason }
	end
	if not isNearMarketplace(player) then
		return { ok = false, reason = "TooFar" }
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
	local context = getContext(player, data)
	local status = MonetizationMath.getOfferStatus(offer, context, getOwned(player, data, offer))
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
	local valid, reason = Remotes.validateRequest(player, payload, "RequestMonetizationCatalog")
	if not valid then
		return { ok = false, reason = reason, offers = {} }
	end
	return getCatalog(player)
end

local function refreshCatalog(player, payload)
	local valid, reason = Remotes.validateRequest(player, payload, "RefreshMonetization")
	if not valid then
		return { ok = false, reason = reason, offers = {} }
	end
	refreshPlayer(player, true)
	return getCatalog(player)
end

function MonetizationService.setContextProvider(provider)
	contextProvider = provider
end

function MonetizationService.isPassOwned(player, offerId)
	return isPassOwned(player, offerId)
end

function MonetizationService.getDamageMultiplier(player)
	return MonetizationMath.getDamageMultiplier(isPassOwned(player, "DoubleDamage"), MonetizationConfig)
end

function MonetizationService.getCoinMultiplier(player)
	return MonetizationMath.getCoinMultiplier(isPassOwned(player, "DoubleCoins"), MonetizationConfig)
end

function MonetizationService.getShellBreakerMultiplier(player)
	return MonetizationMath.getShellBreakerMultiplier(isPassOwned(player, "SuperCannon"), MonetizationConfig)
end

function MonetizationService.getWeakspotRadius(player)
	return MonetizationMath.getWeakspotRadius(GameConfig.Boss.WeakspotRadius, isPassOwned(player, "SuperCannon"), MonetizationConfig)
end

function MonetizationService.getLuckBonus(player, data)
	return MonetizationMath.getLuckBonus(data, serverLuckUntil, os.time(), MonetizationConfig)
end

function MonetizationService.getCannonSkin(player)
	if isPassOwned(player, "SuperCannon") then
		return MonetizationConfig.Skins.SuperCannon
	end
	local data = getData(player)
	if data and data.starterPackClaimed == true then
		return MonetizationConfig.Skins.Starter
	end
	return nil
end

function MonetizationService.activateServerLuck(player)
	serverLuckUntil = math.max(serverLuckUntil, os.time() + MonetizationConfig.Effects.ServerLuckDuration)
	if remotes.Notice then
		remotes.Notice:FireAllClients({
			code = "ServerLuckBoost",
			message = "Danke! 15 Minuten 2× Server-Luck sind jetzt aktiv.",
		})
	end
	notifyChanged(nil)
	return serverLuckUntil
end

function MonetizationService.notifyChanged(player)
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
			if offer and offer.Kind == "Pass" and MonetizationMath.isConfigured(offer) and offer.StoreId == purchasedPassId then
				refreshPlayer(player, true, true)
				break
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastRefreshAt[player.UserId] = nil
		lastPromptAt[player.UserId] = nil
		promptInFlight[player.UserId] = nil
	end)
end

return MonetizationService

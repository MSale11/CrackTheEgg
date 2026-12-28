local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local EggTiers = require(Shared.EggTiers)
local DataStoreMath = require(Shared.DataStoreMath)
local PetCombatMath = require(Shared.PetCombatMath)
local PetIndexConfig = require(Shared.PetIndexConfig)
local PetIndexMath = require(Shared.PetIndexMath)

local DataManager = {}
local sessions = {}
local offlineRewards = {}
local store = nil
local initialized = false

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in pairs(value) do
		copy[key] = deepCopy(child)
	end
	return copy
end

local function defaultData()
	return {
		version = GameConfig.Version,
		coins = 0,
		shards = 0,
		gems = 0,
		cannon = {
			caliber = 1,
			fireRate = 1,
			shellBreaker = 1,
			autoFire = 0,
		},
		eggs = {
			[GameConfig.StarterEggId] = GameConfig.StartingEggs,
		},
		pets = {},
		slots = {
			unlocked = 0,
			equipped = {},
		},
		submittedEggId = GameConfig.StarterEggId,
		autoRefill = true,
		pity = 0,
		totalHatches = 0,
		highestEggTier = 1,
		rebirths = 0,
		tierShield = 0,
		pityCharm = 0,
		serverLuckUntil = 0,
		starterPackClaimed = false,
		starterLuckUntil = 0,
		monetization = {
			passes = {},
			passStoreIds = {},
		},
		processedReceipts = {},
		petIndex = {
			discovered = {},
			progress = {},
			claimed = {},
		},
		pendingRewards = {},
	}
end

local function fillMissing(data, defaults)
	for key, defaultValue in pairs(defaults) do
		if data[key] == nil then
			data[key] = deepCopy(defaultValue)
		elseif type(data[key]) == "table" and type(defaultValue) == "table" then
			fillMissing(data[key], defaultValue)
		end
	end
	return data
end

local function migrateData(oldData)
	local isNew = type(oldData) ~= "table"
	local data = if isNew then defaultData() else deepCopy(oldData)
	EggTiers.migrateSaveData(data, GameConfig.StarterEggId)
	local defaults = defaultData()
	if not isNew then
		defaults.eggs = {}
	end
	fillMissing(data, defaults)
	if type(data.eggs) ~= "table" then
		data.eggs = deepCopy(defaults.eggs)
	end
	if type(data.monetization) ~= "table" then
		data.monetization = deepCopy(defaults.monetization)
	end
	if type(data.monetization.passes) ~= "table" then
		data.monetization.passes = {}
	end
	if type(data.monetization.passStoreIds) ~= "table" then
		data.monetization.passStoreIds = {}
	end
	if type(data.processedReceipts) ~= "table" then
		data.processedReceipts = {}
	end
	PetCombatMath.normalizeEquipment(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
	PetIndexMath.ensureData(data, EggTiers, PetIndexConfig)
	data.version = GameConfig.Version
	return data
end

local function getUserId(playerOrUserId)
	if type(playerOrUserId) == "number" then
		return playerOrUserId
	end
	return playerOrUserId.UserId
end

local function getKey(userId)
	return GameConfig.DataStore.KeyPrefix .. tostring(userId)
end

local function retry(operation)
	local lastError = nil
	for attempt = 1, GameConfig.DataStore.MaxRetries do
		local ok, result = pcall(operation)
		if ok then
			return true, result
		end
		lastError = result
		if attempt < GameConfig.DataStore.MaxRetries then
			task.wait(GameConfig.DataStore.RetryBaseDelay * (2 ^ (attempt - 1)))
		end
	end
	return false, lastError
end

local function saveSessionLocked(userId, session)
	if not store then
		DataStoreMath.completeSave(session, DataStoreMath.getRevision(session), true)
		return true
	end

	local revision = DataStoreMath.getRevision(session)
	local outgoing = deepCopy(session.data)
	outgoing.session = {
		id = session.sessionId,
		updatedAt = os.time(),
	}
	local ok, err = retry(function()
		return store:UpdateAsync(getKey(userId), function(oldData)
			local current = migrateData(oldData)
			local now = os.time()
			if
				current.session
				and current.session.id ~= session.sessionId
				and now - (current.session.updatedAt or 0) < GameConfig.DataStore.SessionTimeout
			then
				error("Session lock lost")
			end
			return outgoing
		end)
	end)
	if ok then
		session.data.session = nil
		DataStoreMath.completeSave(session, revision, true)
	else
		DataStoreMath.completeSave(session, revision, false)
		warn("[DataManager] Save failed for " .. tostring(userId) .. ": " .. tostring(err))
	end
	return ok
end

local function saveSession(userId, session, allowClosing)
	if session.readOnly then
		return true
	end
	while not DataStoreMath.tryBeginSave(session, allowClosing) do
		if session.closing == true and allowClosing ~= true then
			return false
		end
		if sessions[userId] ~= session and allowClosing ~= true then
			return false
		end
		task.wait(0.01)
	end
	local ok, result = pcall(saveSessionLocked, userId, session)
	DataStoreMath.endSave(session)
	if not ok then
		DataStoreMath.completeSave(session, DataStoreMath.getRevision(session), false)
		warn("[DataManager] Save failed for " .. tostring(userId) .. ": " .. tostring(result))
		return false
	end
	return result == true
end

function DataManager.init()
	if initialized then
		return
	end
	initialized = true

	if not RunService:IsStudio() or GameConfig.DataStore.EnabledInStudio then
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore(GameConfig.DataStore.Name)
		end)
		if ok then
			store = result
		else
			warn("[DataManager] DataStore unavailable; using memory fallback: " .. tostring(result))
		end
	end

	task.spawn(function()
		while true do
			task.wait(GameConfig.DataStore.SaveInterval)
			for userId, session in pairs(sessions) do
				task.spawn(saveSession, userId, session)
			end
		end
	end)

	game:BindToClose(function()
		local threads = {}
		for userId, session in pairs(sessions) do
			table.insert(threads, task.spawn(saveSession, userId, session))
		end
		local started = os.clock()
		while os.clock() - started < GameConfig.DataStore.BindToCloseTimeout do
			local active = false
			for _, thread in ipairs(threads) do
				if coroutine.status(thread) ~= "dead" then
					active = true
					break
				end
			end
			if not active then
				break
			end
			task.wait(0.1)
		end
	end)
end

function DataManager.loadPlayer(player)
	local userId = player.UserId
	if sessions[userId] then
		return sessions[userId].data
	end

	local sessionId = HttpService:GenerateGUID(false)
	local data = defaultData()
	local readOnly = false

	if store then
		local lockError = nil
		local ok, result = retry(function()
			lockError = nil
			return store:UpdateAsync(getKey(userId), function(oldData)
				local current = migrateData(oldData)
				local now = os.time()
				if
					current.session
					and current.session.id ~= sessionId
					and now - (current.session.updatedAt or 0) < GameConfig.DataStore.SessionTimeout
				then
					lockError = "SessionLocked"
					return nil
				end
				current.session = {
					id = sessionId,
					updatedAt = now,
				}
				return current
			end)
		end)
		if ok and type(result) == "table" and not lockError then
			data = migrateData(result)
			data.session = nil
		else
			readOnly = true
			warn("[DataManager] Load failed for " .. tostring(userId) .. ": " .. tostring(lockError or result))
		end
	end

	local pending = offlineRewards[userId]
	if pending then
		for _, reward in ipairs(pending) do
			table.insert(data.pendingRewards, reward)
		end
		offlineRewards[userId] = nil
	end

	sessions[userId] = {
		data = data,
		sessionId = sessionId,
		revision = 0,
		dirty = false,
		readOnly = readOnly,
	}
	return data
end

function DataManager.getData(playerOrUserId)
	local userId = getUserId(playerOrUserId)
	local session = assert(sessions[userId], "Player data is not loaded: " .. tostring(userId))
	return session.data
end

function DataManager.updatePlayer(playerOrUserId, mutator)
	local userId = getUserId(playerOrUserId)
	local session = assert(sessions[userId], "Player data is not loaded: " .. tostring(userId))
	mutator(session.data)
	DataStoreMath.recordMutation(session)
	return session.data
end

function DataManager.savePlayer(playerOrUserId)
	local userId = getUserId(playerOrUserId)
	local session = sessions[userId]
	if not session then
		return true
	end
	return saveSession(userId, session)
end

function DataManager.releasePlayer(player)
	local userId = player.UserId
	local session = sessions[userId]
	if not session then
		return true
	end
	session.closing = true
	if not saveSession(userId, session, true) then
		session.closing = false
		return false
	end

	if store and not session.readOnly then
		local ok, err = retry(function()
			return store:UpdateAsync(getKey(userId), function(oldData)
				local current = migrateData(oldData)
				if current.session and current.session.id == session.sessionId then
					current.session = nil
				end
				return current
			end)
		end)
		if not ok then
			warn("[DataManager] Lock release failed for " .. tostring(userId) .. ": " .. tostring(err))
		end
	end
	sessions[userId] = nil
	return true
end

function DataManager.queueReward(userId, reward)
	local session = sessions[userId]
	if session then
		DataManager.updatePlayer(userId, function(data)
			table.insert(data.pendingRewards, deepCopy(reward))
		end)
		return DataManager.savePlayer(userId)
	end

	if store then
		local ok, err = retry(function()
			return store:UpdateAsync(getKey(userId), function(oldData)
				local data = migrateData(oldData)
				table.insert(data.pendingRewards, deepCopy(reward))
				return data
			end)
		end)
		if ok then
			return true
		end
		warn("[DataManager] Offline reward fallback for " .. tostring(userId) .. ": " .. tostring(err))
	end

	offlineRewards[userId] = offlineRewards[userId] or {}
	table.insert(offlineRewards[userId], deepCopy(reward))
	return true
end

return DataManager

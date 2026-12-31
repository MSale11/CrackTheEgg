local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local BossEggConfig = require(Shared.BossEggConfig)
local CannonConfig = require(Shared.CannonConfig)
local EggTiers = require(Shared.EggTiers)
local HatchRewardMath = require(Shared.HatchRewardMath)
local PetCombatMath = require(Shared.PetCombatMath)
local PetIndexConfig = require(Shared.PetIndexConfig)
local PetIndexMath = require(Shared.PetIndexMath)
local QuestConfig = require(Shared.QuestConfig)
local QuestMath = require(Shared.QuestMath)
local PetItemConfig = require(Shared.PetItemConfig)
local PetItemMath = require(Shared.PetItemMath)
local TraitConfig = require(Shared.TraitConfig)
local MonetizationConfig = require(Shared.MonetizationConfig)
local MonetizationMath = require(Shared.MonetizationMath)
local PlayerDataMath = require(Shared.PlayerDataMath)
local SessionActionMath = require(Shared.SessionActionMath)

local DataManager = {}
local sessions: { [number]: any } = {}
local offlineRewards = {}
local store = nil
local initialized = false

local deepCopy = PlayerDataMath.deepCopy

local function defaultData()
  return {
    version = GameConfig.Version,
    coins = 0,
    shards = 0,
    gems = 0,
    xp = 0,
    cannon = {
      caliber = 1,
      fireRate = 1,
      shellBreaker = 1,
      autoFire = 0,
      autoFireSpeed = 0,
    },
    pets = {},
    slots = {
      unlocked = 0,
      equipped = {},
    },
    pity = 0,
    totalHatches = 0,
    totalLayerBreaks = 0,
    totalQuestClaims = 0,
    highestEggTier = 1,
    rebirths = 0,
    monetization = {
      passes = {},
      passStoreIds = {},
      teamSlotsPurchased = 0,
      serverLuck = { expiresAt = 0, stacks = 0 },
      rarityLuck = { expiresAt = 0, stacks = 0 },
    },
    processedReceipts = {},
    petIndex = {
      discovered = {},
      progress = {},
      claimed = {},
    },
    quests = {},
    traitItems = {},
    rarityShards = {
      Common = 0,
      Rare = 0,
      Epic = 0,
      Legendary = 0,
      Mythic = 0,
      Godly = 0,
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

local function migrateRewardData(data)
  PetIndexMath.ensureData(data, EggTiers, PetIndexConfig)
  HatchRewardMath.migrateLegacyData(data, PetIndexConfig)
  PetIndexMath.ensureData(data, EggTiers, PetIndexConfig)
  return data
end

local function migrateData(oldData)
  local data = if type(oldData) ~= "table" then defaultData() else deepCopy(oldData)
  PetCombatMath.migrateSlotProgress(data, QuestConfig)
  CannonConfig.migrateData(data)
  PlayerDataMath.migrateV7(data)
  PlayerDataMath.migrateV8(data, BossEggConfig)
  fillMissing(data, defaultData())
  if type(data.processedReceipts) ~= "table" then
    data.processedReceipts = {}
  end
  MonetizationMath.ensureData(data, MonetizationConfig, os.time())
  PetCombatMath.normalizeEquipment(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
  EggTiers.migratePetVariants(data)
  PetItemMath.ensureData(data, PetItemConfig, TraitConfig)
  migrateRewardData(data)
  QuestMath.ensureData(data, QuestConfig, os.time())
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

local function persistenceRequired()
  return not RunService:IsStudio() or GameConfig.DataStore.EnabledInStudio
end

local function saveSessionNow(userId, session)
  local saveBlockReason = SessionActionMath.canSave(session)
  if saveBlockReason then
    return false
  end
  local revision = session.revision
  if not store then
    if persistenceRequired() then
      session.readOnly = true
      return false
    end
    if session.revision == revision then
      session.dirty = false
    end
    return true
  end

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
    if session.revision == revision then
      session.dirty = false
    end
    session.data.session = nil
  else
    warn("[DataManager] Save failed for " .. tostring(userId) .. ": " .. tostring(err))
  end
  return ok
end

local function runActions(session)
  while session.actionRunning do
    local action = session.actions[1]
    if not action then
      session.actionRunning = false
      break
    end
    local ok, result = pcall(action.run)
    if not ok and action.kind == "release" then
      SessionActionMath.endRelease(session, false)
    end
    SessionActionMath.completeNext(session, ok, result)
  end
end

local function waitForAction(action)
  while not action.done do
    task.wait(0.01)
  end
  return action.ok, action.result
end

local function enqueueAction(session, action)
  local queued, startWorker = SessionActionMath.enqueue(session, action)
  if not queued then
    return false, "InvalidAction"
  end
  if startWorker then
    task.spawn(runActions, session)
  end
  return waitForAction(queued)
end

function DataManager.init()
  if initialized then
    return
  end
  initialized = true

  if persistenceRequired() then
    local ok, result = pcall(function()
      return DataStoreService:GetDataStore(GameConfig.DataStore.Name)
    end)
    if ok then
      store = result
    else
      warn("[DataManager] DataStore unavailable: " .. tostring(result))
    end
  end

  task.spawn(function()
    while true do
      task.wait(GameConfig.DataStore.SaveInterval)
      for userId, session in pairs(sessions) do
        if session.orphaned ~= true then
          task.spawn(DataManager.savePlayer, userId)
        end
      end
    end
  end)

  game:BindToClose(function()
    local threads = {}
    for userId in pairs(sessions) do
      table.insert(threads, task.spawn(DataManager.savePlayer, userId))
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
  while sessions[userId] and sessions[userId].releasing do
    task.wait(0.05)
  end
  if sessions[userId] then
    sessions[userId].orphaned = false
    sessions[userId].releaseRetryCount = 0
    return sessions[userId].data
  end

  local sessionId = HttpService:GenerateGUID(false)
  local data = migrateData(nil)
  local readOnly = false

  if persistenceRequired() and not store then
    readOnly = true
    warn("[DataManager] Load failed for " .. tostring(userId) .. ": DataStore unavailable")
  elseif store then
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
  if pending and not readOnly then
    for _, reward in ipairs(pending) do
      HatchRewardMath.enqueue(data.pendingRewards, reward, data.petIndex and data.petIndex.processedRewards)
    end
    offlineRewards[userId] = nil
  end
  EggTiers.migratePetVariants(data)
  migrateRewardData(data)

  local session = SessionActionMath.createState()
  session.data = data
  session.sessionId = sessionId
  session.dirty = #data.pendingRewards > 0
  session.readOnly = readOnly
  sessions[userId] = session
  return data
end

function DataManager.getData(playerOrUserId)
  local userId = getUserId(playerOrUserId)
  local session = assert(sessions[userId], "Player data is not loaded: " .. tostring(userId))
  return session.data
end

function DataManager.isReadOnly(playerOrUserId)
  local userId = getUserId(playerOrUserId)
  local session = sessions[userId]
  return session ~= nil and session.readOnly == true
end

local function assertMutable(session)
  local blockReason = SessionActionMath.canMutate(session)
  assert(not blockReason, blockReason)
end

function DataManager.updatePlayer(playerOrUserId, mutator)
  local userId = getUserId(playerOrUserId)
  local session = assert(sessions[userId], "Player data is not loaded: " .. tostring(userId))
  assertMutable(session)
  mutator(session.data)
  session.dirty = true
  session.revision += 1
  return session.data
end

function DataManager.updatePlayerAtomic(playerOrUserId, mutator)
  local userId = getUserId(playerOrUserId)
  local session = assert(sessions[userId], "Player data is not loaded: " .. tostring(userId))
  assertMutable(session)
  local ok, err = PlayerDataMath.updateAtomic(session.data, mutator)
  if not ok then
    error(err)
  end
  session.dirty = true
  session.revision += 1
  return session.data
end

local function mutateRewardSession(userId, session, reward)
  if session.readOnly == true then
    return false
  end
  local ok, err = PlayerDataMath.updateAtomic(session.data, function(data)
    HatchRewardMath.enqueue(data.pendingRewards, reward, data.petIndex and data.petIndex.processedRewards)
    HatchRewardMath.migrateLegacyData(data, PetIndexConfig)
    PetIndexMath.ensureData(data, EggTiers, PetIndexConfig)
  end)
  if not ok then
    error(err)
  end
  session.dirty = true
  session.revision += 1
  return saveSessionNow(userId, session)
end

local function queueOfflineReward(userId, reward)
  if store then
    local ok, err = retry(function()
      return store:UpdateAsync(getKey(userId), function(oldData)
        local data = migrateData(oldData)
        local now = os.time()
        if data.session and now - (data.session.updatedAt or 0) < GameConfig.DataStore.SessionTimeout then
          error("SessionActive")
        end
        HatchRewardMath.enqueue(data.pendingRewards, reward, data.petIndex and data.petIndex.processedRewards)
        HatchRewardMath.migrateLegacyData(data, PetIndexConfig)
        PetIndexMath.ensureData(data, EggTiers, PetIndexConfig)
        return data
      end)
    end)
    if ok then
      return true
    end
    warn("[DataManager] Offline reward fallback for " .. tostring(userId) .. ": " .. tostring(err))
  end

  offlineRewards[userId] = offlineRewards[userId] or {}
  HatchRewardMath.enqueue(offlineRewards[userId], reward)
  return not persistenceRequired()
end

function DataManager.savePlayer(playerOrUserId)
  local userId = getUserId(playerOrUserId)
  local session = sessions[userId]
  if not session then
    return true
  end
  local pendingSave = SessionActionMath.findPending(session, "save")
  local ok, result = nil, nil
  if pendingSave then
    ok, result = waitForAction(pendingSave)
  else
    ok, result = enqueueAction(session, {
      kind = "save",
      run = function()
        if sessions[userId] ~= session then
          return true
        end
        return saveSessionNow(userId, session)
      end,
    })
  end
  if not ok then
    warn("[DataManager] Save action failed for " .. tostring(userId) .. ": " .. tostring(result))
    return false
  end
  return result == true
end

local function scheduleOrphanedRelease(userId, player, session)
  if sessions[userId] ~= session or session.orphaned ~= true then
    return
  end
  local retryCount = session.releaseRetryCount or 0
  session.releaseRetryCount = retryCount + 1
  local delay = if retryCount == 0 then GameConfig.DataStore.SaveInterval else GameConfig.DataStore.SessionTimeout
  task.delay(delay, function()
    if sessions[userId] == session and session.orphaned == true and session.releasing ~= true then
      DataManager.releasePlayer(player)
    end
  end)
end

function DataManager.releasePlayer(player)
  local userId = player.UserId
  local session = sessions[userId]
  if not session then
    return true
  end
  session.orphaned = true
  if not SessionActionMath.beginRelease(session) then
    while sessions[userId] == session and session.releasing do
      task.wait(0.05)
    end
    local released = sessions[userId] ~= session
    if not released then
      scheduleOrphanedRelease(userId, player, session)
    end
    return released
  end
  local ok, result = enqueueAction(session, {
    kind = "release",
    run = function()
      if sessions[userId] ~= session then
        SessionActionMath.endRelease(session, true)
        return true
      end
      if session.readOnly == true then
        sessions[userId] = nil
        SessionActionMath.endRelease(session, true)
        return true
      end
      if not saveSessionNow(userId, session) then
        SessionActionMath.endRelease(session, false)
        return false
      end

      if store then
        local lockOk, err = retry(function()
          return store:UpdateAsync(getKey(userId), function(oldData)
            local current = migrateData(oldData)
            if current.session and current.session.id == session.sessionId then
              current.session = nil
            end
            return current
          end)
        end)
        if not lockOk then
          warn("[DataManager] Lock release failed for " .. tostring(userId) .. ": " .. tostring(err))
          SessionActionMath.endRelease(session, false)
          return false
        end
      end
      sessions[userId] = nil
      SessionActionMath.endRelease(session, true)
      return true
    end,
  })
  if not ok then
    SessionActionMath.endRelease(session, false)
    warn("[DataManager] Release action failed for " .. tostring(userId) .. ": " .. tostring(result))
    scheduleOrphanedRelease(userId, player, session)
    return false
  end
  if result ~= true then
    scheduleOrphanedRelease(userId, player, session)
  end
  return result == true
end

function DataManager.queueReward(userId, reward)
  local session = sessions[userId]
  if not session then
    return queueOfflineReward(userId, reward)
  end
  local ok, result = enqueueAction(session, {
    kind = "reward",
    run = function()
      if sessions[userId] ~= session then
        return queueOfflineReward(userId, reward)
      end
      return mutateRewardSession(userId, session, reward)
    end,
  })
  if ok and result == true then
    return true
  end
  if not ok then
    warn("[DataManager] Reward action failed for " .. tostring(userId) .. ": " .. tostring(result))
  end
  offlineRewards[userId] = offlineRewards[userId] or {}
  HatchRewardMath.enqueue(offlineRewards[userId], reward)
  return false
end

return DataManager

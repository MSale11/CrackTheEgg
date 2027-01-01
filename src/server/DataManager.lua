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
local RewardRollMath = require(Shared.RewardRollMath)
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
local offlineDeferredRewards = {}
local offlineDeferredAcks = {}
local store = nil
local initialized = false
local rewardRandom = Random.new()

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
  PetCombatMath.normalizeEquipment(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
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

local isSessionFailure
local retry
local persistenceRequired

local function getDeferredKey(userId)
  return GameConfig.DataStore.DeferredKeyPrefix .. tostring(userId)
end

local function newDeferredEnvelope()
  return {
    version = GameConfig.DataStore.DeferredVersion,
    entitlements = {},
  }
end

local function migrateDeferredEnvelope(oldData)
  if oldData == nil then
    return newDeferredEnvelope()
  end
  assert(
    type(oldData) == "table" and oldData.version == GameConfig.DataStore.DeferredVersion,
    "Unsupported deferred reward version"
  )
  local envelope = deepCopy(oldData)
  if type(envelope.entitlements) ~= "table" then
    envelope.entitlements = {}
  end
  return envelope
end

local function rememberDeferredReward(userId, entitlement)
  offlineDeferredRewards[userId] = offlineDeferredRewards[userId] or {}
  offlineDeferredRewards[userId][entitlement.entitlementId] = deepCopy(entitlement)
end

local function writeDeferredEntitlement(userId, entitlement)
  assert(RewardRollMath.isValidEntitlement(entitlement), "Invalid reward entitlement")
  local entitlementId = entitlement.entitlementId
  if not store then
    rememberDeferredReward(userId, entitlement)
    return not persistenceRequired()
  end
  local ok, err = retry(function()
    return store:UpdateAsync(getDeferredKey(userId), function(oldData)
      local envelope = migrateDeferredEnvelope(oldData)
      envelope.entitlements[entitlementId] = deepCopy(entitlement)
      return envelope
    end)
  end)
  if ok then
    if offlineDeferredRewards[userId] then
      offlineDeferredRewards[userId][entitlementId] = nil
    end
    return true
  end
  rememberDeferredReward(userId, entitlement)
  warn("[DataManager] Deferred reward retained for " .. tostring(userId) .. ": " .. tostring(err))
  return false
end

local function flushDeferredMemory(userId)
  local pending = offlineDeferredRewards[userId]
  if not pending then
    return true
  end
  local ids = {}
  for entitlementId in pairs(pending) do
    table.insert(ids, entitlementId)
  end
  table.sort(ids)
  local allOk = true
  for _, entitlementId in ipairs(ids) do
    if not writeDeferredEntitlement(userId, pending[entitlementId]) then
      allOk = false
    end
  end
  return allOk
end

local function acknowledgeDeferred(userId, entitlementIds)
  if #entitlementIds == 0 then
    return true
  end
  if not store then
    for _, entitlementId in ipairs(entitlementIds) do
      if offlineDeferredRewards[userId] then
        offlineDeferredRewards[userId][entitlementId] = nil
      end
      if offlineDeferredAcks[userId] then
        offlineDeferredAcks[userId][entitlementId] = nil
      end
    end
    return true
  end
  local ok, err = retry(function()
    return store:UpdateAsync(getDeferredKey(userId), function(oldData)
      local envelope = migrateDeferredEnvelope(oldData)
      for _, entitlementId in ipairs(entitlementIds) do
        envelope.entitlements[entitlementId] = nil
      end
      return envelope
    end)
  end)
  if ok then
    for _, entitlementId in ipairs(entitlementIds) do
      if offlineDeferredRewards[userId] then
        offlineDeferredRewards[userId][entitlementId] = nil
      end
      if offlineDeferredAcks[userId] then
        offlineDeferredAcks[userId][entitlementId] = nil
      end
    end
    return true
  end
  offlineDeferredAcks[userId] = offlineDeferredAcks[userId] or {}
  for _, entitlementId in ipairs(entitlementIds) do
    offlineDeferredAcks[userId][entitlementId] = true
  end
  warn("[DataManager] Deferred acknowledgement retained for " .. tostring(userId) .. ": " .. tostring(err))
  return false
end

local function flushDeferredAcks(userId)
  local pending = offlineDeferredAcks[userId]
  if not pending then
    return true
  end
  local ids = {}
  for entitlementId in pairs(pending) do
    table.insert(ids, entitlementId)
  end
  table.sort(ids)
  return acknowledgeDeferred(userId, ids)
end

local function readDeferredEnvelope(userId)
  local envelope = nil
  if store then
    local ok, result = retry(function()
      return migrateDeferredEnvelope(store:GetAsync(getDeferredKey(userId)))
    end)
    if not ok then
      warn("[DataManager] Deferred reward read failed for " .. tostring(userId) .. ": " .. tostring(result))
      return nil
    end
    envelope = result
  else
    envelope = newDeferredEnvelope()
  end
  for entitlementId, entitlement in pairs(offlineDeferredRewards[userId] or {}) do
    envelope.entitlements[entitlementId] = deepCopy(entitlement)
  end
  return envelope
end

local function hasRewardUid(data, entitlementId)
  for _, reward in ipairs(data.pendingRewards or {}) do
    if reward.petUid == entitlementId then
      return true
    end
  end
  if data.petIndex and data.petIndex.processedRewards and data.petIndex.processedRewards[entitlementId] == true then
    return true
  end
  for _, pet in ipairs(data.pets or {}) do
    if pet.uid == entitlementId then
      return true
    end
  end
  return false
end

isSessionFailure = function(err)
  local message = tostring(err)
  return string.find(message, "Session lock lost", 1, true) ~= nil
    or string.find(message, "Session missing", 1, true) ~= nil
end

retry = function(operation)
  local lastError = nil
  for attempt = 1, GameConfig.DataStore.MaxRetries do
    local ok, result = pcall(operation)
    if ok then
      return true, result
    end
    lastError = result
    if isSessionFailure(result) then
      return false, lastError
    end
    if attempt < GameConfig.DataStore.MaxRetries then
      task.wait(GameConfig.DataStore.RetryBaseDelay * (2 ^ (attempt - 1)))
    end
  end
  return false, lastError
end

persistenceRequired = function()
  return not RunService:IsStudio() or GameConfig.DataStore.EnabledInStudio
end

local function clearRecoveredOfflineRewards(userId, session, snapshotRevision)
  local recovery = session.offlineRecovery
  if type(recovery) ~= "table" or snapshotRevision < recovery.revision then
    return
  end
  local pending = offlineRewards[userId]
  if type(pending) == "table" then
    for _, reward in ipairs(recovery.rewards) do
      local index = HatchRewardMath.findIndex(pending, reward)
      if index then
        table.remove(pending, index)
      end
    end
    if #pending == 0 then
      offlineRewards[userId] = nil
    end
  end
  session.offlineRecovery = nil
end

local function saveSessionNow(userId, session)
  local saveBlockReason = SessionActionMath.canSave(session)
  if saveBlockReason then
    return false, session.revision, saveBlockReason
  end
  if sessions[userId] ~= session then
    return false, session.revision, "Session missing"
  end
  local revision = session.revision
  if not store then
    if persistenceRequired() then
      session.readOnly = true
      session.saveFailed = true
      session.lastSaveError = "DataStore unavailable"
      return false, revision, session.lastSaveError
    end
    session.persistedRevision = math.max(session.persistedRevision or 0, revision)
    session.dirty = session.revision > revision
    session.saveFailed = false
    session.lastSaveError = nil
    clearRecoveredOfflineRewards(userId, session, revision)
    return true, revision
  end

  local outgoing = deepCopy(session.data)
  outgoing.session = {
    id = session.sessionId,
    updatedAt = os.time(),
    revision = revision,
  }
  local ok, err = retry(function()
    return store:UpdateAsync(getKey(userId), function(oldData)
      if sessions[userId] ~= session then
        error("Session missing")
      end
      local current = migrateData(oldData)
      if not current.session or current.session.id ~= session.sessionId then
        error("Session lock lost")
      end
      return outgoing
    end)
  end)
  if ok and sessions[userId] ~= session then
    ok = false
    err = "Session missing"
  end
  if ok then
    session.persistedRevision = math.max(session.persistedRevision or 0, revision)
    session.dirty = session.revision > revision
    session.saveFailed = false
    session.lastSaveError = nil
    session.data.session = nil
    clearRecoveredOfflineRewards(userId, session, revision)
    return true, revision
  end

  session.saveFailed = true
  session.lastSaveError = tostring(err)
  if isSessionFailure(err) and tostring(err):find("Session lock lost", 1, true) then
    session.lockLost = true
  end
  warn("[DataManager] Save failed for " .. tostring(userId) .. ": " .. tostring(err))
  return false, revision, err
end

local function runActions(session)
  while session.actionRunning do
    local action = session.actions[1]
    if not action then
      session.actionRunning = false
      break
    end
    local ok, result = pcall(action.run)
    if not ok then
      session.saveFailed = true
      session.lastSaveError = tostring(result)
      if action.kind == "release" then
        SessionActionMath.endRelease(session, false)
      end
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

local runSaveAction

local function createSaveAction(userId, session, targetRevision)
  local action = {
    kind = "save",
    targetRevision = targetRevision,
  }
  action.run = function()
    return runSaveAction(userId, session, action)
  end
  return action
end

local function ensureFollowUpSave(userId, session, snapshotRevision)
  if
    sessions[userId] ~= session
    or session.releasing == true
    or session.lockLost == true
    or session.revision <= snapshotRevision
  then
    return
  end
  local targetRevision = session.revision
  if SessionActionMath.findPending(session, "save", targetRevision) then
    return
  end
  local action = createSaveAction(userId, session, targetRevision)
  local queued, startWorker = SessionActionMath.enqueue(session, action)
  if queued and startWorker then
    task.spawn(runActions, session)
  end
end

runSaveAction = function(userId, session, action)
  if sessions[userId] ~= session then
    return false, "Session missing"
  end
  local ok, snapshotRevision, err = saveSessionNow(userId, session)
  action.snapshotRevision = snapshotRevision
  action.persistedRevision = session.persistedRevision
  if ok then
    ensureFollowUpSave(userId, session, snapshotRevision)
  end
  if not ok then
    return false, err
  end
  if sessions[userId] ~= session then
    return false, "Session missing"
  end
  local targetRevision = tonumber(action.targetRevision) or snapshotRevision
  return (session.persistedRevision or 0) >= targetRevision, session.persistedRevision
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

local function finitePity(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return math.max(0, number)
end

local function handoffDeferredRewards(player, session)
  local userId = player.UserId
  if session.readOnly == true then
    return false, "ReadOnlySession"
  end
  flushDeferredAcks(userId)
  flushDeferredMemory(userId)
  local envelope = readDeferredEnvelope(userId)
  if not envelope then
    return false, "DeferredReadFailed"
  end
  local entitlements = {}
  for entitlementId, entitlement in pairs(envelope.entitlements) do
    if RewardRollMath.isValidEntitlement(entitlement) and entitlement.entitlementId == entitlementId then
      table.insert(entitlements, entitlement)
    else
      warn("[DataManager] Invalid deferred entitlement retained for " .. tostring(userId))
    end
  end
  table.sort(entitlements, function(left, right)
    if left.acquiredAt == right.acquiredAt then
      return left.entitlementId < right.entitlementId
    end
    return left.acquiredAt < right.acquiredAt
  end)
  if #entitlements == 0 then
    return true
  end

  local acknowledgeIds = {}
  local ok, err = pcall(function()
    DataManager.updatePlayerAtomic(player, function(data)
      HatchRewardMath.migrateLegacyData(data, PetIndexConfig)
      PetCombatMath.normalizeEquipment(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
      PetIndexMath.ensureData(data, EggTiers, PetIndexConfig)
      local pityCursor = finitePity(data.pity) or 0
      local pendingCount = #data.pendingRewards
      if pendingCount > 0 then
        local pendingPity = finitePity(data.pendingRewards[pendingCount].pityAfter)
        if pendingPity then
          pityCursor = pendingPity
        end
      end
      for _, entitlement in ipairs(entitlements) do
        local entitlementId = entitlement.entitlementId
        if hasRewardUid(data, entitlementId) then
          table.insert(acknowledgeIds, entitlementId)
        else
          local reward = RewardRollMath.roll(entitlement, data, rewardRandom, pityCursor)
          pityCursor = reward.pityAfter
          if HatchRewardMath.enqueue(data.pendingRewards, reward, data.petIndex and data.petIndex.processedRewards) then
            table.insert(acknowledgeIds, entitlementId)
          elseif hasRewardUid(data, entitlementId) then
            table.insert(acknowledgeIds, entitlementId)
          else
            error("DeferredRewardEnqueueFailed")
          end
        end
      end
    end)
  end)
  if not ok then
    warn("[DataManager] Deferred reward handoff failed for " .. tostring(userId) .. ": " .. tostring(err))
    return false, tostring(err)
  end
  if #acknowledgeIds == 0 then
    return true
  end
  if DataManager.savePlayer(player) ~= true then
    return false, "DeferredMainSaveFailed"
  end
  acknowledgeDeferred(userId, acknowledgeIds)
  return true
end

function DataManager.loadPlayer(player)
  local userId = player.UserId
  local releaseWaitStarted = os.clock()
  while sessions[userId] and sessions[userId].releasing do
    if os.clock() - releaseWaitStarted >= GameConfig.DataStore.BindToCloseTimeout then
      return nil, "Session release timeout"
    end
    task.wait(0.05)
  end
  local existing = sessions[userId]
  if existing then
    if existing.lockLost == true or existing.readOnly == true then
      if existing.actionRunning then
        return nil, if existing.lockLost == true then "Session lock lost" else "ReadOnlySession"
      end
      sessions[userId] = nil
    else
      if existing.saveFailed == true and DataManager.savePlayer(player) ~= true then
        existing.orphaned = true
        return nil, "Session save recovery failed"
      end
      local pending = offlineRewards[userId]
      if existing.readOnly ~= true and type(pending) == "table" and #pending > 0 then
        DataManager.updatePlayerAtomic(player, function(data)
          for _, reward in ipairs(pending) do
            HatchRewardMath.enqueue(data.pendingRewards, reward, data.petIndex and data.petIndex.processedRewards)
          end
          HatchRewardMath.migrateLegacyData(data, PetIndexConfig)
          PetCombatMath.normalizeEquipment(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
          PetIndexMath.ensureData(data, EggTiers, PetIndexConfig)
        end)
        existing.offlineRecovery = {
          rewards = deepCopy(pending),
          revision = existing.revision,
        }
        if DataManager.savePlayer(player) ~= true then
          existing.orphaned = true
          return nil, "Offline reward recovery failed"
        end
      end
      existing.orphaned = false
      existing.releaseRetryCount = 0
      local handoffOk, handoffError = handoffDeferredRewards(player, existing)
      if not handoffOk then
        return nil, handoffError
      end
      return existing.data
    end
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
  local recoveredRewards = nil
  if pending and not readOnly then
    recoveredRewards = deepCopy(pending)
    for _, reward in ipairs(pending) do
      HatchRewardMath.enqueue(data.pendingRewards, reward, data.petIndex and data.petIndex.processedRewards)
    end
  end
  EggTiers.migratePetVariants(data)
  migrateRewardData(data)

  local session = SessionActionMath.createState()
  session.data = data
  session.sessionId = sessionId
  session.dirty = #data.pendingRewards > 0
  session.readOnly = readOnly
  if recoveredRewards then
    session.offlineRecovery = {
      rewards = recoveredRewards,
      revision = session.revision,
    }
  end
  sessions[userId] = session
  if not readOnly then
    local handoffOk, handoffError = handoffDeferredRewards(player, session)
    if not handoffOk then
      return nil, handoffError
    end
  end
  return data
end

local function assertMutable(session)
  local blockReason = SessionActionMath.canMutate(session)
  assert(not blockReason, blockReason)
end

function DataManager.assertMutable(playerOrUserId)
  local userId = getUserId(playerOrUserId)
  local session = assert(sessions[userId], "Player data is not loaded: " .. tostring(userId))
  assertMutable(session)
end

function DataManager.getData(playerOrUserId)
  local userId = getUserId(playerOrUserId)
  local session = assert(sessions[userId], "Player data is not loaded: " .. tostring(userId))
  assertMutable(session)
  return session.data
end

function DataManager.getDataSnapshot(playerOrUserId)
  local userId = getUserId(playerOrUserId)
  local session = assert(sessions[userId], "Player data is not loaded: " .. tostring(userId))
  local blockReason = SessionActionMath.canUseLocalSnapshot(session)
  assert(not blockReason, blockReason)
  return deepCopy(session.data)
end

function DataManager.getCalculationData(playerOrUserId)
  local userId = getUserId(playerOrUserId)
  local session = assert(sessions[userId], "Player data is not loaded: " .. tostring(userId))
  local blockReason = SessionActionMath.canUseLocalSnapshot(session)
  assert(not blockReason, blockReason)
  if SessionActionMath.canMutate(session) == nil then
    return session.data
  end
  return deepCopy(session.data)
end

function DataManager.isReadOnly(playerOrUserId)
  local userId = getUserId(playerOrUserId)
  local session = sessions[userId]
  return session ~= nil and session.readOnly == true
end

function DataManager.getMutationBlockReason(playerOrUserId)
  local userId = getUserId(playerOrUserId)
  local session = sessions[userId]
  if not session then
    return "Session missing"
  end
  return SessionActionMath.canMutate(session)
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

function DataManager.updatePlayerForRollback(playerOrUserId, mutator)
  local userId = getUserId(playerOrUserId)
  local session = assert(sessions[userId], "Player data is not loaded: " .. tostring(userId))
  local blockReason = SessionActionMath.canRollback(session)
  assert(not blockReason, blockReason)
  local ok, err = PlayerDataMath.updateAtomic(session.data, mutator)
  if not ok then
    error(err)
  end
  session.dirty = true
  session.revision += 1
  return session.data
end

local function isCurrentActionBeforeRelease(session)
  local current = session.actions[1]
  if not current or current.kind ~= "reward" then
    return false
  end
  for index = 2, #session.actions do
    if session.actions[index].kind == "release" then
      return true
    end
  end
  return false
end

local function mutateRewardSession(userId, session, reward, allowReleasing)
  local blockReason = SessionActionMath.canMutate(session)
  if blockReason == "SessionReleasing" and allowReleasing == true then
    blockReason = nil
  end
  if blockReason then
    return false, blockReason
  end
  local ok, err = PlayerDataMath.updateAtomic(session.data, function(data)
    HatchRewardMath.enqueue(data.pendingRewards, reward, data.petIndex and data.petIndex.processedRewards)
    HatchRewardMath.migrateLegacyData(data, PetIndexConfig)
    PetCombatMath.normalizeEquipment(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
    PetIndexMath.ensureData(data, EggTiers, PetIndexConfig)
  end)
  if not ok then
    error(err)
  end
  session.dirty = true
  session.revision += 1
  local saved, snapshotRevision, saveError = saveSessionNow(userId, session)
  if saved then
    ensureFollowUpSave(userId, session, snapshotRevision)
  end
  return saved, saveError
end

local function queueOfflineReward(userId, reward)
  if store then
    local ok, err = retry(function()
      return store:UpdateAsync(getKey(userId), function(oldData)
        local data = migrateData(oldData)
        local now = os.time()
        if data.session then
          if now - (data.session.updatedAt or 0) < GameConfig.DataStore.SessionTimeout then
            error("SessionActive")
          end
          data.session = nil
        end
        HatchRewardMath.enqueue(data.pendingRewards, reward, data.petIndex and data.petIndex.processedRewards)
        HatchRewardMath.migrateLegacyData(data, PetIndexConfig)
        PetCombatMath.normalizeEquipment(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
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
    return false, "Session missing"
  end
  local targetRevision = session.revision
  while sessions[userId] == session do
    if session.lockLost == true then
      return false, "Session lock lost"
    end
    local pendingSave = SessionActionMath.findPending(session, "save", targetRevision)
    local ok, result
    if pendingSave then
      ok, result = waitForAction(pendingSave)
    else
      ok, result = enqueueAction(session, createSaveAction(userId, session, targetRevision))
    end
    if not ok then
      warn("[DataManager] Save action failed for " .. tostring(userId) .. ": " .. tostring(result))
      return false, result
    end
    if sessions[userId] ~= session then
      return false, "Session missing"
    end
    if session.lockLost == true then
      return false, "Session lock lost"
    end
    if result == true and (session.persistedRevision or 0) >= targetRevision then
      return true
    end
    if result ~= true then
      return false, result
    end
  end
  return false, "Session missing"
end

local function scheduleOrphanedRelease(userId, player, session)
  if sessions[userId] ~= session or session.orphaned ~= true or session.lockLost == true then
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
    return false, "Session missing"
  end
  session.orphaned = true
  if not SessionActionMath.beginRelease(session) then
    local releaseWaitStarted = os.clock()
    while sessions[userId] == session and session.releasing do
      if os.clock() - releaseWaitStarted >= GameConfig.DataStore.BindToCloseTimeout then
        return false, "Session release timeout"
      end
      task.wait(0.05)
    end
    if sessions[userId] ~= session then
      return session.releaseSucceeded == true
    end
    scheduleOrphanedRelease(userId, player, session)
    return false
  end
  local ok, result = enqueueAction(session, {
    kind = "release",
    run = function()
      if sessions[userId] ~= session then
        SessionActionMath.endRelease(session, false)
        return false, "Session missing"
      end
      if session.readOnly == true then
        session.releaseSucceeded = true
        sessions[userId] = nil
        SessionActionMath.endRelease(session, true)
        return true
      end
      while true do
        local saved, snapshotRevision = saveSessionNow(userId, session)
        if not saved then
          SessionActionMath.endRelease(session, false)
          return false
        end
        if session.revision <= snapshotRevision then
          break
        end
      end

      if store then
        local lockOk, err = retry(function()
          return store:UpdateAsync(getKey(userId), function(oldData)
            if sessions[userId] ~= session then
              error("Session missing")
            end
            local current = migrateData(oldData)
            if current.session then
              if current.session.id ~= session.sessionId then
                error("Session lock lost")
              end
              current.session = nil
            end
            return current
          end)
        end)
        if not lockOk then
          session.saveFailed = true
          session.lastSaveError = tostring(err)
          if isSessionFailure(err) and tostring(err):find("Session lock lost", 1, true) then
            session.lockLost = true
          end
          warn("[DataManager] Lock release failed for " .. tostring(userId) .. ": " .. tostring(err))
          SessionActionMath.endRelease(session, false)
          return false
        end
      end
      if sessions[userId] ~= session then
        SessionActionMath.endRelease(session, false)
        return false, "Session missing"
      end
      session.releaseSucceeded = true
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

function DataManager.deferReward(userId, entitlement)
  return writeDeferredEntitlement(userId, entitlement)
end

local function discardRolledReward(pendingRewards, reward)
  if type(pendingRewards) ~= "table" then
    return
  end
  for index = #pendingRewards, 1, -1 do
    local candidate = pendingRewards[index]
    if
      type(candidate) == "table"
      and candidate.petUid == reward.petUid
      and candidate.cycleId == reward.cycleId
      and candidate.acquiredAt == reward.acquiredAt
    then
      table.remove(pendingRewards, index)
    end
  end
end

local function deferBlockedRewardRoll(userId, session, reward)
  if SessionActionMath.canUseLocalSnapshot(session) == nil then
    return false
  end
  local entitlement = RewardRollMath.fromReward(reward)
  if not entitlement then
    return false
  end
  discardRolledReward(offlineRewards[userId], reward)
  if type(session.data) == "table" then
    discardRolledReward(session.data.pendingRewards, reward)
  end
  writeDeferredEntitlement(userId, entitlement)
  return true
end

function DataManager.queueReward(userId, reward)
  local session = sessions[userId]
  if not session then
    return queueOfflineReward(userId, reward)
  end
  local deferred = false
  local ok, result = enqueueAction(session, {
    kind = "reward",
    run = function()
      if sessions[userId] ~= session then
        if deferBlockedRewardRoll(userId, session, reward) then
          deferred = true
          return false
        end
        return queueOfflineReward(userId, reward)
      end
      return mutateRewardSession(userId, session, reward, isCurrentActionBeforeRelease(session))
    end,
  })
  if deferred then
    return false
  end
  if ok and result == true then
    return true
  end
  if deferBlockedRewardRoll(userId, session, reward) then
    return false
  end
  if not ok then
    warn("[DataManager] Reward action failed for " .. tostring(userId) .. ": " .. tostring(result))
  end
  offlineRewards[userId] = offlineRewards[userId] or {}
  HatchRewardMath.enqueue(offlineRewards[userId], reward)
  return false
end

return DataManager

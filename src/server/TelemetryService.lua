local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TelemetryMath = require(Shared.TelemetryMath)
local TelemetryConfig = require(Shared.TelemetryConfig)

local TelemetryService = {}
local initialized = false
local joinedAt = {}
local seenByPlayer = {}
local newPlayer = {}
local firstHatchAt = {}
local firstPetSlotAt = {}
local ftueCompleted = {}
local FunnelSteps = TelemetryConfig.FunnelSteps
local FtueTargetSeconds = TelemetryConfig.FtueTargetSeconds
local Prefixes = {
  HatchPool = "[HatchPool]",
  Cannon = "[Cannon]",
  Receipt = "[Receipt]",
}

local function sessionTime(userId)
  local joined = joinedAt[userId]
  if not joined then
    return 0
  end
  return math.floor((os.clock() - joined) * 100 + 0.5) / 100
end

local function emit(prefix, event, fields)
  local payload = TelemetryMath.buildPayload(event, os.time(), fields)
  if not payload then
    return false
  end
  local ok, err = pcall(function()
    print(prefix .. " " .. HttpService:JSONEncode(payload))
  end)
  if not ok then
    warn("[Telemetry] Log failed: " .. tostring(err))
    return false
  end
  return true
end

local function playerFields(player, fields)
  local result = table.clone(fields or {})
  result.userId = player.UserId
  result.sessionTime = sessionTime(player.UserId)
  return result
end

local function emitForPlayer(player, prefix, event, fields)
  return emit(prefix, event, playerFields(player, fields))
end

local function emitFirst(player, prefix, event, fields)
  local userId = player.UserId
  local seen = seenByPlayer[userId]
  if not seen or seen[event] == true then
    return false
  end
  if emitForPlayer(player, prefix, event, fields) then
    TelemetryMath.markFirst(seen, event)
    return true
  end
  return false
end

local function getProgress(userId)
  return TelemetryMath.getFunnelProgress(seenByPlayer[userId] or {}, FunnelSteps)
end

local function completeFtue(player)
  local userId = player.UserId
  if newPlayer[userId] ~= true or ftueCompleted[userId] == true then
    return
  end
  local joined = joinedAt[userId]
  local hatchAt = firstHatchAt[userId]
  local slotAt = firstPetSlotAt[userId]
  if not joined or not hatchAt or not slotAt then
    return
  end
  local evaluation = TelemetryMath.evaluateFtue(joined, math.max(hatchAt, slotAt), FtueTargetSeconds)
  if not evaluation then
    return
  end
  local currentProgress = getProgress(userId)
  local success = emitForPlayer(player, Prefixes.HatchPool, "ftue_completed", {
    elapsedSeconds = evaluation.elapsedSeconds,
    withinTarget = evaluation.withinTarget,
    funnelCompleted = currentProgress.completed,
    funnelTotal = currentProgress.total,
  })
  if success then
    ftueCompleted[userId] = true
  end
end

function TelemetryService.init()
  if initialized then
    return
  end
  initialized = true
  emit(Prefixes.HatchPool, "session_start", {
    placeId = game.PlaceId,
    ftueTargetSeconds = FtueTargetSeconds,
  })
end

function TelemetryService.recordPlayerReady(player, isNew)
  local userId = player.UserId
  joinedAt[userId] = os.clock()
  seenByPlayer[userId] = {}
  newPlayer[userId] = isNew == true
  firstHatchAt[userId] = nil
  firstPetSlotAt[userId] = nil
  ftueCompleted[userId] = false
  if emitForPlayer(player, Prefixes.HatchPool, "player_join", { isNew = newPlayer[userId] }) then
    TelemetryMath.markFirst(seenByPlayer[userId], "player_join")
  end
end

function TelemetryService.recordPlayerLeave(player)
  local userId = player.UserId
  local currentProgress = getProgress(userId)
  local completed = ftueCompleted[userId] == true
  emitForPlayer(player, Prefixes.HatchPool, "player_leave", {
    sessionSeconds = sessionTime(userId),
    funnelCompleted = currentProgress.completed,
    funnelTotal = currentProgress.total,
    ftueCompleted = completed,
  })
  if newPlayer[userId] == true and not completed then
    emitForPlayer(player, Prefixes.HatchPool, "ftue_incomplete", {
      elapsedSeconds = sessionTime(userId),
      funnelCompleted = currentProgress.completed,
      funnelTotal = currentProgress.total,
      nextEvent = currentProgress.nextEvent,
    })
  end
  joinedAt[userId] = nil
  seenByPlayer[userId] = nil
  newPlayer[userId] = nil
  firstHatchAt[userId] = nil
  firstPetSlotAt[userId] = nil
  ftueCompleted[userId] = nil
end

function TelemetryService.recordCycleStarted(cycleId, tier, participants, eggId, diagnostics)
  local playerCount = 0
  for _, entry in ipairs(participants) do
    if entry.connected and entry.player then
      playerCount += 1
    end
  end
  local fields = {
    cycleId = cycleId,
    tier = tier,
    playerCount = playerCount,
  }
  for key, value in pairs(diagnostics or {}) do
    fields[key] = value
  end
  emit(Prefixes.HatchPool, "cycle_started", fields)
  for _, entry in ipairs(participants) do
    local player = entry.player
    if player and entry.connected then
      emitFirst(player, Prefixes.HatchPool, "egg_ready", {
        cycleId = cycleId,
        tier = tier,
        eggId = eggId,
      })
    end
  end
end

function TelemetryService.recordCycleFinished(cycleId, tier, clearSeconds)
  emit(Prefixes.HatchPool, "cycle_finished", {
    cycleId = cycleId,
    tier = tier,
    clearSeconds = clearSeconds,
  })
end

function TelemetryService.recordCannonShot(player, dealt, isWeakspot, automatic)
  emitFirst(player, Prefixes.Cannon, "first_cannon_shot", {
    dealt = dealt,
    weakspot = isWeakspot == true,
    automatic = automatic == true,
  })
end

function TelemetryService.recordLayerBreak(player, cycleId, layer, coinsAwarded)
  emitForPlayer(player, Prefixes.HatchPool, "layer_broken", {
    cycleId = cycleId,
    layer = layer,
    coinsAwarded = coinsAwarded,
  })
  emitFirst(player, Prefixes.HatchPool, "first_layer_break", {
    cycleId = cycleId,
    layer = layer,
    coinsAwarded = coinsAwarded,
  })
end

function TelemetryService.recordHatch(player, reward)
  emitForPlayer(player, Prefixes.HatchPool, "hatch_completed", {
    cycleId = reward.cycleId,
    petId = reward.petId,
    rarity = reward.rarity,
    tier = reward.tier,
    variant = reward.variant,
  })
  if
    emitFirst(player, Prefixes.HatchPool, "first_hatch", {
      cycleId = reward.cycleId,
      petId = reward.petId,
      rarity = reward.rarity,
      tier = reward.tier,
    })
  then
    firstHatchAt[player.UserId] = os.clock()
    completeFtue(player)
  end
end

function TelemetryService.recordPetSlot(player, equippedCount)
  if (tonumber(equippedCount) or 0) <= 0 then
    return
  end
  if emitFirst(player, Prefixes.HatchPool, "first_pet_slot", { equippedCount = equippedCount }) then
    firstPetSlotAt[player.UserId] = os.clock()
    completeFtue(player)
  end
end

function TelemetryService.recordUpgrade(player, upgradeId, level, cost)
  emitForPlayer(player, Prefixes.Cannon, "cannon_upgrade", {
    upgrade = upgradeId,
    level = level,
    cost = cost,
  })
end

function TelemetryService.recordReceipt(userId, productId, productName, decision, reason)
  emit(Prefixes.Receipt, "receipt_processed", {
    userId = userId,
    productId = productId,
    productName = productName,
    decision = tostring(decision),
    reason = reason,
  })
end

return TelemetryService

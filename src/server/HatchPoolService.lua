local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local EggTiers = require(Shared.EggTiers)
local CannonConfig = require(Shared.CannonConfig)
local HatchRewardMath = require(Shared.HatchRewardMath)
local RewardRollMath = require(Shared.RewardRollMath)
local BossMath = require(Shared.BossMath)
local ComboMath = require(Shared.ComboMath)
local DamageMeterMath = require(Shared.DamageMeterMath)
local WeakspotMath = require(Shared.WeakspotMath)
local BossEggConfig = require(Shared.BossEggConfig)
local BossEggMath = require(Shared.BossEggMath)
local PetCombatMath = require(Shared.PetCombatMath)
local PetIndexConfig = require(Shared.PetIndexConfig)
local TraitConfig = require(Shared.TraitConfig)
local TraitMath = require(Shared.TraitMath)
local RebirthConfig = require(Shared.RebirthConfig)
local RebirthMath = require(Shared.RebirthMath)
local QuestConfig = require(Shared.QuestConfig)
local QuestMath = require(Shared.QuestMath)
local JuiceMath = require(Shared.JuiceMath)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local RemoteValidation = require(script.Parent.RemoteValidation)
local TeamService = require(script.Parent.TeamService)
local PetIndexService = require(script.Parent.PetIndexService)
local QuestService = require(script.Parent.QuestService)
local LeaderboardService = require(script.Parent.LeaderboardService)
local JuiceService = require(script.Parent.JuiceService)
local AudioService = require(script.Parent.AudioService)
local AssetFactory = require(script.Parent.AssetFactory)
local TelemetryService = require(script.Parent.TelemetryService)
local MonetizationService = require(script.Parent.MonetizationService)

local HatchPoolService = {}
local pool = {}
local boss = nil
local cycleCounter = 0
local consecutiveSlowCycles = 0
local random = Random.new()
local remotes = {}
local rewardClaims = {}
local bossRotation = 0
local activateWeakspotLayer = nil

local function getWorld()
  return TeamService.getWorld()
end

local function bossPosition()
  local position = GameConfig.Boss.Position
  return Vector3.new(position.X, position.Y, position.Z)
end

local function getBossModel()
  return getWorld():FindFirstChild("EggBoss")
end

local function updateCoreAnchor()
  local model = getBossModel()
  local layerModel = boss and boss.layerModels and boss.layerModels[boss.currentLayer] or nil
  local primaryPart = layerModel and layerModel.PrimaryPart or nil
  local anchor = model and model.FindFirstChild and model:FindFirstChild("Boss_CorePetAnchor", true) or nil
  if anchor and primaryPart then
    anchor.CFrame = CFrame.new(primaryPart.Position)
  end
end

local function presentLayerBreak(layerModel, element)
  local ok, err = pcall(JuiceService.layerBroken, layerModel, element)
  if not ok then
    warn("[Juice] Layer break presentation failed: " .. tostring(err))
  end
end

local function presentLayerElement(element)
  local ok, err = pcall(JuiceService.setLayerElement, element)
  if not ok then
    warn("[Juice] Layer light update failed: " .. tostring(err))
  end
end

local function presentHatchCelebration()
  local ok, err = pcall(JuiceService.playHatchCelebration)
  if not ok then
    warn("[Juice] Hatch celebration presentation failed: " .. tostring(err))
  end
  local audioOk, audioErr = pcall(AudioService.play, "Hatch", bossPosition())
  if not audioOk then
    warn("[Audio] Hatch fanfare failed: " .. tostring(audioErr))
  end
end

local function presentHitEffect(position, dealt, kind, element)
  if not position or (tonumber(dealt) or 0) <= 0 then
    return
  end
  local sparkOk, sparkErr = pcall(JuiceService.spawnImpactSpark, position, kind)
  if not sparkOk then
    warn("[Juice] Impact spark presentation failed: " .. tostring(sparkErr))
  end
  local numberOk, numberErr = pcall(JuiceService.spawnDamageNumber, position, dealt, kind)
  if not numberOk then
    warn("[Juice] Damage number presentation failed: " .. tostring(numberErr))
  end
  local audioOk, audioErr = pcall(AudioService.play, JuiceMath.getHitSoundKind(kind, element), position)
  if not audioOk then
    warn("[Audio] Hit sound failed: " .. tostring(audioErr))
  end
end

local function createComboSpeedTrails(part)
  if not part then
    return nil
  end
  local config = GameConfig.Boss.Combo
  local emitter = Instance.new("ParticleEmitter")
  emitter.Name = "ComboSpeedTrails"
  emitter.Enabled = false
  emitter.Rate = config.TrailRate
  emitter.Lifetime = NumberRange.new(0.3, 0.6)
  emitter.Speed = NumberRange.new(1.5, 3)
  emitter.SpreadAngle = Vector2.new(30, 30)
  emitter.Drag = 1.5
  emitter.Acceleration = Vector3.new(0, 0.5, 0)
  emitter.EmissionDirection = Enum.NormalId.Top
  emitter.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 225, 75)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 145, 20)),
  })
  emitter.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.55),
    NumberSequenceKeypoint.new(1, 1),
  })
  emitter.Size = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.9),
    NumberSequenceKeypoint.new(1, 0.08),
  })
  emitter.Parent = part
  return emitter
end

local function updateComboSpeedTrails()
  if not boss or not boss.layerModels then
    return
  end
  local config = GameConfig.Boss.Combo
  local spinMultiplier = boss.spinMultiplier or 1
  local trailSpeed = boss.active == true and ComboMath.isTrailSpeed(spinMultiplier, config)
  for index, layerModel in pairs(boss.layerModels) do
    local active = trailSpeed and index == boss.currentLayer
    local primaryPart = layerModel.PrimaryPart
    local emitter = primaryPart and primaryPart:FindFirstChild("ComboSpeedTrails")
    if emitter and emitter:IsA("ParticleEmitter") then
      emitter.Enabled = active
      emitter.Rate = config.TrailRate * math.max(1, spinMultiplier)
    end
    for _, segment in ipairs(boss.speedSegments and boss.speedSegments[index] or {}) do
      segment.Transparency = if active then segment:GetAttribute("SpeedTransparency") or 0.3 else 1
    end
  end
end

local function isTargetActive(instance)
  if not instance then
    return true
  end
  if instance:GetAttribute("WeakspotHitAnimating") == true then
    return true
  end
  local weakspotActive = instance:GetAttribute("WeakspotActive")
  if weakspotActive ~= nil then
    return weakspotActive == true
  end
  local armorActive = instance:GetAttribute("ArmorActive")
  if armorActive ~= nil then
    return armorActive == true
  end
  return true
end

local function setLayerVisible(layerModel, visible)
  if not layerModel then
    return
  end
  for _, descendant in ipairs(layerModel:GetDescendants()) do
    if descendant:IsA("BasePart") then
      local shown = visible and isTargetActive(descendant)
      descendant.Transparency = if shown then descendant:GetAttribute("BaseTransparency") or 0 else 1
      if shown then
        local baseCanQuery = descendant:GetAttribute("BaseCanQuery")
        descendant.CanQuery = if baseCanQuery == nil then true else baseCanQuery
        if
          descendant:GetAttribute("WeakspotVisual") == true and descendant:GetAttribute("WeakspotPopPending") == true
        then
          local popOk, popErr = pcall(AssetFactory.playWeakspotSpawnAnimation, descendant)
          if not popOk then
            warn("[HatchPool] Weakspot pop animation failed: " .. tostring(popErr))
          end
        end
        if descendant:GetAttribute("ArmorPlate") == true and descendant:GetAttribute("ArmorPopPending") == true then
          local popOk, popErr = pcall(AssetFactory.playArmorSpawnAnimation, descendant)
          if not popOk then
            warn("[HatchPool] Armor pop animation failed: " .. tostring(popErr))
          end
        end
      else
        descendant.CanQuery = false
      end
    end
    if descendant:IsA("SurfaceGui") then
      descendant.Enabled = visible and isTargetActive(descendant.Parent)
    end
  end
end

local function setArmorPlateCount(layerModel, count)
  if not layerModel then
    return
  end
  local base = GameConfig.Boss.ArmorBaseCount
  local maximum = GameConfig.Boss.ArmorMaxCount
  local normalized = math.clamp(math.floor(tonumber(count) or base), base, maximum)
  for _, descendant in ipairs(layerModel:GetDescendants()) do
    if descendant:IsA("BasePart") and descendant:GetAttribute("ArmorPlate") == true then
      local index = descendant:GetAttribute("ArmorIndex") or 0
      local wasActive = descendant:GetAttribute("ArmorActive") == true
      local surfaceValid = descendant:GetAttribute("ArmorSurfaceValid") ~= false
      local active = index <= normalized and surfaceValid
      descendant:SetAttribute("ArmorActive", active)
      if active and not wasActive then
        descendant:SetAttribute("ArmorPopPending", true)
      end
    end
  end
end

local function updateWeakspotAnchor()
  if not boss then
    return
  end
  local armorCount = boss.armorPlateCount or GameConfig.Boss.ArmorBaseCount
  for index, layerModel in pairs(boss.layerModels) do
    setArmorPlateCount(layerModel, armorCount)
    setLayerVisible(layerModel, index == boss.currentLayer)
  end
  updateComboSpeedTrails()
end

local function createBossVisual()
  local oldModel = getBossModel()
  if oldModel then
    oldModel:Destroy()
  end
  local model = Instance.new("Model")
  model.Name = "EggBoss"
  model:SetAttribute("VisualMultiplier", GameConfig.Boss.VisualMultiplier)
  model:SetAttribute("ComboSpeedMult", 1)
  local egg = boss.eggId and EggTiers.getEgg(boss.eggId) or nil
  if egg then
    model:SetAttribute("EggId", egg.Id)
    model:SetAttribute("EggTier", egg.Tier)
    model:SetAttribute("EggName", egg.DisplayName)
    model:SetAttribute("EggStyle", egg.Style)
    model:SetAttribute("EggModel", egg.ModelName or "Procedural")
  end
  boss.layerModels = {}
  boss.speedSegments = {}
  boss.weakspotStates = {}
  boss.armorPlateCount = GameConfig.Boss.ArmorBaseCount
  local center = bossPosition()
  for index in ipairs(boss.layers) do
    local baseScale = BossMath.getLayerScale(index, #boss.layers, GameConfig.Boss)
    local scale = baseScale * GameConfig.Boss.VisualMultiplier
    local layerModel = AssetFactory.createEggShell(index, scale, egg)
    layerModel.Parent = model
    local shellHeight = layerModel:GetAttribute("ShellHeight") or 4.1
    local nativeWeakspotRadius = layerModel:GetAttribute("WeakspotNativeRadius") or GameConfig.Boss.WeakspotNativeRadius
    layerModel:SetAttribute("WeakspotRadius", BossMath.getWeakspotRadius(nativeWeakspotRadius, scale))
    local layerCenter =
      Vector3.new(center.X, GameConfig.Boss.PlatformPosition.Y + 0.5 + shellHeight / 2 * scale, center.Z)
    layerModel:PivotTo(CFrame.new(layerCenter))
    createComboSpeedTrails(layerModel.PrimaryPart)
    local speedSegments = {}
    for _, descendant in ipairs(layerModel:GetDescendants()) do
      if descendant:GetAttribute("SpeedSegment") == true then
        table.insert(speedSegments, descendant)
      end
    end
    boss.speedSegments[index] = speedSegments
    boss.layerModels[index] = layerModel
    boss.weakspotStates[index] =
      WeakspotMath.createStates(GameConfig.Boss.WeakspotDirections, GameConfig.Boss.WeakspotCount)
  end
  local firstLayer = boss.layerModels[1]
  model:SetAttribute("AssetStatus", firstLayer and firstLayer:GetAttribute("AssetStatus") or "ProceduralPlaceholder")
  local core = Instance.new("Part")
  core.Name = "Boss_CorePetAnchor"
  core.Size = Vector3.new(0.5, 0.5, 0.5)
  core.CFrame = CFrame.new(center)
  core.Transparency = 1
  core.Anchored = true
  core.CanCollide = false
  core.CanQuery = false
  core.Parent = model
  model.Parent = getWorld()
  updateCoreAnchor()
  for _, layerModel in pairs(boss.layerModels) do
    AssetFactory.alignArmorPlates(layerModel)
    AssetFactory.spawnWeakspots(layerModel)
  end
  activateWeakspotLayer(boss.currentLayer, os.clock())
  boss.basePivot = model:GetPivot()
  updateWeakspotAnchor()
end

local function buildEntries()
  local entries = {}
  for userId, entry in pairs(pool) do
    if entry.connected and entry.player then
      entry.userId = userId
      entry.damage = 0
      entry.damageSamples = {}
      entry.eligible = true
      local ok, data = pcall(DataManager.getCalculationData, entry.player)
      if ok and type(data) == "table" then
        entry.pity = tonumber(data.pity) or 0
        entry.rarityLuckBonus = MonetizationService.getRarityLuckBonus(entry.player, data)
      end
      table.insert(entries, entry)
    end
  end
  return entries
end

local function getTotalDamage(entries)
  local total = 0
  for _, entry in ipairs(entries or {}) do
    total += math.max(0, tonumber(entry.damage) or 0)
  end
  return total
end

local function getRewardStatus(player, bossState)
  local entry = player and pool[player.UserId] or nil
  local participants = bossState and bossState.participants or {}
  return BossEggMath.getRewardTier(
    bossState and bossState.tier or GameConfig.Coop.MinTier,
    entry and entry.damage or 0,
    getTotalDamage(participants),
    BossEggConfig
  )
end

local function getTargetInfo()
  if not boss or not boss.active then
    return nil
  end
  local model = getBossModel()
  local layer = boss.layers[boss.currentLayer]
  local layerModel = boss.layerModels[boss.currentLayer]
  local layerPart = layerModel and layerModel.PrimaryPart
  local weakspotPositions = {}
  local weakspotTargets = {}
  local weakspotTimesRemaining = {}
  local states = boss.weakspotStates and boss.weakspotStates[boss.currentLayer] or nil
  local now = os.clock()
  if layerModel then
    for index = 1, GameConfig.Boss.WeakspotCount do
      local state = states and states[index] or nil
      weakspotTimesRemaining[index] = WeakspotMath.getTimeRemaining(state, now) or 0
      local anchorName = if index == 1 then "Boss_WeakspotAnchor" else "Boss_WeakspotAnchor_" .. tostring(index)
      local weakspot = layerModel:FindFirstChild(anchorName, true)
      if weakspot and WeakspotMath.canRecordHit(state, now) and weakspot:GetAttribute("WeakspotActive") ~= false then
        table.insert(weakspotPositions, weakspot.Position)
        table.insert(weakspotTargets, { Index = index, Position = weakspot.Position })
      end
    end
  end
  if not model or not layerPart then
    return nil
  end
  local armorPlates = {}
  for _, descendant in ipairs(layerModel:GetDescendants()) do
    if
      descendant:IsA("BasePart")
      and descendant:GetAttribute("ArmorPlate") == true
      and descendant:GetAttribute("ArmorActive") ~= false
      and descendant:GetAttribute("ArmorSurfaceValid") ~= false
    then
      table.insert(armorPlates, {
        Instance = descendant,
        Index = descendant:GetAttribute("ArmorIndex") or 0,
        Position = descendant.Position,
        Size = descendant.Size,
        CFrame = descendant.CFrame,
      })
    end
  end
  return {
    model = model,
    cycleId = boss.cycleId,
    layerIndex = boss.currentLayer,
    layerName = layer.name,
    layerPosition = layerPart.Position,
    layerSize = layerPart.Size,
    layerCFrame = layerPart.CFrame,
    element = layer.element or "Neutral",
    weakspotPosition = weakspotPositions[1],
    weakspotPositions = weakspotPositions,
    weakspotTimesRemaining = weakspotTimesRemaining,
    weakspotTargets = weakspotTargets,
    weakspotRadius = layerModel:GetAttribute("WeakspotRadius") or GameConfig.Boss.WeakspotRadius,
    armorPlates = armorPlates,
  }
end

function HatchPoolService.getTargetInfo()
  return getTargetInfo()
end

function HatchPoolService.getWeakspotHit(hitPosition, target)
  local currentTarget = target or getTargetInfo()
  if not currentTarget or not BossMath.isFiniteVector(hitPosition) then
    return nil, math.huge
  end
  local nearestIndex = nil
  local nearestDistance = math.huge
  for _, weakspot in ipairs(currentTarget.weakspotTargets or {}) do
    local distance = (hitPosition - weakspot.Position).Magnitude
    if distance < nearestDistance then
      nearestDistance = distance
      nearestIndex = weakspot.Index
    end
  end
  local radius = currentTarget.weakspotRadius or GameConfig.Boss.WeakspotRadius
  if nearestIndex ~= nil and nearestDistance <= radius then
    return nearestIndex, nearestDistance
  end
  return nil, nearestDistance
end

function HatchPoolService.isCycleInProgress()
  return boss ~= nil and (boss.active == true or boss.transitioning == true)
end

local function recordActualDamage(entry, amount, now)
  entry.damageSamples = DamageMeterMath.record(entry.damageSamples, amount, now, GameConfig.DamageMeter.WindowSeconds)
end

local function getActualDps(player, now)
  local entry = pool[player.UserId]
  if not entry then
    return 0
  end
  return DamageMeterMath.getDps(entry.damageSamples, now, GameConfig.DamageMeter.WindowSeconds)
end

local function getNominalDps(player, data)
  local damageMultiplier = RebirthMath.getDamageMultiplier(data.rebirths, RebirthConfig)
    * MonetizationService.getDamageMultiplier(player, data)
  local cannonDps = CannonConfig.getDps(data.cannon.caliber, data.cannon.fireRate) * damageMultiplier
  local petDps = PetCombatMath.calculateEquippedDps(data, EggTiers.Pets, GameConfig, TraitConfig) * damageMultiplier
  return {
    totalDps = cannonDps + petDps,
    cannonDps = cannonDps,
    petDps = petDps,
  }
end

local function getLobbyDps(entries)
  local totalDps = 0
  for _, entry in ipairs(entries or {}) do
    local ok, data = pcall(DataManager.getCalculationData, entry.player)
    if ok and type(data) == "table" then
      local dpsOk, stats = pcall(getNominalDps, entry.player, data)
      if dpsOk then
        totalDps += stats.totalDps
      else
        warn(
          "[HatchPool] DPS calculation failed for "
            .. tostring(entry.player and entry.player.Name)
            .. ": "
            .. tostring(stats)
        )
      end
    end
  end
  return totalDps
end

local function getLobbyLevel(entries)
  local levels = {}
  for _, entry in ipairs(entries or {}) do
    local ok, data = pcall(DataManager.getCalculationData, entry.player)
    if ok and type(data) == "table" then
      table.insert(levels, BossEggMath.getLevelStatus(data.xp, BossEggConfig).level)
    end
  end
  return BossEggMath.getTrimmedLobbyLevel(levels, BossEggConfig)
end

local function getStateForPlayer(player)
  local data = DataManager.getData(player)
  local now = os.clock()
  local comboConfig = GameConfig.Boss.Combo
  local comboEntry = boss and boss.combos and boss.combos[player.UserId] or nil
  local personalCombo = ComboMath.getActiveCombo(comboEntry, now, comboConfig)
  local lobbyCombo = ComboMath.getHighestActiveCombo(boss and boss.combos or nil, now, comboConfig)
  local target = getTargetInfo()
  local layer = boss and boss.layers[boss.currentLayer]
  local egg = boss and boss.eggId and EggTiers.getEgg(boss.eggId) or nil
  local rewardStatus = getRewardStatus(player, boss)
  local groupContext = TeamService.getGroupContext(player)
  local levelStatus = BossEggMath.getLevelStatus(data.xp, BossEggConfig)
  return {
    cycleId = boss and boss.cycleId or 0,
    active = boss ~= nil and boss.active == true,
    eggId = egg and egg.Id or GameConfig.StarterEggId,
    eggName = egg and egg.DisplayName or "",
    tier = boss and boss.tier or GameConfig.Coop.MinTier,
    layer = boss and boss.currentLayer or 0,
    layerCount = boss and #boss.layers or 0,
    hp = layer and layer.hp or 0,
    maxHP = layer and layer.maxHP or 0,
    totalHP = boss and boss.totalHP or 0,
    petCount = boss and boss.petCount or 0,
    dps = if boss and boss.active then getActualDps(player, now) else 0,
    lobbyDps = boss and boss.lobbyDps or 0,
    lobbyLevel = boss and boss.lobbyLevel or levelStatus.level,
    level = levelStatus.level,
    xp = levelStatus.xp,
    levelXp = levelStatus.levelXp,
    nextLevelXp = levelStatus.nextLevelXp,
    levelMaxReached = levelStatus.maxReached,
    safetyTierCap = boss and boss.safetyTierCap or 1,
    safetyTargetSeconds = BossEggConfig.SafetyTargetSeconds,
    rolledTier = boss and boss.rolledTier or 0,
    safetyRerolled = boss ~= nil and boss.safetyRerolled == true,
    recoveryApplied = boss ~= nil and boss.recoveryApplied == true,
    bossLuck = boss and boss.luckBonus or MonetizationService.getServerLuckBonus(),
    bossLuckCap = BossEggConfig.MaxServerLuck,
    damageShare = rewardStatus.damageShare,
    rewardTier = rewardStatus.rewardTier,
    rewardTierPenalty = rewardStatus.tierPenalty,
    aimPosition = target and target.layerPosition or nil,
    layerSize = target and target.layerSize or nil,
    weakspotPosition = target and target.weakspotPosition or nil,
    weakspotPositions = target and target.weakspotPositions or nil,
    weakspotTimesRemaining = target and target.weakspotTimesRemaining or nil,
    coins = data.coins,
    shards = data.shards,
    gems = data.gems,
    pity = data.pity,
    totalHatches = data.totalHatches,
    totalLayerBreaks = data.totalLayerBreaks,
    totalQuestClaims = data.totalQuestClaims,
    rebirths = data.rebirths,
    groupConfigured = groupContext.groupConfigured,
    groupMember = groupContext.groupMember,
    rebirthDamageMultiplier = RebirthMath.getDamageMultiplier(data.rebirths, RebirthConfig),
    rebirthCoinMultiplier = RebirthMath.getCoinMultiplier(data.rebirths, RebirthConfig),
    unlockedSlots = math.clamp(math.floor(tonumber(data.slots.unlocked) or 0), 0, GameConfig.Slots.MaxSlots),
    availableSlots = PetCombatMath.getAvailableSlots(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots),
    teamSlotsPurchased = PetCombatMath.getTeamSlotsPurchased(data),
    weakspotRadius = target and target.weakspotRadius or GameConfig.Boss.WeakspotRadius,
    caliber = data.cannon.caliber,
    fireRate = data.cannon.fireRate,
    shellBreaker = data.cannon.shellBreaker,
    autoFire = data.cannon.autoFire,
    autoFireMultiplier = MonetizationService.getAutoFireDamageMultiplier(player, data.cannon.autoFire),
    autoFireSpeed = data.cannon.autoFireSpeed,
    autoFireSpeedMultiplier = CannonConfig.getAutoFireSpeedMultiplier(data.cannon.autoFireSpeed),
    seated = TeamService.isPlayerSeated(player),
    armorCrackActive = boss ~= nil and now < boss.armorCrackUntil,
    weakspotMarkActive = boss ~= nil and now < boss.weakspotMarkUntil,
    combo = personalCombo,
    lobbyCombo = lobbyCombo,
    comboDamageMultiplier = ComboMath.getDamageMultiplier(personalCombo, comboConfig),
    comboSpinMultiplier = boss and boss.spinMultiplier or 1,
    comboTimeRemaining = ComboMath.getTimeRemaining(comboEntry, now, comboConfig),
  }
end

local function broadcastState()
  for _, player in ipairs(Players:GetPlayers()) do
    local ok, state = pcall(getStateForPlayer, player)
    if ok then
      remotes.StateChanged:FireClient(player, state)
    end
  end
end

local broadcastQueued = false
local function queueBroadcast()
  if broadcastQueued then
    return
  end
  broadcastQueued = true
  task.delay(0.1, function()
    broadcastQueued = false
    broadcastState()
  end)
end

local function getRewardPet(reward)
  return {
    uid = reward.petUid,
    petId = reward.petId,
    rarity = reward.rarity,
    tier = reward.tier,
    variant = reward.variant,
    trait = reward.trait,
    acquiredAt = reward.acquiredAt,
  }
end

local function grantReward(player, reward)
  local pet = getRewardPet(reward)
  local validationError = TeamService.validatePetGrant(player, pet)
  if validationError then
    error(validationError)
  end
  local indexResult = PetIndexService.recordHatch(player, reward)
  if not indexResult or not indexResult.ok then
    error("Invalid hatch index reward: " .. tostring(indexResult and indexResult.reason))
  end
  local slot, addPetError = TeamService.addPet(player, pet, true)
  if addPetError then
    error(addPetError)
  end
  reward.slot = slot
  reward.levelUp = indexResult.levelUp
  indexResult.levelUp = nil
  reward.index = indexResult
  return reward
end

local function presentReward(player, reward, presentReveal)
  local presentationOk, presentationErr = pcall(TeamService.presentPetGrant, player, getRewardPet(reward), reward.slot)
  if not presentationOk then
    warn("[HatchPool] Pet presentation failed: " .. tostring(presentationErr))
  end
  LeaderboardService.notifyChanged()
  local duplicate = reward.index and reward.index.duplicate == true
  if presentReveal and not duplicate then
    TelemetryService.recordHatch(player, reward)
  end
  if presentReveal and not reward.skipReveal and not duplicate then
    local ok, result = pcall(JuiceService.playPetReveal, player, reward)
    if ok then
      reward.revealPosition = result
    else
      warn("[Juice] Pet reveal presentation failed: " .. tostring(result))
    end
  end
  if remotes.HatchResult then
    remotes.HatchResult:FireClient(player, reward)
  end
  PetIndexService.notifyChanged(player)
  QuestService.notifyChanged(player)
end

local function claimPendingRewards(player, presentReveal)
  local userId = player.UserId
  if rewardClaims[userId] then
    return false
  end
  rewardClaims[userId] = true
  local completed = false
  local ok, err = pcall(function()
    while true do
      if DataManager.savePlayer(player) ~= true then
        return
      end
      local reward = nil
      DataManager.updatePlayerAtomic(player, function(data)
        HatchRewardMath.migrateLegacyData(data, PetIndexConfig)
        PetCombatMath.normalizeEquipment(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
        reward = data.pendingRewards[1]
        if reward and presentReveal ~= true then
          reward.skipReveal = true
        end
      end)
      if not reward then
        if DataManager.savePlayer(player) == true then
          completed = true
        end
        return
      end
      local granted, grantErr = pcall(grantReward, player, reward)
      if not granted then
        warn("[HatchPool] Pending reward retained for " .. tostring(userId) .. ": " .. tostring(grantErr))
        return
      end
      if DataManager.savePlayer(player) ~= true then
        return
      end
      local acknowledged = false
      DataManager.updatePlayerAtomic(player, function(data)
        acknowledged = HatchRewardMath.acknowledge(data, reward)
      end)
      if not acknowledged then
        warn("[HatchPool] Pending reward acknowledgement failed for " .. tostring(userId))
        return
      end
      if DataManager.savePlayer(player) ~= true then
        return
      end
      local presented, presentErr = pcall(presentReward, player, reward, presentReveal == true)
      if not presented then
        warn("[HatchPool] Reward presentation failed: " .. tostring(presentErr))
      end
    end
  end)
  rewardClaims[userId] = nil
  if not ok then
    warn("[HatchPool] Pending reward processing stopped for " .. tostring(userId) .. ": " .. tostring(err))
    return false
  end
  return completed
end

local function finishHatch()
  local finished = boss
  if not finished then
    return
  end
  local clearSeconds = math.max(0, os.clock() - (finished.startedAt or os.clock()))
  finished.clearSeconds = clearSeconds
  TelemetryService.recordCycleFinished(finished.cycleId, finished.tier, clearSeconds)
  if clearSeconds > BossEggConfig.RecoverySeconds then
    consecutiveSlowCycles += 1
  else
    consecutiveSlowCycles = 0
  end
  finished.transitioning = true
  finished.active = false
  finished.combos = {}
  updateComboSpeedTrails()
  presentHatchCelebration()
  local ok, err = pcall(function()
    local totalDamage = getTotalDamage(finished.participants)
    for _, entry in ipairs(finished.participants) do
      local rewardStatus = BossEggMath.getRewardTier(finished.tier, entry.damage, totalDamage, BossEggConfig)
      entry.eligible = rewardStatus.eligible
      if rewardStatus.eligible then
        local entryOk, entryErr = pcall(function()
          local player = entry.player
          local entitlement = RewardRollMath.createEntitlement(
            finished.cycleId,
            finished.tier,
            rewardStatus,
            HttpService:GenerateGUID(false),
            os.time(),
            false
          )
          local data = nil
          if player and entry.connected then
            local dataOk, result = pcall(DataManager.getCalculationData, player)
            if dataOk and type(result) == "table" then
              data = result
            end
          end
          if data then
            local reward = RewardRollMath.roll(entitlement, data, random)
            local queued = DataManager.queueReward(entry.userId, reward)
            if queued == true and player and entry.connected then
              claimPendingRewards(player, true)
            end
          else
            entitlement.skipReveal = true
            local deferred = DataManager.deferReward(entry.userId, entitlement)
            if deferred ~= true then
              warn("[HatchPool] Deferred reward retained for retry for " .. tostring(entry.userId))
            end
          end
        end)
        if not entryOk then
          warn("[HatchPool] Reward failed for " .. tostring(entry.userId) .. ": " .. tostring(entryErr))
        end
      end
    end
  end)
  finished.transitioning = false
  broadcastState()
  task.delay(GameConfig.Boss.HatchCelebrationDuration, function()
    if boss == finished and not finished.active and not finished.transitioning then
      HatchPoolService.startCycle()
    end
  end)
  if not ok then
    error(err)
  end
end

local function handleLayerBreak(player)
  DataManager.assertMutable(player)
  local brokenLayer = boss.currentLayer
  local tierConfig = EggTiers.getTier(boss.tier)
  local baseCoins = tierConfig.LayerCoinRewards[brokenLayer]
  local baseShards = tierConfig.LayerShardRewards[brokenLayer]
  local coinsAwarded = baseCoins
  DataManager.updatePlayer(player, function(data)
    local hasGreed =
      PetCombatMath.hasEquippedTrait(data, "Greed", GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
    coinsAwarded = math.floor(
      baseCoins
          * TraitMath.getCoinMultiplier(hasGreed, TraitConfig)
          * RebirthMath.getCoinMultiplier(data.rebirths, RebirthConfig)
          * MonetizationService.getCoinMultiplier(player)
        + 0.5
    )
    data.coins += coinsAwarded
    data.shards += baseShards
    data.totalLayerBreaks += 1
    QuestMath.addProgress(data, "layer", 1, QuestConfig, os.time())
  end)
  QuestService.notifyChanged(player)
  local layerModel = boss.layerModels[brokenLayer]
  updateCoreAnchor()
  if layerModel then
    presentLayerBreak(layerModel, boss.layers[brokenLayer].element or "Neutral")
    layerModel:Destroy()
    boss.layerModels[brokenLayer] = nil
  end
  remotes.LayerBroken:FireAllClients({
    cycleId = boss.cycleId,
    layer = brokenLayer,
    nextLayer = if brokenLayer < #boss.layers then brokenLayer + 1 else nil,
    coinsAwarded = coinsAwarded,
  })
  TelemetryService.recordLayerBreak(player, boss.cycleId, brokenLayer, coinsAwarded)
  task.spawn(DataManager.savePlayer, player)

  if brokenLayer >= #boss.layers then
    finishHatch()
    return
  end

  boss.currentLayer += 1
  boss.armorCrackUntil = os.clock() + GameConfig.Boss.ArmorCrackDuration
  updateCoreAnchor()
  activateWeakspotLayer(boss.currentLayer, os.clock())
  presentLayerElement(boss.layers[boss.currentLayer].element or "Neutral")
  updateWeakspotAnchor()
  broadcastState()
end

local function getShatterMultiplier()
  local count = 0
  for _, player in ipairs(Players:GetPlayers()) do
    local ok, data = pcall(DataManager.getData, player)
    if not ok then
      ok, data = pcall(DataManager.getCalculationData, player)
    end
    if ok then
      count += PetCombatMath.countEquippedTraits(data, "Shatter", GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
    end
  end
  return TraitMath.getShatterMultiplier(count, TraitConfig)
end

function HatchPoolService.recordArmorBlock(player, hitPosition)
  if not boss or not boss.active then
    return false, 0
  end
  local entry = pool[player.UserId]
  if not entry or not entry.connected then
    return false, 0
  end
  DataManager.assertMutable(player)
  local target = getTargetInfo()
  local armorHit = target and BossMath.getArmorHit(hitPosition, target.armorPlates, GameConfig.Boss.ArmorAimTolerance)
  if not armorHit then
    return false, 0
  end
  boss.combos = boss.combos or {}
  boss.combos[player.UserId] = nil
  if armorHit.Instance then
    local animationOk, animationErr = pcall(AssetFactory.playArmorHitAnimation, armorHit.Instance)
    if not animationOk then
      warn("[HatchPool] Armor hit animation failed: " .. tostring(animationErr))
    end
  end
  local ok, err = pcall(JuiceService.spawnArmorBlocked, armorHit.Position)
  if not ok then
    warn("[Juice] Armor block presentation failed: " .. tostring(err))
  end
  broadcastState()
  return true, 0
end

local function setWeakspotActive(layerIndex, index, active)
  local layerModel = boss and boss.layerModels and boss.layerModels[layerIndex]
  if not layerModel then
    return
  end
  local visual = layerModel:FindFirstChild("WeakspotVisual_" .. tostring(index), true)
  local anchorName = if index == 1 then "Boss_WeakspotAnchor" else "Boss_WeakspotAnchor_" .. tostring(index)
  local weakspotAnchor = layerModel:FindFirstChild(anchorName, true)
  if visual then
    visual:SetAttribute("WeakspotActive", active)
  end
  if weakspotAnchor then
    weakspotAnchor:SetAttribute("WeakspotActive", active)
  end
  setLayerVisible(layerModel, boss.currentLayer == layerIndex)
end

activateWeakspotLayer = function(layerIndex, now)
  local states = boss.weakspotStates and boss.weakspotStates[layerIndex] or nil
  local layerModel = boss.layerModels and boss.layerModels[layerIndex] or nil
  for index, state in pairs(states or {}) do
    local anchorName = if index == 1 then "Boss_WeakspotAnchor" else "Boss_WeakspotAnchor_" .. tostring(index)
    local weakspotAnchor = layerModel and layerModel:FindFirstChild(anchorName, true) or nil
    local visual = layerModel and layerModel:FindFirstChild("WeakspotVisual_" .. tostring(index), true) or nil
    state.hits = 0
    state.active = weakspotAnchor ~= nil
    state.respawnAt = nil
    state.expiresAt = nil
    if state.active then
      WeakspotMath.restartExpiration(state, now, GameConfig.Boss.WeakspotLifetime)
    end
    if visual then
      visual:SetAttribute("WeakspotPopPending", true)
    end
    setWeakspotActive(layerIndex, index, state.active)
  end
end

local function respawnWeakspot(cycleId, layerIndex, index, attempt)
  local attemptNumber = (tonumber(attempt) or 0) + 1
  task.delay(GameConfig.Boss.WeakspotRespawnDelay, function()
    if not boss or not boss.active or boss.cycleId ~= cycleId or boss.currentLayer ~= layerIndex then
      return
    end
    local states = boss.weakspotStates and boss.weakspotStates[layerIndex]
    local state = states and states[index]
    local layerModel = boss.layerModels and boss.layerModels[layerIndex]
    if not state or state.active ~= false or not layerModel or not layerModel.PrimaryPart then
      return
    end
    local armorDirections = {}
    local armorCount = boss.armorPlateCount or GameConfig.Boss.ArmorBaseCount
    for armorIndex = 1, armorCount do
      table.insert(armorDirections, GameConfig.Boss.ArmorDirections[armorIndex])
    end
    local scale = tonumber(layerModel:GetAttribute("RuntimeScale")) or layerModel:GetScale()
    local directionIndex = nil
    if scale > 0 then
      directionIndex = WeakspotMath.chooseRespawnDirection(
        states,
        index,
        GameConfig.Boss.WeakspotDirections,
        armorDirections,
        layerModel.PrimaryPart.Size / scale,
        function(direction, shellSize)
          return BossMath.getWeakspotSpawnSurface(direction, shellSize, GameConfig.Boss.WeakspotEquatorHalfBandFraction)
        end
      )
    end
    local movedOk, moved = false, false
    if directionIndex then
      movedOk, moved = pcall(AssetFactory.relocateWeakspot, layerModel, index, directionIndex)
    end
    if not directionIndex or not movedOk or not moved then
      if attemptNumber < 3 then
        respawnWeakspot(cycleId, layerIndex, index, attemptNumber)
      else
        local currentDirection = GameConfig.Boss.WeakspotDirections[state.directionIndex]
        local currentOk, currentMoved = false, false
        if currentDirection then
          currentOk, currentMoved = pcall(AssetFactory.relocateWeakspot, layerModel, index, state.directionIndex)
        end
        if currentOk and currentMoved then
          warn("[HatchPool] Weakspot respawn failed; reactivating raycast-valid current position")
          state.hits = 0
          state.active = true
          WeakspotMath.restartExpiration(state, os.clock(), GameConfig.Boss.WeakspotLifetime)
          setWeakspotActive(layerIndex, index, true)
          broadcastState()
        else
          state.expiresAt = nil
          warn("[HatchPool] Weakspot respawn failed; keeping equator-excluded or invalid position inactive")
        end
      end
      return
    end
    state.directionIndex = directionIndex
    state.hits = 0
    state.active = true
    WeakspotMath.restartExpiration(state, os.clock(), GameConfig.Boss.WeakspotLifetime)
    setWeakspotActive(layerIndex, index, true)
    broadcastState()
  end)
end

local function hideWeakspotForRespawn(layerIndex, index, now)
  local states = boss.weakspotStates and boss.weakspotStates[layerIndex]
  local state = states and states[index]
  if not state or state.active == false then
    return false
  end
  state.active = false
  state.expiresAt = nil
  state.respawnAt = now + GameConfig.Boss.WeakspotRespawnDelay
  setWeakspotActive(layerIndex, index, false)
  respawnWeakspot(boss.cycleId, layerIndex, index)
  return true
end

local function registerWeakspotHit(index, now)
  local layerIndex = boss.currentLayer
  local states = boss.weakspotStates and boss.weakspotStates[layerIndex]
  local state = states and states[index]
  if not state or state.active == false then
    return false
  end
  local hits, shouldRespawn = WeakspotMath.recordHit(state, GameConfig.Boss.WeakspotHitsToRespawn, now)
  if hits == 0 then
    if WeakspotMath.isExpired(state, now) then
      hideWeakspotForRespawn(layerIndex, index, now)
    end
    return false
  end
  state.hits = hits
  local layerModel = boss.layerModels and boss.layerModels[layerIndex] or nil
  local visual = layerModel and layerModel:FindFirstChild("WeakspotVisual_" .. tostring(index), true) or nil
  if visual then
    local animationOk, animationErr = pcall(AssetFactory.playWeakspotHitAnimation, visual, shouldRespawn)
    if not animationOk then
      warn("[HatchPool] Weakspot hit animation failed: " .. tostring(animationErr))
      visual:SetAttribute("WeakspotHitAnimating", false)
      if not shouldRespawn then
        visual:SetAttribute("BaseCanQuery", true)
        visual.CanQuery = true
      end
    end
  end
  if shouldRespawn then
    hideWeakspotForRespawn(layerIndex, index, now)
  end
  return true
end

function HatchPoolService.recordShot(
  player,
  baseDamage,
  shellBreakerMultiplier,
  isWeakspot,
  applyTeamTraits,
  hitPosition,
  automatic
)
  if not boss or not boss.active then
    return false, 0
  end
  local entry = pool[player.UserId]
  if not entry or not entry.connected then
    return false, 0
  end
  DataManager.assertMutable(player)
  local layer = boss.layers[boss.currentLayer]
  local target = getTargetInfo()
  local damagePosition = hitPosition or target and target.layerPosition or bossPosition()
  local now = os.clock()
  local comboConfig = GameConfig.Boss.Combo
  local weakspotIndex = nil
  if isWeakspot then
    weakspotIndex = HatchPoolService.getWeakspotHit(hitPosition, target)
    isWeakspot = weakspotIndex ~= nil
  end
  if weakspotIndex and not registerWeakspotHit(weakspotIndex, now) then
    weakspotIndex = nil
    isWeakspot = false
  end
  boss.combos = boss.combos or {}
  if ComboMath.canBuildCombo(automatic, isWeakspot, applyTeamTraits) then
    boss.combos[player.UserId] = ComboMath.recordHit(boss.combos[player.UserId], now, comboConfig)
  end
  local activeCombo = ComboMath.getActiveCombo(boss.combos[player.UserId], now, comboConfig)
  local damage = baseDamage * shellBreakerMultiplier
  damage *= BossMath.armorCrackMultiplier(now, boss.armorCrackUntil, GameConfig.Boss)
  if isWeakspot then
    damage *= CannonConfig.WeakspotMultiplier
    boss.weakspotMarkUntil = now + GameConfig.Boss.WeakspotMarkDuration
  end
  if ComboMath.canBenefitFromDamage(automatic, applyTeamTraits) then
    damage *= ComboMath.getDamageMultiplier(activeCombo, comboConfig)
  end
  if applyTeamTraits ~= false then
    local data = DataManager.getData(player)
    damage *= RebirthMath.getDamageMultiplier(data.rebirths, RebirthConfig)
    damage *= getShatterMultiplier()
    damage *= MonetizationService.getDamageMultiplier(player)
  end
  local remaining, dealt, broken = BossMath.damageLayer(layer.hp, damage)
  layer.hp = remaining
  entry.damage += dealt
  recordActualDamage(entry, dealt, now)
  LeaderboardService.recordDamage(player, dealt)
  if broken then
    handleLayerBreak(player)
  else
    broadcastState()
  end
  local kind = if isWeakspot then "Weakspot" elseif applyTeamTraits == false then "Receipt" else "Cannon"
  presentHitEffect(damagePosition, dealt, kind, layer.element)
  return true, dealt, isWeakspot == true
end

function HatchPoolService.recordPetShot(player, petUid, slotIndex, cycleId, layerIndex, hitPosition)
  if not boss or not boss.active or boss.cycleId ~= cycleId or boss.currentLayer ~= layerIndex then
    return false, 0
  end
  local entry = pool[player.UserId]
  if not entry or not entry.connected then
    return false, 0
  end
  DataManager.assertMutable(player)
  local ok, data = pcall(DataManager.getData, player)
  if not ok then
    return false, 0
  end
  local index = PetCombatMath.normalizeSlotIndex(slotIndex, GameConfig.Slots.MaxSlots)
  if
    not index
    or not PetCombatMath.isSlotUnlocked(data, index, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
    or not PetCombatMath.isPetEquipped(data, index, petUid, GameConfig.Slots.MaxSlots)
  then
    return false, 0
  end
  local pet = PetCombatMath.findPet(data, petUid)
  local definition = pet and EggTiers.Pets[pet.petId] or nil
  local stats = pet and PetCombatMath.calculateStats(pet, definition, GameConfig, TraitConfig) or nil
  if not stats or not definition then
    return false, 0
  end
  local layer = boss.layers[layerIndex]
  local target = getTargetInfo()
  local damagePosition = hitPosition or target and target.layerPosition or bossPosition()
  local now = os.clock()
  local baseDamage = stats.DamagePerProjectile
  baseDamage *= RebirthMath.getDamageMultiplier(data.rebirths, RebirthConfig)
  baseDamage *= MonetizationService.getDamageMultiplier(player)
  baseDamage *= BossMath.elementMultiplier(definition.Element, layer.element or "Neutral", GameConfig.Hatch.Elements)
  baseDamage *= BossMath.armorCrackMultiplier(now, boss.armorCrackUntil, GameConfig.Boss)
  if now < boss.weakspotMarkUntil then
    baseDamage *= 1 + GameConfig.Boss.WeakspotTeamCritBonus
  end
  local targets = {
    {
      id = "boss",
      distance = 0,
      layer = layer,
      isPrimary = true,
      onBreak = function()
        handleLayerBreak(player)
      end,
    },
  }
  local bonuses = TraitMath.getBonusTargets(pet.trait, "boss", targets, TraitConfig)
  local primaryBonus = 0
  local secondaryBonuses = {}
  for _, bonus in ipairs(bonuses) do
    if bonus.fallback and bonus.target.id == "boss" then
      primaryBonus += baseDamage * bonus.multiplier
    else
      table.insert(secondaryBonuses, bonus)
    end
  end
  local shatterMultiplier = getShatterMultiplier()
  local remaining, dealt, broken = BossMath.damageLayer(layer.hp, (baseDamage + primaryBonus) * shatterMultiplier)
  layer.hp = remaining
  entry.damage = (entry.damage or 0) + dealt
  recordActualDamage(entry, dealt, now)
  local totalDealt = dealt
  LeaderboardService.recordDamage(player, dealt)
  if broken then
    handleLayerBreak(player)
    presentHitEffect(damagePosition, totalDealt, "Pet", layer.element)
    return true, totalDealt
  end
  for _, bonus in ipairs(secondaryBonuses) do
    local targetLayer = bonus.target.layer
    if targetLayer and targetLayer.hp > 0 then
      local secondaryRemaining, secondaryDealt, secondaryBroken =
        BossMath.damageLayer(targetLayer.hp, baseDamage * bonus.multiplier * shatterMultiplier)
      targetLayer.hp = secondaryRemaining
      entry.damage += secondaryDealt
      recordActualDamage(entry, secondaryDealt, now)
      totalDealt += secondaryDealt
      LeaderboardService.recordDamage(player, secondaryDealt)
      if secondaryBroken then
        bonus.target.onBreak()
        presentHitEffect(damagePosition, totalDealt, "Pet", targetLayer.element)
        return true, totalDealt
      end
    end
  end
  queueBroadcast()
  presentHitEffect(damagePosition, totalDealt, "Pet", layer.element)
  return true, totalDealt
end

local function countCyclePets(entries)
  local count = 0
  for _, entry in ipairs(entries) do
    local player = entry.player or Players:GetPlayerByUserId(tonumber(entry.userId) or 0)
    if player then
      local ok, data = pcall(DataManager.getCalculationData, player)
      if ok then
        count += PetCombatMath.countEquippedPets(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
      end
    end
  end
  return count
end

local function rotateBoss(deltaTime)
  if not boss or not boss.active then
    return
  end
  local model = getBossModel()
  if not model then
    return
  end
  local now = os.clock()
  local layerIndex = boss.currentLayer
  local states = boss.weakspotStates and boss.weakspotStates[layerIndex] or nil
  for index, state in pairs(states or {}) do
    if WeakspotMath.isExpired(state, now) then
      hideWeakspotForRespawn(layerIndex, index, now)
    end
  end
  local comboConfig = GameConfig.Boss.Combo
  local highestCombo = ComboMath.getHighestActiveCombo(boss.combos, now, comboConfig)
  local armorCount = ComboMath.getArmorPlateCount(highestCombo, GameConfig.Boss)
  if armorCount ~= boss.armorPlateCount then
    boss.armorPlateCount = armorCount
    local layerModel = boss.layerModels and boss.layerModels[boss.currentLayer]
    setArmorPlateCount(layerModel, armorCount)
    setLayerVisible(layerModel, true)
  end
  local targetMultiplier = ComboMath.getSpinMultiplier(highestCombo, comboConfig)
  local safeDelta = math.clamp(tonumber(deltaTime) or 0, 0, 0.25)
  boss.spinMultiplier = ComboMath.smoothMultiplier(boss.spinMultiplier or 1, targetMultiplier, safeDelta, comboConfig)
  bossRotation = (bossRotation + safeDelta * GameConfig.Boss.RotationSpeed * boss.spinMultiplier) % (2 * math.pi)
  local center = bossPosition()
  local basePivot = boss.basePivot or model:GetPivot()
  model:PivotTo(CFrame.new(center) * CFrame.Angles(0, bossRotation, 0) * CFrame.new(-center) * basePivot)
  local publishedMultiplier = math.floor(boss.spinMultiplier * 1000 + 0.5) / 1000
  if publishedMultiplier ~= boss.publishedSpinMultiplier then
    model:SetAttribute("ComboSpeedMult", publishedMultiplier)
    boss.publishedSpinMultiplier = publishedMultiplier
  end
  updateComboSpeedTrails()
  queueBroadcast()
end

function HatchPoolService.startCycle()
  if HatchPoolService.isCycleInProgress() then
    return
  end
  local entries = buildEntries()
  if #entries == 0 then
    return
  end
  local luckBonus = MonetizationService.getServerLuckBonus()
  local petCount = countCyclePets(entries)
  local lobbyDps = getLobbyDps(entries)
  local lobbyLevel = getLobbyLevel(entries)
  local scaledHpByTier = {}
  for tier = 1, BossEggConfig.MaxTier do
    local candidate = EggTiers.getTier(tier)
    scaledHpByTier[tier] = BossMath.getTotalHP(candidate.BaseHP, #entries, GameConfig.Boss, petCount)
  end
  local safetyTierCap = BossEggMath.getSafetyTierCap(lobbyDps, scaledHpByTier, BossEggConfig)
  local probabilities = BossEggMath.getTierProbabilities(lobbyLevel, luckBonus, BossEggConfig)
  local rolledTier = BossEggMath.rollWeightedTier(random:NextNumber() * 100, probabilities)
  local spawnTier = rolledTier
  local safetyRerolled = false
  if not BossEggMath.isTierSafe(spawnTier, lobbyDps, scaledHpByTier, BossEggConfig) then
    local safeProbabilities =
      BossEggMath.getSafeTierProbabilities(probabilities, lobbyDps, scaledHpByTier, BossEggConfig)
    spawnTier = BossEggMath.rollWeightedTier(random:NextNumber() * 100, safeProbabilities)
    safetyRerolled = true
  end
  local recoveryApplied = false
  spawnTier, recoveryApplied = BossEggMath.applyRecoveryTier(spawnTier, consecutiveSlowCycles, BossEggConfig)
  if recoveryApplied then
    consecutiveSlowCycles = 0
  end
  local tierConfig = EggTiers.getTier(spawnTier)
  local layers, totalHP =
    BossMath.createLayers(tierConfig.BaseHP, tierConfig.LayerWeights, #entries, GameConfig.Boss, petCount)
  for index, layer in ipairs(layers) do
    layer.element = GameConfig.Boss.LayerElements[index] or "Neutral"
  end
  cycleCounter += 1
  bossRotation = 0
  boss = {
    cycleId = cycleCounter,
    active = true,
    transitioning = false,
    eggId = tierConfig.EggId,
    tier = spawnTier,
    rolledTier = rolledTier,
    lobbyDps = lobbyDps,
    lobbyLevel = lobbyLevel,
    safetyTierCap = safetyTierCap,
    safetyTargetSeconds = BossEggConfig.SafetyTargetSeconds,
    safetyRerolled = safetyRerolled,
    recoveryApplied = recoveryApplied,
    luckBonus = luckBonus,
    layers = layers,
    layerModels = {},
    totalHP = totalHP,
    petCount = petCount,
    currentLayer = 1,
    participants = entries,
    combos = {},
    spinMultiplier = 1,
    publishedSpinMultiplier = 1,
    armorCrackUntil = 0,
    weakspotMarkUntil = 0,
    startedAt = os.clock(),
  }
  createBossVisual()
  presentLayerElement(boss.layers[boss.currentLayer].element or "Neutral")
  broadcastState()
  TelemetryService.recordCycleStarted(boss.cycleId, boss.tier, boss.participants, tierConfig.EggId, {
    rolledTier = rolledTier,
    lobbyLevel = lobbyLevel,
    lobbyDps = lobbyDps,
    safetyTierCap = safetyTierCap,
    safetyTargetSeconds = BossEggConfig.SafetyTargetSeconds,
    safetyRerolled = safetyRerolled,
    recoveryApplied = recoveryApplied,
  })
end

function HatchPoolService.autoEquipBest(player, payload)
  if not RemoteValidation.validate(player, "AutoEquipBest", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  return TeamService.autoEquipBest(player, getTargetInfo())
end

function HatchPoolService.handleRebirth(player)
  local data = DataManager.getData(player)
  local entry = pool[player.UserId]
  if entry then
    entry.damage = 0
    entry.eligible = true
    entry.pity = data.pity
  end
  broadcastState()
end

local function handleJoin(player)
  local data = DataManager.loadPlayer(player)
  if type(data) ~= "table" or DataManager.isReadOnly(player) then
    player:Kick("Your progress could not be loaded. Please rejoin.")
    return
  end
  MonetizationService.refreshPlayer(player, true)
  data = DataManager.getData(player)
  local isNew = (tonumber(data.totalHatches) or 0) <= 0 and #data.pets == 0
  TelemetryService.recordPlayerReady(player, isNew)
  TeamService.attachPlayer(player)
  local entry = pool[player.UserId] or { damage = 0 }
  entry.userId = player.UserId
  entry.player = player
  entry.connected = true
  entry.damageSamples = {}
  entry.eligible = true
  entry.pity = data.pity
  entry.rarityLuckBonus = MonetizationService.getRarityLuckBonus(player, data)
  pool[player.UserId] = entry
  claimPendingRewards(player)
  if not HatchPoolService.isCycleInProgress() then
    HatchPoolService.startCycle()
  else
    local participating = false
    for _, participant in ipairs(boss.participants) do
      if participant.userId == entry.userId then
        participating = true
        break
      end
    end
    if not participating then
      table.insert(boss.participants, entry)
    end
    broadcastState()
  end
  remotes.StateChanged:FireClient(player, getStateForPlayer(player))
end

local function handleLeave(player)
  TelemetryService.recordPlayerLeave(player)
  if boss and boss.combos then
    boss.combos[player.UserId] = nil
  end
  local entry = pool[player.UserId]
  if entry then
    local ok, data = pcall(DataManager.getData, player)
    if ok and type(data) == "table" then
      entry.pity = tonumber(data.pity) or entry.pity
      entry.rarityLuckBonus = MonetizationService.getRarityLuckBonus(player, data)
    end
    entry.connected = false
    entry.player = nil
    entry.damageSamples = nil
  end
  local released = DataManager.releasePlayer(player)
  if not released then
    warn("[HatchPool] Session retained for save retry for " .. tostring(player.UserId))
  end
  TeamService.removePlayer(player)
  broadcastState()
end

function HatchPoolService.init()
  remotes.StateChanged = Remotes.get("StateChanged")
  remotes.LayerBroken = Remotes.get("LayerBroken")
  remotes.HatchResult = Remotes.get("HatchResult")
  remotes.AutoEquipBest = Remotes.get("AutoEquipBest")
  remotes.RequestState = Remotes.get("RequestState")
  remotes.AutoEquipBest.OnServerInvoke = function(player, payload)
    local ok, result = pcall(HatchPoolService.autoEquipBest, player, payload)
    if ok then
      return result
    end
    warn("[HatchPool] Auto-equip rejected: " .. tostring(result))
    return { ok = false, reason = "Unavailable" }
  end
  remotes.RequestState.OnServerInvoke = function(player, payload)
    if not RemoteValidation.validate(player, "RequestState", payload) then
      return { ok = false, reason = "InvalidPayload" }
    end
    TeamService.refreshGroupMembership(player)
    local ok, result = pcall(getStateForPlayer, player)
    if ok then
      return result
    end
    warn("[HatchPool] State request rejected: " .. tostring(result))
    return nil
  end
  TeamService.SeatingChanged.Event:Connect(function()
    broadcastState()
  end)
  TeamService.FormationChanged.Event:Connect(function()
    broadcastState()
  end)
  TeamService.CurrencyChanged.Event:Connect(function()
    broadcastState()
  end)
  MonetizationService.Changed.Event:Connect(function()
    queueBroadcast()
  end)
  RunService.Heartbeat:Connect(rotateBoss)
  Players.PlayerAdded:Connect(function(player)
    task.spawn(handleJoin, player)
  end)
  Players.PlayerRemoving:Connect(handleLeave)
  for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(handleJoin, player)
  end
end

return HatchPoolService

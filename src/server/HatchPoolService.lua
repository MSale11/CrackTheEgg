local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local EggTiers = require(Shared.EggTiers)
local CannonConfig = require(Shared.CannonConfig)
local HatchRewardMath = require(Shared.HatchRewardMath)
local HatchMath = require(Shared.HatchMath)
local BossMath = require(Shared.BossMath)
local PetCombatMath = require(Shared.PetCombatMath)
local TraitConfig = require(Shared.TraitConfig)
local TraitMath = require(Shared.TraitMath)
local RebirthConfig = require(Shared.RebirthConfig)
local RebirthMath = require(Shared.RebirthMath)
local QuestConfig = require(Shared.QuestConfig)
local QuestMath = require(Shared.QuestMath)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local RemoteValidation = require(script.Parent.RemoteValidation)
local TeamService = require(script.Parent.TeamService)
local PetIndexService = require(script.Parent.PetIndexService)
local LeaderboardService = require(script.Parent.LeaderboardService)
local JuiceService = require(script.Parent.JuiceService)
local AssetFactory = require(script.Parent.AssetFactory)
local TelemetryService = require(script.Parent.TelemetryService)
local MonetizationService = require(script.Parent.MonetizationService)
local MonetizationConfig = require(Shared.MonetizationConfig)
local MonetizationMath = require(Shared.MonetizationMath)

local HatchPoolService = {}
local pool = {}
local boss = nil
local cycleCounter = 0
local random = Random.new()
local remotes = {}
local rewardClaims = {}
local bossRotation = 0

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
end

local function presentHitEffect(position, dealt, kind)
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
end

local function setLayerVisible(layerModel, visible)
  if not layerModel then
    return
  end
  for _, descendant in ipairs(layerModel:GetDescendants()) do
    if descendant:IsA("BasePart") then
      descendant.Transparency = if visible then descendant:GetAttribute("BaseTransparency") or 0 else 1
      if visible then
        local baseCanQuery = descendant:GetAttribute("BaseCanQuery")
        descendant.CanQuery = if baseCanQuery == nil then true else baseCanQuery
      else
        descendant.CanQuery = false
      end
    end
  end
end

local function updateWeakspotAnchor()
  if not boss then
    return
  end
  for index, layerModel in pairs(boss.layerModels) do
    setLayerVisible(layerModel, index == boss.currentLayer)
  end
end

local function createBossVisual()
  local oldModel = getBossModel()
  if oldModel then
    oldModel:Destroy()
  end
  local model = Instance.new("Model")
  model.Name = "EggBoss"
  model:SetAttribute("VisualMultiplier", GameConfig.Boss.VisualMultiplier)
  local egg = boss.eggId and EggTiers.getEgg(boss.eggId) or nil
  if egg then
    model:SetAttribute("EggId", egg.Id)
    model:SetAttribute("EggTier", egg.Tier)
    model:SetAttribute("EggName", egg.DisplayName)
    model:SetAttribute("EggStyle", egg.Style)
    model:SetAttribute("EggModel", egg.ModelName or "Procedural")
  end
  boss.layerModels = {}
  local center = bossPosition()
  for index in ipairs(boss.layers) do
    local baseScale = GameConfig.Boss.BaseLayerScale - (index - 1) * GameConfig.Boss.LayerScaleStep
    local scale = baseScale * GameConfig.Boss.VisualMultiplier
    local layerModel = AssetFactory.createEggShell(index, scale, egg)
    layerModel.Parent = model
    local shellHeight = layerModel:GetAttribute("ShellHeight") or 4.1
    local layerCenter =
      Vector3.new(center.X, GameConfig.Boss.PlatformPosition.Y + 0.5 + shellHeight / 2 * scale, center.Z)
    layerModel:PivotTo(CFrame.new(layerCenter))
    boss.layerModels[index] = layerModel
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
  boss.basePivot = model:GetPivot()
  updateWeakspotAnchor()
end

local function buildEntries()
  local entries = {}
  for userId, entry in pairs(pool) do
    if entry.connected then
      local egg = EggTiers.getEgg(entry.eggId)
      if egg then
        entry.userId = userId
        entry.tier = egg.Tier
        entry.eligible = entry.damage > 0 or entry.eggId ~= nil
        table.insert(entries, entry)
      end
    end
  end
  return entries
end

local function addFallbackEntries(entries)
  if #entries > 0 then
    return entries
  end
  for _, player in ipairs(Players:GetPlayers()) do
    local userId = player.UserId
    local entry = pool[userId]
    if not entry then
      entry = { damage = 0 }
      pool[userId] = entry
    end
    entry.userId = userId
    entry.player = player
    entry.connected = true
    entry.eggId = GameConfig.FreeFallbackEggId
    entry.tier = EggTiers.getEgg(entry.eggId).Tier
    entry.damage = 0
    entry.eligible = true
    entry.free = true
    table.insert(entries, entry)
  end
  return entries
end

local function consumeEntries(entries)
  for _, entry in ipairs(entries) do
    local player = Players:GetPlayerByUserId(entry.userId)
    if player then
      DataManager.updatePlayer(player, function(data)
        local egg = EggTiers.getEgg(entry.eggId)
        local available = data.eggs[entry.eggId] or 0
        if available > 0 then
          entry.free = false
        end
        if not entry.free and available <= 0 and not egg.Free then
          entry.eggId = GameConfig.FreeFallbackEggId
          entry.free = true
        end
        if not entry.free and not egg.Free then
          data.eggs[entry.eggId] = available - 1
        end
        entry.tier = EggTiers.getEgg(entry.eggId).Tier
        entry.pity = data.pity
        data.submittedEggId = entry.eggId
      end)
    end
  end
end

local function getTargetInfo()
  if not boss or not boss.active then
    return nil
  end
  local model = getBossModel()
  local layer = boss.layers[boss.currentLayer]
  local layerModel = boss.layerModels[boss.currentLayer]
  local layerPart = layerModel and layerModel.PrimaryPart
  local weakspot = layerModel and layerModel:FindFirstChild("Boss_WeakspotAnchor", true)
  if not model or not layerPart or not weakspot then
    return nil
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
    weakspotPosition = weakspot.Position,
  }
end

function HatchPoolService.getTargetInfo()
  return getTargetInfo()
end

function HatchPoolService.isCycleInProgress()
  return boss ~= nil and (boss.active == true or boss.transitioning == true)
end

local function getStateForPlayer(player)
  local data = DataManager.getData(player)
  local target = getTargetInfo()
  local layer = boss and boss.layers[boss.currentLayer]
  local poolResult = if boss
    then HatchMath.calculatePool(boss.participants, GameConfig.Coop)
    else HatchMath.calculatePool(buildEntries(), GameConfig.Coop)
  local egg = EggTiers.getEgg(data.submittedEggId)
  if boss and boss.eggId then
    egg = EggTiers.getEgg(boss.eggId)
  end
  local groupContext = TeamService.getGroupContext(player)
  return {
    cycleId = boss and boss.cycleId or 0,
    active = boss ~= nil and boss.active,
    eggId = egg and egg.Id or GameConfig.StarterEggId,
    eggName = egg and egg.DisplayName or "",
    tier = boss and boss.tier or GameConfig.Coop.MinTier,
    layer = boss and boss.currentLayer or 0,
    layerCount = boss and #boss.layers or 0,
    hp = layer and layer.hp or 0,
    maxHP = layer and layer.maxHP or 0,
    totalHP = boss and boss.totalHP or 0,
    petCount = boss and boss.petCount or 0,
    averageTier = poolResult.averageTier,
    effectiveTier = poolResult.effectiveTier,
    aimPosition = target and target.layerPosition or nil,
    layerSize = target and target.layerSize or nil,
    weakspotPosition = target and target.weakspotPosition or nil,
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
    weakspotRadius = MonetizationService.getWeakspotRadius(player),
    caliber = data.cannon.caliber,
    fireRate = data.cannon.fireRate,
    shellBreaker = data.cannon.shellBreaker,
    autoFire = data.cannon.autoFire,
    submittedEggId = data.submittedEggId,
    seated = TeamService.isPlayerSeated(player),
    armorCrackActive = boss ~= nil and os.clock() < boss.armorCrackUntil,
    weakspotMarkActive = boss ~= nil and os.clock() < boss.weakspotMarkUntil,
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

local function grantReward(player, reward, presentReveal)
  local indexResult = PetIndexService.recordHatch(player, reward)
  if not indexResult or not indexResult.ok then
    error("Invalid hatch index reward: " .. tostring(indexResult and indexResult.reason))
  end
  LeaderboardService.notifyChanged()
  if presentReveal and not indexResult.duplicate then
    TelemetryService.recordHatch(player, reward)
  end
  local slot = TeamService.addPet(player, {
    uid = reward.petUid,
    petId = reward.petId,
    rarity = reward.rarity,
    tier = reward.tier,
    variant = reward.variant,
    trait = reward.trait,
    acquiredAt = reward.acquiredAt,
  })
  if presentReveal and not reward.skipReveal and not indexResult.duplicate then
    local ok, result = pcall(JuiceService.playPetReveal, player, reward)
    if ok then
      reward.revealPosition = result
    else
      warn("[Juice] Pet reveal presentation failed: " .. tostring(result))
    end
  end
  reward.slot = slot
  reward.index = indexResult
  remotes.HatchResult:FireClient(player, reward)
  PetIndexService.notifyChanged(player)
  return reward
end

local function claimPendingRewards(player, presentReveal)
  local userId = player.UserId
  if rewardClaims[userId] then
    return
  end
  rewardClaims[userId] = true
  local ok, err = pcall(function()
    while true do
      local reward = nil
      DataManager.updatePlayer(player, function(data)
        reward = data.pendingRewards[1]
        if reward and presentReveal ~= true then
          reward.skipReveal = true
        end
      end)
      if not reward then
        return
      end
      local granted, grantErr = pcall(grantReward, player, reward, presentReveal == true)
      if not granted then
        warn("[HatchPool] Pending reward retained for " .. tostring(userId) .. ": " .. tostring(grantErr))
        return
      end
      local acknowledged = false
      DataManager.updatePlayer(player, function(data)
        acknowledged = HatchRewardMath.acknowledge(data, reward)
      end)
      if not acknowledged then
        warn("[HatchPool] Pending reward acknowledgement failed for " .. tostring(userId))
        return
      end
      task.spawn(DataManager.savePlayer, player)
    end
  end)
  rewardClaims[userId] = nil
  if not ok then
    warn("[HatchPool] Pending reward processing stopped for " .. tostring(userId) .. ": " .. tostring(err))
  end
end

local function finishHatch()
  local finished = boss
  finished.transitioning = true
  finished.active = false
  presentHatchCelebration()
  local ok, err = pcall(function()
    local poolResult = HatchMath.calculatePool(finished.participants, GameConfig.Coop)

    for _, entry in ipairs(finished.participants) do
      entry.eligible = entry.damage > 0 or entry.eggId ~= nil
      if entry.eligible then
        local entryOk, entryErr = pcall(function()
          local userId = tostring(entry.userId)
          local player = entry.player
          local pity = entry.pity or 0
          local luckBonus = 0
          local autoHatch = false
          local rewardTier = poolResult.effectiveTier
          local protection = nil
          if player and entry.connected then
            local data = DataManager.getData(player)
            luckBonus = MonetizationService.getLuckBonus(player, data)
            autoHatch = MonetizationService.isPassOwned(player, "AutoHatch")
            DataManager.updatePlayer(player, function(current)
              pity = tonumber(current.pity) or 0
              local currentProtection = MonetizationMath.evaluateDownAverageProtection(
                current,
                entry.tier,
                poolResult.effectiveTier,
                MonetizationConfig
              )
              if currentProtection.consumeTierShield or currentProtection.consumePityCharm then
                local applied = MonetizationMath.applyDownAverageProtection(current, currentProtection)
                if not applied.ok then
                  currentProtection = MonetizationMath.evaluateDownAverageProtection(
                    {},
                    entry.tier,
                    poolResult.effectiveTier,
                    MonetizationConfig
                  )
                end
              end
              protection = currentProtection
              rewardTier = currentProtection.rewardTier
              pity += currentProtection.pityBonus
            end)
          end
          local compensation = poolResult.compensation[userId] or { shards = 0, pity = 0 }
          local rarity =
            HatchMath.rollRarity(random:NextNumber() * 100, pity, luckBonus, EggTiers.Rarities, GameConfig.Hatch)
          local pityAfter = HatchMath.nextPity(pity, rarity, EggTiers.Rarities, GameConfig.Hatch) + compensation.pity
          local tierConfig = EggTiers.getTier(rewardTier)
          local petId = tierConfig.PetIds[random:NextInteger(1, #tierConfig.PetIds)]
          local trait = TraitConfig.rollTrait(random:NextNumber(), random:NextInteger(1, #TraitConfig.Order))
          local reward = {
            cycleId = finished.cycleId,
            petUid = HttpService:GenerateGUID(false),
            petId = petId,
            rarity = rarity,
            tier = rewardTier,
            submittedTier = entry.tier,
            effectiveTier = poolResult.effectiveTier,
            downAverageProtected = protection ~= nil and (protection.consumeTierShield or protection.consumePityCharm),
            protectionPity = protection and protection.pityBonus or 0,
            variant = "Base",
            trait = trait,
            acquiredAt = os.time(),
            compensationShards = compensation.shards,
            compensationPity = compensation.pity,
            pityAfter = pityAfter,
            skipReveal = autoHatch,
          }
          if player and entry.connected then
            DataManager.updatePlayer(player, function(data)
              HatchRewardMath.enqueue(data.pendingRewards, reward)
            end)
            DataManager.updatePlayer(player, function(data)
              if MonetizationMath.shouldAutoRefill(data, autoHatch) and (data.eggs[entry.eggId] or 0) > 0 then
                entry.free = false
                data.submittedEggId = entry.eggId
              end
            end)
            claimPendingRewards(player, true)
          else
            DataManager.queueReward(entry.userId, reward)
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
  local brokenLayer = boss.currentLayer
  local tierConfig = EggTiers.getTier(boss.tier)
  local baseCoins = tierConfig.LayerCoinReward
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
    data.shards += tierConfig.LayerShardReward
    data.totalLayerBreaks += 1
    QuestMath.addProgress(data, "layer", 1, QuestConfig, os.time())
  end)
  local layerModel = boss.layerModels[brokenLayer]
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
  presentLayerElement(boss.layers[boss.currentLayer].element or "Neutral")
  updateWeakspotAnchor()
  broadcastState()
end

local function getShatterMultiplier()
  local count = 0
  for _, player in ipairs(Players:GetPlayers()) do
    local ok, data = pcall(DataManager.getData, player)
    if ok then
      count += PetCombatMath.countEquippedTraits(data, "Shatter", GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
    end
  end
  return TraitMath.getShatterMultiplier(count, TraitConfig)
end

function HatchPoolService.recordShot(
  player,
  baseDamage,
  shellBreakerMultiplier,
  isWeakspot,
  applyTeamTraits,
  hitPosition
)
  if not boss or not boss.active then
    return false, 0
  end
  local entry = pool[player.UserId]
  if not entry or not entry.connected then
    return false, 0
  end
  local layer = boss.layers[boss.currentLayer]
  local target = getTargetInfo()
  local damagePosition = hitPosition or target and target.layerPosition or bossPosition()
  local now = os.clock()
  local damage = baseDamage * shellBreakerMultiplier
  damage *= BossMath.armorCrackMultiplier(now, boss.armorCrackUntil, GameConfig.Boss)
  if isWeakspot then
    damage *= CannonConfig.WeakspotMultiplier
    boss.weakspotMarkUntil = now + GameConfig.Boss.WeakspotMarkDuration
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
  LeaderboardService.recordDamage(player, dealt)
  if broken then
    handleLayerBreak(player)
  else
    broadcastState()
  end
  local kind = if isWeakspot then "Weakspot" elseif applyTeamTraits == false then "Receipt" else "Cannon"
  presentHitEffect(damagePosition, dealt, kind)
  return true, dealt
end

function HatchPoolService.recordPetShot(player, petUid, slotIndex, cycleId, layerIndex, hitPosition)
  if not boss or not boss.active or boss.cycleId ~= cycleId or boss.currentLayer ~= layerIndex then
    return false, 0
  end
  local entry = pool[player.UserId]
  if not entry or not entry.connected then
    return false, 0
  end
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
  local totalDealt = dealt
  LeaderboardService.recordDamage(player, dealt)
  if broken then
    handleLayerBreak(player)
    presentHitEffect(damagePosition, totalDealt, "Pet")
    return true, totalDealt
  end
  for _, bonus in ipairs(secondaryBonuses) do
    local targetLayer = bonus.target.layer
    if targetLayer and targetLayer.hp > 0 then
      local secondaryRemaining, secondaryDealt, secondaryBroken =
        BossMath.damageLayer(targetLayer.hp, baseDamage * bonus.multiplier * shatterMultiplier)
      targetLayer.hp = secondaryRemaining
      entry.damage += secondaryDealt
      totalDealt += secondaryDealt
      LeaderboardService.recordDamage(player, secondaryDealt)
      if secondaryBroken then
        bonus.target.onBreak()
        presentHitEffect(damagePosition, totalDealt, "Pet")
        return true, totalDealt
      end
    end
  end
  queueBroadcast()
  presentHitEffect(damagePosition, totalDealt, "Pet")
  return true, totalDealt
end

function HatchPoolService.validateReceiptDamage(player)
  if not boss or not boss.active then
    return false, "NoActiveBoss"
  end
  if (tonumber(boss.tier) or 0) < MonetizationConfig.Effects.TierWarningMinTier then
    return false, "ContextRequired"
  end
  local entry = pool[player.UserId]
  if not entry or not entry.connected then
    return false, "PlayerNotFound"
  end
  local layer = boss.layers[boss.currentLayer]
  if not layer or layer.hp <= 0 then
    return false, "NoActiveBoss"
  end
  return true
end

function HatchPoolService.applyReceiptDamage(player, amount)
  local valid = HatchPoolService.validateReceiptDamage(player)
  if not valid then
    return false, 0
  end
  return HatchPoolService.recordShot(player, amount, 1, false, false)
end

local function countCyclePets(entries)
  local count = 0
  for _, entry in ipairs(entries) do
    local player = entry.player or Players:GetPlayerByUserId(tonumber(entry.userId) or 0)
    if player then
      local ok, data = pcall(DataManager.getData, player)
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
  bossRotation = (bossRotation + deltaTime * GameConfig.Boss.RotationSpeed) % (2 * math.pi)
  local center = bossPosition()
  local basePivot = boss.basePivot or model:GetPivot()
  model:PivotTo(CFrame.new(center) * CFrame.Angles(0, bossRotation, 0) * CFrame.new(-center) * basePivot)
  queueBroadcast()
end

function HatchPoolService.startCycle()
  if HatchPoolService.isCycleInProgress() then
    return
  end
  local entries = addFallbackEntries(buildEntries())
  if #entries == 0 then
    return
  end
  consumeEntries(entries)
  local poolResult = HatchMath.calculatePool(entries, GameConfig.Coop)
  local tierConfig = EggTiers.getTier(poolResult.effectiveTier)
  local petCount = countCyclePets(entries)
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
    tier = poolResult.effectiveTier,
    layers = layers,
    layerModels = {},
    totalHP = totalHP,
    petCount = petCount,
    currentLayer = 1,
    participants = entries,
    armorCrackUntil = 0,
    weakspotMarkUntil = 0,
    startedAt = os.clock(),
  }
  createBossVisual()
  presentLayerElement(boss.layers[boss.currentLayer].element or "Neutral")
  broadcastState()
  TelemetryService.recordCycleStarted(boss.cycleId, boss.tier, boss.participants)
end

function HatchPoolService.autoEquipBest(player, payload)
  if not RemoteValidation.validate(player, "AutoEquipBest", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  return TeamService.autoEquipBest(player, getTargetInfo())
end

function HatchPoolService.submitEgg(player, payload)
  if not RemoteValidation.validate(player, "SubmitEgg", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  local egg = EggTiers.getEgg(payload.eggId)
  if not egg then
    return { ok = false, reason = "UnknownEgg" }
  end
  if HatchPoolService.isCycleInProgress() then
    return { ok = false, reason = "CycleActive" }
  end
  local data = DataManager.getData(player)
  if not egg.Free and (data.eggs[payload.eggId] or 0) <= 0 then
    return { ok = false, reason = "MissingEgg" }
  end
  DataManager.updatePlayer(player, function(current)
    current.submittedEggId = payload.eggId
  end)
  local entry = pool[player.UserId]
  if entry then
    entry.eggId = payload.eggId
    entry.tier = egg.Tier
    entry.free = false
    entry.damage = 0
  end
  TelemetryService.recordEggSubmitted(player, payload.eggId)
  if not HatchPoolService.isCycleInProgress() then
    HatchPoolService.startCycle()
  end
  return { ok = true }
end

function HatchPoolService.handleRebirth(player)
  local data = DataManager.getData(player)
  local entry = pool[player.UserId]
  if entry then
    entry.eggId = GameConfig.StarterEggId
    entry.tier = EggTiers.getEgg(GameConfig.StarterEggId).Tier
    entry.free = false
    entry.damage = 0
    entry.eligible = true
    entry.pity = data.pity
  end
  broadcastState()
end

local function handleJoin(player)
  local data = DataManager.loadPlayer(player)
  MonetizationService.refreshPlayer(player, true)
  data = DataManager.getData(player)
  local isNew = (tonumber(data.totalHatches) or 0) <= 0 and #data.pets == 0
  TelemetryService.recordPlayerReady(player, isNew)
  TeamService.attachPlayer(player)
  local eggId = EggTiers.getEgg(data.submittedEggId) and data.submittedEggId or GameConfig.StarterEggId
  local entry = pool[player.UserId] or { damage = 0 }
  entry.userId = player.UserId
  entry.player = player
  entry.connected = true
  entry.eggId = eggId
  entry.tier = EggTiers.getEgg(eggId).Tier
  entry.eligible = true
  entry.pity = data.pity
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
  local entry = pool[player.UserId]
  if entry then
    entry.connected = false
    entry.player = nil
  end
  DataManager.releasePlayer(player)
  TeamService.removePlayer(player)
  broadcastState()
end

function HatchPoolService.init()
  MonetizationService.setContextProvider(function()
    return {
      tierWarning = boss ~= nil
        and boss.active == true
        and (tonumber(boss.tier) or 0) >= MonetizationConfig.Effects.TierWarningMinTier,
    }
  end)
  remotes.StateChanged = Remotes.get("StateChanged")
  remotes.LayerBroken = Remotes.get("LayerBroken")
  remotes.HatchResult = Remotes.get("HatchResult")
  remotes.SubmitEgg = Remotes.get("SubmitEgg")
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
  remotes.SubmitEgg.OnServerInvoke = function(player, payload)
    local ok, result = pcall(HatchPoolService.submitEgg, player, payload)
    if ok then
      return result
    end
    warn("[HatchPool] Submit rejected: " .. tostring(result))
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

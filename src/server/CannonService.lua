local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local CannonConfig = require(Shared.CannonConfig)
local BossMath = require(Shared.BossMath)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local RemoteValidation = require(script.Parent.RemoteValidation)
local TeamService = require(script.Parent.TeamService)
local HatchPoolService = require(script.Parent.HatchPoolService)
local AssetFactory = require(script.Parent.AssetFactory)
local EffectPoolService = require(script.Parent.EffectPoolService)
local TelemetryService = require(script.Parent.TelemetryService)
local MonetizationService = require(script.Parent.MonetizationService)

local CannonService = {}
local lastShots = {}
local lastAutoShots = {}
local lastAutoTick = 0
local remotes = {}

local upgradeKeys = {
  Caliber = "caliber",
  FireRate = "fireRate",
  ShellBreaker = "shellBreaker",
  AutoFire = "autoFire",
  AutoFireSpeed = "autoFireSpeed",
}

local function spawnTracer(startPosition, endPosition, isWeakspot, evolutionStage)
  local distance = (endPosition - startPosition).Magnitude
  local entry = EffectPoolService.acquire("CannonTracer", GameConfig.Turret.TracerPoolSize, function()
    local tracer = Instance.new("Part")
    tracer.Name = "CannonTracer"
    tracer.Anchored = true
    tracer.CanCollide = false
    tracer.CanQuery = false
    tracer.CanTouch = false
    tracer.Material = Enum.Material.Neon
    return tracer
  end)
  if not entry then
    error("Cannon tracer pool unavailable")
  end
  local generation = entry.Generation
  local tracer = entry.Instance
  tracer.Size = Vector3.new(0.15, 0.15, distance)
  tracer.CFrame = CFrame.new((startPosition + endPosition) / 2, endPosition)
  tracer.Color = if isWeakspot
    then Color3.fromRGB(248, 113, 113)
    else AssetFactory.getCannonEvolutionColor(evolutionStage)
  tracer:SetAttribute("CannonEvolution", evolutionStage.Id)
  tracer.Parent = workspace
  task.delay(GameConfig.Turret.TracerLifetime, function()
    EffectPoolService.release(entry, generation)
  end)
end

local function hasLineOfSight(player, startPosition, targetPosition, targetModel)
  local params = RaycastParams.new()
  params.FilterType = Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances = { targetModel }
  for _, stationModel in ipairs(TeamService.getStationModels()) do
    table.insert(params.FilterDescendantsInstances, stationModel)
  end
  if player.Character then
    table.insert(params.FilterDescendantsInstances, player.Character)
  end
  local hit = workspace:Raycast(startPosition, targetPosition - startPosition, params)
  return hit == nil
end

local function playShotSound(player)
  local config = GameConfig.Turret
  if type(config.ShotSoundId) ~= "string" or config.ShotSoundId == "" then
    return
  end
  local muzzle = TeamService.getMuzzle(player)
  if not muzzle then
    return
  end
  local sound = muzzle:FindFirstChild("CannonShotSound")
  if sound and not sound:IsA("Sound") then
    return
  end
  if not sound then
    sound = Instance.new("Sound")
    sound.Name = "CannonShotSound"
    sound.Looped = false
    sound.Parent = muzzle
  end
  sound.SoundId = config.ShotSoundId
  sound.Volume = config.ShotSoundVolume
  sound.RollOffMaxDistance = config.ShotSoundMaxDistance
  sound:Stop()
  sound:Play()
end

local function fire(player, payload, automatic)
  automatic = automatic == true
  local function reject(code, message)
    if not automatic then
      remotes.Notice:FireClient(player, { code = code, message = message })
    end
  end
  if not RemoteValidation.validate(player, "FireCannon", payload) then
    reject("InvalidPayload", "Invalid shot request")
    return
  end
  local seated = TeamService.isPlayerSeated(player)
  if not automatic and GameConfig.Turret.RequireSeatToFire and not seated then
    reject("SeatRequired", "Sit on the Turret first (E or Debug button)")
    return
  end
  local target = HatchPoolService.getTargetInfo()
  if not target then
    reject("NoActiveBoss", "No active Egg")
    return
  end
  local data = DataManager.getData(player)
  if automatic and not CannonConfig.shouldAutoFire(data.cannon.autoFire, seated) then
    return
  end
  local now = os.clock()
  local automaticStats = if automatic
    then CannonConfig.getAutoFireStats(
      data.cannon.caliber,
      data.cannon.fireRate,
      MonetizationService.getAutoFireDamageMultiplier(player, data.cannon.autoFire),
      CannonConfig.getAutoFireSpeedMultiplier(data.cannon.autoFireSpeed)
    )
    else nil
  local cooldown = if automaticStats then automaticStats.Cooldown else CannonConfig.getCooldown(data.cannon.fireRate)
  local shotHistory = if automatic then lastAutoShots else lastShots
  if shotHistory[player.UserId] and now - shotHistory[player.UserId] < cooldown then
    return
  end

  if not BossMath.isFiniteVector(payload.aimPosition) then
    reject("InvalidAim", "Invalid target position")
    return
  end
  local armorHit = BossMath.getArmorHit(payload.aimPosition, target.armorPlates, GameConfig.Boss.ArmorAimTolerance)
  local weakspotIndex = if not automatic and not armorHit
    then HatchPoolService.getWeakspotHit(payload.aimPosition, target)
    else nil
  if
    not armorHit
    and not BossMath.isAimOnLayer(
      payload.aimPosition,
      target.layerPosition,
      target.layerSize,
      GameConfig.Boss.AimTolerance,
      target.layerCFrame
    )
  then
    reject("InvalidAim", "The crosshair does not hit the active Egg")
    return
  end
  TeamService.aimCannon(player, payload.aimPosition)
  local muzzle = TeamService.getMuzzlePosition(player)
  if (payload.aimPosition - muzzle).Magnitude > GameConfig.Boss.MaxAimDistance then
    reject("OutOfRange", "Target out of range")
    return
  end
  if not hasLineOfSight(player, muzzle, payload.aimPosition, target.model) then
    reject("Blocked", "Line of sight to the Egg is blocked")
    return
  end

  shotHistory[player.UserId] = now
  local isWeakspot = weakspotIndex ~= nil
  local baseDamage = if automaticStats then automaticStats.Damage else CannonConfig.getDamage(data.cannon.caliber)
  local shellBreaker = CannonConfig.getShellBreakerMultiplier(data.cannon.shellBreaker, target.layerIndex)
  local evolutionStage = CannonConfig.getEvolutionStage(data.cannon.caliber)
  local shotAccepted = false
  local acceptedWeakspot = false
  if armorHit then
    shotAccepted = HatchPoolService.recordArmorBlock(player, payload.aimPosition)
    if shotAccepted then
      reject("ArmorBlocked", "BLOCKED • Armor interrupted your combo")
    end
  else
    local shotOk, dealt, weakspotAccepted =
      HatchPoolService.recordShot(player, baseDamage, shellBreaker, isWeakspot, nil, payload.aimPosition, automatic)
    shotAccepted = shotOk
    acceptedWeakspot = weakspotAccepted == true
    if shotOk then
      TelemetryService.recordCannonShot(player, dealt, acceptedWeakspot, automatic)
    end
  end
  local tracerOk, tracerErr = pcall(spawnTracer, muzzle, payload.aimPosition, acceptedWeakspot, evolutionStage)
  if not tracerOk then
    warn("[Cannon] Tracer presentation failed: " .. tostring(tracerErr))
  end
  if shotAccepted then
    local audioOk, audioErr = pcall(playShotSound, player)
    if not audioOk then
      warn("[Cannon] Shot audio failed: " .. tostring(audioErr))
    end
  end
end

local function upgrade(player, payload)
  if not RemoteValidation.validate(player, "UpgradeCannon", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  local key = upgradeKeys[payload.upgrade]
  if not key then
    return { ok = false, reason = "UnknownUpgrade" }
  end
  if not TeamService.isNearMarketplace(player) then
    return { ok = false, reason = "TooFar" }
  end
  local result = nil
  DataManager.updatePlayer(player, function(current)
    local currentLevel = tonumber(current.cannon[key]) or 0
    local lockReason =
      CannonConfig.getUpgradeLockReason(payload.upgrade, currentLevel, tonumber(current.cannon.autoFire) or 0)
    if lockReason then
      result = { ok = false, reason = lockReason }
      return
    end
    local cost = CannonConfig.getUpgradeCost(payload.upgrade, currentLevel)
    if not cost then
      result = { ok = false, reason = "MaxLevel" }
      return
    end
    if (tonumber(current.coins) or 0) < cost then
      result = { ok = false, reason = "NotEnoughCoins", cost = cost }
      return
    end
    current.coins -= cost
    current.cannon[key] = currentLevel + 1
    if payload.upgrade == "AutoFire" and currentLevel == 0 then
      current.cannon.autoFireSpeed = 1
    end
    result = { ok = true, level = current.cannon[key], cost = cost }
  end)
  if not result.ok then
    return result
  end
  TeamService.notifyCurrencyChanged(player)
  if key == "caliber" then
    local visualOk, visualErr = pcall(TeamService.applyCannonEvolution, player, result.level)
    if not visualOk then
      warn("[Cannon] Evolution presentation failed: " .. tostring(visualErr))
    end
  end
  task.spawn(DataManager.savePlayer, player)
  TelemetryService.recordUpgrade(player, key, result.level, result.cost)
  return result
end

local function fireAutomaticPlayers()
  local target = HatchPoolService.getTargetInfo()
  if not target then
    return
  end
  for _, player in ipairs(Players:GetPlayers()) do
    local ok, data = pcall(DataManager.getData, player)
    if ok and CannonConfig.shouldAutoFire(data.cannon.autoFire, TeamService.isPlayerSeated(player)) then
      local shotOk, err = pcall(fire, player, { aimPosition = target.layerPosition }, true)
      if not shotOk then
        warn("[Cannon] Automatic shot rejected: " .. tostring(err))
      end
    end
  end
end

function CannonService.init()
  remotes.FireCannon = Remotes.get("FireCannon")
  remotes.UpgradeCannon = Remotes.get("UpgradeCannon")
  remotes.Notice = Remotes.get("Notice")
  remotes.MarketplaceOpened = Remotes.get("MarketplaceOpened")
  remotes.FireCannon.OnServerEvent:Connect(function(player, payload)
    local ok, err = pcall(fire, player, payload)
    if not ok then
      warn("[Cannon] Shot rejected: " .. tostring(err))
      remotes.Notice:FireClient(player, { code = "ShotError", message = "Shot error (details in the Server Output)" })
    end
  end)
  remotes.UpgradeCannon.OnServerInvoke = function(player, payload)
    local ok, result = pcall(upgrade, player, payload)
    if ok then
      return result
    end
    warn("[Cannon] Upgrade rejected: " .. tostring(result))
    return { ok = false, reason = "Unavailable" }
  end
  local marketplacePrompt = assert(TeamService.getMarketplacePrompt(), "Marketplace prompt is missing")
  marketplacePrompt.Triggered:Connect(function(player)
    remotes.MarketplaceOpened:FireClient(player)
  end)
  RunService.Heartbeat:Connect(function()
    local now = os.clock()
    if now - lastAutoTick < GameConfig.Turret.AutoFireTickInterval then
      return
    end
    lastAutoTick = now
    fireAutomaticPlayers()
  end)
  Players.PlayerRemoving:Connect(function(player)
    lastShots[player.UserId] = nil
    lastAutoShots[player.UserId] = nil
  end)
end

return CannonService

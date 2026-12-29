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

local function fire(player, payload, automatic)
  automatic = automatic == true
  local function reject(code, message)
    if not automatic then
      remotes.Notice:FireClient(player, { code = code, message = message })
    end
  end
  if not RemoteValidation.validate(player, "FireCannon", payload) then
    reject("InvalidPayload", "Ungültige Schussanfrage")
    return
  end
  local seated = TeamService.isPlayerSeated(player)
  if not automatic and GameConfig.Turret.RequireSeatToFire and not seated then
    reject("SeatRequired", "Setze dich zuerst auf den Turret (E oder Debug-Button)")
    return
  end
  local target = HatchPoolService.getTargetInfo()
  if not target then
    reject("NoActiveBoss", "Kein aktives Ei")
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
      GameConfig.Turret.AutoFireStatMultiplier
    )
    else nil
  local cooldown = if automaticStats then automaticStats.Cooldown else CannonConfig.getCooldown(data.cannon.fireRate)
  local shotHistory = if automatic then lastAutoShots else lastShots
  if shotHistory[player.UserId] and now - shotHistory[player.UserId] < cooldown then
    return
  end

  if not BossMath.isFiniteVector(payload.aimPosition) then
    reject("InvalidAim", "Ungültige Zielposition")
    return
  end
  local weakspotDistance = (payload.aimPosition - target.weakspotPosition).Magnitude
  if
    not BossMath.isAimOnLayer(
      payload.aimPosition,
      target.layerPosition,
      target.layerSize,
      GameConfig.Boss.AimTolerance,
      target.layerCFrame
    )
  then
    reject("InvalidAim", "Das Fadenkreuz trifft das aktive Ei nicht")
    return
  end
  TeamService.aimCannon(player, payload.aimPosition)
  local muzzle = TeamService.getMuzzlePosition(player)
  if (payload.aimPosition - muzzle).Magnitude > GameConfig.Boss.MaxAimDistance then
    reject("OutOfRange", "Ziel außer Reichweite")
    return
  end
  if not hasLineOfSight(player, muzzle, payload.aimPosition, target.model) then
    reject("Blocked", "Sichtlinie zum Ei blockiert")
    return
  end

  shotHistory[player.UserId] = now
  local weakspotRadius = MonetizationService.getWeakspotRadius(player)
  local isWeakspot = not automatic and weakspotDistance <= weakspotRadius
  local baseDamage = if automaticStats then automaticStats.Damage else CannonConfig.getDamage(data.cannon.caliber)
  local shellBreaker = CannonConfig.getShellBreakerMultiplier(data.cannon.shellBreaker, target.layerIndex)
    * MonetizationService.getShellBreakerMultiplier(player)
  local evolutionStage = CannonConfig.getEvolutionStage(data.cannon.caliber)
  local tracerOk, tracerErr = pcall(spawnTracer, muzzle, payload.aimPosition, isWeakspot, evolutionStage)
  if not tracerOk then
    warn("[Cannon] Tracer presentation failed: " .. tostring(tracerErr))
  end
  local shotOk, dealt =
    HatchPoolService.recordShot(player, baseDamage, shellBreaker, isWeakspot, nil, payload.aimPosition)
  if shotOk then
    TelemetryService.recordCannonShot(player, dealt, isWeakspot, automatic)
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
    result = { ok = true, level = current.cannon[key], cost = cost }
  end)
  if not result.ok then
    return result
  end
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
      remotes.Notice:FireClient(player, { code = "ShotError", message = "Schussfehler (Details im Server-Output)" })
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

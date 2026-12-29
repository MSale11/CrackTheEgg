local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local EggTiers = require(Shared.EggTiers)
local PetCombatMath = require(Shared.PetCombatMath)
local TraitConfig = require(Shared.TraitConfig)
local DataManager = require(script.Parent.DataManager)
local TeamService = require(script.Parent.TeamService)
local HatchPoolService = require(script.Parent.HatchPoolService)
local EffectPoolService = require(script.Parent.EffectPoolService)

local PetCombatService = {}
local nextShots = {}
local lastTick = 0
local initialized = false
local elementColors = {
  Neutral = Color3.fromRGB(255, 241, 214),
  Pyro = Color3.fromRGB(255, 107, 53),
  Cryo = Color3.fromRGB(139, 233, 253),
  Volt = Color3.fromRGB(255, 228, 92),
  Void = Color3.fromRGB(192, 132, 252),
}

local function spawnProjectile(player, slotIndex, pet, definition, stats, target)
  local startPosition = TeamService.getPetProjectilePosition(player, slotIndex, pet.uid)
  if not startPosition then
    return
  end
  local angle = slotIndex * 2.399963
  local targetOffset = Vector3.new(
    math.cos(angle) * target.layerSize.X * 0.12,
    math.sin(angle) * target.layerSize.Y * 0.12,
    target.layerSize.Z * 0.20
  )
  local targetPosition = target.layerPosition + targetOffset
  if target.layerCFrame then
    targetPosition = (target.layerCFrame * CFrame.new(targetOffset)).Position
  end
  local distance = (targetPosition - startPosition).Magnitude
  if distance <= 0 then
    return
  end
  local travelTime = distance / GameConfig.PetCombat.ProjectileSpeed
  local entry = nil
  local generation = nil
  local visualOk, visualErr = pcall(function()
    entry = EffectPoolService.acquire("PetProjectile", GameConfig.PetCombat.ProjectilePoolSize, function()
      local projectile = Instance.new("Part")
      projectile.Name = "PetProjectile"
      projectile.Shape = Enum.PartType.Ball
      projectile.Material = Enum.Material.Neon
      projectile.Anchored = true
      projectile.CanCollide = false
      projectile.CanQuery = false
      projectile.CanTouch = false
      return projectile
    end)
    if not entry then
      error("Pet projectile pool unavailable")
    end
    generation = entry.Generation
    local projectile = entry.Instance
    projectile.Size = Vector3.new(stats.ProjectileSize, stats.ProjectileSize, stats.ProjectileSize)
    projectile.CFrame = CFrame.new(startPosition)
    projectile.Color = elementColors[definition.Element] or elementColors.Neutral
    projectile:SetAttribute("OwnerUserId", player.UserId)
    projectile:SetAttribute("PetUid", pet.uid)
    projectile:SetAttribute("SlotIndex", slotIndex)
    projectile:SetAttribute("CycleId", target.cycleId)
    projectile:SetAttribute("LayerIndex", target.layerIndex)
    projectile.Parent = TeamService.getWorld()
    EffectPoolService.playTween(
      entry,
      TweenService:Create(
        projectile,
        TweenInfo.new(travelTime, Enum.EasingStyle.Linear),
        { CFrame = CFrame.new(targetPosition) }
      )
    )
  end)
  if not visualOk then
    warn("[PetCombat] Projectile presentation failed: " .. tostring(visualErr))
    if entry then
      EffectPoolService.release(entry, generation)
    end
  end
  task.delay(travelTime, function()
    local ok, err = pcall(
      HatchPoolService.recordPetShot,
      player,
      pet.uid,
      slotIndex,
      target.cycleId,
      target.layerIndex,
      targetPosition
    )
    if not ok then
      warn("[PetCombat] Impact rejected: " .. tostring(err))
    end
    if entry then
      EffectPoolService.release(entry, generation)
    end
  end)
end

local function firePlayerPets(player, data, target, now)
  local userShots = nextShots[player.UserId]
  if not userShots then
    userShots = {}
    nextShots[player.UserId] = userShots
  end
  local seen = {}
  for slotIndex, petUid in pairs(data.slots.equipped) do
    local index = PetCombatMath.normalizeSlotIndex(slotIndex, GameConfig.Slots.MaxSlots)
    local pet = PetCombatMath.findPet(data, petUid)
    local definition = pet and EggTiers.Pets[pet.petId] or nil
    local stats = pet and PetCombatMath.calculateStats(pet, definition, GameConfig, TraitConfig) or nil
    if
      index
      and PetCombatMath.isSlotUnlocked(data, index, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
      and stats
      and definition
      and not seen[petUid]
      and PetCombatMath.isPetEquipped(data, index, petUid, GameConfig.Slots.MaxSlots)
    then
      seen[petUid] = true
      local nextShot = userShots[petUid]
      if not nextShot then
        userShots[petUid] = now + stats.AttackInterval
      elseif now >= nextShot then
        userShots[petUid] = now + stats.AttackInterval
        spawnProjectile(player, index, pet, definition, stats, target)
      end
    end
  end
  for petUid in pairs(userShots) do
    if not seen[petUid] then
      userShots[petUid] = nil
    end
  end
end

function PetCombatService.init()
  if initialized then
    return
  end
  initialized = true
  RunService.Heartbeat:Connect(function()
    local now = os.clock()
    if now - lastTick < GameConfig.PetCombat.TickInterval then
      return
    end
    lastTick = now
    local target = HatchPoolService.getTargetInfo()
    if not target then
      nextShots = {}
      return
    end
    for _, player in ipairs(Players:GetPlayers()) do
      local ok, data = pcall(DataManager.getData, player)
      if ok then
        firePlayerPets(player, data, target, now)
      end
    end
  end)
  Players.PlayerRemoving:Connect(function(player)
    nextShots[player.UserId] = nil
  end)
end

return PetCombatService

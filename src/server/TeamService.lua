local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local EggTiers = require(Shared.EggTiers)
local CannonConfig = require(Shared.CannonConfig)
local TurretMath = require(Shared.TurretMath)
local BossMath = require(Shared.BossMath)
local PetCombatMath = require(Shared.PetCombatMath)
local FormationMath = require(Shared.FormationMath)
local StationLayoutMath = require(Shared.StationLayoutMath)
local TraitConfig = require(Shared.TraitConfig)
local PetItemMath = require(Shared.PetItemMath)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local RemoteValidation = require(script.Parent.RemoteValidation)
local AssetFactory = require(script.Parent.AssetFactory)
local TelemetryService = require(script.Parent.TelemetryService)
local MonetizationService = require(script.Parent.MonetizationService)

local TeamService = {
  SeatingChanged = Instance.new("BindableEvent"),
  FormationChanged = Instance.new("BindableEvent"),
  CurrencyChanged = Instance.new("BindableEvent"),
}
local stations = {}
local groupMembership = {}
local remotes = {}
local world = nil
local stationCount = 0

local function bossPosition()
  local position = GameConfig.Boss.Position
  return Vector3.new(position.X, position.Y, position.Z)
end

local function frameLookCFrame(position, frame)
  return CFrame.lookAt(position, position + Vector3.new(frame.ForwardX, 0, frame.ForwardZ))
end

local function stationPart(parent, name, size, position, color)
  local instance = Instance.new("Part")
  instance.Name = name
  instance.Size = size
  instance.Position = position
  instance.Color = color
  instance.Material = Enum.Material.Metal
  instance.Anchored = true
  instance.CanCollide = false
  instance.Parent = parent
  return instance
end

local function movePrimaryPartTo(model, position)
  local primaryPart = model.PrimaryPart
  if primaryPart then
    model:PivotTo(CFrame.new(position) * primaryPart.CFrame.Rotation)
  else
    model:PivotTo(CFrame.new(position))
  end
end

local function movePrimaryPartToRotation(model, position, rotationY)
  model:PivotTo(CFrame.new(position) * CFrame.Angles(0, math.rad(rotationY or 0), 0))
end

local function movePrimaryPartToFrame(model, position, frame)
  local primaryPart = model.PrimaryPart
  local rotation = primaryPart and primaryPart.CFrame.Rotation or CFrame.new()
  model:PivotTo(frameLookCFrame(position, frame) * rotation)
end

local function ensurePrimaryPart(model, partName)
  if model and not model.PrimaryPart then
    model.PrimaryPart = model:FindFirstChild(partName, true)
  end
  return model and model.PrimaryPart or nil
end

local function ensureWorld()
  if not world or not world.Parent then
    world = workspace:FindFirstChild("ColossusHatch-World")
    if not world then
      world = Instance.new("Folder")
      world.Name = "ColossusHatch-World"
      world.Parent = workspace
    end
  end
  local starterPlatform = world:FindFirstChild("StarterPlatform")
  if not starterPlatform then
    starterPlatform = AssetFactory.createStarterPlatform(GameConfig.World.MainPlatformRadius)
    starterPlatform.Parent = world
  end
  local bossPlatform = world:FindFirstChild("BossPlatform")
  if not bossPlatform then
    bossPlatform = AssetFactory.createBossPlatform(GameConfig.Boss.PlatformRadius)
    bossPlatform.Parent = world
    local position = GameConfig.Boss.PlatformPosition
    movePrimaryPartTo(bossPlatform, Vector3.new(position.X, position.Y - 1, position.Z))
  end
  local marketplace = world:FindFirstChild("Marketplace")
  if not marketplace then
    local scale = GameConfig.Marketplace.VisualScale or 1
    marketplace = AssetFactory.createMarketplace(scale)
    if marketplace:GetAttribute("WorldPositioned") ~= true then
      local position = GameConfig.Marketplace.Position
      movePrimaryPartTo(marketplace, Vector3.new(position.X, position.Y + 0.25 * scale, position.Z))
    end
    marketplace.Parent = world
  end
  ensurePrimaryPart(marketplace, "MarketplaceBase")
  local marketplacePrompt = marketplace:FindFirstChild("MarketplacePrompt", true)
  if not marketplacePrompt then
    marketplacePrompt = Instance.new("ProximityPrompt")
    marketplacePrompt.Name = "MarketplacePrompt"
    marketplacePrompt.ActionText = "Open Marketplace"
    marketplacePrompt.ObjectText = "Cannon Upgrades"
    marketplacePrompt.KeyboardKeyCode = Enum.KeyCode.E
    marketplacePrompt.HoldDuration = 0
    marketplacePrompt.MaxActivationDistance = GameConfig.Marketplace.PromptDistance
    marketplacePrompt.RequiresLineOfSight = false
    marketplacePrompt.Enabled = true
    marketplacePrompt.Parent = marketplace:FindFirstChild("MarketplaceCounter", true) or marketplace.PrimaryPart
  end
  return world
end

function TeamService.getWorld()
  return ensureWorld()
end

function TeamService.getMarketplacePrompt()
  local marketplace = ensureWorld():FindFirstChild("Marketplace")
  return marketplace and marketplace:FindFirstChild("MarketplacePrompt", true) or nil
end

function TeamService.getGroupContext(player)
  return {
    groupConfigured = (tonumber(GameConfig.Slots.GroupId) or 0) > 0,
    groupMember = groupMembership[player.UserId] == true,
  }
end

function TeamService.refreshGroupMembership(player)
  local groupId = tonumber(GameConfig.Slots.GroupId) or 0
  if groupId <= 0 then
    groupMembership[player.UserId] = false
    return TeamService.getGroupContext(player)
  end
  local ok, result = pcall(function()
    return player:IsInGroup(groupId)
  end)
  groupMembership[player.UserId] = ok and result == true
  if not ok then
    warn("[Team] Group membership unavailable for " .. tostring(player.UserId) .. ": " .. tostring(result))
  end
  return TeamService.getGroupContext(player)
end

function TeamService.isNearMarketplace(player)
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  local marketplace = ensureWorld():FindFirstChild("Marketplace")
  local counter = marketplace and (marketplace:FindFirstChild("MarketplaceCounter", true) or marketplace.PrimaryPart)
  if not root or not counter or not counter:IsA("BasePart") then
    return false
  end
  return (root.Position - counter.Position).Magnitude <= GameConfig.Marketplace.PromptDistance + 2
end

local function isNearPetSlot(player, slotIndex)
  local index = PetCombatMath.normalizeSlotIndex(slotIndex, GameConfig.Slots.MaxSlots)
  local station = stations[player.UserId]
  local slotModel = station and index and station.slotModels[index]
  local anchor = slotModel and (slotModel.PrimaryPart or station.slots[index])
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  if not root or not anchor then
    return false
  end
  return (root.Position - anchor.Position).Magnitude <= GameConfig.Slots.InteractionDistance + 2
end

local function ensureFusionStation()
  local root = ensureWorld()
  local fusionStation = root:FindFirstChild("FusionStation")
  if not fusionStation then
    fusionStation = AssetFactory.createFusionStation()
    local position = GameConfig.FusionStation.Position
    local basePosition = Vector3.new(position.X, position.Y + 0.3, position.Z)
    fusionStation.Parent = root
    if fusionStation:GetAttribute("WorldPositioned") ~= true then
      movePrimaryPartToRotation(fusionStation, basePosition, GameConfig.FusionStation.RotationY)
    end
  end
  ensurePrimaryPart(fusionStation, "FusionStationBase")
  local fusionPrompt = fusionStation:FindFirstChild("FusionPrompt", true)
  if not fusionPrompt then
    fusionPrompt = Instance.new("ProximityPrompt")
    fusionPrompt.Name = "FusionPrompt"
    fusionPrompt.ActionText = "Open Fusion Lab"
    fusionPrompt.ObjectText = "Fuse 3 Pets"
    fusionPrompt.KeyboardKeyCode = Enum.KeyCode.E
    fusionPrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
    fusionPrompt.ClickablePrompt = true
    fusionPrompt.HoldDuration = 0
    fusionPrompt.MaxActivationDistance = GameConfig.FusionStation.PromptDistance
    fusionPrompt.RequiresLineOfSight = false
    fusionPrompt.Enabled = true
    fusionPrompt.Parent = fusionStation:FindFirstChild("FusionConsole", true) or fusionStation.PrimaryPart
  end
  return fusionStation
end

function TeamService.getFusionPrompt()
  local fusionStation = ensureFusionStation()
  return fusionStation:FindFirstChild("FusionPrompt", true)
end

local function ensureRecycleStation()
  local root = ensureWorld()
  local recycleStation = root:FindFirstChild("RecycleStation")
  if not recycleStation then
    recycleStation = AssetFactory.createRecycleStation()
    local position = GameConfig.RecycleStation.Position
    local basePosition = Vector3.new(position.X, position.Y + 0.3, position.Z)
    recycleStation.Parent = root
    if recycleStation:GetAttribute("WorldPositioned") ~= true then
      movePrimaryPartToRotation(recycleStation, basePosition, GameConfig.RecycleStation.RotationY)
    end
  end
  ensurePrimaryPart(recycleStation, "RecycleStationBase")
  local recyclePrompt = recycleStation:FindFirstChild("RecyclePrompt", true)
  if not recyclePrompt then
    recyclePrompt = Instance.new("ProximityPrompt")
    recyclePrompt.Name = "RecyclePrompt"
    recyclePrompt.ActionText = "Open Recycling"
    recyclePrompt.ObjectText = "Convert Pets into Rarity Shards"
    recyclePrompt.KeyboardKeyCode = Enum.KeyCode.E
    recyclePrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
    recyclePrompt.ClickablePrompt = true
    recyclePrompt.HoldDuration = 0
    recyclePrompt.MaxActivationDistance = GameConfig.RecycleStation.PromptDistance
    recyclePrompt.RequiresLineOfSight = false
    recyclePrompt.Enabled = true
    recyclePrompt.Parent = recycleStation:FindFirstChild("RecycleConsole", true) or recycleStation.PrimaryPart
  end
  return recycleStation
end

function TeamService.getRecyclePrompt()
  local recycleStation = ensureRecycleStation()
  return recycleStation:FindFirstChild("RecyclePrompt", true)
end

local function ensureRebirthStation()
  local root = ensureWorld()
  local rebirthStation = root:FindFirstChild("RebirthStation")
  if not rebirthStation then
    rebirthStation = AssetFactory.createRebirthStation()
    local position = GameConfig.RebirthStation.Position
    local basePosition = Vector3.new(position.X, position.Y + 0.3, position.Z)
    rebirthStation.Parent = root
    if rebirthStation:GetAttribute("WorldPositioned") ~= true then
      movePrimaryPartToRotation(rebirthStation, basePosition, GameConfig.RebirthStation.RotationY)
    end
  end
  ensurePrimaryPart(rebirthStation, "RebirthStationBase")
  local rebirthPrompt = rebirthStation:FindFirstChild("RebirthPrompt", true)
  if not rebirthPrompt then
    rebirthPrompt = Instance.new("ProximityPrompt")
    rebirthPrompt.Name = "RebirthPrompt"
    rebirthPrompt.ActionText = "Open Rebirth"
    rebirthPrompt.ObjectText = "Reset for a Permanent Bonus"
    rebirthPrompt.KeyboardKeyCode = Enum.KeyCode.E
    rebirthPrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
    rebirthPrompt.ClickablePrompt = true
    rebirthPrompt.HoldDuration = 0
    rebirthPrompt.MaxActivationDistance = GameConfig.RebirthStation.PromptDistance
    rebirthPrompt.RequiresLineOfSight = false
    rebirthPrompt.Enabled = true
    rebirthPrompt.Parent = rebirthStation:FindFirstChild("RebirthConsole", true) or rebirthStation.PrimaryPart
  end
  return rebirthStation
end

function TeamService.getRebirthPrompt()
  local rebirthStation = ensureRebirthStation()
  return rebirthStation:FindFirstChild("RebirthPrompt", true)
end

local function ensurePetIndexStation()
  local root = ensureWorld()
  local indexWall = root:FindFirstChild("IndexWall")
  if not indexWall then
    local petIds = {}
    for petId in pairs(EggTiers.Pets) do
      table.insert(petIds, petId)
    end
    table.sort(petIds)
    indexWall = AssetFactory.createIndexWall(petIds)
    local position = GameConfig.PetIndexStation.Position
    local basePosition = Vector3.new(position.X, position.Y + 0.3, position.Z)
    indexWall.Parent = root
    if indexWall:GetAttribute("WorldPositioned") ~= true then
      movePrimaryPartToRotation(indexWall, basePosition, GameConfig.PetIndexStation.RotationY)
    end
  end
  ensurePrimaryPart(indexWall, "IndexWallBase")
  local indexPrompt = indexWall:FindFirstChild("PetIndexPrompt", true)
  if not indexPrompt then
    indexPrompt = Instance.new("ProximityPrompt")
    indexPrompt.Name = "PetIndexPrompt"
    indexPrompt.ActionText = "Open Pet Index"
    indexPrompt.ObjectText = "Collection and Milestones"
    indexPrompt.KeyboardKeyCode = Enum.KeyCode.E
    indexPrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
    indexPrompt.ClickablePrompt = true
    indexPrompt.HoldDuration = 0
    indexPrompt.MaxActivationDistance = GameConfig.PetIndexStation.PromptDistance
    indexPrompt.RequiresLineOfSight = false
    indexPrompt.Enabled = true
    indexPrompt.Parent = indexWall:FindFirstChild("IndexWallConsole", true) or indexWall.PrimaryPart
  end
  return indexWall
end

function TeamService.getPetIndexPrompt()
  local indexWall = ensurePetIndexStation()
  return indexWall:FindFirstChild("PetIndexPrompt", true)
end

local function ensureLeaderboard()
  local root = ensureWorld()
  local leaderboard = root:FindFirstChild("Leaderboard")
  if not leaderboard then
    leaderboard = AssetFactory.createLeaderboard()
    local position = GameConfig.Leaderboards.Position
    local basePosition = Vector3.new(position.X, position.Y + 0.3, position.Z)
    leaderboard.Parent = root
    if leaderboard:GetAttribute("WorldPositioned") ~= true then
      movePrimaryPartToRotation(leaderboard, basePosition, GameConfig.Leaderboards.RotationY)
    end
  end
  ensurePrimaryPart(leaderboard, "LeaderboardBase")
  return leaderboard
end

function TeamService.getLeaderboard()
  return ensureLeaderboard()
end

function TeamService.getStationModels()
  local models = {}
  for _, station in pairs(stations) do
    table.insert(models, station.model)
  end
  return models
end

local function teleportToStation(player, station)
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  if root and station.model.Parent then
    local spawnPosition = station.model:GetAttribute("SpawnPosition")
    if spawnPosition then
      root.CFrame = CFrame.new(spawnPosition + Vector3.new(0, 4, 0))
    end
  end
end

local function findEquippedSlot(data, petUid)
  for slotIndex, equippedUid in pairs(data.slots.equipped) do
    local index = PetCombatMath.normalizeSlotIndex(slotIndex, GameConfig.Slots.MaxSlots)
    if
      equippedUid == petUid
      and index
      and PetCombatMath.isSlotUnlocked(data, index, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
    then
      return index
    end
  end
  return nil
end

local function getPetStats(pet)
  return PetCombatMath.calculateStats(pet, EggTiers.Pets[pet.petId], GameConfig, TraitConfig)
end

local function getInventorySnapshot(player)
  local data = DataManager.getData(player)
  local pets = {}
  local availableSlots = PetCombatMath.getAvailableSlots(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
  local equippedCount = PetCombatMath.countEquippedPets(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
  for _, pet in ipairs(data.pets) do
    local definition = EggTiers.Pets[pet.petId]
    if definition then
      local slotIndex = findEquippedSlot(data, pet.uid)
      local stats = getPetStats(pet)
      table.insert(pets, {
        uid = pet.uid,
        petId = pet.petId,
        displayName = definition.DisplayName,
        element = definition.Element,
        rarity = pet.rarity or "Common",
        tier = pet.tier or 1,
        variant = pet.variant or "Base",
        trait = pet.trait,
        acquiredAt = pet.acquiredAt or 0,
        slotIndex = slotIndex,
        dps = stats.DPS,
        damage = stats.DamagePerProjectile,
        attackInterval = stats.AttackInterval,
      })
    end
  end
  table.sort(pets, function(left, right)
    if left.acquiredAt == right.acquiredAt then
      return left.uid < right.uid
    end
    return left.acquiredAt < right.acquiredAt
  end)
  local unlockedSlots = math.clamp(math.floor(tonumber(data.slots.unlocked) or 0), 0, GameConfig.Slots.MaxSlots)
  local groupContext = TeamService.getGroupContext(player)
  return {
    pets = pets,
    unlockedSlots = unlockedSlots,
    availableSlots = availableSlots,
    maxSlots = GameConfig.Slots.MaxSlots,
    equippedCount = equippedCount,
    inventoryCount = #pets - equippedCount,
    coins = data.coins,
    shards = data.shards,
    gems = data.gems,
    traitItems = PetItemMath.getTraitItemSnapshot(data, TraitConfig),
    rarityShards = data.rarityShards,
    teamSlotsPurchased = PetCombatMath.getTeamSlotsPurchased(data),
    totalHatches = data.totalHatches,
    totalLayerBreaks = data.totalLayerBreaks,
    totalQuestClaims = data.totalQuestClaims,
    rebirths = data.rebirths,
    groupConfigured = groupContext.groupConfigured,
    groupMember = groupContext.groupMember,
  }
end

function TeamService.getInventorySnapshot(player)
  return getInventorySnapshot(player)
end

local function broadcastInventory(player)
  if remotes.InventoryChanged then
    remotes.InventoryChanged:FireClient(player, getInventorySnapshot(player))
  end
end

function TeamService.notifyInventoryChanged(player)
  broadcastInventory(player)
end

function TeamService.notifyCurrencyChanged(player)
  TeamService.CurrencyChanged:Fire(player)
  broadcastInventory(player)
end

local function connectSlotPrompt(owner, slotIndex, prompt)
  prompt.Triggered:Connect(function(player)
    if player.UserId ~= owner.UserId then
      if remotes.Notice then
        remotes.Notice:FireClient(player, { code = "WrongStation", message = "This is not your Pet Slot." })
      end
      return
    end
    if remotes.PetStationOpened then
      remotes.PetStationOpened:FireClient(player, { slotIndex = slotIndex })
    end
  end)
end

local function updateSlotAttributes(player, station)
  local data = DataManager.getData(player)
  for slotIndex, slotModel in pairs(station.slotModels) do
    local isUnlocked =
      PetCombatMath.isSlotUnlocked(data, slotIndex, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
    slotModel:SetAttribute("Unlocked", isUnlocked)
    local unlockText = if isUnlocked and slotIndex > (tonumber(data.slots.unlocked) or 0)
      then "Team Slots Pass active"
      else PetCombatMath.getSlotUnlockText(slotIndex, GameConfig)
    slotModel:SetAttribute("UnlockText", unlockText)
    local equippedUid = data.slots.equipped[slotIndex] or data.slots.equipped[tostring(slotIndex)]
    local hologram = slotModel:FindFirstChild("SlotHologram", true)
    if hologram then
      local transparency = FormationMath.getSocketHologramTransparency(equippedUid)
      hologram.Transparency = transparency
      hologram:SetAttribute("BaseTransparency", transparency)
    end
    local prompt = slotModel:FindFirstChild("PetSlotPrompt", true)
    if prompt then
      prompt.ActionText = if equippedUid then "Manage Pet" elseif isUnlocked then "Equip Pet" else "View Slot"
      prompt.ObjectText = string.format("Pet Slot %d", slotIndex)
    end
  end
end

local function formationChanged(player)
  local station = stations[player.UserId]
  if station then
    updateSlotAttributes(player, station)
  end
  TeamService.FormationChanged:Fire(player)
  broadcastInventory(player)
  local data = DataManager.getData(player)
  local equippedCount = nil
  if type(data.monetization) == "table" then
    equippedCount = PetCombatMath.countEquippedPets(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
  else
    equippedCount = PetCombatMath.countEquippedPets(data, GameConfig.Slots.MaxSlots)
  end
  TelemetryService.recordPetSlot(player, equippedCount)
end

local function removePetVisual(station, petUid)
  if not station then
    return
  end
  local visual = station.model:FindFirstChild("PetVisual_" .. petUid, true)
  if visual then
    visual:Destroy()
  end
end

local function spawnPetVisual(station, slotIndex, pet)
  if not station then
    return nil
  end
  local anchor = station.slots[slotIndex]
  if not anchor or not EggTiers.Pets[pet.petId] then
    return nil
  end
  local visualName = "PetVisual_" .. pet.uid
  local existing = station.model:FindFirstChild(visualName, true)
  if existing then
    return existing
  end
  local visual = AssetFactory.createPet(pet.petId, GameConfig.Slots.SocketPetVisualScale, pet.variant or "Base")
  visual.Name = visualName
  visual:SetAttribute("PetUid", pet.uid)
  visual:SetAttribute("PetId", pet.petId)
  visual:SetAttribute("PetRarity", pet.rarity or "Common")
  visual:SetAttribute("PetTier", pet.tier or 1)
  visual:SetAttribute("PetVariant", pet.variant or "Base")
  visual:SetAttribute("PetModelVariant", visual:GetAttribute("ModelVariant") or "Procedural")
  if pet.trait then
    visual:SetAttribute("PetTrait", pet.trait)
  end
  visual:SetAttribute("SlotIndex", slotIndex)
  visual:SetAttribute("OwnerUserId", station.model:GetAttribute("OwnerUserId"))
  local stats = getPetStats(pet)
  visual:SetAttribute("PetDPS", stats.DPS)
  visual:SetAttribute("PetDamage", stats.DamagePerProjectile)
  visual:SetAttribute("PetAttackInterval", stats.AttackInterval)
  visual.Parent = anchor
  local primaryPart = visual.PrimaryPart
  local yOffset = FormationMath.getPetCenterOffset(primaryPart and primaryPart.Size.Y or 0, GameConfig.Slots) or 0
  movePrimaryPartTo(visual, anchor.Position + Vector3.new(0, yOffset, 0))
  visual:SetAttribute("PetAnimationBase", visual:GetPivot())
  return visual
end

local function restorePetVisuals(player, station)
  local data = DataManager.getData(player)
  for slotIndex, petUid in pairs(data.slots.equipped) do
    local index = PetCombatMath.normalizeSlotIndex(slotIndex, GameConfig.Slots.MaxSlots)
    local pet = PetCombatMath.findPet(data, petUid)
    if
      index
      and PetCombatMath.isSlotUnlocked(data, index, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
      and pet
    then
      spawnPetVisual(station, index, pet)
    end
  end
end

function TeamService.refreshPlayerFormation(player)
  local station = stations[player.UserId] or TeamService.createStation(player)
  local visuals = {}
  for _, descendant in ipairs(station.model:GetDescendants()) do
    if descendant:GetAttribute("PetUid") ~= nil then
      table.insert(visuals, descendant)
    end
  end
  for _, visual in ipairs(visuals) do
    visual:Destroy()
  end
  updateSlotAttributes(player, station)
  restorePetVisuals(player, station)
  broadcastInventory(player)
  TeamService.FormationChanged:Fire(player)
end

function TeamService.refreshAfterRebirth(player)
  TeamService.applyCannonEvolution(player, DataManager.getData(player).cannon.caliber)
  TeamService.refreshPlayerFormation(player)
end

local function onSeatOccupantChanged(userId)
  local station = stations[userId]
  if not station then
    return
  end
  local occupied = station.seat.Occupant ~= nil
  station.prompt.Enabled = not occupied
  station.prompt.ActionText = if occupied then "Stand Up" else "Sit on Turret"
  local player = Players:GetPlayerByUserId(userId)
  if player then
    TeamService.SeatingChanged:Fire(player)
  end
end

local function connectSeatedEvent(player, station)
  if station.seatedConnection then
    station.seatedConnection:Disconnect()
  end
  local character = player.Character
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  if humanoid then
    station.seatedConnection = humanoid.Seated:Connect(function()
      task.defer(function()
        if stations[player.UserId] == station then
          TeamService.SeatingChanged:Fire(player)
        end
      end)
    end)
  end
end

function TeamService.applyCannonEvolution(player, caliberLevel)
  local station = stations[player.UserId] or TeamService.createStation(player)
  local stage = CannonConfig.getEvolutionStage(caliberLevel)
  AssetFactory.applyCannonEvolution(station.cannonModel, stage)
  return stage
end

function TeamService.attachPlayer(player)
  TeamService.refreshGroupMembership(player)
  local station = TeamService.createStation(player)
  TeamService.applyCannonEvolution(player, DataManager.getData(player).cannon.caliber)
  connectSeatedEvent(player, station)
  teleportToStation(player, station)
  restorePetVisuals(player, station)
  if not station.characterConnection then
    station.characterConnection = player.CharacterAdded:Connect(function()
      task.defer(function()
        connectSeatedEvent(player, station)
        teleportToStation(player, station)
        restorePetVisuals(player, station)
      end)
    end)
  end
  return station
end

function TeamService.createStation(player)
  local userId = player.UserId
  if stations[userId] then
    return stations[userId]
  end
  ensureWorld()
  stationCount += 1
  local index = (stationCount - 1) % GameConfig.MaxPlayers
  local frame = StationLayoutMath.getPlayerFrame(index, GameConfig.Station, GameConfig.Boss.Position)
  local origin = Vector3.new(frame.X, frame.Y, frame.Z)
  local forward = Vector3.new(frame.ForwardX, 0, frame.ForwardZ)

  local model = Instance.new("Model")
  model.Name = "CannonPad_" .. tostring(userId)
  model:SetAttribute("OwnerUserId", userId)
  model:SetAttribute("SpawnPosition", origin + forward * 4)

  local pad = AssetFactory.createCannonPad()
  pad.Parent = model
  movePrimaryPartToFrame(pad, origin + Vector3.new(0, 0.25, 0), frame)

  local cannonScale = GameConfig.Turret.VisualScale or 1
  local cannon = AssetFactory.createCannon(cannonScale)
  cannon.Parent = model
  local pivotPosition = origin + Vector3.new(0, 1.5 * cannonScale, 0) + forward * (0.5 * cannonScale)
  cannon:PivotTo(CFrame.lookAt(pivotPosition, bossPosition()))
  local pivot = cannon.PrimaryPart
  local muzzle = cannon:FindFirstChild("Cannon_Muzzle", true)

  local consoleScale = GameConfig.Turret.ConsoleVisualScale or 1
  local console = AssetFactory.createHatchConsole(consoleScale)
  console.Parent = model
  local consoleOffset = StationLayoutMath.getConsolePosition(frame, GameConfig)
  movePrimaryPartToFrame(console, Vector3.new(consoleOffset.X, consoleOffset.Y, consoleOffset.Z), frame)

  local formation = Instance.new("Folder")
  formation.Name = "PetFormation"
  formation.Parent = model
  local slots = {}
  local slotModels = {}
  for slotIndex = 1, GameConfig.Slots.MaxSlots do
    local slotModel = AssetFactory.createPetSlot(GameConfig.Slots.VisualScale)
    slotModel.Name = string.format("Slot_%02d", slotIndex)
    slotModel:SetAttribute("SlotModel", true)
    slotModel:SetAttribute("SlotIndex", slotIndex)
    slotModel:SetAttribute("OwnerUserId", userId)
    slotModel:SetAttribute("UnlockText", PetCombatMath.getSlotUnlockText(slotIndex, GameConfig))
    slotModel.Parent = formation
    slotModels[slotIndex] = slotModel
    local slotOffset = FormationMath.getSlotOffset(slotIndex, GameConfig.Slots)
    local slotPosition = StationLayoutMath.getFormationPosition(frame, slotOffset)
    movePrimaryPartToFrame(slotModel, Vector3.new(slotPosition.X, slotPosition.Y, slotPosition.Z), frame)
    slots[slotIndex] = slotModel:FindFirstChild("PetAnchor", true)
    local slotPrompt = Instance.new("ProximityPrompt")
    slotPrompt.Name = "PetSlotPrompt"
    slotPrompt.ActionText = "Manage Pet"
    slotPrompt.ObjectText = string.format("Pet Slot %d", slotIndex)
    slotPrompt.KeyboardKeyCode = Enum.KeyCode.E
    slotPrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
    slotPrompt.ClickablePrompt = true
    slotPrompt.HoldDuration = 0
    slotPrompt.MaxActivationDistance = GameConfig.Slots.InteractionDistance
    slotPrompt.RequiresLineOfSight = false
    slotPrompt.Enabled = true
    slotPrompt.Parent = slotModel.PrimaryPart or slots[slotIndex]
    connectSlotPrompt(player, slotIndex, slotPrompt)
  end

  local seat = Instance.new("Seat")
  seat.Name = "TurretSeat"
  seat.Size = Vector3.new(1.8 * cannonScale, 0.45 * cannonScale, 1.8 * cannonScale)
  seat.Position = origin + Vector3.new(0, 1.0 * cannonScale, 0) - forward * (2.0 * cannonScale)
  seat.Color = Color3.fromRGB(23, 35, 60)
  seat.Material = Enum.Material.Metal
  seat.Anchored = true
  seat.CanCollide = false
  seat.CanTouch = false -- Automatic touch seating is disabled; ToggleTurretSeat uses Seat:Sit explicitly.
  seat.Disabled = false
  seat.Parent = model
  seat.CFrame = frameLookCFrame(seat.Position, frame)
  local backrest = stationPart(
    model,
    "SeatBackrest",
    Vector3.new(1.8 * cannonScale, 1.2 * cannonScale, 0.25 * cannonScale),
    seat.Position + Vector3.new(0, 0.75 * cannonScale, 0) - forward * (0.75 * cannonScale),
    Color3.fromRGB(51, 74, 120)
  )
  backrest.CFrame = frameLookCFrame(backrest.Position, frame)

  local prompt = Instance.new("ProximityPrompt")
  prompt.ActionText = "Sit on Turret"
  prompt.ObjectText = "Cannon"
  prompt.KeyboardKeyCode = Enum.KeyCode.E
  prompt.ClickablePrompt = true -- Intentional mouse/touch activation; walking over the seat still cannot sit.
  prompt.Enabled = true
  prompt.HoldDuration = 0
  prompt.MaxActivationDistance = GameConfig.Turret.SeatDistance
  prompt.RequiresLineOfSight = false
  prompt.Parent = seat

  stations[userId] = {
    model = model,
    cannonModel = cannon,
    muzzle = muzzle,
    pivot = pivot,
    seat = seat,
    prompt = prompt,
    slots = slots,
    slotModels = slotModels,
    characterConnection = nil,
    seatConnection = nil,
    seatedConnection = nil,
    promptConnection = nil,
  }
  updateSlotAttributes(player, stations[userId])
  model.Parent = world
  stations[userId].seatConnection = seat:GetPropertyChangedSignal("Occupant"):Connect(function()
    onSeatOccupantChanged(userId)
  end)
  stations[userId].promptConnection = prompt.Triggered:Connect(function(triggeringPlayer)
    task.spawn(TeamService.toggleSeat, triggeringPlayer)
  end)
  return stations[userId]
end

function TeamService.removePlayer(player)
  local station = stations[player.UserId]
  if not station then
    return
  end
  if station.characterConnection then
    station.characterConnection:Disconnect()
  end
  if station.seatConnection then
    station.seatConnection:Disconnect()
  end
  if station.seatedConnection then
    station.seatedConnection:Disconnect()
  end
  if station.promptConnection then
    station.promptConnection:Disconnect()
  end
  station.model:Destroy()
  stations[player.UserId] = nil
  groupMembership[player.UserId] = nil
end

function TeamService.getStationModel(player)
  return TeamService.createStation(player).model
end

function TeamService.getMuzzle(player)
  return TeamService.createStation(player).muzzle
end

function TeamService.getMuzzlePosition(player)
  return TeamService.getMuzzle(player).Position
end

function TeamService.getHatchRevealPosition(player)
  local station = TeamService.createStation(player)
  local anchor = station.model:FindFirstChild("SubmittedEggAnchor", true)
  if anchor then
    return anchor.Position + Vector3.new(0, 3, 0)
  end
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  if root then
    return root.Position + Vector3.new(0, 4, 0)
  end
  return station.model:GetPivot().Position + Vector3.new(0, 4, 0)
end

function TeamService.getSlotAnchor(player, slotIndex)
  return TeamService.createStation(player).slots[slotIndex]
end

function TeamService.getPetProjectilePosition(player, slotIndex, petUid)
  local station = stations[player.UserId]
  local index = PetCombatMath.normalizeSlotIndex(slotIndex, GameConfig.Slots.MaxSlots)
  local anchor = station and index and station.slots[index] or nil
  if not anchor then
    return nil
  end
  local visual = station.model:FindFirstChild("PetVisual_" .. petUid, true)
  if visual and visual.PrimaryPart then
    return visual.PrimaryPart.Position
  end
  return anchor.Position + Vector3.new(0, (1.15 + GameConfig.Slots.PetLift) * GameConfig.Slots.VisualScale, 0)
end

function TeamService.aimCannon(player, targetPosition)
  local station = TeamService.createStation(player)
  station.cannonModel:PivotTo(CFrame.lookAt(station.pivot.Position, targetPosition))
end

function TeamService.isPlayerSeated(player)
  local station = stations[player.UserId]
  local character = player.Character
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  if not station or not humanoid then
    return false
  end
  return TurretMath.isSeatedAtSeat(humanoid.SeatPart, station.seat.Occupant, station.seat, humanoid)
end

local function waitForSeated(player)
  for _ = 1, 40 do
    if TeamService.isPlayerSeated(player) then
      return true
    end
    task.wait(0.05)
  end
  return TeamService.isPlayerSeated(player)
end

local function waitForDismount(humanoid, seat)
  for _ = 1, 40 do
    if TurretMath.isDismountComplete(humanoid.SeatPart, seat.Occupant) then
      return true
    end
    task.wait(0.05)
  end
  return TurretMath.isDismountComplete(humanoid.SeatPart, seat.Occupant)
end

local function destroySeatWelds(seat, character)
  for _, parent in ipairs({ seat, character }) do
    for _, descendant in ipairs(parent:GetDescendants()) do
      if descendant.Name == "SeatWeld" and (descendant:IsA("Weld") or descendant:IsA("WeldConstraint")) then
        descendant:Destroy()
      end
    end
  end
end

local function restoreAfterDismount(station, humanoid, root)
  root.Anchored = false
  local spawnPosition = station.model:GetAttribute("SpawnPosition")
  if spawnPosition then
    root.CFrame = CFrame.lookAt(spawnPosition + Vector3.new(0, 2, 0), bossPosition())
  end
  root.AssemblyLinearVelocity = Vector3.zero
  root.AssemblyAngularVelocity = Vector3.zero
  humanoid.Jump = false
  humanoid:ChangeState(Enum.HumanoidStateType.Running)
end

function TeamService.toggleSeat(player)
  local station = TeamService.createStation(player)
  local character = player.Character
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  local root = character and character:FindFirstChild("HumanoidRootPart")
  if not humanoid or not root then
    return { ok = false, reason = "NoCharacter" }
  end
  local action, reason = TurretMath.evaluateToggle(
    (root.Position - station.seat.Position).Magnitude,
    GameConfig.Turret.SeatDistance,
    TeamService.isPlayerSeated(player),
    station.seat.Occupant ~= nil and station.seat.Occupant ~= humanoid
  )
  if action == "stand" then
    humanoid.Sit = false
    destroySeatWelds(station.seat, character)
    root.Anchored = false
    humanoid.Jump = true
    local standing = waitForDismount(humanoid, station.seat)
    if not standing then
      humanoid.Jump = false
      warn("[Team] Dismount timeout for " .. tostring(player.UserId))
      TeamService.SeatingChanged:Fire(player)
      return { ok = false, reason = "DismountFailed" }
    end
    restoreAfterDismount(station, humanoid, root)
    TeamService.SeatingChanged:Fire(player)
    return { ok = true, seated = false }
  end
  if not action then
    return { ok = false, reason = reason }
  end
  local ok, err = pcall(function()
    station.seat:Sit(humanoid)
  end)
  if not ok then
    return { ok = false, reason = "SeatRejected", message = tostring(err) }
  end
  local seated = waitForSeated(player)
  TeamService.SeatingChanged:Fire(player)
  if not seated then
    return { ok = false, reason = "SeatCooldown" }
  end
  return { ok = true, seated = true }
end

function TeamService.validatePetGrant(player, pet)
  return PetCombatMath.validatePetGrant(DataManager.getData(player), pet, EggTiers.Pets)
end

function TeamService.addPet(player, pet, deferPresentation)
  local validationError = TeamService.validatePetGrant(player, pet)
  if validationError then
    return nil, validationError
  end
  local data = DataManager.getData(player)
  local existingPet = PetCombatMath.findPet(data, pet.uid)
  if existingPet then
    local equippedSlot = findEquippedSlot(data, pet.uid)
    if equippedSlot then
      if deferPresentation ~= true then
        local station = stations[player.UserId] or TeamService.createStation(player)
        spawnPetVisual(station, equippedSlot, existingPet)
        formationChanged(player)
      end
      return equippedSlot
    end
    pet = existingPet
  end
  local assignedSlot = nil
  DataManager.updatePlayerAtomic(player, function(current)
    local currentPet = PetCombatMath.findPet(current, pet.uid)
    if currentPet and not PetCombatMath.isSamePetIdentity(currentPet, pet) then
      error("PetUidCollision")
    elseif not currentPet then
      table.insert(current.pets, pet)
    end
    local unlocked = math.clamp(math.floor(tonumber(current.slots.unlocked) or 0), 0, GameConfig.Slots.MaxSlots)
    if unlocked < 1 then
      unlocked = 1
    end
    current.slots.unlocked = unlocked
    local available = PetCombatMath.getAvailableSlots(current, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
    for _, slotIndex in ipairs(available) do
      if not current.slots.equipped[slotIndex] then
        current.slots.equipped[slotIndex] = pet.uid
        assignedSlot = slotIndex
        break
      end
    end
  end)
  if deferPresentation ~= true then
    local station = stations[player.UserId] or TeamService.createStation(player)
    if assignedSlot then
      spawnPetVisual(station, assignedSlot, pet)
    end
    formationChanged(player)
  end
  return assignedSlot
end

function TeamService.presentPetGrant(player, pet, slotIndex)
  local data = DataManager.getData(player)
  local currentPet = PetCombatMath.findPet(data, pet.uid) or pet
  local equippedSlot = slotIndex or findEquippedSlot(data, pet.uid)
  local station = stations[player.UserId] or TeamService.createStation(player)
  if equippedSlot then
    spawnPetVisual(station, equippedSlot, currentPet)
  end
  formationChanged(player)
end

function TeamService.equipPet(player, payload)
  local data = DataManager.getData(player)
  local pet = PetCombatMath.findPet(data, payload.petUid)
  if not pet or not EggTiers.Pets[pet.petId] then
    return { ok = false, reason = "UnknownPet" }
  end
  local availableSlots = PetCombatMath.getAvailableSlots(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
  local currentSlot = findEquippedSlot(data, pet.uid)
  local targetSlot = nil
  if payload.slotIndex ~= nil then
    targetSlot = PetCombatMath.normalizeSlotIndex(payload.slotIndex, GameConfig.Slots.MaxSlots)
    if not targetSlot then
      return { ok = false, reason = "InvalidSlot" }
    end
  elseif currentSlot then
    return { ok = true, slotIndex = currentSlot }
  else
    for _, slotIndex in ipairs(availableSlots) do
      if not data.slots.equipped[slotIndex] then
        targetSlot = slotIndex
        break
      end
    end
  end
  if not targetSlot then
    return { ok = false, reason = "NoFreeSlot" }
  end
  if not PetCombatMath.isSlotUnlocked(data, targetSlot, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots) then
    return { ok = false, reason = "SlotLocked" }
  end
  if data.slots.equipped[targetSlot] and data.slots.equipped[targetSlot] ~= pet.uid then
    return { ok = false, reason = "SlotOccupied" }
  end
  if currentSlot == targetSlot then
    return { ok = true, slotIndex = targetSlot }
  end
  local station = TeamService.createStation(player)
  DataManager.updatePlayer(player, function(current)
    if currentSlot then
      current.slots.equipped[currentSlot] = nil
    end
    current.slots.equipped[targetSlot] = pet.uid
  end)
  if currentSlot then
    removePetVisual(station, pet.uid)
  end
  spawnPetVisual(station, targetSlot, pet)
  task.spawn(DataManager.savePlayer, player)
  formationChanged(player)
  return { ok = true, slotIndex = targetSlot }
end

function TeamService.unequipPet(player, payload)
  local data = DataManager.getData(player)
  local pet = PetCombatMath.findPet(data, payload.petUid)
  if not pet then
    return { ok = false, reason = "UnknownPet" }
  end
  local currentSlot = findEquippedSlot(data, pet.uid)
  if not currentSlot then
    return { ok = false, reason = "NotEquipped" }
  end
  local station = TeamService.createStation(player)
  DataManager.updatePlayer(player, function(current)
    current.slots.equipped[currentSlot] = nil
  end)
  removePetVisual(station, pet.uid)
  task.spawn(DataManager.savePlayer, player)
  formationChanged(player)
  return { ok = true }
end

function TeamService.autoEquipBest(player, targetInfo)
  local data = DataManager.getData(player)
  local initialAvailable = PetCombatMath.getAvailableSlots(data, GameConfig.Slots.MaxSlots, GameConfig.Slots.PassSlots)
  if #initialAvailable == 0 then
    return { ok = false, reason = "NoUnlockedSlots" }
  end
  if type(data.pets) ~= "table" or #data.pets == 0 then
    return { ok = false, reason = "NoPets" }
  end
  local targetElement = targetInfo and targetInfo.element or "Neutral"
  local station = TeamService.createStation(player)
  local assigned = nil
  local result = nil
  DataManager.updatePlayer(player, function(current)
    local equipped, ranked, unlocked, available = PetCombatMath.buildBestEquipment(
      current,
      EggTiers.Pets,
      GameConfig,
      targetElement,
      BossMath.elementMultiplier,
      TraitConfig
    )
    if #available == 0 then
      result = { ok = false, reason = "NoUnlockedSlots" }
      return
    end
    if #ranked == 0 then
      result = { ok = false, reason = "NoPets" }
      return
    end
    current.slots.unlocked = unlocked
    current.slots.equipped = equipped
    assigned = equipped
    result = {
      ok = true,
      equippedCount = math.min(#available, #ranked),
      targetElement = targetElement,
    }
  end)
  if not result.ok then
    return result
  end
  local visuals = {}
  for _, descendant in ipairs(station.model:GetDescendants()) do
    if descendant:GetAttribute("PetUid") ~= nil then
      table.insert(visuals, descendant)
    end
  end
  for _, visual in ipairs(visuals) do
    visual:Destroy()
  end
  local currentData = DataManager.getData(player)
  for slotIndex, petUid in pairs(assigned) do
    local pet = PetCombatMath.findPet(currentData, petUid)
    if pet then
      spawnPetVisual(station, slotIndex, pet)
    end
  end
  task.spawn(DataManager.savePlayer, player)
  formationChanged(player)
  return result
end

function TeamService.unlockSlot(player, payload)
  if not TeamService.isNearMarketplace(player) and not isNearPetSlot(player, payload.slotIndex) then
    return { ok = false, reason = "TooFar" }
  end
  local groupContext = TeamService.refreshGroupMembership(player)
  local result = nil
  DataManager.updatePlayer(player, function(current)
    result = PetCombatMath.evaluateSlotUnlock(current, payload.slotIndex, GameConfig, groupContext)
    if not result.ok then
      return
    end
    if result.cost > 0 then
      current.coins -= result.cost
    end
    current.slots.unlocked = result.slotIndex
  end)
  if not result.ok then
    return result
  end
  task.spawn(DataManager.savePlayer, player)
  formationChanged(player)
  return result
end

function TeamService.init()
  remotes.ToggleTurretSeat = Remotes.get("ToggleTurretSeat")
  remotes.EquipPet = Remotes.get("EquipPet")
  remotes.UnequipPet = Remotes.get("UnequipPet")
  remotes.UnlockSlot = Remotes.get("UnlockSlot")
  remotes.RequestInventory = Remotes.get("RequestInventory")
  remotes.InventoryChanged = Remotes.get("InventoryChanged")
  remotes.PetStationOpened = Remotes.get("PetStationOpened")
  remotes.Notice = Remotes.get("Notice")

  local function invoke(player, payload, name, callback)
    local ok, result = pcall(callback, player, payload)
    if ok then
      return result
    end
    warn("[Team] " .. name .. " rejected: " .. tostring(result))
    return { ok = false, reason = "Unavailable" }
  end

  remotes.ToggleTurretSeat.OnServerInvoke = function(player, payload)
    if not RemoteValidation.validate(player, "ToggleTurretSeat", payload) then
      return { ok = false, reason = "InvalidPayload" }
    end
    return invoke(player, payload, "ToggleTurretSeat", TeamService.toggleSeat)
  end
  remotes.EquipPet.OnServerInvoke = function(player, payload)
    if not RemoteValidation.validate(player, "EquipPet", payload) then
      return { ok = false, reason = "InvalidPayload" }
    end
    return invoke(player, payload, "EquipPet", TeamService.equipPet)
  end
  remotes.UnequipPet.OnServerInvoke = function(player, payload)
    if not RemoteValidation.validate(player, "UnequipPet", payload) then
      return { ok = false, reason = "InvalidPayload" }
    end
    return invoke(player, payload, "UnequipPet", TeamService.unequipPet)
  end
  remotes.UnlockSlot.OnServerInvoke = function(player, payload)
    if not RemoteValidation.validate(player, "UnlockSlot", payload) then
      return { ok = false, reason = "InvalidPayload" }
    end
    return invoke(player, payload, "UnlockSlot", TeamService.unlockSlot)
  end
  remotes.RequestInventory.OnServerInvoke = function(player, payload)
    if not RemoteValidation.validate(player, "RequestInventory", payload) then
      return { ok = false, reason = "InvalidPayload" }
    end
    return invoke(player, payload, "RequestInventory", function(requestingPlayer)
      TeamService.refreshGroupMembership(requestingPlayer)
      return { ok = true, inventory = getInventorySnapshot(requestingPlayer) }
    end)
  end
  MonetizationService.Changed.Event:Connect(function(changedPlayer)
    local function refresh(targetPlayer)
      if not targetPlayer or not targetPlayer.Parent then
        return
      end
      local ok, err = pcall(function()
        TeamService.applyCannonEvolution(targetPlayer, DataManager.getData(targetPlayer).cannon.caliber)
        TeamService.refreshPlayerFormation(targetPlayer)
      end)
      if not ok then
        warn("[Team] Monetization refresh failed: " .. tostring(err))
      end
    end
    if changedPlayer then
      refresh(changedPlayer)
    else
      for _, targetPlayer in ipairs(Players:GetPlayers()) do
        refresh(targetPlayer)
      end
    end
  end)
end

return TeamService

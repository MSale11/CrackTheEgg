local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local JuiceConfig = require(Shared.JuiceConfig)
local JuiceMath = require(Shared.JuiceMath)
local TeamService = require(script.Parent.TeamService)
local AssetFactory = require(script.Parent.AssetFactory)
local EffectPoolService = require(script.Parent.EffectPoolService)

local JuiceService = {}
local activeReveals = {}
local activeBeam = nil
local lightGeneration = 0

local function bossPosition()
  local world = TeamService.getWorld()
  local boss = world and world.FindFirstChild and world:FindFirstChild("EggBoss") or nil
  local anchor = boss and boss.FindFirstChild and boss:FindFirstChild("Boss_CorePetAnchor", true) or nil
  if anchor then
    return anchor.Position
  end
  local position = GameConfig.Boss.Position
  return Vector3.new(position.X, position.Y, position.Z)
end

local function trackLimited(collection, model, limit)
  table.insert(collection, model)
  while #collection > limit do
    local oldest = table.remove(collection, 1)
    if oldest and oldest.Parent then
      oldest:Destroy()
    end
  end
  model.Destroying:Connect(function()
    for index, candidate in ipairs(collection) do
      if candidate == model then
        table.remove(collection, index)
        break
      end
    end
  end)
end

local function clampSize(value, minimum, maximum)
  return math.clamp(value, minimum, maximum)
end

local function createDebrisBurst()
  local model = Instance.new("Model")
  model.Name = "LayerDebrisBurst"
  for index = 1, JuiceConfig.DebrisPerBurst do
    local fragment = Instance.new("Part")
    fragment.Name = "DebrisFragment_" .. tostring(index)
    fragment.CanCollide = false
    fragment.CanQuery = false
    fragment.CanTouch = false
    fragment.Parent = model
  end
  return model
end

local function spawnDebrisBurst(layerModel)
  local primaryPart = layerModel and layerModel.PrimaryPart or nil
  if not primaryPart then
    return
  end
  local entry = EffectPoolService.acquire("DebrisBurst", JuiceConfig.MaxActiveDebrisBursts, createDebrisBurst)
  if not entry then
    error("Debris burst pool unavailable")
  end
  local generation = entry.Generation
  local model = entry.Instance
  local center = primaryPart.Position
  local size = primaryPart.Size
  local fragments = {}
  for index = 1, JuiceConfig.DebrisPerBurst do
    local velocity = JuiceMath.getDebrisVelocity(index, JuiceConfig.DebrisPerBurst, JuiceConfig)
    local angle = (index - 1) * math.pi * 2 / JuiceConfig.DebrisPerBurst
    local fragment = model:FindFirstChild("DebrisFragment_" .. tostring(index))
    fragment.Size = Vector3.new(
      clampSize(size.X * 0.035, 0.35, 2.5),
      clampSize(size.Y * 0.025, 0.35, 3),
      clampSize(size.Z * 0.035, 0.35, 2.5)
    )
    fragment.Position = center
      + Vector3.new(math.cos(angle) * size.X * 0.25, ((index % 3) - 1) * size.Y * 0.15, math.sin(angle) * size.Z * 0.25)
    fragment.Color = primaryPart.Color
    fragment.Material = primaryPart.Material
    fragment.Transparency = 0.15
    fragment.Anchored = true
    fragment.AssemblyLinearVelocity = Vector3.zero
    fragment.AssemblyAngularVelocity = Vector3.zero
    table.insert(fragments, { Part = fragment, Velocity = velocity })
  end
  model.Parent = TeamService.getWorld()
  task.delay(JuiceConfig.HitstopDuration, function()
    if entry.Active ~= true or entry.Generation ~= generation then
      return
    end
    for _, fragment in ipairs(fragments) do
      local part = fragment.Part
      local velocity = fragment.Velocity
      if part.Parent and velocity then
        part.Anchored = false
        part.AssemblyLinearVelocity = Vector3.new(velocity.X, velocity.Y, velocity.Z)
        part.AssemblyAngularVelocity = Vector3.new(velocity.AngularX, velocity.AngularY, velocity.AngularZ)
      end
    end
  end)
  task.delay(JuiceConfig.HitstopDuration + JuiceConfig.DebrisLifetime, function()
    EffectPoolService.release(entry, generation)
  end)
end

local function createDamageNumber()
  local anchor = Instance.new("Part")
  anchor.Name = "DamageNumberAnchor"
  anchor.Size = Vector3.one
  anchor.Transparency = 1
  anchor.Anchored = true
  anchor.CanCollide = false
  anchor.CanQuery = false
  anchor.CanTouch = false
  local gui = Instance.new("BillboardGui")
  gui.Name = "DamageNumberGui"
  gui.Size = UDim2.fromOffset(140, 60)
  gui.AlwaysOnTop = true
  gui.MaxDistance = 300
  gui.StudsOffset = Vector3.new(0, 2, 0)
  gui.Parent = anchor
  local critBurst = Instance.new("TextLabel")
  critBurst.Name = "CritBurst"
  critBurst.BackgroundTransparency = 1
  critBurst.Size = UDim2.new(1, 0, 1, 0)
  critBurst.Font = Enum.Font.GothamBlack
  critBurst.TextSize = 54
  critBurst.Text = "✹"
  critBurst.TextColor3 = Color3.fromRGB(255, 145, 20)
  critBurst.TextStrokeColor3 = Color3.fromRGB(5, 10, 24)
  critBurst.TextStrokeTransparency = 0.2
  critBurst.TextTransparency = 0.2
  critBurst.TextXAlignment = Enum.TextXAlignment.Center
  critBurst.TextYAlignment = Enum.TextYAlignment.Center
  critBurst.Visible = false
  critBurst.ZIndex = 1
  critBurst.Parent = gui
  local label = Instance.new("TextLabel")
  label.Name = "DamageNumberText"
  label.BackgroundTransparency = 1
  label.Size = UDim2.new(1, 0, 1, 0)
  label.Font = Enum.Font.GothamBold
  label.TextSize = 24
  label.TextColor3 = Color3.fromRGB(255, 255, 255)
  label.TextStrokeColor3 = Color3.fromRGB(5, 10, 24)
  label.TextStrokeTransparency = 0
  label.TextXAlignment = Enum.TextXAlignment.Center
  label.TextYAlignment = Enum.TextYAlignment.Center
  label.ZIndex = 2
  label.Parent = gui
  return anchor
end

local damageNumberColors = {
  Cannon = Color3.fromRGB(248, 250, 252),
  Weakspot = Color3.fromRGB(255, 215, 65),
  Pet = Color3.fromRGB(39, 229, 242),
  Receipt = Color3.fromRGB(247, 200, 67),
  Armor = Color3.fromRGB(185, 205, 245),
}

local function createImpactSpark()
  local spark = Instance.new("Part")
  spark.Name = "ImpactSpark"
  spark.Shape = Enum.PartType.Ball
  spark.Material = Enum.Material.Neon
  spark.Anchored = true
  spark.CanCollide = false
  spark.CanQuery = false
  spark.CanTouch = false
  return spark
end

function JuiceService.spawnImpactSpark(position, kind)
  if typeof(position) ~= "Vector3" then
    return
  end
  local entry = EffectPoolService.acquire("ImpactSpark", JuiceConfig.ImpactSparkPoolSize, createImpactSpark)
  if not entry then
    error("Impact spark pool unavailable")
  end
  local generation = entry.Generation
  local spark = entry.Instance
  spark.Size = Vector3.one * JuiceConfig.ImpactSparkStartSize
  spark.CFrame = CFrame.new(position)
  spark.Color = damageNumberColors[kind] or damageNumberColors.Cannon
  spark.Transparency = 0
  spark.Parent = TeamService.getWorld()
  EffectPoolService.playTween(
    entry,
    TweenService:Create(
      spark,
      TweenInfo.new(JuiceConfig.ImpactSparkLifetime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
      {
        Size = Vector3.one * JuiceConfig.ImpactSparkEndSize,
        CFrame = CFrame.new(position + Vector3.new(0, JuiceConfig.ImpactSparkRiseDistance, 0)),
        Transparency = 1,
      }
    )
  )
  task.delay(JuiceConfig.ImpactSparkLifetime, function()
    EffectPoolService.release(entry, generation)
  end)
end

local function spawnPopup(position, text, kind, crit)
  if typeof(position) ~= "Vector3" or type(text) ~= "string" or text == "" then
    return
  end
  local entry = EffectPoolService.acquire("DamageNumber", JuiceConfig.DamageNumberPoolSize, createDamageNumber)
  if not entry then
    error("Damage number pool unavailable")
  end
  local generation = entry.Generation
  local anchor = entry.Instance
  local gui = anchor:FindFirstChild("DamageNumberGui")
  local label = gui:FindFirstChild("DamageNumberText")
  local critBurst = gui:FindFirstChild("CritBurst")
  gui.Size = if crit then UDim2.fromOffset(230, 80) else UDim2.fromOffset(140, 60)
  label.Text = text
  label.Font = if crit then Enum.Font.GothamBlack else Enum.Font.GothamBold
  label.TextSize = if crit then 28 else 24
  label.TextColor3 = damageNumberColors[kind] or damageNumberColors.Cannon
  label.TextTransparency = 0
  label.TextStrokeTransparency = 0
  critBurst.Visible = crit
  critBurst.TextTransparency = 0.2
  critBurst.TextStrokeTransparency = 0.2
  anchor.CFrame = CFrame.new(position)
  anchor.Parent = TeamService.getWorld()
  EffectPoolService.playTween(
    entry,
    TweenService:Create(
      anchor,
      TweenInfo.new(JuiceConfig.DamageNumberLifetime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
      { CFrame = CFrame.new(position + Vector3.new(0, JuiceConfig.DamageNumberRiseDistance, 0)) }
    )
  )
  EffectPoolService.playTween(
    entry,
    TweenService:Create(
      label,
      TweenInfo.new(JuiceConfig.DamageNumberLifetime, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
      { TextTransparency = 1, TextStrokeTransparency = 1 }
    )
  )
  if crit then
    EffectPoolService.playTween(
      entry,
      TweenService:Create(
        critBurst,
        TweenInfo.new(JuiceConfig.DamageNumberLifetime, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
        { TextTransparency = 1, TextStrokeTransparency = 1 }
      )
    )
  end
  task.delay(JuiceConfig.DamageNumberLifetime, function()
    EffectPoolService.release(entry, generation)
  end)
end

function JuiceService.spawnDamageNumber(position, dealt, kind)
  local text = JuiceMath.formatDamageText(dealt, kind)
  if not text then
    return
  end
  spawnPopup(position, text, kind, kind == "Weakspot")
end

function JuiceService.spawnArmorBlocked(position)
  spawnPopup(position, "BLOCKED", "Armor", false)
end

function JuiceService.setLayerElement(element)
  local world = TeamService.getWorld()
  local anchor = world:FindFirstChild("ColossusHatchLayerLight")
  if not anchor then
    anchor = Instance.new("Part")
    anchor.Name = "ColossusHatchLayerLight"
    anchor.Size = Vector3.one
    anchor.Transparency = 1
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanQuery = false
    anchor.CanTouch = false
    anchor.Parent = world
  end
  anchor.CFrame = CFrame.new(bossPosition())
  local light = anchor:FindFirstChildOfClass("PointLight")
  if not light then
    light = Instance.new("PointLight")
    light.Name = "LayerLight"
    light.Parent = anchor
  end
  local style = JuiceMath.getLayerStyle(element, JuiceConfig) or JuiceConfig.LayerStyles.Neutral
  light.Color = Color3.new(style.Color.R, style.Color.G, style.Color.B)
  light.Brightness = style.Brightness or JuiceConfig.LayerLightBrightness
  light.Range = style.Range or JuiceConfig.LayerLightRange
  lightGeneration += 1
  return lightGeneration, light
end

local function flashLayer(element)
  local generation, light = JuiceService.setLayerElement(element)
  local baseBrightness = light.Brightness
  light.Brightness = baseBrightness * JuiceConfig.LayerLightFlashMultiplier
  task.delay(JuiceConfig.HitstopDuration, function()
    if generation == lightGeneration and light.Parent then
      light.Brightness = baseBrightness
    end
  end)
end

function JuiceService.layerBroken(layerModel, element)
  spawnDebrisBurst(layerModel)
  flashLayer(element)
end

function JuiceService.playHatchCelebration()
  if activeBeam and activeBeam.Parent then
    activeBeam:Destroy()
  end
  local beam = Instance.new("Part")
  beam.Name = "HatchCelebrationBeam"
  beam.Size = Vector3.new(10, 100, 10)
  beam.CFrame = CFrame.new(bossPosition() + Vector3.new(0, 50, 0))
  beam.Color = Color3.fromRGB(247, 200, 67)
  beam.Material = Enum.Material.Neon
  beam.Transparency = 0.55
  beam.Anchored = true
  beam.CanCollide = false
  beam.CanQuery = false
  beam.CanTouch = false
  beam.Parent = TeamService.getWorld()
  local light = Instance.new("PointLight")
  light.Name = "HatchBeamLight"
  light.Color = beam.Color
  light.Brightness = 4
  light.Range = 220
  light.Parent = beam
  activeBeam = beam
  beam.Destroying:Connect(function()
    if activeBeam == beam then
      activeBeam = nil
    end
  end)
  Debris:AddItem(beam, JuiceConfig.RevealDuration)
end

function JuiceService.playPetReveal(player, reward)
  local position = TeamService.getHatchRevealPosition(player)
  local model = AssetFactory.createPet(
    reward.petId,
    GameConfig.Slots.PetVisualScale * JuiceConfig.RevealPetScale,
    reward.variant or "Base"
  )
  model.Name = "HatchPetReveal_" .. tostring(player.UserId)
  model:SetAttribute("RevealPetUid", reward.petUid)
  model:SetAttribute("RevealOwnerUserId", player.UserId)
  model.Parent = TeamService.getWorld()
  model:PivotTo(CFrame.new(position))
  for _, descendant in ipairs(model:GetDescendants()) do
    if descendant:IsA("BasePart") then
      descendant.Anchored = true
      descendant.CanCollide = false
      descendant.CanQuery = false
      descendant.CanTouch = false
      descendant.Material = Enum.Material.Neon
      descendant.Transparency = 0.45
    end
  end
  trackLimited(activeReveals, model, JuiceConfig.MaxActiveReveals)
  Debris:AddItem(model, JuiceConfig.RevealDuration + 0.5)
  task.spawn(function()
    local startedAt = os.clock()
    while model.Parent do
      local elapsed = os.clock() - startedAt
      if elapsed >= JuiceConfig.RevealDuration then
        break
      end
      local floatY = math.sin(elapsed * 2) * JuiceConfig.RevealFloatHeight
      model:PivotTo(
        CFrame.new(position + Vector3.new(0, floatY, 0))
          * CFrame.Angles(0, elapsed * JuiceConfig.RevealRotationSpeed, 0)
      )
      task.wait(0.1)
    end
    if model.Parent then
      model:Destroy()
    end
  end)
  return position
end

function JuiceService.init()
  JuiceService.setLayerElement("Neutral")
end

return JuiceService

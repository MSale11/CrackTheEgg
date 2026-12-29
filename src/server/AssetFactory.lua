local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EggTiers = require(Shared.EggTiers)
local AnimalVariants = require(Shared.AnimalVariants)
local FormationMath = require(Shared.FormationMath)
local BossMath = require(Shared.BossMath)
local GameConfig = require(Shared.GameConfig)

local AssetFactory = {}
local meshPartCache = {}
local surfaceAppearanceCache = {}
local weakspotTweens = {}
local armorTweens = {}

local function meshPartFromAsset(assetId)
  local cached = meshPartCache[assetId]
  if cached ~= nil then
    return if cached then cached:Clone() else nil
  end
  local ok, result = pcall(function()
    return AssetService:CreateMeshPartAsync(Content.fromUri(assetId))
  end)
  if not ok then
    meshPartCache[assetId] = false
    warn("[AssetFactory] Mesh fallback for " .. assetId .. ": " .. tostring(result))
    return nil
  end
  meshPartCache[assetId] = result
  return result:Clone()
end

local function surfaceAppearanceFromAsset(cacheKey, content)
  local cached = surfaceAppearanceCache[cacheKey]
  if cached ~= nil then
    return if cached then cached:Clone() else nil
  end
  local ok, result = pcall(function()
    return AssetService:CreateSurfaceAppearanceAsync(content)
  end)
  if not ok and content.TexturePack then
    ok, result = pcall(function()
      return AssetService:CreateSurfaceAppearanceAsync({
        ColorMap = content.ColorMap,
        RoughnessMap = content.RoughnessMap,
      })
    end)
  end
  if not ok then
    surfaceAppearanceCache[cacheKey] = false
    warn("[AssetFactory] SurfaceAppearance fallback for " .. cacheKey .. ": " .. tostring(result))
    return nil
  end
  surfaceAppearanceCache[cacheKey] = result
  return result:Clone()
end

local C = {
  Navy = Color3.fromRGB(23, 35, 60),
  Blue = Color3.fromRGB(51, 74, 120),
  Cyan = Color3.fromRGB(39, 229, 242),
  Gold = Color3.fromRGB(247, 200, 67),
  Orange = Color3.fromRGB(255, 107, 53),
  Yellow = Color3.fromRGB(255, 228, 92),
  Cream = Color3.fromRGB(255, 241, 214),
  White = Color3.fromRGB(255, 255, 255),
  Black = Color3.fromRGB(16, 21, 34),
  Purple = Color3.fromRGB(139, 92, 246),
  Magenta = Color3.fromRGB(244, 114, 208),
  Ice = Color3.fromRGB(139, 233, 253),
  IceDark = Color3.fromRGB(88, 199, 243),
  Green = Color3.fromRGB(112, 214, 165),
  GreenDark = Color3.fromRGB(46, 139, 120),
  Red = Color3.fromRGB(232, 74, 95),
  Rock = Color3.fromRGB(59, 66, 98),
  Grass = Color3.fromRGB(57, 191, 167),
}

local function part(parent, name, shape, size, cframe, color, material, transparency, canCollide)
  local instance = Instance.new("Part")
  instance.Name = name
  instance.Shape = shape
  instance.Size = size
  instance.CFrame = cframe
  instance.Color = color
  instance.Material = material or Enum.Material.SmoothPlastic
  instance.Transparency = transparency or 0
  instance.Anchored = true
  instance.CanCollide = canCollide or false
  instance.CanQuery = true
  instance.CanTouch = true
  instance:SetAttribute("BaseTransparency", instance.Transparency)
  instance:SetAttribute("BaseCanQuery", instance.CanQuery)
  instance.Parent = parent
  return instance
end

local function block(parent, name, size, position, color, material, transparency, canCollide)
  return part(parent, name, Enum.PartType.Block, size, CFrame.new(position), color, material, transparency, canCollide)
end

local function ball(parent, name, size, position, color, material, transparency)
  return part(parent, name, Enum.PartType.Ball, size, CFrame.new(position), color, material, transparency, false)
end

local function cylinder(parent, name, size, cframe, color, material, transparency, canCollide)
  return part(parent, name, Enum.PartType.Cylinder, size, cframe, color, material, transparency, canCollide)
end

local function wedge(parent, name, size, cframe, color, material, transparency, canCollide)
  local instance = Instance.new("WedgePart")
  instance.Name = name
  instance.Size = size
  instance.CFrame = cframe
  instance.Color = color
  instance.Material = material or Enum.Material.SmoothPlastic
  instance.Transparency = transparency or 0
  instance.Anchored = true
  instance.CanCollide = canCollide == true
  instance.CanQuery = true
  instance.CanTouch = true
  instance:SetAttribute("BaseTransparency", instance.Transparency)
  instance:SetAttribute("BaseCanQuery", instance.CanQuery)
  instance.Parent = parent
  return instance
end

local function anchor(parent, name, position)
  local instance =
    block(parent, name, Vector3.new(0.25, 0.25, 0.25), position, C.White, Enum.Material.SmoothPlastic, 1, false)
  instance.CanQuery = false
  instance.CanTouch = false
  instance:SetAttribute("BaseCanQuery", false)
  return instance
end

local function ring(parent, radius, y, count, size, color)
  for index = 0, count - 1 do
    local angle = index * math.pi * 2 / count
    block(
      parent,
      "EnergyNode",
      Vector3.new(size, size, size),
      Vector3.new(math.cos(angle) * radius, y, math.sin(angle) * radius),
      color,
      Enum.Material.Neon,
      0,
      false
    )
  end
end

function AssetFactory.createCannon(scale)
  local model = Instance.new("Model")
  model.Name = "Cannon"
  cylinder(
    model,
    "Base",
    Vector3.new(0.7, 2.9, 2.9),
    CFrame.new(0, 0.35, 0) * CFrame.Angles(0, 0, math.pi / 2),
    C.Navy,
    Enum.Material.Metal,
    0,
    false
  )
  block(model, "Carriage", Vector3.new(2.3, 0.75, 2.5), Vector3.new(0, 0.95, 0.25), C.Blue, Enum.Material.Metal)
  for _, side in ipairs({ -1, 1 }) do
    cylinder(
      model,
      "Wheel",
      Vector3.new(0.32, 1.24, 1.24),
      CFrame.new(side * 1.35, 0.75, 0.45),
      C.Gold,
      Enum.Material.Metal
    )
    cylinder(
      model,
      "WheelHub",
      Vector3.new(0.08, 0.44, 0.44),
      CFrame.new(side * 1.54, 0.75, 0.45),
      C.Cyan,
      Enum.Material.Neon
    )
  end
  local pivot = anchor(model, "Cannon_Pivot", Vector3.new(0, 1.5, 0))
  cylinder(
    model,
    "Barrel",
    Vector3.new(3.1, 0.84, 0.84),
    CFrame.new(0, 1.75, -1.0) * CFrame.Angles(0, math.pi / 2, 0),
    C.Blue,
    Enum.Material.Metal
  )
  block(model, "BarrelShroud", Vector3.new(0.95, 0.9, 2.0), Vector3.new(0, 1.75, -0.75), C.Navy, Enum.Material.Metal)
  cylinder(
    model,
    "MuzzleBrake",
    Vector3.new(0.5, 1.12, 1.12),
    CFrame.new(0, 1.75, -2.65) * CFrame.Angles(0, math.pi / 2, 0),
    C.Gold,
    Enum.Material.Metal
  )
  cylinder(
    model,
    "MuzzleGlow",
    Vector3.new(0.08, 0.68, 0.68),
    CFrame.new(0, 1.75, -2.93) * CFrame.Angles(0, math.pi / 2, 0),
    C.Cyan,
    Enum.Material.Neon
  )
  for _, side in ipairs({ -1, 1 }) do
    block(
      model,
      "EnergyStrip",
      Vector3.new(0.08, 0.18, 1.35),
      Vector3.new(side * 0.5, 1.78, -0.75),
      C.Cyan,
      Enum.Material.Neon
    )
  end
  anchor(model, "Cannon_Muzzle", Vector3.new(0, 1.75, -3.05))
  model.PrimaryPart = pivot
  model:ScaleTo(scale or 1)
  return model
end

local cannonBodyParts = {
  Base = true,
  Carriage = true,
  Wheel = true,
  Barrel = true,
  BarrelShroud = true,
  MuzzleBrake = true,
}

local cannonGlowParts = {
  WheelHub = true,
  MuzzleGlow = true,
  EnergyStrip = true,
}

local function evolutionColor(color, fallback)
  if type(color) ~= "table" then
    return fallback
  end
  return Color3.new(color.R, color.G, color.B)
end

function AssetFactory.getCannonEvolutionColor(stage)
  return evolutionColor(type(stage) == "table" and stage.GlowColor or nil, C.Cyan)
end

local ensureCannonLight = nil

function AssetFactory.applyCannonEvolution(model, stage)
  if not model or type(stage) ~= "table" then
    return nil
  end
  local bodyColor = evolutionColor(stage.BodyColor, C.Blue)
  local glowColor = AssetFactory.getCannonEvolutionColor(stage)
  local bodyMaterial = Enum.Material[stage.BodyMaterial] or Enum.Material.Metal
  for _, descendant in ipairs(model:GetDescendants()) do
    if descendant:IsA("BasePart") then
      if cannonBodyParts[descendant.Name] then
        descendant.Color = bodyColor
        descendant.Material = bodyMaterial
      elseif cannonGlowParts[descendant.Name] then
        descendant.Color = glowColor
        descendant.Material = Enum.Material.Neon
      end
    end
  end
  local muzzleGlow = model:FindFirstChild("MuzzleGlow", true)
  if muzzleGlow then
    local light = ensureCannonLight(muzzleGlow)
    light.Color = glowColor
    light.Brightness = stage.LightBrightness
    light.Range = stage.LightRange
    light.Enabled = true
  end
  model:SetAttribute("CannonEvolution", stage.Id)
  model:SetAttribute("CannonEvolutionMinLevel", stage.MinLevel)
  model:SetAttribute("CannonEvolutionMaxLevel", stage.MaxLevel)
  return stage
end

ensureCannonLight = function(muzzleGlow)
  local light = muzzleGlow:FindFirstChild("CannonEvolutionLight")
  if not light then
    light = Instance.new("PointLight")
    light.Name = "CannonEvolutionLight"
    light.Parent = muzzleGlow
  end
  return light
end

function AssetFactory.applyCannonSkin(model, skin)
  if not model then
    return nil
  end
  if type(skin) ~= "table" then
    model:SetAttribute("CannonSkin", nil)
    return nil
  end
  local bodyColor = evolutionColor(skin.BodyColor, C.Blue)
  local glowColor = evolutionColor(skin.GlowColor, C.Cyan)
  local bodyMaterial = Enum.Material[skin.BodyMaterial] or Enum.Material.Metal
  for _, descendant in ipairs(model:GetDescendants()) do
    if descendant:IsA("BasePart") then
      if cannonBodyParts[descendant.Name] then
        descendant.Color = bodyColor
        descendant.Material = bodyMaterial
      elseif cannonGlowParts[descendant.Name] then
        descendant.Color = glowColor
        descendant.Material = Enum.Material.Neon
      end
    end
  end
  local muzzleGlow = model:FindFirstChild("MuzzleGlow", true)
  if muzzleGlow then
    local light = ensureCannonLight(muzzleGlow)
    light.Color = glowColor
    light.Brightness = skin.LightBrightness
    light.Range = skin.LightRange
    light.Enabled = true
  end
  model:SetAttribute("CannonSkin", skin.Id)
  return skin
end

local eggStyles = {
  Commun = { Shell = C.Cream, Accent = C.Green, Core = C.GreenDark, Pattern = "Spots", PatternAccent = C.GreenDark },
  Rare = { Shell = C.IceDark, Accent = C.Cyan, Core = C.Blue, Pattern = "Waves", PatternAccent = C.White },
  Glace = { Shell = C.White, Accent = C.Ice, Core = C.IceDark, Pattern = "Crystals", PatternAccent = C.IceDark },
  Epique = { Shell = C.Gold, Accent = C.Orange, Core = C.Red, Pattern = "Flames", PatternAccent = C.Orange },
  Lave = { Shell = C.Rock, Accent = C.Orange, Core = C.Navy, Pattern = "Lava", PatternAccent = C.Orange },
  Legendaire = { Shell = C.Pink, Accent = C.Magenta, Core = C.Red, Pattern = "Hearts", PatternAccent = C.White },
  Mythique = { Shell = C.Purple, Accent = C.Gold, Core = C.Navy, Pattern = "Stars", PatternAccent = C.Gold },
  Galaxie = { Shell = C.Navy, Accent = C.Purple, Core = C.Black, Pattern = "Galaxy", PatternAccent = C.Cyan },
}

local function patternPart(model, shape, size, cframe, color, material)
  local instance =
    part(model, "EggPattern", shape, size, cframe, color, material or Enum.Material.SmoothPlastic, 0, false)
  instance.CanQuery = false
  instance.CanTouch = false
  instance:SetAttribute("BaseCanQuery", false)
  return instance
end

local function patternBall(model, size, position, color, material)
  return patternPart(model, Enum.PartType.Ball, size, CFrame.new(position), color, material)
end

local function patternBlock(model, size, cframe, color, material)
  return patternPart(model, Enum.PartType.Block, size, cframe, color, material)
end

local function patternWedge(model, size, cframe, color, material)
  local instance = wedge(model, "EggPattern", size, cframe, color, material or Enum.Material.SmoothPlastic, 0, false)
  instance.CanQuery = false
  instance.CanTouch = false
  instance:SetAttribute("BaseCanQuery", false)
  return instance
end

local function applyEggPattern(model, style)
  local color = style.PatternAccent
  if style.Pattern == "Spots" then
    local positions = {
      Vector3.new(-0.55, 0.85, 1.10),
      Vector3.new(0.45, 1.15, 1.12),
      Vector3.new(-0.20, 0.25, 1.30),
      Vector3.new(0.60, -0.25, 1.15),
      Vector3.new(-0.55, -0.85, 1.05),
      Vector3.new(0.15, -1.25, 1.10),
    }
    for index, position in ipairs(positions) do
      local size = 0.16 + 0.03 * (index % 3)
      patternBall(model, Vector3.new(size, size, 0.08), position, color)
    end
  elseif style.Pattern == "Waves" then
    for index = 0, 4 do
      local x = (index - 2) * 0.42
      local y = 0.55 + (index % 2) * 0.25
      patternBlock(model, Vector3.new(0.42, 0.10, 0.08), CFrame.new(x, y, 1.30), color, Enum.Material.Neon)
      patternBlock(
        model,
        Vector3.new(0.30, 0.10, 0.08),
        CFrame.new(x + 0.18, y - 0.18, 1.30),
        color,
        Enum.Material.Neon
      )
    end
  elseif style.Pattern == "Crystals" or style.Pattern == "Flames" then
    for index = 0, 4 do
      local side = index - 2
      local height = if style.Pattern == "Crystals" then 0.55 else 0.68
      patternWedge(
        model,
        Vector3.new(0.26, height, 0.18),
        CFrame.new(side * 0.35, 0.35 + 0.18 * (index % 2), 1.25) * CFrame.Angles(0.15 * side, 0, 0.20 * side),
        color,
        Enum.Material.Neon
      )
    end
  elseif style.Pattern == "Lava" then
    local positions = {
      Vector3.new(-0.65, 0.75, 1.12),
      Vector3.new(-0.35, 0.15, 1.30),
      Vector3.new(-0.55, -0.35, 1.35),
      Vector3.new(-0.10, -0.90, 1.38),
      Vector3.new(0.25, -1.45, 1.25),
    }
    for index, position in ipairs(positions) do
      patternBlock(
        model,
        Vector3.new(0.10, 0.48, 0.08),
        CFrame.new(position) * CFrame.Angles(0, 0, 0.35 * (index % 2 * 2 - 1)),
        color,
        Enum.Material.Neon
      )
    end
  elseif style.Pattern == "Hearts" then
    for _, position in ipairs({
      Vector3.new(-0.45, 0.75, 1.25),
      Vector3.new(0.35, -0.15, 1.30),
      Vector3.new(0, -1.0, 1.20),
    }) do
      patternBall(model, Vector3.new(0.20, 0.20, 0.10), position + Vector3.new(-0.10, 0.08, 0), color)
      patternBall(model, Vector3.new(0.20, 0.20, 0.10), position + Vector3.new(0.10, 0.08, 0), color)
      patternBlock(
        model,
        Vector3.new(0.26, 0.26, 0.08),
        CFrame.new(position + Vector3.new(0, -0.10, 0)) * CFrame.Angles(0, 0, math.pi / 4),
        color
      )
    end
  elseif style.Pattern == "Stars" then
    for _, position in ipairs({
      Vector3.new(-0.45, 0.75, 1.25),
      Vector3.new(0.40, 0.20, 1.30),
      Vector3.new(-0.20, -0.65, 1.30),
      Vector3.new(0.35, -1.20, 1.15),
    }) do
      for rotation = 0, 2 do
        patternBlock(
          model,
          Vector3.new(0.38, 0.10, 0.08),
          CFrame.new(position) * CFrame.Angles(0, 0, rotation * math.pi / 4),
          color,
          Enum.Material.Neon
        )
      end
    end
  elseif style.Pattern == "Galaxy" then
    for index = 0, 9 do
      local angle = index * math.pi * 2 / 10
      local size = 0.10 + 0.03 * (index % 3)
      patternBall(
        model,
        Vector3.new(size, size, 0.08),
        Vector3.new(math.cos(angle) * 0.85, math.sin(angle) * 1.35, 1.12 + 0.18 * (index % 2)),
        color,
        Enum.Material.Neon
      )
    end
  end
end

local function guiFrame(parent, name, position, size, color, transparency)
  local frame = Instance.new("Frame")
  frame.Name = name
  frame.AnchorPoint = Vector2.new(0.5, 0.5)
  frame.Position = position
  frame.Size = size
  frame.BackgroundColor3 = color
  frame.BackgroundTransparency = transparency or 0
  frame.BorderSizePixel = 0
  frame.Parent = parent
  return frame
end

local function guiCorner(frame, radius)
  local corner = Instance.new("UICorner")
  corner.CornerRadius = radius
  corner.Parent = frame
  return corner
end

local function guiStroke(frame, color, thickness, transparency)
  local stroke = Instance.new("UIStroke")
  stroke.Color = color
  stroke.Thickness = thickness
  stroke.Transparency = transparency or 0
  stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
  stroke.Parent = frame
  return stroke
end

local function createWeakspotGui(parent)
  local glowColor = Color3.fromRGB(255, 235, 110)
  local goldColor = Color3.fromRGB(255, 215, 65)
  local gui = Instance.new("SurfaceGui")
  gui.Name = "WeakspotGui"
  gui.Face = Enum.NormalId.Front
  gui.AlwaysOnTop = false
  gui.CanvasSize = Vector2.new(128, 128)
  gui.LightInfluence = 0
  gui.ZOffset = 0
  gui.Parent = parent
  local root = guiFrame(gui, "Root", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(1, 0, 1, 0), C.White, 1)
  local pulseScale = Instance.new("UIScale")
  pulseScale.Name = "WeakspotPulseScale"
  pulseScale.Parent = root
  for _, layer in ipairs({
    { "WeakspotGlowOuter", 1, 0.86 },
    { "WeakspotGlowMiddle", 0.92, 0.76 },
    { "WeakspotGlowInner", 0.84, 0.64 },
  }) do
    local glow =
      guiFrame(root, layer[1], UDim2.new(0.5, 0, 0.5, 0), UDim2.new(layer[2], 0, layer[2], 0), glowColor, layer[3])
    glow.ZIndex = 0
    guiCorner(glow, UDim.new(0.5, 0))
    local gradient = Instance.new("UIGradient")
    gradient.Rotation = 45
    gradient.Color = ColorSequence.new({
      ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 220)),
      ColorSequenceKeypoint.new(1, glowColor),
    })
    gradient.Parent = glow
  end
  local fill = guiFrame(root, "WeakspotFill", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.78, 0, 0.78, 0), goldColor, 0.65)
  fill.ZIndex = 1
  guiCorner(fill, UDim.new(0.5, 0))
  local timerRing =
    guiFrame(root, "WeakspotTimerRing", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.98, 0, 0.98, 0), glowColor, 1)
  timerRing.Visible = false
  timerRing.ZIndex = 4
  guiCorner(timerRing, UDim.new(0.5, 0))
  guiStroke(timerRing, glowColor, 5, 0.1)
  local timerScale = Instance.new("UIScale")
  timerScale.Name = "WeakspotComboTimerScale"
  timerScale.Parent = timerRing
  local lifetimeRing =
    guiFrame(root, "WeakspotLifetimeRing", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.62, 0, 0.62, 0), glowColor, 1)
  lifetimeRing.Visible = false
  lifetimeRing.ZIndex = 4
  lifetimeRing:SetAttribute("WeakspotIndex", parent:GetAttribute("WeakspotIndex") or 0)
  guiCorner(lifetimeRing, UDim.new(0.5, 0))
  guiStroke(lifetimeRing, glowColor, 5, 0.05)
  local lifetimeScale = Instance.new("UIScale")
  lifetimeScale.Name = "WeakspotLifetimeScale"
  lifetimeScale.Parent = lifetimeRing
  local outerRing =
    guiFrame(root, "WeakspotOuterRing", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.82, 0, 0.82, 0), glowColor, 1)
  outerRing.ZIndex = 2
  guiCorner(outerRing, UDim.new(0.5, 0))
  guiStroke(outerRing, glowColor, 6, 0.05)
  local innerRing =
    guiFrame(root, "WeakspotInnerRing", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.46, 0, 0.46, 0), glowColor, 1)
  innerRing.ZIndex = 2
  guiCorner(innerRing, UDim.new(0.5, 0))
  guiStroke(innerRing, glowColor, 5, 0.05)
  local coreGlow =
    guiFrame(root, "WeakspotCoreGlow", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.36, 0, 0.36, 0), glowColor, 0.45)
  coreGlow.ZIndex = 1
  guiCorner(coreGlow, UDim.new(0.5, 0))
  local core = guiFrame(
    root,
    "WeakspotCore",
    UDim2.new(0.5, 0, 0.5, 0),
    UDim2.new(0.22, 0, 0.22, 0),
    Color3.fromRGB(255, 255, 220),
    0.25
  )
  core.ZIndex = 2
  guiCorner(core, UDim.new(0.5, 0))
  guiStroke(core, glowColor, 4, 0.05)
  local crossThickness = 5 / 128
  for _, line in ipairs({
    { "Top", UDim2.new(0.5, 0, 0.08, 0), UDim2.new(crossThickness, 0, 0.22, 0) },
    { "Bottom", UDim2.new(0.5, 0, 0.92, 0), UDim2.new(crossThickness, 0, 0.22, 0) },
    { "Left", UDim2.new(0.08, 0, 0.5, 0), UDim2.new(0.22, 0, crossThickness, 0) },
    { "Right", UDim2.new(0.92, 0, 0.5, 0), UDim2.new(0.22, 0, crossThickness, 0) },
    { "Horizontal", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.58, 0, crossThickness, 0) },
    { "Vertical", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(crossThickness, 0, 0.58, 0) },
  }) do
    local cross = guiFrame(root, "WeakspotCross_" .. line[1], line[2], line[3], glowColor, 0)
    cross.ZIndex = 3
  end
  local hitFlash =
    guiFrame(root, "WeakspotHitFlash", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.98, 0, 0.98, 0), C.White, 1)
  hitFlash.ZIndex = 10
  guiCorner(hitFlash, UDim.new(0.5, 0))
  return gui
end

local function createArmorGui(parent)
  local glowColor = Color3.fromRGB(255, 235, 110)
  local goldColor = Color3.fromRGB(255, 215, 65)
  local gui = Instance.new("SurfaceGui")
  gui.Name = "ArmorGui"
  gui.Face = Enum.NormalId.Front
  gui.AlwaysOnTop = false
  gui.CanvasSize = Vector2.new(128, 160)
  gui.LightInfluence = 0
  gui.ZOffset = 0
  gui.Parent = parent
  local root = guiFrame(gui, "Root", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(1, 0, 1, 0), C.White, 1)
  local presentationFrame =
    guiFrame(root, "ArmorPresentation", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(1, 0, 1, 0), C.White, 1)
  local presentationScale = Instance.new("UIScale")
  presentationScale.Name = "ArmorPresentationScale"
  presentationScale.Scale = GameConfig.Boss.ArmorVisualScale
  presentationScale.Parent = presentationFrame
  local pulseFrame =
    guiFrame(presentationFrame, "ArmorPulse", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(1, 0, 1, 0), C.White, 1)
  local pulseScale = Instance.new("UIScale")
  pulseScale.Name = "ArmorPulseScale"
  pulseScale.Parent = pulseFrame
  for _, layer in ipairs({
    { "ArmorGlowOuter", 1, 1, 0.86 },
    { "ArmorGlowMiddle", 0.94, 0.94, 0.76 },
    { "ArmorGlowInner", 0.88, 0.88, 0.64 },
  }) do
    local glow = guiFrame(
      pulseFrame,
      layer[1],
      UDim2.new(0.5, 0, 0.5, 0),
      UDim2.new(layer[2], 0, layer[3], 0),
      glowColor,
      layer[4]
    )
    glow.ZIndex = 0
    guiCorner(glow, UDim.new(0, 12))
    local gradient = Instance.new("UIGradient")
    gradient.Rotation = 45
    gradient.Color = ColorSequence.new({
      ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 220)),
      ColorSequenceKeypoint.new(1, glowColor),
    })
    gradient.Parent = glow
  end
  local fill = guiFrame(pulseFrame, "ArmorFill", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.86, 0, 0.88, 0), C.Rock, 0.25)
  fill.ZIndex = 1
  guiCorner(fill, UDim.new(0, 12))
  local coreGlow =
    guiFrame(pulseFrame, "ArmorCoreGlow", UDim2.new(0.5, 0, 0.56, 0), UDim2.new(0.46, 0, 0.30, 0), glowColor, 0.45)
  coreGlow.ZIndex = 1
  guiCorner(coreGlow, UDim.new(0, 10))
  local border = guiFrame(pulseFrame, "ArmorBorder", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.92, 0, 0.94, 0), C.White, 1)
  border.ZIndex = 2
  guiCorner(border, UDim.new(0, 12))
  guiStroke(border, glowColor, 6, 0.05)
  local innerBorder =
    guiFrame(pulseFrame, "ArmorInnerBorder", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.84, 0, 0.86, 0), C.White, 1)
  innerBorder.ZIndex = 2
  guiCorner(innerBorder, UDim.new(0, 10))
  guiStroke(innerBorder, C.IceDark, 3, 0.1)
  local core =
    guiFrame(pulseFrame, "ArmorCore", UDim2.new(0.5, 0, 0.56, 0), UDim2.new(0.32, 0, 0.20, 0), C.IceDark, 0.2)
  core.ZIndex = 2
  guiCorner(core, UDim.new(0, 8))
  guiStroke(core, goldColor, 3, 0.05)
  local hazard =
    guiFrame(pulseFrame, "HazardStripe", UDim2.new(0.5, 0, 0.18, 0), UDim2.new(0.72, 0, 0.16, 0), C.Yellow, 0)
  hazard.ZIndex = 3
  hazard.ClipsDescendants = true
  guiCorner(hazard, UDim.new(0, 4))
  guiStroke(hazard, glowColor, 2, 0.1)
  for index = 1, 5 do
    local stripe = guiFrame(
      hazard,
      "HazardBlack_" .. tostring(index),
      UDim2.new((index - 0.5) / 5, 0, 0.5, 0),
      UDim2.new(0.10, 0, 1.4, 0),
      C.Black,
      0
    )
    stripe.Rotation = -25
  end
  for _, position in ipairs({
    UDim2.new(0.14, 0, 0.12, 0),
    UDim2.new(0.86, 0, 0.12, 0),
    UDim2.new(0.14, 0, 0.88, 0),
    UDim2.new(0.86, 0, 0.88, 0),
  }) do
    local rivet = guiFrame(pulseFrame, "ArmorRivet", position, UDim2.new(0.07, 0, 0.07, 0), C.IceDark, 0)
    rivet.ZIndex = 3
    guiCorner(rivet, UDim.new(0.5, 0))
    guiStroke(rivet, glowColor, 2, 0.05)
  end
  local hitFlash =
    guiFrame(pulseFrame, "ArmorHitFlash", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.98, 0, 0.98, 0), C.White, 1)
  hitFlash.ZIndex = 10
  guiCorner(hitFlash, UDim.new(0, 12))
  return gui
end

local function weldToShell(shell, instance)
  local weld = Instance.new("WeldConstraint")
  weld.Part0 = shell
  weld.Part1 = instance
  weld.Parent = instance
  return weld
end

local function cancelWeakspotTweens(visual)
  local tweens = weakspotTweens[visual]
  if not tweens then
    return
  end
  weakspotTweens[visual] = nil
  for _, tween in ipairs(tweens) do
    tween:Cancel()
  end
end

local function bumpWeakspotGeneration(visual)
  local generation = (tonumber(visual:GetAttribute("WeakspotAnimationGeneration")) or 0) + 1
  visual:SetAttribute("WeakspotAnimationGeneration", generation)
  return generation
end

local function trackWeakspotTween(visual, tween)
  local tweens = weakspotTweens[visual]
  if not tweens then
    tweens = {}
    weakspotTweens[visual] = tweens
  end
  table.insert(tweens, tween)
  tween:Play()
  return tween
end

function AssetFactory.playWeakspotSpawnAnimation(visual)
  if not visual or visual:GetAttribute("WeakspotPopPending") ~= true then
    return
  end
  bumpWeakspotGeneration(visual)
  cancelWeakspotTweens(visual)
  visual:SetAttribute("WeakspotPopPending", false)
  visual:SetAttribute("WeakspotHitAnimating", false)
  visual:SetAttribute("BaseCanQuery", true)
  visual.CanQuery = true
  local baseSize = visual:GetAttribute("WeakspotBaseSize") or visual.Size
  visual.Size = baseSize * 0.05
  local gui = visual:FindFirstChild("WeakspotGui")
  local flash = gui and gui:FindFirstChild("WeakspotHitFlash", true)
  if flash then
    flash.BackgroundTransparency = 1
  end
  trackWeakspotTween(
    visual,
    TweenService:Create(
      visual,
      TweenInfo.new(GameConfig.Boss.WeakspotPopDuration, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
      { Size = baseSize }
    )
  )
end

function AssetFactory.playWeakspotHitAnimation(visual, willRespawn)
  if not visual then
    return
  end
  local generation = bumpWeakspotGeneration(visual)
  cancelWeakspotTweens(visual)
  local baseSize = visual:GetAttribute("WeakspotBaseSize") or visual.Size
  visual:SetAttribute("WeakspotHitAnimating", true)
  visual:SetAttribute("WeakspotPopPending", false)
  visual:SetAttribute("BaseCanQuery", false)
  visual.CanQuery = false
  local gui = visual:FindFirstChild("WeakspotGui")
  local flash = gui and gui:FindFirstChild("WeakspotHitFlash", true)
  if flash then
    flash.BackgroundTransparency = 0.05
    trackWeakspotTween(
      visual,
      TweenService:Create(
        flash,
        TweenInfo.new(GameConfig.Boss.WeakspotHitDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { BackgroundTransparency = 1 }
      )
    )
  end
  local sizeTween = TweenService:Create(
    visual,
    TweenInfo.new(GameConfig.Boss.WeakspotHitDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
    { Size = baseSize * GameConfig.Boss.WeakspotHitScale }
  )
  sizeTween.Completed:Connect(function()
    if not visual.Parent or visual:GetAttribute("WeakspotAnimationGeneration") ~= generation then
      return
    end
    if willRespawn or visual:GetAttribute("WeakspotActive") == false then
      task.delay(0.03, function()
        if not visual.Parent or visual:GetAttribute("WeakspotAnimationGeneration") ~= generation then
          return
        end
        visual:SetAttribute("WeakspotHitAnimating", false)
        visual.Transparency = 1
        visual.CanQuery = false
        if gui then
          gui.Enabled = false
        end
      end)
      return
    end
    trackWeakspotTween(
      visual,
      TweenService:Create(
        visual,
        TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        { Size = baseSize }
      )
    )
    task.delay(0.22, function()
      if not visual.Parent or visual:GetAttribute("WeakspotAnimationGeneration") ~= generation then
        return
      end
      visual.Size = baseSize
      visual:SetAttribute("WeakspotHitAnimating", false)
      if visual:GetAttribute("WeakspotActive") == false then
        visual:SetAttribute("BaseCanQuery", false)
        visual.Transparency = 1
        visual.CanQuery = false
        if gui then
          gui.Enabled = false
        end
        return
      end
      visual:SetAttribute("BaseCanQuery", true)
      visual.CanQuery = true
    end)
  end)
  trackWeakspotTween(visual, sizeTween)
end

local function cancelArmorTweens(plate)
  local tweens = armorTweens[plate]
  if not tweens then
    return
  end
  armorTweens[plate] = nil
  for _, tween in ipairs(tweens) do
    tween:Cancel()
  end
end

local function bumpArmorGeneration(plate)
  local generation = (tonumber(plate:GetAttribute("ArmorAnimationGeneration")) or 0) + 1
  plate:SetAttribute("ArmorAnimationGeneration", generation)
  return generation
end

local function trackArmorTween(plate, tween)
  local tweens = armorTweens[plate]
  if not tweens then
    tweens = {}
    armorTweens[plate] = tweens
  end
  table.insert(tweens, tween)
  tween:Play()
  return tween
end

local function getArmorPresentationScale(plate)
  return plate and plate:FindFirstChild("ArmorPresentationScale", true) or nil
end

local function getArmorBaseScale(plate)
  return tonumber(plate:GetAttribute("ArmorBaseScale")) or GameConfig.Boss.ArmorVisualScale
end

function AssetFactory.playArmorSpawnAnimation(plate)
  if not plate or plate:GetAttribute("ArmorPopPending") ~= true then
    return
  end
  local scale = getArmorPresentationScale(plate)
  if not scale then
    plate:SetAttribute("ArmorPopPending", false)
    return
  end
  bumpArmorGeneration(plate)
  cancelArmorTweens(plate)
  plate:SetAttribute("ArmorPopPending", false)
  plate:SetAttribute("ArmorHitAnimating", false)
  local flash = plate:FindFirstChild("ArmorHitFlash", true)
  if flash then
    flash.BackgroundTransparency = 1
  end
  local baseScale = getArmorBaseScale(plate)
  scale.Scale = baseScale * 0.05
  trackArmorTween(
    plate,
    TweenService:Create(
      scale,
      TweenInfo.new(GameConfig.Boss.ArmorPopDuration, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
      { Scale = baseScale }
    )
  )
end

function AssetFactory.playArmorHitAnimation(plate)
  if not plate then
    return
  end
  local scale = getArmorPresentationScale(plate)
  if not scale then
    return
  end
  local generation = bumpArmorGeneration(plate)
  cancelArmorTweens(plate)
  plate:SetAttribute("ArmorHitAnimating", true)
  plate:SetAttribute("ArmorPopPending", false)
  local baseScale = getArmorBaseScale(plate)
  local flash = plate:FindFirstChild("ArmorHitFlash", true)
  if flash then
    flash.BackgroundTransparency = 0.05
    trackArmorTween(
      plate,
      TweenService:Create(
        flash,
        TweenInfo.new(GameConfig.Boss.ArmorHitDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { BackgroundTransparency = 1 }
      )
    )
  end
  local scaleTween = TweenService:Create(
    scale,
    TweenInfo.new(GameConfig.Boss.ArmorHitDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
    { Scale = baseScale * GameConfig.Boss.ArmorHitScale }
  )
  scaleTween.Completed:Connect(function()
    if not plate.Parent or plate:GetAttribute("ArmorAnimationGeneration") ~= generation then
      return
    end
    if plate:GetAttribute("ArmorActive") == false then
      plate:SetAttribute("ArmorHitAnimating", false)
      return
    end
    trackArmorTween(
      plate,
      TweenService:Create(
        scale,
        TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        { Scale = baseScale }
      )
    )
    task.delay(0.22, function()
      if not plate.Parent or plate:GetAttribute("ArmorAnimationGeneration") ~= generation then
        return
      end
      scale.Scale = baseScale
      plate:SetAttribute("ArmorHitAnimating", false)
    end)
  end)
  trackArmorTween(plate, scaleTween)
end

local function raycastWeakspotSurface(shell, direction)
  if not shell or type(direction) ~= "table" then
    return nil
  end
  local localDirection = Vector3.new(tonumber(direction.X) or 0, tonumber(direction.Y) or 0, tonumber(direction.Z) or 0)
  if localDirection.Magnitude <= 0.0001 then
    return nil
  end
  local worldDirection = shell.CFrame:VectorToWorldSpace(localDirection).Unit
  local rayDistance = math.max(shell.Size.X, shell.Size.Y, shell.Size.Z) * 2
  local origin = shell.Position + worldDirection * rayDistance
  local params = RaycastParams.new()
  params.FilterType = Enum.RaycastFilterType.Include
  params.FilterDescendantsInstances = { shell }
  params.IgnoreWater = true
  local hit = workspace:Raycast(origin, shell.Position - origin, params)
  if not hit or hit.Instance ~= shell or hit.Normal.Magnitude <= 0.0001 then
    return nil
  end
  local localHit = shell.CFrame:PointToObjectSpace(hit.Position)
  local outsideEquator = BossMath.isOutsideWeakspotEquator(
    { X = localHit.X, Y = localHit.Y, Z = localHit.Z },
    { X = shell.Size.X, Y = shell.Size.Y, Z = shell.Size.Z },
    GameConfig.Boss.WeakspotEquatorHalfBandFraction
  )
  if outsideEquator then
    return nil
  end
  local normal = hit.Normal.Unit
  local anchorPosition = hit.Position + normal * GameConfig.Boss.WeakspotSurfaceLift
  return {
    Position = hit.Position,
    Normal = normal,
    AnchorPosition = anchorPosition,
    Frame = CFrame.lookAt(anchorPosition, hit.Position + normal),
  }
end

local function createWeakspot(model, shell, index, direction)
  local surface = raycastWeakspotSurface(shell, direction)
  local scale = tonumber(model:GetAttribute("RuntimeScale")) or model:GetScale()
  if not surface or scale <= 0 then
    return nil
  end
  local diameter = 0.45 * GameConfig.Boss.WeakspotVisualScale * scale
  local baseSize = Vector3.new(diameter, diameter, 0.004 * scale)
  local visual = part(
    model,
    "WeakspotVisual_" .. tostring(index),
    Enum.PartType.Block,
    baseSize,
    surface.Frame,
    C.Gold,
    Enum.Material.SmoothPlastic,
    1,
    false
  )
  visual.CanTouch = false
  visual.CanQuery = true
  visual:SetAttribute("BaseCanQuery", true)
  visual:SetAttribute("WeakspotVisual", true)
  visual:SetAttribute("WeakspotBaseSize", baseSize)
  visual:SetAttribute("WeakspotPopPending", true)
  visual:SetAttribute("WeakspotHitAnimating", false)
  visual:SetAttribute("WeakspotAnimationGeneration", 0)
  visual:SetAttribute("WeakspotSurfaceSource", "Raycast")
  visual:SetAttribute("WeakspotLayerIndex", model:GetAttribute("LayerIndex") or 0)
  visual:SetAttribute("WeakspotIndex", index)
  visual:SetAttribute("WeakspotDirectionIndex", index)
  visual:SetAttribute("WeakspotActive", true)
  visual.Destroying:Connect(function()
    cancelWeakspotTweens(visual)
  end)
  local gui = createWeakspotGui(visual)
  gui.Enabled = true
  weldToShell(shell, visual)
  local anchorName = if index == 1 then "Boss_WeakspotAnchor" else "Boss_WeakspotAnchor_" .. tostring(index)
  local weakspotAnchor = anchor(model, anchorName, surface.AnchorPosition)
  weakspotAnchor:SetAttribute("WeakspotIndex", index)
  weakspotAnchor:SetAttribute("WeakspotDirectionIndex", index)
  weakspotAnchor:SetAttribute("WeakspotActive", true)
  weldToShell(shell, weakspotAnchor)
  return weakspotAnchor
end

local function raycastArmorSurface(shell, direction)
  if not shell or type(direction) ~= "table" then
    return nil
  end
  local localDirection = Vector3.new(tonumber(direction.X) or 0, tonumber(direction.Y) or 0, tonumber(direction.Z) or 0)
  if localDirection.Magnitude <= 0.0001 then
    return nil
  end
  local worldDirection = shell.CFrame:VectorToWorldSpace(localDirection).Unit
  local rayDistance = math.max(shell.Size.X, shell.Size.Y, shell.Size.Z) * 2
  local origin = shell.Position + worldDirection * rayDistance
  local params = RaycastParams.new()
  params.FilterType = Enum.RaycastFilterType.Include
  params.FilterDescendantsInstances = { shell }
  params.IgnoreWater = true
  local hit = workspace:Raycast(origin, shell.Position - origin, params)
  if not hit or hit.Instance ~= shell or hit.Normal.Magnitude <= 0.0001 then
    return nil
  end
  local localHit = shell.CFrame:PointToObjectSpace(hit.Position)
  local insideCap = BossMath.isInSpawnCap(
    { X = localHit.X, Y = localHit.Y, Z = localHit.Z },
    { X = shell.Size.X, Y = shell.Size.Y, Z = shell.Size.Z },
    GameConfig.Boss.SpawnCapExclusionFraction
  )
  if insideCap then
    return nil
  end
  local normal = hit.Normal.Unit
  local anchorPosition = hit.Position + normal * GameConfig.Boss.ArmorSurfaceLift
  return {
    Position = hit.Position,
    Normal = normal,
    AnchorPosition = anchorPosition,
    Frame = CFrame.lookAt(anchorPosition, hit.Position + normal),
  }
end

local function createArmorPlate(model, shell, index)
  local thickness = 0.008
  local plate = part(
    model,
    "ArmorPlate_" .. tostring(index),
    Enum.PartType.Block,
    Vector3.new(0.36, 0.475, thickness),
    shell.CFrame,
    C.Rock,
    Enum.Material.Metal,
    0,
    false
  )
  local active = index <= GameConfig.Boss.ArmorBaseCount
  plate.CanTouch = false
  plate.CanQuery = active
  plate.Transparency = if active then 0 else 1
  plate:SetAttribute("BaseCanQuery", true)
  plate:SetAttribute("ArmorPlate", true)
  plate:SetAttribute("ArmorIndex", index)
  plate:SetAttribute("ArmorActive", active)
  plate:SetAttribute("ArmorLayerIndex", model:GetAttribute("LayerIndex") or 0)
  plate:SetAttribute("ArmorDirectionIndex", index)
  plate:SetAttribute("ArmorSurfaceValid", false)
  plate:SetAttribute("ArmorSurfaceSource", "Pending")
  plate:SetAttribute("ArmorBaseScale", GameConfig.Boss.ArmorVisualScale)
  plate:SetAttribute("ArmorPopPending", active)
  plate:SetAttribute("ArmorHitAnimating", false)
  plate:SetAttribute("ArmorAnimationGeneration", 0)
  plate.Destroying:Connect(function()
    cancelArmorTweens(plate)
  end)
  local gui = createArmorGui(plate)
  gui.Enabled = active
  weldToShell(shell, plate)
  return plate
end

function AssetFactory.alignArmorPlates(layerModel)
  local shell = layerModel and layerModel.PrimaryPart
  if not shell then
    return 0
  end
  local aligned = 0
  for index = 1, GameConfig.Boss.ArmorMaxCount do
    local plate = layerModel:FindFirstChild("ArmorPlate_" .. tostring(index), true)
    local surface = if plate then raycastArmorSurface(shell, GameConfig.Boss.ArmorDirections[index]) else nil
    if not plate or not surface then
      if plate then
        plate:SetAttribute("ArmorSurfaceValid", false)
        plate:SetAttribute("ArmorSurfaceSource", "RaycastFailed")
        plate:SetAttribute("ArmorActive", false)
        plate.CanQuery = false
        plate.Transparency = 1
        local gui = plate:FindFirstChild("ArmorGui")
        if gui and gui:IsA("SurfaceGui") then
          gui.Enabled = false
        end
      end
      warn("[AssetFactory] Armor raycast alignment failed for index " .. tostring(index))
    else
      plate.CFrame = surface.Frame
      for _, child in ipairs(plate:GetChildren()) do
        if child:IsA("WeldConstraint") then
          child:Destroy()
        end
      end
      weldToShell(shell, plate)
      plate:SetAttribute("ArmorSurfaceValid", true)
      plate:SetAttribute("ArmorSurfaceSource", "Raycast")
      plate:SetAttribute("ArmorSurfaceLift", GameConfig.Boss.ArmorSurfaceLift)
      plate:SetAttribute("ArmorSurfacePosition", surface.Position)
      plate:SetAttribute("ArmorSurfaceNormal", surface.Normal)
      aligned += 1
    end
  end
  return aligned
end

function AssetFactory.spawnWeakspots(layerModel)
  local shell = layerModel and layerModel.PrimaryPart
  if not shell then
    return 0
  end
  local spawned = 0
  for index = 1, GameConfig.Boss.WeakspotCount do
    local weakspotAnchor = createWeakspot(layerModel, shell, index, GameConfig.Boss.WeakspotDirections[index])
    if weakspotAnchor then
      spawned += 1
    else
      warn("[AssetFactory] Weakspot raycast spawn failed for index " .. tostring(index))
    end
  end
  return spawned
end

function AssetFactory.relocateWeakspot(layerModel, index, directionIndex)
  local shell = layerModel and layerModel.PrimaryPart
  local direction = GameConfig.Boss.WeakspotDirections[directionIndex]
  if not shell or not direction then
    return false
  end
  local visual = layerModel:FindFirstChild("WeakspotVisual_" .. tostring(index), true)
  local anchorName = if index == 1 then "Boss_WeakspotAnchor" else "Boss_WeakspotAnchor_" .. tostring(index)
  local weakspotAnchor = layerModel:FindFirstChild(anchorName, true)
  if not visual or not weakspotAnchor then
    return false
  end
  local surface = raycastWeakspotSurface(shell, direction)
  if not surface then
    return false
  end
  bumpWeakspotGeneration(visual)
  cancelWeakspotTweens(visual)
  local baseSize = visual:GetAttribute("WeakspotBaseSize") or visual.Size
  visual.Size = baseSize
  visual.CFrame = surface.Frame
  weakspotAnchor.CFrame = CFrame.new(surface.AnchorPosition)
  for _, instance in ipairs({ visual, weakspotAnchor }) do
    for _, child in ipairs(instance:GetChildren()) do
      if child:IsA("WeldConstraint") then
        child:Destroy()
      end
    end
    weldToShell(shell, instance)
    instance:SetAttribute("WeakspotDirectionIndex", directionIndex)
    instance:SetAttribute("WeakspotActive", true)
  end
  visual:SetAttribute("WeakspotHitAnimating", false)
  visual:SetAttribute("WeakspotPopPending", true)
  visual:SetAttribute("WeakspotSurfaceSource", "Raycast")
  visual:SetAttribute("BaseCanQuery", true)
  visual.Transparency = visual:GetAttribute("BaseTransparency") or 1
  visual.CanTouch = false
  visual.CanQuery = true
  local gui = visual:FindFirstChild("WeakspotGui")
  local flash = gui and gui:FindFirstChild("WeakspotHitFlash", true)
  if flash then
    flash.BackgroundTransparency = 1
  end
  if gui then
    gui.Enabled = true
  end
  return true
end

local function createSpeedRing(model)
  local ringModel = Instance.new("Model")
  ringModel.Name = "ComboSpeedRing"
  ringModel.Parent = model
  for ringIndex = 1, 2 do
    local radius = 1.55 + (ringIndex - 1) * 0.18
    local y = -0.55 + (ringIndex - 1) * 1.1
    for index = 0, 23 do
      local angle = index * math.pi * 2 / 24
      local segment = block(
        ringModel,
        "ComboSpeedSegment",
        Vector3.new(0.30, 0.055, 0.10),
        Vector3.new(math.cos(angle) * radius, y, math.sin(angle) * radius),
        C.Gold,
        Enum.Material.Neon,
        1,
        false
      )
      segment.CFrame = CFrame.new(segment.Position) * CFrame.Angles(0, -angle, 0)
      segment.CanQuery = false
      segment.CanTouch = false
      segment:SetAttribute("BaseCanQuery", false)
      segment:SetAttribute("BaseTransparency", 1)
      segment:SetAttribute("SpeedSegment", true)
      segment:SetAttribute("SpeedTransparency", 0.3)
    end
  end
  return ringModel
end

local function importedEggShell(model, layer, egg)
  local shell = meshPartFromAsset(egg.MeshId)
  if not shell then
    return nil
  end
  shell.Name = "ShellLayer_" .. tostring(layer)
  shell.Size = Vector3.new(egg.ShellSize[1], egg.ShellSize[2], egg.ShellSize[3])
  shell.CFrame = CFrame.new(Vector3.zero)
  shell.TextureContent = Content.fromUri(egg.TextureId)
  shell.Color = C.White
  shell.Material = Enum.Material.SmoothPlastic
  shell.Reflectance = 0
  shell.Transparency = 0
  shell.Anchored = true
  shell.CanCollide = false
  shell.CanQuery = true
  shell.CanTouch = true
  shell:SetAttribute("BaseTransparency", 0)
  shell:SetAttribute("BaseCanQuery", true)
  shell.Parent = model
  return shell
end

function AssetFactory.createEggShell(layer, scale, egg)
  local model = Instance.new("Model")
  model.Name = "ShellLayer_" .. tostring(layer) .. "_Model"
  model:SetAttribute("LayerIndex", layer)
  local style = egg and eggStyles[egg.Style] or nil
  local shellColor = if style
    then (if layer == 1 then style.Shell elseif layer == 2 then style.Accent else style.Core)
    else (if layer == 1 then C.Gold elseif layer == 2 then C.IceDark else C.Purple)
  local accent = if style
    then style.PatternAccent
    else (if layer == 1 then C.Orange elseif layer == 2 then C.Cyan else C.Magenta)
  local imported = egg and egg.MeshId and egg.TextureId and egg.ShellSize or nil
  local shell = if imported then importedEggShell(model, layer, egg) else nil
  if not shell then
    imported = nil
    shell = ball(
      model,
      "ShellLayer_" .. tostring(layer),
      Vector3.new(2.5, 4.1, 2.5),
      Vector3.zero,
      shellColor,
      Enum.Material.Metal,
      0.12
    )
  end
  ring(model, 1.12, -0.45, 12, 0.18, accent)
  if style and not imported then
    applyEggPattern(model, style)
  end
  if layer == 2 then
    for index = 0, 4 do
      local angle = index * math.pi * 2 / 5
      ball(
        model,
        "ShellFragment",
        Vector3.new(0.44, 0.36, 0.56),
        Vector3.new(math.cos(angle) * 1.65, -1.35 + 0.2 * (index % 2), math.sin(angle) * 1.65),
        shellColor,
        Enum.Material.Metal
      )
    end
  end
  if layer == 3 then
    ball(model, "CorePet", Vector3.new(1.3, 1.3, 1.3), Vector3.new(0, -0.55, 0), C.White, Enum.Material.Neon, 0.1)
    for _, side in ipairs({ -1, 1 }) do
      ball(
        model,
        "CoreEye",
        Vector3.new(0.16, 0.20, 0.10),
        Vector3.new(side * 0.22, -0.45, 0.58),
        C.Black,
        Enum.Material.SmoothPlastic
      )
    end
    for index = 0, 3 do
      local angle = index * math.pi * 2 / 4
      wedge(
        model,
        "OpenShellShard",
        Vector3.new(0.7, 1.1, 0.35),
        CFrame.new(math.cos(angle) * 1.25, -1.35, math.sin(angle) * 1.25)
          * CFrame.Angles(0.25 * math.sin(angle), angle, 0.25 * math.cos(angle)),
        shellColor,
        Enum.Material.Metal
      )
    end
  end
  for index = 1, GameConfig.Boss.ArmorMaxCount do
    createArmorPlate(model, shell, index)
  end
  createSpeedRing(model)
  model:SetAttribute("WeakspotNativeRadius", GameConfig.Boss.WeakspotNativeRadius)
  model:SetAttribute("WeakspotCount", GameConfig.Boss.WeakspotCount)
  model:SetAttribute("ArmorMaxCount", GameConfig.Boss.ArmorMaxCount)
  if egg then
    model:SetAttribute("EggId", egg.Id)
    model:SetAttribute("EggTier", egg.Tier)
    model:SetAttribute("EggName", egg.DisplayName)
    model:SetAttribute("EggStyle", egg.Style)
    model:SetAttribute("EggModel", egg.ModelName or "Procedural")
    model:SetAttribute("AssetStatus", if imported then "ImportedMesh" else "ProceduralPlaceholder")
  end
  model:SetAttribute("ShellHeight", if imported then egg.ShellSize[2] else 4.1)
  model.PrimaryPart = shell
  model:ScaleTo(scale or 3)
  model:SetAttribute("RuntimeScale", scale or 3)
  return model
end

local petStyles = {
  StarterPup = { Body = C.Green, Accent = C.GreenDark, Kind = "Starter" },
  EmberPup = { Body = C.Orange, Accent = C.Gold, Kind = "Pyro" },
  FrostPup = { Body = C.IceDark, Accent = C.Ice, Kind = "Cryo" },
  VoltPup = { Body = C.Gold, Accent = C.Navy, Kind = "Volt" },
  CrownPup = { Body = C.Cream, Accent = C.Red, Kind = "Crown" },
  VoidPup = { Body = C.Navy, Accent = C.Purple, Kind = "Void" },
}

local function colorFromArray(value)
  value = value or { 1, 1, 1 }
  return Color3.new(value[1], value[2], value[3])
end

local function scaleImportedPet(model, mesh, definition, scale, sourceScale)
  model.PrimaryPart = mesh
  local nativeSize = mesh.Size
  local currentScale = sourceScale or model:GetScale()
  model:SetAttribute("NativeSize", nativeSize)
  model:SetAttribute("SourceScale", currentScale)
  local nativeMaximum = math.max(nativeSize.X, nativeSize.Y, nativeSize.Z)
  local importedScale =
    assert(FormationMath.getImportedPetScale(nativeMaximum, definition.MinTier, scale), "Invalid imported pet scale")
  local canonicalScale = assert(
    FormationMath.getCanonicalPetScale(currentScale, nativeMaximum, definition.MinTier, scale),
    "Invalid canonical pet scale"
  )
  model:SetAttribute("CanonicalScale", canonicalScale)
  model:ScaleTo(canonicalScale)
  mesh.Size = nativeSize * importedScale
  model:SetAttribute("FinalSize", mesh.Size)
  return model
end

local function applyProceduralAppearance(petId, model, variantDefinition, variant)
  local tint = colorFromArray(variantDefinition.Tint)
  local mesh = model:FindFirstChild("AnimalMesh", true)
  local appearance = surfaceAppearanceFromAsset(petId .. ":" .. variant .. ":Procedural", {
    ColorMap = Content.fromUri(variantDefinition.ColorMap),
    RoughnessMap = Content.fromUri(variantDefinition.RoughnessMap),
    TexturePack = Content.fromUri(variantDefinition.TexturePack),
  })
  if mesh and appearance then
    local previous = mesh:FindFirstChildOfClass("SurfaceAppearance")
    if previous then
      previous:Destroy()
    end
    appearance.Color = tint
    appearance.Parent = mesh
  elseif mesh then
    local existing = mesh:FindFirstChildOfClass("SurfaceAppearance")
    if existing then
      existing.Color = tint
    end
  end
  local particleColor = ColorSequence.new(tint)
  if variant == "Rainbow" then
    particleColor = ColorSequence.new({
      ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
      ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 210, 70)),
      ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 255, 140)),
      ColorSequenceKeypoint.new(0.75, Color3.fromRGB(70, 190, 255)),
      ColorSequenceKeypoint.new(1, Color3.fromRGB(210, 100, 255)),
    })
  end
  for _, descendant in ipairs(model:GetDescendants()) do
    if descendant:IsA("ParticleEmitter") then
      descendant.Color = particleColor
    elseif descendant:IsA("PointLight") then
      descendant.Color = tint
    end
  end
end

local function createTemplatePet(petId, definition, variant, variantDefinition, scale)
  local templateVariant = AnimalVariants.getTemplateVariant(petId, variant)
  local packs = ReplicatedStorage:FindFirstChild("AssetPacks")
  local templates = packs and packs:FindFirstChild("AnimalTemplates")
  local folder = templates and templateVariant and templates:FindFirstChild(templateVariant .. "Animals")
  local template = folder and folder:FindFirstChild(petId)
  if not template then
    return nil
  end
  local model = template:Clone()
  model.Name = petId
  local mesh = model:FindFirstChild("AnimalMesh", true)
  if not mesh then
    model:Destroy()
    return nil
  end
  model.PrimaryPart = mesh
  model:PivotTo(CFrame.new())
  mesh.Size = Vector3.new(variantDefinition.Size[1], variantDefinition.Size[2], variantDefinition.Size[3])
  if variantDefinition.Procedural then
    applyProceduralAppearance(petId, model, variantDefinition, variant)
  end
  model:SetAttribute("AssetStatus", if variantDefinition.Procedural then "ProceduralVariant" else "ImportedTemplate")
  model:SetAttribute("ModelVariant", variant)
  model:SetAttribute("TemplateVariant", templateVariant)
  model:SetAttribute("ProceduralVariant", variantDefinition.Procedural == true)
  model:SetAttribute("ParticleCount", variantDefinition.ParticleCount or 0)
  model:SetAttribute("PointLightCount", variantDefinition.PointLightCount or 0)
  model:SetAttribute("VFXStatus", if variantDefinition.Procedural then "ProceduralRecolor" else "Imported")
  return scaleImportedPet(model, mesh, definition, scale, variantDefinition.SourceScale)
end

local function createImportedPet(petId, model, definition, variant, variantDefinition, scale)
  local mesh = meshPartFromAsset(variantDefinition.MeshId)
  if not mesh then
    return nil
  end
  mesh.Name = "AnimalMesh"
  mesh.Size = Vector3.new(variantDefinition.Size[1], variantDefinition.Size[2], variantDefinition.Size[3])
  mesh.CFrame = CFrame.new(Vector3.zero)
  mesh.Color = C.White
  mesh.Material = Enum.Material.SmoothPlastic
  mesh.Anchored = true
  mesh.CanCollide = false
  mesh.CanQuery = true
  mesh.CanTouch = false
  mesh.Parent = model
  local appearance = surfaceAppearanceFromAsset(petId .. ":" .. variant, {
    ColorMap = Content.fromUri(variantDefinition.ColorMap),
    RoughnessMap = Content.fromUri(variantDefinition.RoughnessMap),
    TexturePack = Content.fromUri(variantDefinition.TexturePack),
  })
  local tint = if variantDefinition.Procedural then colorFromArray(variantDefinition.Tint) else C.White
  if appearance then
    appearance.Color = tint
    appearance.Parent = mesh
  else
    mesh.TextureContent = Content.fromUri(variantDefinition.ColorMap)
    mesh.Color = tint
  end
  model:SetAttribute("AssetStatus", "ImportedMeshFallback")
  model:SetAttribute("ModelVariant", variant)
  model:SetAttribute("ProceduralVariant", variantDefinition.Procedural == true)
  model:SetAttribute("VFXStatus", "Unavailable")
  return scaleImportedPet(model, mesh, definition, scale)
end

function AssetFactory.createPet(petId, scale, requestedVariant)
  local definition = EggTiers.Pets[petId]
  local variant = EggTiers.normalizeVariant(petId, requestedVariant) or "Base"
  local model = Instance.new("Model")
  model.Name = petId
  model:SetAttribute("ModelVariant", variant)
  local variantDefinition = AnimalVariants.get(petId, variant)
  if definition and definition.MeshId and variantDefinition then
    local imported = createTemplatePet(petId, definition, variant, variantDefinition, scale)
      or createImportedPet(petId, model, definition, variant, variantDefinition, scale)
    if imported then
      return imported
    end
  end
  local style = petStyles[petId] or { Body = C.White, Accent = C.Purple, Kind = "Starter" }
  local body = ball(
    model,
    "Body",
    Vector3.new(1.64, 1.24, 2.1),
    Vector3.new(0, 0.95, 0.15),
    style.Body,
    Enum.Material.SmoothPlastic
  )
  ball(
    model,
    "Chest",
    Vector3.new(1.04, 0.96, 0.84),
    Vector3.new(0, 1.0, -0.62),
    style.Accent,
    Enum.Material.SmoothPlastic
  )
  ball(
    model,
    "Head",
    Vector3.new(1.24, 1.16, 1.16),
    Vector3.new(0, 1.55, -0.90),
    style.Body,
    Enum.Material.SmoothPlastic
  )
  block(
    model,
    "Snout",
    Vector3.new(0.62, 0.34, 0.45),
    Vector3.new(0, 1.40, -1.40),
    C.Cream,
    Enum.Material.SmoothPlastic
  )
  ball(model, "Nose", Vector3.new(0.24, 0.18, 0.16), Vector3.new(0, 1.46, -1.66), C.Black, Enum.Material.SmoothPlastic)
  local eyeColor = if style.Kind == "Void" then C.Magenta else C.Black
  for _, side in ipairs({ -1, 1 }) do
    ball(
      model,
      "Eye",
      Vector3.new(0.18, 0.22, 0.11),
      Vector3.new(side * 0.24, 1.72, -1.43),
      eyeColor,
      Enum.Material.Neon
    )
    ball(
      model,
      "EyeGlint",
      Vector3.new(0.05, 0.06, 0.04),
      Vector3.new(side * 0.24, 1.77, -1.49),
      C.White,
      Enum.Material.Neon
    )
    wedge(
      model,
      "Ear",
      Vector3.new(0.35, 0.58, 0.35),
      CFrame.new(side * 0.40, 2.08, -0.88) * CFrame.Angles(0, 0, side * 0.15),
      style.Accent,
      Enum.Material.SmoothPlastic
    )
    for _, z in ipairs({ -0.52, 0.62 }) do
      block(
        model,
        "Leg",
        Vector3.new(0.28, 0.65, 0.32),
        Vector3.new(side * 0.47, 0.43, z),
        style.Body,
        Enum.Material.SmoothPlastic
      )
      block(
        model,
        "Paw",
        Vector3.new(0.34, 0.22, 0.46),
        Vector3.new(side * 0.47, 0.16, z - 0.10),
        style.Accent,
        Enum.Material.SmoothPlastic
      )
    end
  end
  ball(
    model,
    "TailA",
    Vector3.new(0.28, 0.28, 0.28),
    Vector3.new(0, 1.0, 1.0),
    style.Accent,
    Enum.Material.SmoothPlastic
  )
  ball(
    model,
    "TailB",
    Vector3.new(0.25, 0.25, 0.25),
    Vector3.new(0.35, 1.25, 1.35),
    style.Accent,
    Enum.Material.SmoothPlastic
  )
  ball(
    model,
    "TailC",
    Vector3.new(0.22, 0.22, 0.22),
    Vector3.new(0.52, 1.65, 1.42),
    style.Accent,
    Enum.Material.SmoothPlastic
  )
  if style.Kind == "Starter" then
    ring(model, 0.46, 1.22, 10, 0.10, C.Cyan)
    block(model, "Tag", Vector3.new(0.22, 0.25, 0.10), Vector3.new(0, 1.10, -1.10), C.Gold, Enum.Material.Metal)
  elseif style.Kind == "Pyro" then
    for _, position in ipairs({
      Vector3.new(0, 2.25, -0.75),
      Vector3.new(-0.28, 2.12, -0.65),
      Vector3.new(0.28, 2.12, -0.65),
    }) do
      wedge(model, "Flame", Vector3.new(0.35, 0.65, 0.35), CFrame.new(position), C.Orange, Enum.Material.Neon)
    end
    ball(model, "TailFlame", Vector3.new(0.40, 0.70, 0.40), Vector3.new(0.52, 1.78, 1.42), C.Yellow, Enum.Material.Neon)
  elseif style.Kind == "Cryo" then
    for _, side in ipairs({ -1, 0, 1 }) do
      wedge(
        model,
        "IceCrystal",
        Vector3.new(0.36, 0.75, 0.36),
        CFrame.new(side * 0.35, 1.75 + 0.12 * (side == 0 and 1 or 0), 0.35) * CFrame.Angles(0.15 * side, 0, 0.2 * side),
        C.Ice,
        Enum.Material.Neon
      )
    end
  elseif style.Kind == "Volt" then
    block(model, "BoltA", Vector3.new(0.18, 0.45, 0.08), Vector3.new(-0.08, 1.95, -1.50), C.Yellow, Enum.Material.Neon)
    block(model, "BoltB", Vector3.new(0.32, 0.16, 0.08), Vector3.new(0.05, 1.75, -1.50), C.Yellow, Enum.Material.Neon)
    block(model, "BoltC", Vector3.new(0.18, 0.40, 0.08), Vector3.new(0.18, 1.52, -1.50), C.Yellow, Enum.Material.Neon)
    ball(model, "TailSpark", Vector3.new(0.40, 0.40, 0.40), Vector3.new(0.52, 1.78, 1.42), C.Yellow, Enum.Material.Neon)
  elseif style.Kind == "Crown" then
    cylinder(
      model,
      "CrownBase",
      Vector3.new(0.18, 0.80, 0.80),
      CFrame.new(0, 2.12, -0.90) * CFrame.Angles(0, 0, math.pi / 2),
      C.Gold,
      Enum.Material.Metal
    )
    for index = 0, 4 do
      local angle = index * math.pi * 2 / 5
      wedge(
        model,
        "CrownPoint",
        Vector3.new(0.20, 0.42, 0.20),
        CFrame.new(math.cos(angle) * 0.30, 2.38, -0.90 + math.sin(angle) * 0.30),
        C.Gold,
        Enum.Material.Metal
      )
    end
    ball(model, "CrownJewel", Vector3.new(0.22, 0.26, 0.14), Vector3.new(0, 2.15, -1.30), C.Magenta, Enum.Material.Neon)
  elseif style.Kind == "Void" then
    for _, side in ipairs({ -1, 1 }) do
      wedge(
        model,
        "VoidHorn",
        Vector3.new(0.32, 0.72, 0.32),
        CFrame.new(side * 0.48, 2.18, -0.85) * CFrame.Angles(0, 0, side * 0.45),
        C.Purple,
        Enum.Material.Neon
      )
      wedge(
        model,
        "VoidWing",
        Vector3.new(0.95, 0.80, 0.25),
        CFrame.new(side * 0.85, 1.25, 0.25) * CFrame.Angles(0, side * 0.35, side * 0.25),
        C.Purple,
        Enum.Material.Neon
      )
    end
    for _, side in ipairs({ -1, 0, 1 }) do
      wedge(
        model,
        "VoidSpike",
        Vector3.new(0.28, 0.55, 0.28),
        CFrame.new(side * 0.32, 1.65, 0.45),
        C.Magenta,
        Enum.Material.Neon
      )
    end
  end
  model.PrimaryPart = body
  model:SetAttribute("AssetStatus", "ProceduralPlaceholder")
  model:SetAttribute("ProceduralVariant", false)
  model:SetAttribute("VFXStatus", "Procedural")
  model:ScaleTo(scale or 1)
  return model
end

function AssetFactory.createCannonPad()
  local model = Instance.new("Model")
  model.Name = "CannonPad"
  local base = cylinder(
    model,
    "PadBase",
    Vector3.new(0.5, 6, 6),
    CFrame.new(0, 0.25, 0) * CFrame.Angles(0, 0, math.pi / 2),
    C.Navy,
    Enum.Material.Metal
  )
  ring(model, 2.55, 0.54, 16, 0.14, C.Cyan)
  for index = 0, 3 do
    local angle = index * math.pi * 2 / 4
    block(
      model,
      "PadLight",
      Vector3.new(0.35, 0.25, 0.35),
      Vector3.new(math.cos(angle) * 2.25, 0.65, math.sin(angle) * 2.25),
      C.Gold,
      Enum.Material.Metal
    )
  end
  anchor(model, "PadSpawn", Vector3.new(0, 0.8, 0))
  model.PrimaryPart = base
  return model
end

function AssetFactory.createPetSlot(scale)
  scale = scale or 1
  local model = Instance.new("Model")
  model.Name = "Slot_01"
  model:SetAttribute("VisualScale", scale)
  local base = cylinder(
    model,
    "SlotBase",
    Vector3.new(0.3 * scale, 1.64 * scale, 1.64 * scale),
    CFrame.new(0, 0.15 * scale, 0) * CFrame.Angles(0, 0, math.pi / 2),
    C.Navy,
    Enum.Material.Metal
  )
  ring(model, 0.64 * scale, 0.34 * scale, 10, 0.10 * scale, C.Purple)
  ball(
    model,
    "SlotHologram",
    Vector3.new(0.44 * scale, 0.64 * scale, 0.44 * scale),
    Vector3.new(0, 0.85 * scale, 0),
    C.Cyan,
    Enum.Material.Neon,
    0.35
  )
  anchor(model, "PetAnchor", Vector3.new(0, 0.45 * scale, 0))
  model.PrimaryPart = base
  return model
end

function AssetFactory.createHatchConsole(scale)
  local model = Instance.new("Model")
  model.Name = "HatchConsole"
  local base =
    block(model, "ConsoleBase", Vector3.new(1.8, 1.1, 1.4), Vector3.new(0, 0.55, 0), C.Navy, Enum.Material.Metal)
  block(model, "ConsoleScreen", Vector3.new(1.45, 0.72, 0.14), Vector3.new(0, 1.15, -0.68), C.Cyan, Enum.Material.Neon)
  ball(
    model,
    "HologramEgg",
    Vector3.new(0.76, 1.04, 0.76),
    Vector3.new(0, 1.75, 0.05),
    C.Gold,
    Enum.Material.Neon,
    0.15
  )
  ring(model, 0.55, 1.25, 12, 0.08, C.Purple)
  anchor(model, "SubmittedEggAnchor", Vector3.new(0, 1.45, 0.05))
  model.PrimaryPart = base
  model:ScaleTo(scale or 1)
  return model
end

function AssetFactory.createMarketplace(scale)
  local model = Instance.new("Model")
  model.Name = "Marketplace"
  local base = block(
    model,
    "MarketplaceBase",
    Vector3.new(10, 0.5, 7),
    Vector3.new(0, 0.25, 0),
    C.Navy,
    Enum.Material.Metal,
    0,
    true
  )
  block(
    model,
    "MarketplaceCounter",
    Vector3.new(8, 1.4, 1.8),
    Vector3.new(0, 1.2, -2.2),
    C.Purple,
    Enum.Material.Metal,
    0,
    true
  )
  block(
    model,
    "MarketplaceCounterTop",
    Vector3.new(8.6, 0.25, 2.2),
    Vector3.new(0, 2.025, -2.2),
    C.Gold,
    Enum.Material.Metal,
    0,
    true
  )
  for _, side in ipairs({ -1, 1 }) do
    block(
      model,
      "MarketplacePost",
      Vector3.new(0.35, 5.5, 0.35),
      Vector3.new(side * 4.5, 3, 2.4),
      C.Blue,
      Enum.Material.Metal,
      0,
      true
    )
  end
  block(model, "MarketplaceRoof", Vector3.new(10, 0.45, 7), Vector3.new(0, 5.75, 0), C.Purple, Enum.Material.Metal)
  local sign =
    block(model, "MarketplaceSign", Vector3.new(7, 1.2, 0.3), Vector3.new(0, 4.6, -2.8), C.Navy, Enum.Material.Metal)
  local signGui = Instance.new("SurfaceGui")
  signGui.Name = "MarketplaceSignText"
  signGui.Face = Enum.NormalId.Front
  signGui.Parent = sign
  local signLabel = Instance.new("TextLabel")
  signLabel.BackgroundTransparency = 1
  signLabel.Size = UDim2.new(1, 0, 1, 0)
  signLabel.Font = Enum.Font.GothamBold
  signLabel.TextScaled = true
  signLabel.TextColor3 = C.Gold
  signLabel.Text = "MARKETPLACE"
  signLabel.Parent = signGui
  block(model, "MarketplaceSignGlow", Vector3.new(6.4, 0.18, 0.12), Vector3.new(0, 4.6, -3), C.Cyan, Enum.Material.Neon)
  for index = -2, 2 do
    block(
      model,
      "MarketplaceCoin",
      Vector3.new(0.55, 0.55, 0.18),
      Vector3.new(index * 1.1, 3.55, -2.95),
      C.Gold,
      Enum.Material.Neon
    )
  end
  anchor(model, "MarketplaceAnchor", Vector3.new(0, 2.5, -3.2))
  model.PrimaryPart = base
  model:ScaleTo(scale or 1)
  return model
end

function AssetFactory.createFusionStation()
  local model = Instance.new("Model")
  model.Name = "FusionStation"
  model:SetAttribute("StationType", "Fusion")
  local base = block(
    model,
    "FusionStationBase",
    Vector3.new(30, 0.6, 24),
    Vector3.new(0, 0.3, 0),
    C.Navy,
    Enum.Material.Metal,
    0,
    true
  )
  ring(model, 13, 0.68, 32, 0.18, C.Purple)
  for index = 1, 3 do
    local x = (index - 2) * 8
    cylinder(
      model,
      "FusionInput_" .. tostring(index),
      Vector3.new(0.55, 3.4, 3.4),
      CFrame.new(x, 0.875, -2) * CFrame.Angles(0, 0, math.pi / 2),
      C.Purple,
      Enum.Material.Metal,
      0,
      false
    )
    block(
      model,
      "FusionInputGlow_" .. tostring(index),
      Vector3.new(2.5, 0.12, 2.5),
      Vector3.new(x, 1.18, -2),
      C.Cyan,
      Enum.Material.Neon,
      0.2
    )
    anchor(model, "FusionInputAnchor_" .. tostring(index), Vector3.new(x, 1.5, -2))
  end
  block(
    model,
    "FusionResultBeam",
    Vector3.new(1.2, 1.2, 1.2),
    Vector3.new(0, 1.2, 5),
    C.Purple,
    Enum.Material.Neon,
    0.65
  )
  cylinder(
    model,
    "FusionResult",
    Vector3.new(0.8, 4.6, 4.6),
    CFrame.new(0, 2.2, 5) * CFrame.Angles(0, 0, math.pi / 2),
    C.Gold,
    Enum.Material.Metal,
    0,
    false
  )
  block(
    model,
    "FusionResultGlow",
    Vector3.new(3.4, 0.16, 3.4),
    Vector3.new(0, 2.64, 5),
    C.Magenta,
    Enum.Material.Neon,
    0.15
  )
  anchor(model, "FusionResultAnchor", Vector3.new(0, 3, 5))
  block(model, "FusionConsole", Vector3.new(6, 2.2, 1.6), Vector3.new(0, 1.7, -9), C.Blue, Enum.Material.Metal, 0, true)
  block(model, "FusionConsoleScreen", Vector3.new(5.2, 1.2, 0.18), Vector3.new(0, 2, -9.85), C.Cyan, Enum.Material.Neon)
  for _, side in ipairs({ -1, 1 }) do
    block(
      model,
      "FusionSignPost",
      Vector3.new(0.3, 4.2, 0.3),
      Vector3.new(side * 5, 2.9, -9),
      C.Gold,
      Enum.Material.Metal
    )
  end
  local sign =
    block(model, "FusionSign", Vector3.new(11, 1.8, 0.35), Vector3.new(0, 4.6, -9), C.Navy, Enum.Material.Metal)
  local signGui = Instance.new("SurfaceGui")
  signGui.Name = "FusionSignText"
  signGui.Face = Enum.NormalId.Front
  signGui.Parent = sign
  local signLabel = Instance.new("TextLabel")
  signLabel.BackgroundTransparency = 1
  signLabel.Size = UDim2.new(1, 0, 1, 0)
  signLabel.Font = Enum.Font.GothamBold
  signLabel.TextScaled = true
  signLabel.TextWrapped = true
  signLabel.TextColor3 = C.Gold
  signLabel.Text = "FUSION LAB\nBASE → GOLD → DIAMOND → RAINBOW\nTRAITS & RARITY"
  signLabel.Parent = signGui
  anchor(model, "FusionStationAnchor", Vector3.new(0, 1.5, -11))
  model.PrimaryPart = base
  return model
end

function AssetFactory.createRecycleStation()
  local model = Instance.new("Model")
  model.Name = "RecycleStation"
  model:SetAttribute("StationType", "Recycle")
  local base = block(
    model,
    "RecycleStationBase",
    Vector3.new(14, 0.6, 10),
    Vector3.new(0, 0.3, 0),
    C.Navy,
    Enum.Material.Metal,
    0,
    true
  )
  block(
    model,
    "RecycleConsole",
    Vector3.new(7, 2.2, 1.8),
    Vector3.new(0, 1.7, -3.5),
    C.Blue,
    Enum.Material.Metal,
    0,
    true
  )
  block(
    model,
    "RecycleConsoleScreen",
    Vector3.new(6.1, 1.25, 0.18),
    Vector3.new(0, 2, -4.45),
    C.Cyan,
    Enum.Material.Neon
  )
  cylinder(
    model,
    "RecycleCore",
    Vector3.new(2.4, 2.4, 2.4),
    CFrame.new(0, 2.1, 1.5) * CFrame.Angles(0, 0, math.pi / 2),
    C.Purple,
    Enum.Material.Neon,
    0.2,
    false
  )
  local sign =
    block(model, "RecycleSign", Vector3.new(10, 1.8, 0.35), Vector3.new(0, 4.6, -3.5), C.Navy, Enum.Material.Metal)
  local signGui = Instance.new("SurfaceGui")
  signGui.Name = "RecycleSignText"
  signGui.Face = Enum.NormalId.Front
  signGui.Parent = sign
  local signLabel = Instance.new("TextLabel")
  signLabel.BackgroundTransparency = 1
  signLabel.Size = UDim2.new(1, 0, 1, 0)
  signLabel.Font = Enum.Font.GothamBold
  signLabel.TextScaled = true
  signLabel.TextWrapped = true
  signLabel.TextColor3 = C.Gold
  signLabel.Text = "RECYCLE\nPETS → RARITY-SHARDS"
  signLabel.Parent = signGui
  anchor(model, "RecycleStationAnchor", Vector3.new(0, 1.5, -5))
  model.PrimaryPart = base
  return model
end

function AssetFactory.createRebirthStation()
  local model = Instance.new("Model")
  model.Name = "RebirthStation"
  model:SetAttribute("StationType", "Rebirth")
  local base = block(
    model,
    "RebirthStationBase",
    Vector3.new(18, 0.6, 16),
    Vector3.new(0, 0.3, 0),
    C.Navy,
    Enum.Material.Metal,
    0,
    true
  )
  ring(model, 6.5, 0.72, 24, 0.22, C.Gold)
  cylinder(
    model,
    "RebirthCore",
    Vector3.new(3.2, 3.2, 3.2),
    CFrame.new(0, 2.25, 1.5),
    C.Purple,
    Enum.Material.Neon,
    0.2,
    false
  )
  ball(model, "RebirthCoreGlow", Vector3.new(1.5, 1.5, 1.5), Vector3.new(0, 4.35, 1.5), C.Gold, Enum.Material.Neon, 0.1)
  block(
    model,
    "RebirthConsole",
    Vector3.new(7, 2.2, 1.8),
    Vector3.new(0, 1.7, -5.5),
    C.Blue,
    Enum.Material.Metal,
    0,
    true
  )
  block(
    model,
    "RebirthConsoleScreen",
    Vector3.new(6.1, 1.25, 0.18),
    Vector3.new(0, 2, -6.45),
    C.Gold,
    Enum.Material.Neon
  )
  for _, side in ipairs({ -1, 1 }) do
    block(
      model,
      "RebirthSignPost",
      Vector3.new(0.3, 4.5, 0.3),
      Vector3.new(side * 5.5, 3.05, -5.5),
      C.Gold,
      Enum.Material.Metal
    )
  end
  local sign =
    block(model, "RebirthSign", Vector3.new(12, 2, 0.35), Vector3.new(0, 5.1, -5.5), C.Navy, Enum.Material.Metal)
  local signGui = Instance.new("SurfaceGui")
  signGui.Name = "RebirthSignText"
  signGui.Face = Enum.NormalId.Front
  signGui.Parent = sign
  local signLabel = Instance.new("TextLabel")
  signLabel.BackgroundTransparency = 1
  signLabel.Size = UDim2.new(1, 0, 1, 0)
  signLabel.Font = Enum.Font.GothamBold
  signLabel.TextScaled = true
  signLabel.TextWrapped = true
  signLabel.TextColor3 = C.Gold
  signLabel.Text = "REBIRTH\nRESET FOR A PERMANENT BONUS"
  signLabel.Parent = signGui
  anchor(model, "RebirthStationAnchor", Vector3.new(0, 1.5, -7))
  model.PrimaryPart = base
  return model
end

function AssetFactory.createIndexWall(petIds)
  local model = Instance.new("Model")
  model.Name = "IndexWall"
  model:SetAttribute("StationType", "PetIndex")
  local base =
    block(model, "IndexWallBase", Vector3.new(36, 0.6, 8), Vector3.new(0, 0.3, 0), C.Navy, Enum.Material.Metal, 0, true)
  for _, side in ipairs({ -1, 1 }) do
    block(model, "IndexWallPost", Vector3.new(0.6, 12, 0.6), Vector3.new(side * 16, 6, 1), C.Gold, Enum.Material.Metal)
  end
  block(model, "IndexWallPanel", Vector3.new(34, 10, 0.8), Vector3.new(0, 6.5, 1.5), C.Navy, Enum.Material.Metal)
  local sign = block(
    model,
    "IndexWallSign",
    Vector3.new(32, 8.5, 0.12),
    Vector3.new(0, 6.5, 1.02),
    C.Blue,
    Enum.Material.Neon,
    0.25
  )
  local signGui = Instance.new("SurfaceGui")
  signGui.Name = "IndexWallSignText"
  signGui.Face = Enum.NormalId.Front
  signGui.CanvasSize = Vector2.new(1024, 256)
  signGui.Parent = sign
  local title = Instance.new("TextLabel")
  title.Name = "IndexWallTitle"
  title.BackgroundTransparency = 1
  title.Position = UDim2.new(0, 0, 0, 0)
  title.Size = UDim2.new(1, 0, 0.2, 0)
  title.Font = Enum.Font.GothamBold
  title.TextScaled = false
  title.TextSize = 48
  title.TextColor3 = C.Gold
  title.TextStrokeColor3 = C.Navy
  title.TextStrokeTransparency = 0.15
  title.Text = "PET INDEX · HATCH COLLECTION"
  title.Parent = signGui
  local progress = Instance.new("TextLabel")
  progress.Name = "IndexWallProgress"
  progress.BackgroundTransparency = 1
  progress.Position = UDim2.new(0, 0, 0.82, 0)
  progress.Size = UDim2.new(1, 0, 0.16, 0)
  progress.Font = Enum.Font.GothamBold
  progress.TextScaled = false
  progress.TextSize = 36
  progress.TextColor3 = C.Cyan
  progress.TextStrokeColor3 = C.Navy
  progress.TextStrokeTransparency = 0.15
  progress.Text = "Collection 0 / 0 · Rebirth 0 / 0"
  progress.Parent = signGui
  local columnCount = math.min(#petIds, 18)
  local rowCount = if columnCount > 0 then math.ceil(#petIds / columnCount) else 0
  local compact = #petIds > 18
  local socketSize = if compact then 1.5 else 2.3
  local spacingX = if compact then 1.8 else 2.8
  local spacingY = 1.9
  for index, petId in ipairs(petIds) do
    local row = math.floor((index - 1) / columnCount)
    local column = (index - 1) % columnCount
    local itemsInRow = math.min(columnCount, #petIds - row * columnCount)
    local x = (column - (itemsInRow - 1) / 2) * spacingX
    local y = 6.1 + (row - (rowCount - 1) / 2) * spacingY
    local socket = block(
      model,
      string.format("IndexPetSocket_%02d", index),
      Vector3.new(socketSize, socketSize, 0.25),
      Vector3.new(x, y, 0.75),
      C.Purple,
      Enum.Material.Neon,
      0.35
    )
    socket:SetAttribute("PetId", petId)
    anchor(model, string.format("IndexPetAnchor_%02d", index), Vector3.new(x, y, 0.45))
  end
  block(
    model,
    "IndexWallConsole",
    Vector3.new(8, 2.2, 2),
    Vector3.new(0, 1.4, -5.5),
    C.Blue,
    Enum.Material.Metal,
    0,
    true
  )
  block(
    model,
    "IndexWallConsoleScreen",
    Vector3.new(7, 1.2, 0.18),
    Vector3.new(0, 1.7, -6.55),
    C.Gold,
    Enum.Material.Neon
  )
  anchor(model, "IndexWallAnchor", Vector3.new(0, 1.5, -7))
  model.PrimaryPart = base
  return model
end

local function createLeaderboardPanel(model, boardName, title, x, accent)
  block(model, boardName, Vector3.new(19, 18, 0.8), Vector3.new(x, 9.6, 1.5), C.Navy, Enum.Material.Metal)
  local sign = block(
    model,
    boardName .. "Text",
    Vector3.new(18.2, 17.2, 0.12),
    Vector3.new(x, 9.6, 1.02),
    accent,
    Enum.Material.Neon,
    0.1
  )
  local gui = Instance.new("SurfaceGui")
  gui.Name = boardName .. "Surface"
  gui.Face = Enum.NormalId.Front
  gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
  gui.CanvasSize = Vector2.new(512, 512)
  gui.LightInfluence = 0
  gui.ZOffset = 1
  gui.AlwaysOnTop = false
  gui.Parent = sign
  local titleLabel = Instance.new("TextLabel")
  titleLabel.Name = boardName .. "Title"
  titleLabel.BackgroundTransparency = 1
  titleLabel.Position = UDim2.new(0, 0, 0.02, 0)
  titleLabel.Size = UDim2.new(1, 0, 0.12, 0)
  titleLabel.Font = Enum.Font.GothamBold
  titleLabel.TextScaled = true
  titleLabel.TextColor3 = C.White
  titleLabel.TextStrokeColor3 = C.Navy
  titleLabel.TextStrokeTransparency = 0
  titleLabel.ZIndex = 2
  titleLabel.Text = title
  titleLabel.Parent = gui
  local listLabel = Instance.new("TextLabel")
  listLabel.Name = boardName .. "List"
  listLabel.BackgroundTransparency = 1
  listLabel.Position = UDim2.new(0.03, 0, 0.16, 0)
  listLabel.Size = UDim2.new(0.94, 0, 0.8, 0)
  listLabel.Font = Enum.Font.GothamBold
  listLabel.TextScaled = true
  listLabel.TextWrapped = false
  listLabel.TextXAlignment = Enum.TextXAlignment.Left
  listLabel.TextYAlignment = Enum.TextYAlignment.Top
  listLabel.TextColor3 = C.White
  listLabel.TextStrokeColor3 = C.Navy
  listLabel.TextStrokeTransparency = 0
  listLabel.ZIndex = 2
  listLabel.Text = "No entries yet"
  listLabel.Parent = gui
end

function AssetFactory.createLeaderboard()
  local model = Instance.new("Model")
  model.Name = "Leaderboard"
  model:SetAttribute("StationType", "Leaderboard")
  local base = block(
    model,
    "LeaderboardBase",
    Vector3.new(60, 0.6, 8),
    Vector3.new(0, 0.3, 0),
    C.Navy,
    Enum.Material.Metal,
    0,
    true
  )
  for _, side in ipairs({ -1, 1 }) do
    block(
      model,
      "LeaderboardPost",
      Vector3.new(0.6, 19.5, 0.6),
      Vector3.new(side * 28, 9.75, 1),
      C.Gold,
      Enum.Material.Metal
    )
  end
  block(model, "LeaderboardRoof", Vector3.new(60, 0.6, 2), Vector3.new(0, 19.2, 1), C.Purple, Enum.Material.Metal)
  createLeaderboardPanel(model, "DamageBoard", "TOP BOSS DAMAGE · SESSION", -20, C.Orange)
  createLeaderboardPanel(model, "HatchBoard", "TOTAL HATCHES", 0, C.Cyan)
  createLeaderboardPanel(model, "TierBoard", "HIGHEST EGG TIER", 20, C.Purple)
  anchor(model, "LeaderboardAnchor", Vector3.new(0, 1.5, -4))
  model.PrimaryPart = base
  return model
end

local function createPlatform(name, radius, topColor, accentColor, material, withSpawn)
  local thickness = 2
  local model = Instance.new("Model")
  model.Name = name
  model:SetAttribute("PlatformVersion", 3)
  model:SetAttribute("PlatformRadius", radius)
  model:SetAttribute("PlatformTopY", 0)
  local top = cylinder(
    model,
    "PlatformTop",
    Vector3.new(thickness, radius * 2, radius * 2),
    CFrame.new(0, -thickness / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
    topColor,
    material,
    0,
    true
  )
  top.TopSurface = Enum.SurfaceType.Smooth
  top.BottomSurface = Enum.SurfaceType.Smooth
  cylinder(
    model,
    "FloatingRock",
    Vector3.new(10, radius * 1.6, radius * 1.6),
    CFrame.new(0, -7, 0) * CFrame.Angles(0, 0, math.pi / 2),
    C.Rock,
    Enum.Material.Rock
  )
  cylinder(
    model,
    "RockTip",
    Vector3.new(12, radius * 0.5, radius * 0.5),
    CFrame.new(0, -17, 0) * CFrame.Angles(0, 0, math.pi / 2),
    C.Rock,
    Enum.Material.Rock
  )
  ring(model, radius * 0.9, 0.15, 48, 0.35, accentColor)
  for index = 0, 15 do
    local angle = index * math.pi * 2 / 16
    block(
      model,
      "RailPost",
      Vector3.new(0.35, 2.5, 0.35),
      Vector3.new(math.cos(angle) * radius * 0.88, 1.25, math.sin(angle) * radius * 0.88),
      C.Gold,
      Enum.Material.Metal
    )
  end
  if withSpawn then
    local spawn = Instance.new("SpawnLocation")
    spawn.Name = "StarterSpawn"
    spawn.Size = Vector3.new(6, 1, 6)
    spawn.CFrame = CFrame.new(0, 0.5, 0)
    spawn.Color = C.Gold
    spawn.Material = Enum.Material.Metal
    spawn.Anchored = true
    spawn.CanCollide = true
    spawn.CanQuery = true
    spawn.CanTouch = true
    spawn.Neutral = true
    spawn.Enabled = true
    spawn.Duration = 0
    spawn.Parent = model
    anchor(model, "SpawnAnchor", Vector3.new(0, 2, 0))
  end
  model.PrimaryPart = top
  return model
end

function AssetFactory.createStarterPlatform(radius)
  return createPlatform("StarterPlatform", radius or 100, C.Grass, C.Cyan, Enum.Material.Grass, true)
end

function AssetFactory.createBossPlatform(radius)
  return createPlatform("BossPlatform", radius or 90, C.Purple, C.Magenta, Enum.Material.Metal, false)
end

return AssetFactory

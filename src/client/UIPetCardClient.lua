local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimalVariants = require(Shared.AnimalVariants)
local PortraitMath = require(Shared.PortraitMath)
local UIStyleClient = require(script.Parent.UIStyleClient)
local UIAssetClient = require(script.Parent.UIAssetClient)

local UIPetCardClient = {}
local C = UIStyleClient.Colors
local Theme = UIStyleClient.Theme

local function addCorner(instance, radius)
  local corner = Instance.new("UICorner")
  corner.CornerRadius = if type(radius) == "number" then UDim.new(0, radius) else radius
  corner.Parent = instance
  return corner
end

local function addStroke(instance, color, thickness, transparency)
  local stroke = Instance.new("UIStroke")
  stroke.Color = color
  stroke.Thickness = thickness or 3
  stroke.Transparency = transparency or 0
  stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
  stroke.Parent = instance
  return stroke
end

local function addGradient(instance, top, bottom)
  local gradient = Instance.new("UIGradient")
  gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, top),
    ColorSequenceKeypoint.new(1, bottom),
  })
  gradient.Rotation = 90
  gradient.Parent = instance
  return gradient
end

local function makeLabel(parent, name, text, position, size, textSize, font, color)
  local label = Instance.new("TextLabel")
  label.Name = name
  label.BackgroundTransparency = 1
  label.BorderSizePixel = 0
  label.Position = position
  label.Size = size
  label.Font = font
  label.TextSize = textSize
  label.TextColor3 = color
  label.TextTransparency = 0
  label.TextStrokeColor3 = C.Outline
  label.TextStrokeTransparency = 0.12
  label.TextScaled = true
  label.TextWrapped = false
  label.TextXAlignment = Enum.TextXAlignment.Center
  label.TextYAlignment = Enum.TextYAlignment.Center
  label.Text = text
  label.Parent = parent
  if parent:IsA("GuiObject") then
    label.ZIndex = parent.ZIndex + 2
  end
  local constraint = Instance.new("UITextSizeConstraint")
  constraint.MinTextSize = 9
  constraint.MaxTextSize = textSize
  constraint.Parent = label
  return label
end

local function findTemplate(petId, variant)
  local packs = ReplicatedStorage:FindFirstChild("AssetPacks")
  local templates = packs and packs:FindFirstChild("AnimalTemplates")
  local templateVariant = AnimalVariants.getTemplateVariant(petId, variant)
  local folder = templates and templateVariant and templates:FindFirstChild(templateVariant .. "Animals")
  return folder and folder:FindFirstChild(petId) or nil
end

local function createStaticPortraitMesh(model, definition)
  local sourceMesh = model:FindFirstChild("AnimalMesh", true)
  if not sourceMesh then
    return nil
  end
  local relativeCFrame = model:GetPivot():ToObjectSpace(sourceMesh.CFrame)
  local sourceScale = definition and definition.SourceScale or model:GetScale()
  if type(sourceScale) ~= "number" or sourceScale <= 0 then
    return nil
  end
  local meshId = definition and definition.MeshId or sourceMesh.MeshId
  if type(meshId) ~= "string" or meshId == "" then
    return nil
  end
  local textureId = definition and definition.ColorMap or sourceMesh.TextureID
  if type(textureId) ~= "string" then
    textureId = ""
  end
  local tint = Color3.fromRGB(255, 255, 255)
  if definition and definition.Procedural and type(definition.Tint) == "table" then
    tint = Color3.new(definition.Tint[1], definition.Tint[2], definition.Tint[3])
  end
  local mesh = Instance.new("Part")
  mesh.Name = "AnimalMesh"
  if definition and type(definition.Size) == "table" then
    mesh.Size = Vector3.new(definition.Size[1], definition.Size[2], definition.Size[3])
  else
    mesh.Size = sourceMesh.Size
  end
  mesh.CFrame = relativeCFrame
  mesh.Color = Color3.fromRGB(255, 255, 255)
  mesh.Material = Enum.Material.SmoothPlastic
  mesh.Transparency = 0
  mesh.CastShadow = false
  mesh.Anchored = true
  mesh.CanCollide = false
  mesh.CanQuery = false
  mesh.CanTouch = false
  local specialMesh = Instance.new("SpecialMesh")
  specialMesh.Name = "PortraitSpecialMesh"
  specialMesh.MeshType = Enum.MeshType.FileMesh
  specialMesh.MeshId = meshId
  specialMesh.TextureId = textureId
  specialMesh.Scale = Vector3.new(sourceScale, sourceScale, sourceScale)
  specialMesh.Offset = sourceMesh.PivotOffset.Position
  specialMesh.VertexColor = Vector3.new(tint.R, tint.G, tint.B)
  specialMesh.Parent = mesh
  return mesh, specialMesh
end

local function getViewportAspectRatio(viewport, size)
  local absoluteSize = viewport.AbsoluteSize
  if absoluteSize.X > 0 and absoluteSize.Y > 0 then
    return absoluteSize.X / absoluteSize.Y
  end
  if size.X.Offset > 0 and size.Y.Offset > 0 then
    return size.X.Offset / size.Y.Offset
  end
  local parent = viewport.Parent
  local parentSize = parent and parent.AbsoluteSize or nil
  if parentSize and parentSize.X > 0 and parentSize.Y > 0 then
    local width = size.X.Scale * parentSize.X + size.X.Offset
    local height = size.Y.Scale * parentSize.Y + size.Y.Offset
    if width > 0 and height > 0 then
      return width / height
    end
  end
  return 1
end

local function framePortrait(viewport, model, definition, aspectRatio)
  local mesh, specialMesh = createStaticPortraitMesh(model, definition)
  if not mesh or not specialMesh then
    return false
  end
  local portrait = Instance.new("Model")
  portrait.Name = "PetPortrait"
  mesh.Parent = portrait
  portrait.PrimaryPart = mesh
  portrait.Parent = model.Parent
  model:Destroy()
  local bounds, boundingSize = portrait:GetBoundingBox()
  local portraitSize = { boundingSize.X, boundingSize.Y, boundingSize.Z }
  local focusOffset = PortraitMath.getFaceFocusOffset(portraitSize)
  if not focusOffset then
    return false
  end
  local target = bounds.Position + Vector3.new(focusOffset[1], focusOffset[2], focusOffset[3])
  local cameraDirection = PortraitMath.CameraDirection
  local direction = Vector3.new(cameraDirection[1], cameraDirection[2], cameraDirection[3]).Unit
  local fieldOfView = 32
  local distance = PortraitMath.getCameraDistance(
    portraitSize,
    { direction.X, direction.Y, direction.Z },
    fieldOfView,
    aspectRatio,
    0.82,
    1.5,
    focusOffset
  )
  if not distance then
    return false
  end
  local camera = Instance.new("Camera")
  camera.Name = "PortraitCamera"
  camera.FieldOfView = fieldOfView
  camera.Parent = viewport
  viewport.CurrentCamera = camera
  camera.CFrame = CFrame.lookAt(target + direction * distance, target)
  viewport:SetAttribute("PortraitBounds", boundingSize)
  viewport:SetAttribute("PortraitDistance", distance)
  viewport:SetAttribute("PortraitAspectRatio", aspectRatio)
  viewport:SetAttribute("PortraitMargin", 0.82)
  viewport:SetAttribute("PortraitFocusOffset", Vector3.new(focusOffset[1], focusOffset[2], focusOffset[3]))
  viewport:SetAttribute("PortraitMeshScale", specialMesh.Scale)
  viewport:SetAttribute("PortraitMeshOffset", specialMesh.Offset)
  return true
end

local function buildPetViewport(parent, pet, name, position, size)
  local viewport = parent:FindFirstChild(name)
  if viewport and not viewport:IsA("ViewportFrame") then
    viewport:Destroy()
    viewport = nil
  end
  if viewport then
    viewport:ClearAllChildren()
  else
    viewport = Instance.new("ViewportFrame")
    viewport.Name = name
    viewport.Parent = parent
  end
  viewport.BackgroundColor3 = C.InnerDark
  viewport.BackgroundTransparency = 0.12
  viewport.ImageColor3 = C.Text
  viewport.ImageTransparency = 0
  viewport.BorderSizePixel = 0
  viewport.Position = position
  viewport.Size = size
  viewport.Ambient = Color3.fromRGB(255, 255, 255)
  viewport.LightColor = Color3.fromRGB(255, 255, 255)
  viewport.LightDirection = Vector3.new(-1, -2, -1).Unit
  viewport.ZIndex = parent.ZIndex + 1
  viewport:SetAttribute("PortraitError", nil)
  addCorner(viewport, 10)

  if pet.discovered == false then
    viewport:SetAttribute("PortraitSource", "Undiscovered")
    makeLabel(viewport, "Unknown", "?", UDim2.new(), UDim2.new(1, 0, 1, 0), 38, Enum.Font.FredokaOne, C.Muted)
    return viewport
  end
  local variant = pet.variant or "Base"
  local template = findTemplate(pet.petId, variant)
  if template then
    local worldModel = Instance.new("WorldModel")
    worldModel.Name = "PortraitWorld"
    worldModel.Parent = viewport
    local model = template:Clone()
    model.Name = "PetPortrait"
    model.Parent = worldModel
    local definition = AnimalVariants.get(pet.petId, variant)
    if framePortrait(viewport, model, definition, getViewportAspectRatio(viewport, size)) then
      viewport:SetAttribute("PortraitSource", "AnimalTemplate")
      viewport:SetAttribute("PortraitMaterial", "StaticSpecialMesh")
      return viewport
    end
    worldModel:Destroy()
  end
  viewport:SetAttribute("PortraitSource", "ProceduralFallback")
  UIAssetClient.createIcon(
    viewport,
    "FallbackIcon",
    nil,
    UDim2.new(0.15, 0, 0.08, 0),
    UDim2.new(0.7, 0, 0.84, 0),
    "Pet"
  )
  return viewport
end

function UIPetCardClient.createPetViewport(parent, pet, name, position, size)
  local ok, result = pcall(buildPetViewport, parent, pet, name, position, size)
  if ok and result then
    return result
  end
  local viewport = parent:FindFirstChild(name)
  if viewport and not viewport:IsA("ViewportFrame") then
    viewport:Destroy()
    viewport = nil
  end
  if not viewport then
    viewport = Instance.new("ViewportFrame")
    viewport.Name = name
    viewport.Parent = parent
  end
  viewport:ClearAllChildren()
  viewport.BackgroundColor3 = C.InnerDark
  viewport.BackgroundTransparency = 0.12
  viewport.ImageColor3 = C.Text
  viewport.ImageTransparency = 0
  viewport.BorderSizePixel = 0
  viewport.Position = position
  viewport.Size = size
  viewport.ZIndex = parent.ZIndex + 1
  viewport.Visible = true
  viewport:SetAttribute("PortraitSource", "ProceduralFallback")
  viewport:SetAttribute("PortraitError", if ok then "Portrait unavailable" else tostring(result))
  addCorner(viewport, 10)
  makeLabel(
    viewport,
    "FallbackGlyph",
    "?",
    UDim2.new(0.2, 0, 0.04, 0),
    UDim2.new(0.6, 0, 0.62, 0),
    38,
    Enum.Font.FredokaOne,
    C.Muted
  )
  makeLabel(
    viewport,
    "FallbackName",
    tostring(pet.displayName or pet.petId or "PET"),
    UDim2.new(0.05, 0, 0.68, 0),
    UDim2.new(0.9, 0, 0.24, 0),
    11,
    Enum.Font.GothamBlack,
    C.Text
  )
  return viewport
end

function UIPetCardClient.configureGrid(list, cellSize, padding)
  for _, child in ipairs(list:GetChildren()) do
    if child:IsA("UIListLayout") or child:IsA("UIGridLayout") then
      child:Destroy()
    end
  end
  local layout = Instance.new("UIGridLayout")
  layout.CellSize = UDim2.new(0, cellSize, 0, cellSize)
  layout.CellPadding = UDim2.new(0, padding, 0, padding)
  layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Parent = list
  list.AutomaticCanvasSize = Enum.AutomaticSize.Y
  list.CanvasSize = UDim2.new()
  list.ScrollBarThickness = 6
  return layout
end

function UIPetCardClient.configureList(list, padding)
  for _, child in ipairs(list:GetChildren()) do
    if child:IsA("UIListLayout") or child:IsA("UIGridLayout") then
      child:Destroy()
    end
  end
  local layout = Instance.new("UIListLayout")
  layout.Padding = UDim.new(0, padding)
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Parent = list
  list.AutomaticCanvasSize = Enum.AutomaticSize.Y
  list.CanvasSize = UDim2.new()
  return layout
end

function UIPetCardClient.createCard(parent, pet, options)
  options = options or {}
  local rarity = pet.rarity or "Common"
  local rarityColor = UIStyleClient.getRarityColor(rarity)
  local cardSize = options.cellSize or Theme.Metrics.PetCardSize
  local card = Instance.new("TextButton")
  card.Name = options.name or "Pet_" .. tostring(pet.uid or pet.petId)
  card.Size = UDim2.new(0, cardSize, 0, cardSize)
  card.BackgroundColor3 = rarityColor:Lerp(C.InnerPanel, 0.72)
  card.BackgroundTransparency = 0.05
  card.BorderSizePixel = 0
  card.LayoutOrder = options.layoutOrder or 1
  card.Active = options.active ~= false
  card.Selectable = card.Active
  card.AutoButtonColor = false
  card.Text = ""
  card.Parent = parent
  card.ZIndex = parent.ZIndex + 1
  card:SetAttribute("PetCardRoot", true)
  card:SetAttribute("PetUid", pet.uid)
  card:SetAttribute("PetId", pet.petId)
  card:SetAttribute("PetRarity", rarity)
  addCorner(card, Theme.Radii.Card)
  addStroke(card, if options.selected then C.Gold else rarityColor, if options.selected then 4 else 3)
  addGradient(card, rarityColor:Lerp(C.InnerPanel, 0.72), C.InnerDark)
  local aspect = Instance.new("UIAspectRatioConstraint")
  aspect.AspectRatio = 1
  aspect.Parent = card

  local header = Instance.new("Frame")
  header.Name = "RarityHeader"
  header.Position = UDim2.new(0.04, 0, 0.03, 0)
  header.Size = UDim2.new(0.92, 0, 0.18, 0)
  header.BackgroundColor3 = rarityColor
  header.BorderSizePixel = 0
  header.Parent = card
  header.ZIndex = card.ZIndex + 1
  addCorner(header, 8)
  addStroke(header, C.Text, 2, 0.25)
  addGradient(header, rarityColor, rarityColor:Lerp(C.Outline, 0.45))
  makeLabel(
    header,
    "Rarity",
    string.upper(rarity),
    UDim2.new(0.04, 0, 0, 0),
    UDim2.new(0.92, 0, 1, 0),
    12,
    Enum.Font.GothamBlack,
    C.Text
  )

  UIPetCardClient.createPetViewport(card, pet, "PetViewport", UDim2.new(0.06, 0, 0.2, 0), UDim2.new(0.88, 0, 0.54, 0))
  if pet.variant then
    local variantBadge = Instance.new("TextLabel")
    variantBadge.Name = "VariantBadge"
    variantBadge.Position = UDim2.new(0.06, 0, 0.2, 0)
    variantBadge.Size = UDim2.new(0.42, 0, 0.12, 0)
    variantBadge.BackgroundColor3 = C.InnerDark
    variantBadge.BackgroundTransparency = 0.2
    variantBadge.BorderSizePixel = 0
    variantBadge.Font = Enum.Font.GothamBlack
    variantBadge.TextColor3 = C.Gold
    variantBadge.TextStrokeColor3 = C.Outline
    variantBadge.TextStrokeTransparency = 0.12
    variantBadge.TextScaled = true
    variantBadge.Text = string.upper(tostring(pet.variant))
    variantBadge.Parent = card
    variantBadge.ZIndex = card.ZIndex + 2
    addCorner(variantBadge, 6)
  end
  if pet.trait then
    local traitBadge = Instance.new("TextLabel")
    traitBadge.Name = "TraitBadge"
    traitBadge.Position = UDim2.new(0.08, 0, 0.64, 0)
    traitBadge.Size = UDim2.new(0.84, 0, 0.1, 0)
    traitBadge.BackgroundColor3 = C.InnerDark
    traitBadge.BackgroundTransparency = 0.15
    traitBadge.BorderSizePixel = 0
    traitBadge.Font = Enum.Font.GothamBlack
    traitBadge.TextColor3 = C.Gold
    traitBadge.TextStrokeColor3 = C.Outline
    traitBadge.TextStrokeTransparency = 0.12
    traitBadge.TextScaled = true
    traitBadge.Text = "TRAIT · " .. string.upper(tostring(pet.trait))
    traitBadge.Parent = card
    traitBadge.ZIndex = card.ZIndex + 2
    addCorner(traitBadge, 6)
  end
  local info = Instance.new("Frame")
  info.Name = "InfoBar"
  info.Position = UDim2.new(0, 0, 0.75, 0)
  info.Size = UDim2.new(1, 0, 0.25, 0)
  info.BackgroundColor3 = C.InnerDark
  info.BackgroundTransparency = 0.05
  info.BorderSizePixel = 0
  info.Parent = card
  info.ZIndex = card.ZIndex + 1
  addCorner(info, 8)
  addStroke(info, C.Outline, 2)
  makeLabel(
    info,
    "Name",
    pet.displayName or pet.petId or "???",
    UDim2.new(0.04, 0, 0.04, 0),
    UDim2.new(0.92, 0, 0.46, 0),
    14,
    Enum.Font.FredokaOne,
    C.Text
  )
  local footer = options.footerText
  if not footer then
    footer = string.format("DPS %.1f", tonumber(pet.dps) or 0)
    if pet.variant then
      footer = footer .. " · " .. tostring(pet.variant)
    end
  end
  makeLabel(
    info,
    "Stats",
    footer,
    UDim2.new(0.04, 0, 0.5, 0),
    UDim2.new(0.92, 0, 0.46, 0),
    10,
    Enum.Font.GothamBlack,
    options.footerColor or C.Muted
  )
  if options.equipped then
    local equipped = Instance.new("TextLabel")
    equipped.Name = "EquippedBadge"
    equipped.Position = UDim2.new(0.52, 0, 0.18, 0)
    equipped.Size = UDim2.new(0.44, 0, 0.14, 0)
    equipped.BackgroundColor3 = C.Green
    equipped.BorderSizePixel = 0
    equipped.Font = Enum.Font.GothamBlack
    equipped.TextColor3 = C.Text
    equipped.TextStrokeColor3 = C.Outline
    equipped.TextStrokeTransparency = 0.12
    equipped.TextScaled = true
    equipped.Text = "EQUIPPED"
    equipped.Parent = card
    equipped.ZIndex = card.ZIndex + 2
    addCorner(equipped, 8)
    addStroke(equipped, C.Text, 1.5, 0.25)
  end
  if options.onActivated then
    card.Activated:Connect(function()
      if card.Active then
        options.onActivated()
      end
    end)
  end
  return card
end

return UIPetCardClient

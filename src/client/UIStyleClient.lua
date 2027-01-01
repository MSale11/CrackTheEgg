local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local InterfaceShellMath = require(Shared.InterfaceShellMath)
local UIThemeConfig = require(Shared.UIThemeConfig)
local UIAssetClient = require(script.Parent.UIAssetClient)

local UIStyleClient = {}

local function rgb(value)
  return Color3.fromRGB(value[1], value[2], value[3])
end

local C = {
  Background = rgb(UIThemeConfig.Colors.InnerDark),
  Panel = rgb(UIThemeConfig.Colors.DarkWindowBottom),
  PanelLight = rgb(UIThemeConfig.Colors.InnerPanel),
  WindowTop = rgb(UIThemeConfig.Colors.DarkWindowTop),
  WindowBottom = rgb(UIThemeConfig.Colors.DarkWindowBottom),
  InnerPanel = rgb(UIThemeConfig.Colors.InnerPanel),
  InnerDark = rgb(UIThemeConfig.Colors.InnerDark),
  Cyan = rgb(UIThemeConfig.Colors.PrimaryBlueTop),
  Purple = rgb(UIThemeConfig.Colors.ActionPurpleTop),
  Gold = rgb(UIThemeConfig.Colors.GoldText),
  Green = rgb(UIThemeConfig.Colors.ActionGreenTop),
  Red = rgb(UIThemeConfig.Colors.ActionRedTop),
  Text = rgb(UIThemeConfig.Colors.White),
  Muted = rgb(UIThemeConfig.Colors.IceBlue),
  Outline = rgb(UIThemeConfig.Colors.Navy),
  SteelBlue = rgb(UIThemeConfig.Colors.SteelBlue),
  Mint = rgb(UIThemeConfig.Colors.Mint),
  BossHP = rgb(UIThemeConfig.Colors.BossHP),
  BossHPBottom = rgb(UIThemeConfig.Colors.BossHPBottom),
  LockedGrey = rgb(UIThemeConfig.Colors.LockedGreyBottom),
}

local GradientColors = {}
for role in pairs(UIThemeConfig.Gradients) do
  local top, bottom = UIThemeConfig.getGradient(role)
  GradientColors[role] = { rgb(top), rgb(bottom) }
end

local styledButtons = setmetatable({}, { __mode = "k" })
local buttonBackgrounds = setmetatable({}, { __mode = "k" })
local styledFrames = setmetatable({}, { __mode = "k" })
local frameBackgrounds = setmetatable({}, { __mode = "k" })
local fittedPanels = setmetatable({}, { __mode = "k" })
local buttonLabelSync = setmetatable({}, { __mode = "k" })

local function isFocused(instance)
  return GuiService.SelectedObject == instance
end

local function isStyleHelper(instance)
  return string.match(instance.Name, "^Reference") ~= nil
end

local function isPetCardContent(instance)
  local current = instance
  while current do
    if current:GetAttribute("PetCardRoot") == true then
      return true
    end
    current = current.Parent
  end
  return false
end

local function isDynamicStyleInstance(instance)
  local name = instance.Name
  return name == "FusionDropZone"
    or name == "DropStroke"
    or name == "ResultPreview"
    or name == "ConfirmRebirth"
    or name == "FusionDragGhost"
    or name == "AutoFillFusion"
    or name == "FusePets"
    or name == "ItemAction"
    or name == "RecycleAction"
    or name == "LayerPill"
    or name == "VolumeTrack"
    or name == "VolumeKnob"
    or name == "ResetPane"
    or name == "KeepPane"
    or string.match(name, "^Tab_") ~= nil
    or string.match(name, "^PreviewSlot_") ~= nil
    or string.match(name, "^Buy_") ~= nil
    or string.match(name, "^Claim_") ~= nil
    or string.match(name, "^Unlock_") ~= nil
    or string.match(name, "^Pet_") ~= nil
    or string.match(name, "^Upgrade_") ~= nil
    or string.match(name, "^Offer_") ~= nil
    or string.match(name, "^PetSlot_") ~= nil
    or string.match(name, "^Milestone_") ~= nil
    or string.match(name, "^Quest_") ~= nil
end

local function darken(color, amount)
  local factor = 1 - (amount or 0.45)
  return Color3.fromRGB(
    math.floor(color.R * 255 * factor + 0.5),
    math.floor(color.G * 255 * factor + 0.5),
    math.floor(color.B * 255 * factor + 0.5)
  )
end

local function ensureCorner(instance, radius)
  local corner = instance:FindFirstChildOfClass("UICorner")
  if not corner then
    corner = Instance.new("UICorner")
    corner.Parent = instance
  end
  corner.CornerRadius = if type(radius) == "number" then UDim.new(0, radius) else radius
  return corner
end

local function ensureOuterStroke(instance)
  local stroke = instance:FindFirstChild("ReferenceOuterStroke")
  if stroke then
    return stroke
  end
  for _, child in ipairs(instance:GetChildren()) do
    if
      child:IsA("UIStroke")
      and child.Name ~= "ReferenceGlossStroke"
      and child.Name ~= "ReferenceTextStroke"
      and child.Name ~= "SelectionFocusStroke"
    then
      stroke = child
      break
    end
  end
  if not stroke then
    stroke = Instance.new("UIStroke")
    stroke.Parent = instance
  end
  stroke.Name = "ReferenceOuterStroke"
  stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
  return stroke
end

local function ensureGlossStroke(instance)
  local stroke = instance:FindFirstChild("ReferenceGlossStroke")
  if not stroke then
    stroke = Instance.new("UIStroke")
    stroke.Name = "ReferenceGlossStroke"
    stroke.Parent = instance
  end
  stroke.Color = C.Text
  stroke.Thickness = UIThemeConfig.Metrics.GlossStroke
  stroke.Transparency = UIThemeConfig.Metrics.GlossTransparency
  stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
  stroke.Enabled = true
  return stroke
end

local function ensureTextStroke(instance, title, button)
  local stroke = instance:FindFirstChild("ReferenceTextStroke")
  if not stroke then
    stroke = Instance.new("UIStroke")
    stroke.Name = "ReferenceTextStroke"
    stroke.Parent = instance
  end
  stroke.Color = rgb(UIThemeConfig.Colors.TextOutline)
  stroke.Thickness = if title then 2 elseif button then 1.25 else 1.5
  stroke.Transparency = if button then 0.15 else 0
  stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
  stroke.Enabled = not button
  return stroke
end

local function ensureBevel(instance, radius)
  local bevel = instance:FindFirstChild("ReferenceBottomBevel")
  if not bevel then
    bevel = Instance.new("Frame")
    bevel.Name = "ReferenceBottomBevel"
    bevel.BorderSizePixel = 0
    bevel.Active = false
    bevel.Parent = instance
  end
  bevel.Position = UDim2.new(0, 0, 0, UIThemeConfig.Metrics.BottomBevelOffset)
  bevel.Size = UDim2.new(1, 0, 1, 0)
  bevel.ZIndex = instance.ZIndex - 1
  ensureCorner(bevel, radius)
  return bevel
end

local function hasContent(instance)
  for _, child in ipairs(instance:GetChildren()) do
    if child:IsA("GuiObject") and not isStyleHelper(child) then
      return true
    end
  end
  return false
end

local function ensureHighlight(instance)
  local metrics = UIThemeConfig.Metrics
  local highlight = instance:FindFirstChild("ReferenceTopHighlight")
  if not highlight then
    highlight = Instance.new("Frame")
    highlight.Name = "ReferenceTopHighlight"
    highlight.BorderSizePixel = 0
    highlight.Active = false
    highlight.Parent = instance
  end
  highlight.BackgroundColor3 = C.Text
  highlight.BackgroundTransparency = metrics.HighlightTransparency
  highlight.Visible = not instance:IsA("TextButton") and not hasContent(instance)
  highlight.Position = UDim2.new((1 - metrics.HighlightWidthScale) / 2, 0, 0.04, 0)
  highlight.Size = UDim2.new(metrics.HighlightWidthScale, 0, metrics.HighlightHeightScale, 0)
  highlight.ZIndex = instance.ZIndex + 1
  ensureCorner(highlight, 8)
  return highlight
end

local function applyGloss(instance, radius, window)
  local stroke = ensureOuterStroke(instance)
  stroke.Thickness = if window then UIThemeConfig.Metrics.WindowStroke else UIThemeConfig.Metrics.OuterStroke
  stroke.Transparency = 0
  stroke.Enabled = true
  if not isFocused(instance) and not isDynamicStyleInstance(instance) then
    stroke.Color = if window then C.SteelBlue else C.Outline
  end
  ensureGlossStroke(instance)
  local bevel = ensureBevel(instance, radius)
  bevel.BackgroundColor3 = if window then rgb(UIThemeConfig.Colors.WindowBevel) else darken(instance.BackgroundColor3)
  ensureHighlight(instance)
end

local function setGradient(instance, top, bottom, normalizeColors)
  local gradient = instance:FindFirstChildOfClass("UIGradient")
  if gradient and not normalizeColors then
    return gradient
  end
  if not gradient then
    gradient = Instance.new("UIGradient")
    gradient.Parent = instance
  end
  gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, top),
    ColorSequenceKeypoint.new(1, bottom),
  })
  gradient.Rotation = 90
  return gradient
end

local function gradientForBackground(color, preferredRole)
  local preferred = GradientColors[preferredRole]
  if preferred and (color == preferred[1] or color == preferred[2]) then
    return preferred[1], preferred[2], preferredRole
  end
  for role, colors in pairs(GradientColors) do
    if color == colors[1] or color == colors[2] then
      return colors[1], colors[2], role
    end
  end
  return color, darken(color), preferredRole
end

local function roleForButton(button)
  local attributeRole = button:GetAttribute("UIThemeRole")
  if attributeRole and GradientColors[attributeRole] then
    return attributeRole
  end
  local name = button.Name
  if string.match(name, "Close") or string.match(name, "Recycle") or string.match(name, "Reset") then
    return "ActionRed"
  elseif string.match(name, "Rebirth") or string.match(name, "Fuse") or string.match(name, "Fusion") then
    return "ActionGold"
  elseif string.match(name, "AutoEquip") or string.match(name, "InventoryToggle") or string.match(name, "Gem") then
    return "ActionPurple"
  elseif string.match(name, "Buy") or string.match(name, "Claim") or string.match(name, "Unlock") then
    return "ActionGreen"
  elseif string.match(name, "Fire") then
    return "ActionRed"
  end
  return "PrimaryBlue"
end

local function styleText(instance, button)
  if not instance:IsA("TextLabel") and not instance:IsA("TextButton") then
    return
  end
  local title = instance.Name == "Title" or instance.Name == "Header" or string.match(instance.Name, "^Section") ~= nil
  local tab = string.match(instance.Name, "^Tab_") ~= nil
  local claim = string.match(instance.Name, "^Claim_") ~= nil
  if button or title then
    instance.Font = Enum.Font.FredokaOne
  elseif
    instance.Name == "Value"
    or instance.Name == "Stats"
    or instance.Name == "Progress"
    or instance.Name == "Cost"
  then
    instance.Font = Enum.Font.GothamBlack
  end
  instance.TextStrokeColor3 = rgb(UIThemeConfig.Colors.TextOutline)
  if button then
    instance.TextColor3 = C.Text
    instance.TextTransparency = 0
    instance.TextStrokeTransparency = 0.1
  else
    instance.TextStrokeTransparency = 1
  end
  if tab or claim then
    instance.TextColor3 = C.Text
    instance.TextScaled = true
    instance.TextWrapped = false
    if not button then
      instance.TextStrokeTransparency = 1
    end
  elseif not button and instance.TextColor3 == Color3.new(0, 0, 0) then
    instance.TextColor3 = C.Text
  end
  ensureTextStroke(instance, title, button)
  if tab or claim then
    local constraint = instance:FindFirstChildOfClass("UITextSizeConstraint")
    if not constraint then
      constraint = Instance.new("UITextSizeConstraint")
      constraint.Parent = instance
    end
    constraint.MinTextSize = if tab then 11 else 10
    constraint.MaxTextSize = if tab then 18 else 14
  end
  if instance:IsA("TextLabel") and instance.Parent and instance.Parent:IsA("GuiObject") then
    local extraZIndex = if tab or claim then 4 else 2
    instance.ZIndex = math.max(instance.ZIndex, instance.Parent.ZIndex + extraZIndex)
  end
end

local function hasCustomButtonContent(button)
  for _, child in ipairs(button:GetChildren()) do
    if child:IsA("GuiObject") and not isStyleHelper(child) then
      return true
    end
  end
  return false
end

local function clearNativeButtonText(button)
  buttonLabelSync[button] = true
  button.Text = ""
  buttonLabelSync[button] = nil
end

local function ensureExternalButtonLabel(button)
  local existing = button:FindFirstChild("ReferenceButtonLabel")
  if string.match(button.Name, "Close") or hasCustomButtonContent(button) then
    if existing then
      existing.Visible = false
    end
    return nil
  end
  local label = existing
  if not label then
    label = Instance.new("TextLabel")
    label.Name = "ReferenceButtonLabel"
    label.BackgroundTransparency = 1
    label.BorderSizePixel = 0
    label.Position = UDim2.new()
    label.Size = UDim2.new(1, 0, 1, 0)
    label.Active = false
    label.Text = ""
    label.Visible = false
    label.Parent = button
  end
  if button.Text ~= "" then
    label.Text = button.Text
    label.Visible = true
    clearNativeButtonText(button)
  end
  if not button:GetAttribute("ReferenceButtonLabelConnected") then
    button:SetAttribute("ReferenceButtonLabelConnected", true)
    button:GetPropertyChangedSignal("Text"):Connect(function()
      if buttonLabelSync[button] then
        return
      end
      local text = button.Text
      if text == "" then
        label.Visible = false
        return
      end
      label.Text = text
      label.Visible = true
      clearNativeButtonText(button)
    end)
  end
  return label
end

local function applyButtonTextContrast(button)
  local tab = string.match(button.Name, "^Tab_") ~= nil
  if tab then
    button.ZIndex = math.max(button.ZIndex, 4)
  end
  button.TextColor3 = C.Text
  button.TextTransparency = 0
  button.TextStrokeColor3 = C.Outline
  button.TextStrokeTransparency = 1
  local textStroke = button:FindFirstChild("ReferenceTextStroke")
  if textStroke then
    textStroke.Enabled = false
  end
  local label = ensureExternalButtonLabel(button)
  if label then
    label.Font = Enum.Font.GothamBlack
    label.TextScaled = button.TextScaled
    label.TextSize = button.TextSize
    label.TextWrapped = button.TextWrapped
    label.TextXAlignment = button.TextXAlignment
    label.TextYAlignment = button.TextYAlignment
    label.RichText = button.RichText
    label.TextColor3 = C.Text
    label.TextTransparency = 0
    label.TextStrokeColor3 = C.Outline
    label.TextStrokeTransparency = 1
    label.ZIndex = button.ZIndex + 2
    local constraint = label:FindFirstChildOfClass("UITextSizeConstraint")
    if not constraint then
      constraint = Instance.new("UITextSizeConstraint")
      constraint.Parent = label
    end
    local nativeConstraint = button:FindFirstChildOfClass("UITextSizeConstraint")
    if nativeConstraint then
      constraint.MinTextSize = nativeConstraint.MinTextSize
      constraint.MaxTextSize = nativeConstraint.MaxTextSize
    else
      constraint.MinTextSize = if tab then 11 else 10
      constraint.MaxTextSize = if tab then 18 else 14
    end
  end
end

local function styleButton(button, normalizeColors)
  if string.match(button.Name, "^Tab_") ~= nil then
    button.ZIndex = math.max(button.ZIndex, 4)
  end
  UIAssetClient.styleCloseButton(button)
  ensureCorner(button, UIThemeConfig.Radii.Button)
  button.BorderSizePixel = 0
  applyGloss(button, UIThemeConfig.Radii.Button, false)
  styleText(button, true)
  local dynamic = isDynamicStyleInstance(button)
  if normalizeColors and not styledButtons[button] and not dynamic then
    local role = roleForButton(button)
    local colors = GradientColors[role]
    button:SetAttribute("UIThemeRole", role)
    button.BackgroundColor3 = colors[1]
    button.BackgroundTransparency = 0
    setGradient(button, colors[1], colors[2], true)
  else
    local current = button.BackgroundColor3
    local top, bottom, matchedRole = gradientForBackground(current, roleForButton(button))
    local matched = matchedRole and GradientColors[matchedRole] or nil
    if matchedRole and matched and (current == matched[1] or current == matched[2]) then
      button:SetAttribute("UIThemeRole", matchedRole)
    end
    setGradient(button, top, bottom, buttonBackgrounds[button] ~= current)
  end
  buttonBackgrounds[button] = button.BackgroundColor3
  local bevel = button:FindFirstChild("ReferenceBottomBevel")
  if bevel then
    bevel.BackgroundColor3 = darken(button.BackgroundColor3)
    if button.BackgroundColor3 == GradientColors.ActionGreen[1] then
      bevel.BackgroundColor3 = rgb(UIThemeConfig.Colors.ActionGreenBevel)
    end
  end
  applyButtonTextContrast(button)
  styledButtons[button] = true
end

local function styleFrame(frame, normalizeColors)
  if frame.Name == "AccentHeader" or isStyleHelper(frame) or not frame:FindFirstChildOfClass("UIStroke") then
    return
  end
  ensureCorner(frame, UIThemeConfig.Radii.Card)
  frame.BorderSizePixel = 0
  applyGloss(frame, UIThemeConfig.Radii.Card, false)
  local dynamic = isDynamicStyleInstance(frame)
  if normalizeColors and not styledFrames[frame] and not dynamic then
    frame.BackgroundColor3 = C.InnerPanel
    frame.BackgroundTransparency = 0.15
    setGradient(frame, C.InnerPanel, C.InnerDark, true)
  else
    local current = frame.BackgroundColor3
    local previous = frameBackgrounds[frame]
    local gradient = frame:FindFirstChildOfClass("UIGradient")
    if dynamic and ((previous ~= nil and previous ~= current) or not gradient) then
      local top, bottom = gradientForBackground(current, nil)
      setGradient(frame, top, bottom, true)
    end
    local bevel = frame:FindFirstChild("ReferenceBottomBevel")
    if bevel then
      bevel.BackgroundColor3 = darken(current)
    end
  end
  frameBackgrounds[frame] = frame.BackgroundColor3
  styledFrames[frame] = true
end

local function styleScrollingFrame(frame, normalizeColors)
  ensureCorner(frame, UIThemeConfig.Radii.Card)
  frame.BorderSizePixel = 0
  if normalizeColors then
    frame.BackgroundColor3 = C.InnerDark
    frame.BackgroundTransparency = 0.15
  end
  local stroke = ensureOuterStroke(frame)
  stroke.Color = C.Outline
  stroke.Thickness = 2
  stroke.Transparency = 0.15
end

function UIStyleClient.styleLabel(label)
  styleText(label, false)
end

function UIStyleClient.styleButton(button, accent)
  styleButton(button, false)
  if accent and not isFocused(button) then
    button.BackgroundColor3 = accent
    setGradient(button, accent, darken(accent), true)
  end
end

function UIStyleClient.applyGradient(instance, role, normalizeColors)
  local colors = GradientColors[role] or GradientColors.PrimaryBlue
  instance.BackgroundColor3 = colors[1]
  return setGradient(instance, colors[1], colors[2], normalizeColors ~= false)
end

function UIStyleClient.stylePill(instance, role)
  local radius = UDim.new(UIThemeConfig.Radii.PillScale, 0)
  ensureCorner(instance, radius)
  instance.BorderSizePixel = 0
  applyGloss(instance, radius, false)
  UIStyleClient.applyGradient(instance, role or "PrimaryBlue", true)
  local bevel = instance:FindFirstChild("ReferenceBottomBevel")
  if bevel then
    bevel.BackgroundColor3 = darken(instance.BackgroundColor3)
  end
end

local function headerIconForPanel(panel, title)
  local name = panel.Name .. " " .. (title and title.Text or "")
  if string.match(name, "Inventory") or string.match(name, "PET BAG") then
    return "Backpack"
  elseif string.match(name, "PetIndex") or string.match(name, "PET INDEX") then
    return "Collection"
  elseif string.match(name, "Recycle") then
    return "Recycle"
  elseif string.match(name, "Rebirth") then
    return "Rebirth"
  elseif string.match(name, "Fusion") or string.match(name, "PetItem") then
    return "Fusion"
  elseif string.match(name, "Marketplace") or string.match(name, "SHOP") then
    return "Shop"
  elseif string.match(name, "Quest") then
    return "Quests"
  elseif string.match(name, "Settings") or string.match(name, "OPTIONS") then
    return "Options"
  end
  return nil
end

local function styleFloatingHeader(panel)
  local title = panel:FindFirstChild("Title")
  local closeButton = panel:FindFirstChild("Close")
  if not title and not closeButton then
    return
  end
  local header = panel:FindFirstChild("ReferenceFloatingHeader")
  if not header then
    header = Instance.new("Frame")
    header.Name = "ReferenceFloatingHeader"
    header.BorderSizePixel = 0
    header.Active = false
    header.Parent = panel
  end
  header.AnchorPoint = Vector2.new(0.5, 0)
  header.Position = UDim2.new(0.5, 0, 0, UIThemeConfig.Metrics.FloatingHeaderOffset)
  header.Size = UDim2.new(0.78, 0, 0, UIThemeConfig.Metrics.FloatingHeaderHeight)
  header.ZIndex = panel.ZIndex + 3
  ensureCorner(header, UIThemeConfig.Radii.Window)
  applyGloss(header, UIThemeConfig.Radii.Window, false)
  UIStyleClient.applyGradient(header, "PrimaryBlue", true)
  local headerStroke = header:FindFirstChild("ReferenceOuterStroke")
  if headerStroke then
    headerStroke.Color = C.Outline
  end
  local bevel = header:FindFirstChild("ReferenceBottomBevel")
  if bevel then
    bevel.BackgroundColor3 = rgb(UIThemeConfig.Colors.PrimaryBlueBottom):Lerp(C.Outline, 0.45)
  end

  local iconName = headerIconForPanel(panel, title)
  if title then
    title.Parent = header
    title.Position = UDim2.new(if iconName then 0.14 else 0.04, 0, 0, 0)
    title.Size = UDim2.new(if iconName then 0.82 else 0.92, 0, 1, 0)
    title.Font = Enum.Font.FredokaOne
    title.TextColor3 = C.Text
    title.TextScaled = true
    title.TextWrapped = false
    title.TextXAlignment = Enum.TextXAlignment.Center
    title.TextYAlignment = Enum.TextYAlignment.Center
    title.ZIndex = header.ZIndex + 2
    styleText(title, false)
    local constraint = title:FindFirstChildOfClass("UITextSizeConstraint")
    if not constraint then
      constraint = Instance.new("UITextSizeConstraint")
      constraint.Parent = title
    end
    constraint.MinTextSize = 12
    constraint.MaxTextSize = 28
  end
  if iconName then
    local icon = UIAssetClient.createIcon(
      header,
      "HeaderIcon",
      nil,
      UDim2.new(0.03, 0, 0.12, 0),
      UDim2.new(0.1, 0, 0.76, 0),
      iconName
    )
    icon.ZIndex = header.ZIndex + 2
  end
  if closeButton then
    closeButton.Parent = panel
    closeButton.AnchorPoint = Vector2.new(1, 0)
    closeButton.Position = UDim2.new(1, -8, 0, InterfaceShellMath.PanelViewport.CloseButtonInset)
    closeButton.Size = UDim2.new(0, UIThemeConfig.Metrics.CloseButtonSize, 0, UIThemeConfig.Metrics.CloseButtonSize)
    closeButton.ZIndex = panel.ZIndex + 4
    closeButton.Text = ""
    ensureCorner(closeButton, UDim.new(0.5, 0))
    applyGloss(closeButton, UDim.new(0.5, 0), false)
    UIStyleClient.applyGradient(closeButton, "ActionRed", true)
    local closeStroke = closeButton:FindFirstChild("ReferenceOuterStroke")
    if closeStroke then
      closeStroke.Color = C.Text
      closeStroke.Thickness = 2.5
    end
    UIAssetClient.styleCloseButton(closeButton)
  end
end

function UIStyleClient.stylePanel(panel, accent, includeHeader)
  panel.BackgroundColor3 = C.Panel
  panel.BackgroundTransparency = 0.02
  panel.BorderSizePixel = 0
  ensureCorner(panel, UIThemeConfig.Radii.Window)
  applyGloss(panel, UIThemeConfig.Radii.Window, true)
  setGradient(panel, C.WindowTop, C.WindowBottom, true)
  local accentHeader = panel:FindFirstChild("AccentHeader")
  if accentHeader then
    accentHeader.BackgroundColor3 = accent or C.Cyan
    accentHeader.Visible = false
  end
  if includeHeader ~= false then
    styleFloatingHeader(panel)
  end
end

function UIStyleClient.styleTree(root, normalizeColors)
  if not root then
    return
  end
  for _, descendant in ipairs(root:GetDescendants()) do
    if
      not isStyleHelper(descendant)
      and not isPetCardContent(descendant)
      and descendant.Name ~= "AccentHeader"
      and descendant.Name ~= "SelectionFocusStroke"
    then
      if descendant:IsA("TextButton") then
        styleButton(descendant, normalizeColors == true)
      elseif descendant:IsA("TextLabel") then
        styleText(descendant, false)
      elseif descendant:IsA("ScrollingFrame") then
        styleScrollingFrame(descendant, normalizeColors == true)
      elseif descendant:IsA("Frame") then
        styleFrame(descendant, normalizeColors == true)
      end
    end
  end
end

function UIStyleClient.refreshTextContrast(root)
  if not root then
    return
  end
  if root:IsA("TextButton") and not isPetCardContent(root) then
    styleText(root, true)
    applyButtonTextContrast(root)
  end
  for _, descendant in ipairs(root:GetDescendants()) do
    if descendant:IsA("TextButton") and not isPetCardContent(descendant) then
      styleText(descendant, true)
      applyButtonTextContrast(descendant)
    end
  end
end

function UIStyleClient.fitPanelToViewport(panel, maxWidth, maxHeight, widthScale, heightScale)
  if not panel then
    return
  end
  local layout = fittedPanels[panel] or { connected = false }
  layout.maxWidth = maxWidth
  layout.maxHeight = maxHeight
  layout.widthScale = widthScale
  layout.heightScale = heightScale
  fittedPanels[panel] = layout
  local function fit()
    local current = fittedPanels[panel]
    if not current or not panel.Parent then
      return
    end
    local camera = workspace.CurrentCamera
    local cameraViewport = camera and camera.ViewportSize or nil
    local screen = panel:FindFirstAncestorOfClass("ScreenGui")
    local guiViewport = screen and screen.AbsoluteSize or nil
    local screenPosition = screen and screen.AbsolutePosition or Vector2.new(0, 0)
    local viewportWidth = InterfaceShellMath.getVisibleViewportDimension(
      cameraViewport and cameraViewport.X or nil,
      guiViewport and guiViewport.X or nil
    )
    local viewportHeight = InterfaceShellMath.getVisibleViewportDimension(
      cameraViewport and cameraViewport.Y or nil,
      guiViewport and guiViewport.Y or nil
    )
    local width, height = InterfaceShellMath.getPanelSize(
      viewportWidth,
      viewportHeight,
      current.maxWidth,
      current.maxHeight,
      current.widthScale,
      current.heightScale
    )
    local anchorPoint = Vector2.new(0.5, 0.5)
    local size = UDim2.new(0, width, 0, height)
    local offsetX, offsetY = InterfaceShellMath.getPanelCenterOffset(
      viewportWidth,
      viewportHeight,
      screenPosition.X,
      screenPosition.Y
    )
    local position = UDim2.new(0, offsetX, 0, offsetY)
    if panel.AnchorPoint ~= anchorPoint then
      panel.AnchorPoint = anchorPoint
    end
    if panel.Size ~= size then
      panel.Size = size
    end
    if panel.Position ~= position then
      panel.Position = position
    end
  end
  fit()
  task.defer(fit)
  if layout.connected then
    return
  end
  layout.connected = true
  panel:GetPropertyChangedSignal("Visible"):Connect(function()
    local current = fittedPanels[panel]
    if not current then
      return
    end
    if current.renderConnection then
      current.renderConnection:Disconnect()
      current.renderConnection = nil
    end
    if panel.Visible then
      fit()
      current.renderConnection = RunService.RenderStepped:Connect(fit)
    end
  end)
  panel.Destroying:Connect(function()
    local current = fittedPanels[panel]
    if current and current.renderConnection then
      current.renderConnection:Disconnect()
      current.renderConnection = nil
    end
  end)
  local camera = workspace.CurrentCamera
  if camera then
    camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
  end
  local screen = panel:FindFirstAncestorOfClass("ScreenGui")
  if screen then
    screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    screen:GetPropertyChangedSignal("AbsolutePosition"):Connect(fit)
  end
  if panel.Visible and not layout.renderConnection then
    layout.renderConnection = RunService.RenderStepped:Connect(fit)
  end
end

function UIStyleClient.styleScreen(root, panel, accent)
  UIStyleClient.styleTree(root, true)
  if panel then
    UIStyleClient.stylePanel(panel, accent, true)
  end
end

function UIStyleClient.styleRenderedTree(root)
  UIStyleClient.styleTree(root, false)
  UIStyleClient.refreshTextContrast(root)
end

function UIStyleClient.getRarityColor(rarity)
  return rgb(UIThemeConfig.getRarityColor(rarity))
end

UIStyleClient.Colors = C
UIStyleClient.Gradients = GradientColors
UIStyleClient.Theme = UIThemeConfig

return UIStyleClient

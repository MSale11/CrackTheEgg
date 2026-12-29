local GuiService = game:GetService("GuiService")

local UIAssetClient = require(script.Parent.UIAssetClient)

local UIStyleClient = {}

local C = {
  Background = Color3.fromRGB(12, 10, 28),
  Panel = Color3.fromRGB(31, 27, 68),
  PanelLight = Color3.fromRGB(68, 52, 120),
  Cyan = Color3.fromRGB(45, 200, 255),
  Purple = Color3.fromRGB(173, 93, 255),
  Gold = Color3.fromRGB(255, 205, 74),
  Green = Color3.fromRGB(74, 222, 128),
  Red = Color3.fromRGB(255, 91, 97),
  Text = Color3.fromRGB(255, 255, 255),
  Muted = Color3.fromRGB(203, 213, 225),
  Outline = Color3.fromRGB(17, 17, 27),
}

local styledButtons = setmetatable({}, { __mode = "k" })
local styledFrames = setmetatable({}, { __mode = "k" })

local function isFocused(instance)
  return GuiService.SelectedObject == instance
end

local function isDynamicStyleInstance(instance)
  local name = instance.Name
  return name == "FusionDropZone"
    or name == "DropStroke"
    or name == "ResultPreview"
    or name == "ConfirmRebirth"
    or name == "FusionDragGhost"
    or name == "AutoFillFusion"
    or string.match(name, "^Tab_") ~= nil
    or string.match(name, "^PreviewSlot_") ~= nil
end

local function ensureCorner(instance, radius)
  local corner = instance:FindFirstChildOfClass("UICorner")
  if not corner then
    corner = Instance.new("UICorner")
    corner.Parent = instance
  end
  corner.CornerRadius = UDim.new(0, radius)
  return corner
end

local function ensureStroke(instance)
  local stroke = instance:FindFirstChildOfClass("UIStroke")
  if not stroke then
    stroke = Instance.new("UIStroke")
    stroke.Parent = instance
  end
  return stroke
end

local function styleStroke(instance, normalizeColors)
  if isFocused(instance) then
    return
  end
  local stroke = ensureStroke(instance)
  if stroke.Name == "SelectionFocusStroke" then
    return
  end
  stroke.Thickness = 3
  stroke.Transparency = 0
  stroke.Enabled = true
  if normalizeColors and not isDynamicStyleInstance(instance) then
    stroke.Color = C.Outline
  end
end

local function styleGradient(instance, first, second, normalizeColors)
  if not normalizeColors then
    return
  end
  local gradient = instance:FindFirstChildOfClass("UIGradient")
  if not gradient then
    gradient = Instance.new("UIGradient")
    gradient.Parent = instance
  end
  gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, first),
    ColorSequenceKeypoint.new(1, second),
  })
  gradient.Rotation = 90
end

local function styleText(instance, button)
  if instance:IsA("TextLabel") or instance:IsA("TextButton") then
    instance.TextStrokeColor3 = C.Background
    instance.TextStrokeTransparency = if button then 0.10 else 0.20
    if instance.TextColor3 == Color3.new(0, 0, 0) then
      instance.TextColor3 = C.Text
    end
  end
end

local function accentForButton(button)
  local name = button.Name
  if string.match(name, "Close") then
    return C.PanelLight
  elseif string.match(name, "Unlock") or string.match(name, "Rebirth") then
    return C.Gold
  elseif string.match(name, "Fuse") or string.match(name, "Fusion") then
    return C.Purple
  elseif string.match(name, "Fire") then
    return C.Red
  elseif string.match(name, "AutoEquip") or string.match(name, "InventoryToggle") then
    return C.Purple
  elseif string.match(name, "Submit") then
    return C.Gold
  end
  return C.Cyan
end

local function styleButton(button, normalizeColors)
  UIAssetClient.styleCloseButton(button)
  ensureCorner(button, 10)
  button.BorderSizePixel = 0
  styleText(button, true)
  styleStroke(button, normalizeColors)
  if normalizeColors and not styledButtons[button] and not isDynamicStyleInstance(button) then
    local accent = accentForButton(button)
    button.BackgroundColor3 = accent
    button.BackgroundTransparency = 0.02
    styleGradient(button, accent, accent:Lerp(C.Panel, 0.45), true)
  end
  styledButtons[button] = true
end

local function styleFrame(frame, normalizeColors)
  if frame.Name == "AccentHeader" or not frame:FindFirstChildOfClass("UIStroke") then
    return
  end
  ensureCorner(frame, 12)
  frame.BorderSizePixel = 0
  styleStroke(frame, normalizeColors)
  if normalizeColors and not styledFrames[frame] and not isDynamicStyleInstance(frame) then
    frame.BackgroundColor3 = C.Panel
    frame.BackgroundTransparency = 0.02
    styleGradient(frame, C.PanelLight, C.Panel, true)
  end
  styledFrames[frame] = true
end

local function styleScrollingFrame(frame, normalizeColors)
  ensureCorner(frame, 12)
  frame.BorderSizePixel = 0
  if normalizeColors then
    frame.BackgroundColor3 = C.Background
    frame.BackgroundTransparency = 0.25
  end
end

function UIStyleClient.styleLabel(label)
  styleText(label, false)
end

function UIStyleClient.styleButton(button, accent)
  styleButton(button, false)
  if accent and not isFocused(button) then
    button.BackgroundColor3 = accent
    styleGradient(button, accent, accent:Lerp(C.Panel, 0.45), true)
  end
end

function UIStyleClient.stylePanel(panel, accent, includeHeader)
  panel.BackgroundColor3 = C.Panel
  panel.BackgroundTransparency = 0.02
  panel.BorderSizePixel = 0
  ensureCorner(panel, 12)
  styleStroke(panel, true)
  styleGradient(panel, C.PanelLight, C.Panel, true)
  if includeHeader ~= false then
    local header = panel:FindFirstChild("AccentHeader")
    if not header then
      header = Instance.new("Frame")
      header.Name = "AccentHeader"
      header.BackgroundTransparency = 0
      header.BorderSizePixel = 0
      header.Size = UDim2.new(1, 0, 0, 5)
      header.Parent = panel
      ensureCorner(header, 3)
    end
    header.BackgroundColor3 = accent or C.Cyan
  end
end

function UIStyleClient.styleTree(root, normalizeColors)
  if not root then
    return
  end
  for _, descendant in ipairs(root:GetDescendants()) do
    if descendant.Name ~= "AccentHeader" and descendant.Name ~= "SelectionFocusStroke" then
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

function UIStyleClient.styleScreen(root, panel, accent)
  UIStyleClient.styleTree(root, true)
  if panel then
    UIStyleClient.stylePanel(panel, accent, true)
  end
end

function UIStyleClient.styleRenderedTree(root)
  UIStyleClient.styleTree(root, false)
end

UIStyleClient.Colors = C

return UIStyleClient

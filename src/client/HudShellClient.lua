local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local InterfaceShellMath = require(Shared.InterfaceShellMath)
local QuestClient = require(script.Parent.QuestClient)
local UIStyleClient = require(script.Parent.UIStyleClient)
local UIAssetClient = require(script.Parent.UIAssetClient)

local HudShellClient = {}
local player = Players.LocalPlayer
local C = UIStyleClient.Colors
local Pink = Color3.fromRGB(236, 72, 153)
local Orange = Color3.fromRGB(249, 115, 22)
local Blue = Color3.fromRGB(59, 130, 246)
local initialized = false
local callbacks = {}
local navigationPanel = nil
local navigationScale = nil
local optionsButton = nil
local compactNavigationButton = nil
local questCurrencyPanel = nil
local questCurrencyValue = nil
local dpsPanel = nil
local dpsValue = nil
local autoStatusLabel = nil

local function addCorner(instance, radius)
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, radius)
  corner.Parent = instance
  return corner
end

local function addStroke(instance, color, thickness)
  local stroke = Instance.new("UIStroke")
  stroke.Color = color or C.Outline
  stroke.Thickness = thickness or 3
  stroke.Transparency = 0
  stroke.Parent = instance
  return stroke
end

local function addGradient(instance, first, second)
  local gradient = Instance.new("UIGradient")
  gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, first),
    ColorSequenceKeypoint.new(1, second),
  })
  gradient.Rotation = 90
  gradient.Parent = instance
  return gradient
end

local function makeLabel(parent, name, text, position, size, textSize, color)
  local label = Instance.new("TextLabel")
  label.Name = name
  label.BackgroundTransparency = 1
  label.BorderSizePixel = 0
  label.Position = position
  label.Size = size
  label.Font = Enum.Font.GothamBold
  label.TextSize = textSize or 14
  label.TextColor3 = color or C.Text
  label.TextStrokeColor3 = C.Outline
  label.TextStrokeTransparency = 0.15
  label.TextXAlignment = Enum.TextXAlignment.Left
  label.TextYAlignment = Enum.TextYAlignment.Center
  label.TextWrapped = true
  label.Text = text
  label.Parent = parent
  return label
end

local function makePanel(parent, name, position, size, accent)
  local frame = Instance.new("Frame")
  frame.Name = name
  frame.Position = position
  frame.Size = size
  frame.BackgroundColor3 = C.Panel
  frame.BackgroundTransparency = 0.02
  frame.BorderSizePixel = 0
  frame.Parent = parent
  addCorner(frame, 12)
  addStroke(frame, C.Outline, 3)
  addGradient(frame, C.PanelLight, C.Panel)
  local header = Instance.new("Frame")
  header.Name = "AccentHeader"
  header.BackgroundColor3 = accent or C.Cyan
  header.BorderSizePixel = 0
  header.Size = UDim2.new(1, 0, 0, 6)
  header.Parent = frame
  addCorner(header, 3)
  return frame
end

local function makeButton(parent, name, text, position, size, accent)
  local button = Instance.new("TextButton")
  button.Name = name
  button.Position = position
  button.Size = size
  button.BackgroundColor3 = accent or C.Cyan
  button.BackgroundTransparency = 0
  button.BorderSizePixel = 0
  button.AutoButtonColor = false
  button.Font = Enum.Font.GothamBold
  button.TextSize = 14
  button.TextColor3 = C.Text
  button.TextStrokeColor3 = C.Outline
  button.TextStrokeTransparency = 0.1
  button.Text = text
  button.Parent = parent
  addCorner(button, 10)
  addStroke(button, C.Outline, 3)
  addGradient(button, accent or C.Cyan, (accent or C.Cyan):Lerp(C.Panel, 0.38))
  return button
end

local function makeScreen(name, displayOrder)
  local gui = Instance.new("ScreenGui")
  gui.Name = name
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.DisplayOrder = displayOrder
  gui.Parent = player:WaitForChild("PlayerGui")
  return gui
end

local function createNavigationButton(parent, name, label, iconId, fallbackIcon, accent, callback)
  local navigation = InterfaceShellMath.Navigation
  local button = makeButton(
    parent,
    name,
    "",
    UDim2.new(),
    UDim2.new(1, -2 * navigation.ButtonInset, 0, navigation.ButtonHeight),
    accent
  )
  local badge = Instance.new("Frame")
  badge.Name = "IconBadge"
  badge.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
  badge.BackgroundTransparency = 0.08
  badge.BorderSizePixel = 0
  badge.Position = UDim2.new(0, 6, 0, 6)
  badge.Size = UDim2.new(0, navigation.IconSize, 0, navigation.IconSize)
  badge.Parent = button
  addCorner(badge, 9)
  addStroke(badge, C.Outline, 2)
  if iconId and iconId ~= "" then
    local icon =
      UIAssetClient.createIcon(badge, "Icon", iconId, UDim2.new(0.08, 0, 0.08, 0), UDim2.new(0.84, 0, 0.84, 0))
    icon.ZIndex = button.ZIndex + 1
  else
    local iconLabel = makeLabel(badge, "Icon", fallbackIcon, UDim2.new(), UDim2.new(1, 0, 1, 0), 19, C.Outline)
    iconLabel.TextXAlignment = Enum.TextXAlignment.Center
    iconLabel.TextStrokeTransparency = 1
  end
  local textLabel = makeLabel(
    button,
    "Label",
    label,
    UDim2.new(0, navigation.IconSize + 14, 0, 0),
    UDim2.new(1, -(navigation.IconSize + 22), 1, 0),
    navigation.LabelTextSize,
    C.Text
  )
  textLabel.TextXAlignment = Enum.TextXAlignment.Center
  textLabel.TextWrapped = false
  textLabel.TextScaled = true
  local textConstraint = Instance.new("UITextSizeConstraint")
  textConstraint.MinTextSize = navigation.LabelMinTextSize
  textConstraint.MaxTextSize = navigation.LabelTextSize
  textConstraint.Parent = textLabel
  button.Activated:Connect(function()
    if callback then
      callback()
    end
  end)
  return button
end

local function setQuestOpen(open)
  QuestClient.setOpen(open)
end

local function updateNavigationScale()
  if not navigationPanel or not navigationScale then
    return
  end
  local camera = workspace.CurrentCamera
  local viewportSize = camera and camera.ViewportSize or Vector2.new(1920, 768)
  local height = viewportSize.Y
  local navigation = InterfaceShellMath.Navigation
  navigationPanel.Size = UDim2.new(
    0,
    InterfaceShellMath.getNavigationWidth(viewportSize.X),
    0,
    4 * navigation.ButtonHeight + 3 * navigation.Padding
  )
  if height < 500 then
    navigationScale.Scale = 0.72
    navigationPanel.Position = UDim2.new(0, navigation.HorizontalMargin, 0.35, 0)
  elseif height < 700 then
    navigationScale.Scale = 0.85
    navigationPanel.Position = UDim2.new(0, navigation.HorizontalMargin, 0.40, 0)
  else
    navigationScale.Scale = 1
    navigationPanel.Position = UDim2.new(0, navigation.HorizontalMargin, 0.43, 0)
  end
end

local function createNavigationInterface()
  local gui = makeScreen("ColossusHatchNavigation", 12)
  questCurrencyPanel = makePanel(gui, "QuestCurrency", UDim2.new(1, -16, 0, 80), UDim2.new(0, 170, 0, 48), C.Purple)
  questCurrencyPanel.AnchorPoint = Vector2.new(1, 0)
  makeLabel(questCurrencyPanel, "Caption", "GEMS", UDim2.new(0, 12, 0, 7), UDim2.new(1, -58, 0, 15), 10, C.Gold)
  questCurrencyValue =
    makeLabel(questCurrencyPanel, "Value", "0", UDim2.new(0, 12, 0, 23), UDim2.new(1, -58, 0, 20), 17, C.Text)
  local badge = Instance.new("Frame")
  badge.Name = "GemBadge"
  badge.BackgroundColor3 = C.Purple
  badge.BorderSizePixel = 0
  badge.Position = UDim2.new(1, -44, 0, 8)
  badge.Size = UDim2.new(0, 32, 0, 32)
  badge.Parent = questCurrencyPanel
  addCorner(badge, 8)
  addStroke(badge, C.Outline, 2)
  if UIAssetClient.Icons.Gems then
    local icon = UIAssetClient.createIcon(
      badge,
      "Icon",
      UIAssetClient.Icons.Gems,
      UDim2.new(0.12, 0, 0.12, 0),
      UDim2.new(0.76, 0, 0.76, 0)
    )
    icon.ZIndex = questCurrencyPanel.ZIndex + 1
  else
    local badgeLabel = makeLabel(badge, "Letter", "G", UDim2.new(), UDim2.new(1, 0, 1, 0), 16, C.Text)
    badgeLabel.TextXAlignment = Enum.TextXAlignment.Center
    badgeLabel.TextStrokeTransparency = 1
  end

  dpsPanel = Instance.new("Frame")
  dpsPanel.Name = "DpsMeter"
  dpsPanel.AnchorPoint = Vector2.new(1, 0)
  dpsPanel.Position = UDim2.new(1, -16, 0, 134)
  dpsPanel.Size = UDim2.new(0, 170, 0, 34)
  dpsPanel.BackgroundColor3 = C.Green
  dpsPanel.BorderSizePixel = 0
  dpsPanel.Parent = gui
  addCorner(dpsPanel, 8)
  addStroke(dpsPanel, Color3.new(1, 1, 1), 3)
  dpsValue = makeLabel(dpsPanel, "Value", "0/sec", UDim2.new(), UDim2.new(1, 0, 1, 0), 16, C.Outline)
  dpsValue.TextXAlignment = Enum.TextXAlignment.Center
  dpsValue.TextWrapped = false
  dpsValue.TextScaled = true
  dpsValue.TextStrokeColor3 = Color3.new(1, 1, 1)
  dpsValue.TextStrokeTransparency = 0.35

  local navigation = InterfaceShellMath.Navigation
  navigationPanel = Instance.new("Frame")
  navigationPanel.Name = "MainNavigation"
  navigationPanel.AnchorPoint = Vector2.new(0, 0.5)
  navigationPanel.Position = UDim2.new(0, navigation.HorizontalMargin, 0.43, 0)
  navigationPanel.Size = UDim2.new(0, navigation.Width, 0, 4 * navigation.ButtonHeight + 3 * navigation.Padding)
  navigationPanel.BackgroundTransparency = 1
  navigationPanel.BorderSizePixel = 0
  navigationPanel.Parent = gui
  navigationScale = Instance.new("UIScale")
  navigationScale.Parent = navigationPanel
  local layout = Instance.new("UIListLayout")
  layout.Padding = UDim.new(0, navigation.Padding)
  layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Parent = navigationPanel
  local backpack = createNavigationButton(
    navigationPanel,
    "Navigation_Backpack",
    navigation.Labels.Backpack,
    UIAssetClient.Icons.Backpack,
    "B",
    Blue,
    callbacks.onBackpack
  )
  backpack.LayoutOrder = 1
  local collection = createNavigationButton(
    navigationPanel,
    "Navigation_Collection",
    navigation.Labels.Collection,
    UIAssetClient.Icons.Collection,
    "★",
    Pink,
    callbacks.onCollection
  )
  collection.LayoutOrder = 2
  local quests = createNavigationButton(
    navigationPanel,
    "Navigation_Quests",
    navigation.Labels.Quests,
    UIAssetClient.Icons.Quests,
    "!",
    Orange,
    function()
      setQuestOpen(true)
    end
  )
  quests.LayoutOrder = 3
  local shop = createNavigationButton(
    navigationPanel,
    "Navigation_Shop",
    navigation.Labels.Shop,
    UIAssetClient.Icons.Shop,
    "$",
    C.Red,
    callbacks.onShop
  )
  shop.LayoutOrder = 4

  autoStatusLabel = makeLabel(
    gui,
    "AutoStatus",
    "AUTO-TURRET INACTIVE",
    UDim2.new(0.5, 0, 1, -76),
    UDim2.new(0.8, 0, 0, 22),
    11,
    C.Gold
  )
  autoStatusLabel.AnchorPoint = Vector2.new(0.5, 1)
  autoStatusLabel.TextXAlignment = Enum.TextXAlignment.Center

  optionsButton = makeButton(gui, "Options", "", UDim2.new(1, -16, 1, -16), UDim2.new(0, 132, 0, 48), C.Purple)
  if UIAssetClient.Icons.Options then
    local icon = UIAssetClient.createIcon(
      optionsButton,
      "Icon",
      UIAssetClient.Icons.Options,
      UDim2.new(0, 8, 0, 8),
      UDim2.new(0, 32, 0, 32)
    )
    icon.ZIndex = optionsButton.ZIndex + 1
    local label =
      makeLabel(optionsButton, "Label", "OPTIONS", UDim2.new(0, 44, 0, 0), UDim2.new(1, -50, 1, 0), 13, C.Text)
    label.TextXAlignment = Enum.TextXAlignment.Center
  else
    optionsButton.Text = "O  ·  OPTIONS"
  end
  optionsButton.AnchorPoint = Vector2.new(1, 1)
  optionsButton.Activated:Connect(function()
    if callbacks.onOptions then
      callbacks.onOptions()
    end
  end)
  compactNavigationButton =
    makeButton(gui, "CompactNavigation", "MENU", UDim2.new(0.5, 0, 1, -16), UDim2.new(0, 96, 0, 40), C.Purple)
  compactNavigationButton.AnchorPoint = Vector2.new(0.5, 1)
  compactNavigationButton.Visible = false
  compactNavigationButton.Activated:Connect(function()
    if callbacks.onCompact then
      callbacks.onCompact()
    end
  end)
  local camera = workspace.CurrentCamera
  if camera then
    camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateNavigationScale)
  end
  updateNavigationScale()
end

function HudShellClient.setGemBalance(value)
  if not questCurrencyValue then
    return
  end
  local amount = tonumber(value) or 0
  if amount ~= amount or amount == math.huge or amount == -math.huge then
    amount = 0
  end
  questCurrencyValue.Text = tostring(math.max(0, math.floor(amount)))
end

function HudShellClient.setDps(value)
  if not dpsValue then
    return
  end
  local amount = tonumber(value) or 0
  if amount ~= amount or amount == math.huge or amount == -math.huge or amount < 0 then
    amount = 0
  end
  local formatted = string.format("%.1f", amount):gsub("%.0$", "")
  dpsValue.Text = formatted .. "/sec"
end

function HudShellClient.setQuestCurrencies(currencies)
  if type(currencies) == "table" then
    HudShellClient.setGemBalance(currencies.gems)
  end
end

function HudShellClient.setNavigationState(seated, compact)
  if not initialized then
    return
  end
  local visible = seated ~= true and compact ~= true
  navigationPanel.Visible = visible
  autoStatusLabel.Visible = visible
  optionsButton.Visible = visible
  compactNavigationButton.Visible = seated ~= true and compact == true
end

function HudShellClient.setAutoStatus(text, color)
  if autoStatusLabel then
    autoStatusLabel.Text = tostring(text or "")
    autoStatusLabel.TextColor3 = color or C.Gold
  end
end

function HudShellClient.setQuestOpen(open)
  setQuestOpen(open)
end

function HudShellClient.init(options)
  if initialized then
    return
  end
  initialized = true
  callbacks = options or {}
  createNavigationInterface()
  QuestClient.init({
    onSnapshot = function(snapshot)
      if type(snapshot) == "table" then
        HudShellClient.setQuestCurrencies(snapshot.currencies)
      end
    end,
  })
  HudShellClient.setNavigationState(false, false)
end

return HudShellClient

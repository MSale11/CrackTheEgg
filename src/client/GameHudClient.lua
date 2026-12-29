local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local MenuInputClient = require(script.Parent.MenuInputClient)
local InventoryClient = require(script.Parent.InventoryClient)
local MarketplaceClient = require(script.Parent.MarketplaceClient)
local GamepadNavigationClient = require(script.Parent.GamepadNavigationClient)
local PetTooltipClient = require(script.Parent.PetTooltipClient)
local HudShellClient = require(script.Parent.HudShellClient)
local UIStyleClient = require(script.Parent.UIStyleClient)
local UIAssetClient = require(script.Parent.UIAssetClient)

local GameHudClient = {}
local player = Players.LocalPlayer
local latestState = nil
local initialized = false
local cashLabel = nil
local bossPanel = nil
local bossTitle = nil
local bossHpLabel = nil
local bossLayerLabel = nil
local bossTotalLabel = nil
local bossFill = nil
local bossFillGradient = nil
local settingsPanel = nil
local settingsCloseButton = nil
local toastList = nil
local settingButtons = {}
local activeToasts = {}
local toastSerial = 0
local lastCoins = nil
local collectionHandler = nil
local settings = {
  Animations = true,
  Tooltips = true,
  Compact = false,
}

local C = UIStyleClient.Colors

local OPEN_TWEEN = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FAST_TWEEN = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function tween(instance, info, properties)
  if not settings.Animations then
    for property, value in pairs(properties) do
      instance[property] = value
    end
    return nil
  end
  local animation = TweenService:Create(instance, info, properties)
  animation:Play()
  return animation
end

local function addCorner(instance, radius)
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, radius or 10)
  corner.Parent = instance
  return corner
end

local function addStroke(instance, color, thickness)
  local stroke = Instance.new("UIStroke")
  stroke.Color = color or C.Outline
  stroke.Thickness = thickness or 2
  stroke.Transparency = 0.08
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

local function makeLabel(parent, name, text, position, size, textSize, font, color)
  local label = Instance.new("TextLabel")
  label.Name = name
  label.BackgroundTransparency = 1
  label.BorderSizePixel = 0
  label.Position = position
  label.Size = size
  label.Font = font or Enum.Font.Gotham
  label.TextSize = textSize or 14
  label.TextColor3 = color or C.Text
  label.TextStrokeColor3 = C.Background
  label.TextStrokeTransparency = 0.20
  label.TextXAlignment = Enum.TextXAlignment.Left
  label.TextYAlignment = Enum.TextYAlignment.Center
  label.TextWrapped = true
  label.Text = text
  label.Parent = parent
  return label
end

local function makePanel(parent, name, position, size, color, accent)
  local frame = Instance.new("Frame")
  frame.Name = name
  frame.Position = position
  frame.Size = size
  frame.BackgroundColor3 = color or C.Panel
  frame.BackgroundTransparency = 0.02
  frame.BorderSizePixel = 0
  frame.Parent = parent
  addCorner(frame, 12)
  addStroke(frame, C.Outline, 3)
  addGradient(frame, C.PanelLight, color or C.Panel)
  local header = Instance.new("Frame")
  header.Name = "AccentHeader"
  header.BackgroundColor3 = accent or C.Cyan
  header.BackgroundTransparency = 0
  header.BorderSizePixel = 0
  header.Size = UDim2.new(1, 0, 0, 5)
  header.Parent = frame
  addCorner(header, 3)
  return frame
end

local function makeButton(parent, name, text, position, size, accent)
  local buttonAccent = accent or C.Cyan
  local button = Instance.new("TextButton")
  button.Name = name
  button.Position = position
  button.Size = size
  button.BackgroundColor3 = buttonAccent
  button.BackgroundTransparency = 0.02
  button.BorderSizePixel = 0
  button.AutoButtonColor = false
  button.Font = Enum.Font.GothamBold
  button.TextSize = 14
  button.TextColor3 = C.Text
  button.TextStrokeColor3 = C.Background
  button.TextStrokeTransparency = 0.10
  button.Text = text
  button.Parent = parent
  addCorner(button, 10)
  addStroke(button, C.Outline, 3)
  addGradient(button, buttonAccent, buttonAccent:Lerp(C.Panel, 0.45))
  button.MouseEnter:Connect(function()
    tween(button, FAST_TWEEN, { BackgroundTransparency = 0 })
  end)
  button.MouseLeave:Connect(function()
    tween(button, FAST_TWEEN, { BackgroundTransparency = 0.02 })
  end)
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

local function removeToast(frame)
  for index, item in ipairs(activeToasts) do
    if item == frame then
      table.remove(activeToasts, index)
      break
    end
  end
end

local function showToast(message, kind)
  if not toastList then
    return
  end
  local accent = if kind == "success"
    then C.Green
    elseif kind == "error" then C.Red
    elseif kind == "warning" then C.Gold
    else C.Cyan
  local frame = makePanel(toastList, "Toast", UDim2.new(), UDim2.new(1, 0, 0, 56), C.Panel, accent)
  frame.BackgroundTransparency = 1
  local header = frame:FindFirstChild("AccentHeader")
  local frameStroke = frame:FindFirstChildOfClass("UIStroke")
  if header then
    header.BackgroundTransparency = 1
  end
  if frameStroke then
    frameStroke.Transparency = 1
  end
  frame.LayoutOrder = toastSerial
  toastSerial += 1
  local accentBar = Instance.new("Frame")
  accentBar.BackgroundColor3 = accent
  accentBar.BackgroundTransparency = 1
  accentBar.BorderSizePixel = 0
  accentBar.Size = UDim2.new(0, 4, 1, 0)
  accentBar.Parent = frame
  local messageLabel = makeLabel(
    frame,
    "Message",
    tostring(message),
    UDim2.new(0, 14, 0, 6),
    UDim2.new(1, -24, 1, -12),
    13,
    Enum.Font.Gotham,
    C.Text
  )
  messageLabel.TextTransparency = 1
  messageLabel.TextStrokeTransparency = 1
  messageLabel.TextYAlignment = Enum.TextYAlignment.Top
  table.insert(activeToasts, frame)
  if #activeToasts > 4 then
    local oldest = table.remove(activeToasts, 1)
    oldest:Destroy()
  end
  tween(frame, OPEN_TWEEN, { BackgroundTransparency = 0.05 })
  tween(accentBar, OPEN_TWEEN, { BackgroundTransparency = 0 })
  tween(messageLabel, OPEN_TWEEN, { TextTransparency = 0, TextStrokeTransparency = 0.20 })
  if header then
    tween(header, OPEN_TWEEN, { BackgroundTransparency = 0 })
  end
  if frameStroke then
    tween(frameStroke, OPEN_TWEEN, { Transparency = 0.08 })
  end
  task.delay(3.4, function()
    if not frame.Parent then
      return
    end
    local animation = tween(frame, OPEN_TWEEN, { BackgroundTransparency = 1 })
    tween(accentBar, OPEN_TWEEN, { BackgroundTransparency = 1 })
    tween(messageLabel, OPEN_TWEEN, { TextTransparency = 1, TextStrokeTransparency = 1 })
    if header then
      tween(header, OPEN_TWEEN, { BackgroundTransparency = 1 })
    end
    if frameStroke then
      tween(frameStroke, OPEN_TWEEN, { Transparency = 1 })
    end
    if animation then
      animation.Completed:Wait()
    end
    removeToast(frame)
    frame:Destroy()
  end)
end

local function openShop()
  if not MarketplaceClient.toggleShop() then
    showToast("Der Shop ist derzeit nicht verfügbar.", "warning")
  end
end

local function openCollection()
  if not collectionHandler then
    showToast("Die Sammlung ist derzeit nicht verfügbar.", "warning")
    return
  end
  collectionHandler()
end

local function applyActionVisibility()
  local seated = latestState ~= nil and latestState.seated == true
  HudShellClient.setNavigationState(seated, settings.Compact)
end

local function applySettings()
  if settingButtons.Animations then
    settingButtons.Animations.Text = "HUD-Animationen: " .. (if settings.Animations then "AN" else "AUS")
  end
  if settingButtons.Tooltips then
    settingButtons.Tooltips.Text = "Pet-Tooltips: " .. (if settings.Tooltips then "AN" else "AUS")
  end
  if settingButtons.Compact then
    settingButtons.Compact.Text = "Kompaktes HUD: " .. (if settings.Compact then "AN" else "AUS")
  end
  PetTooltipClient.setEnabled(settings.Tooltips)
  applyActionVisibility()
end

local function setSettingsOpen(open)
  if not settingsPanel then
    return
  end
  if open then
    if settingsPanel.Visible then
      return
    end
    MenuInputClient.open("Settings")
    settingsPanel.Visible = true
    GuiService.AutoSelectGuiEnabled = UserInputService.GamepadEnabled
    GuiService.SelectedObject = settingsCloseButton
    applySettings()
    settingsPanel.BackgroundTransparency = 1
    tween(settingsPanel, OPEN_TWEEN, { BackgroundTransparency = 0.04 })
    return
  end
  if not settingsPanel.Visible and not MenuInputClient.isOpen("Settings") then
    return
  end
  settingsPanel.Visible = false
  GuiService.AutoSelectGuiEnabled = false
  GuiService.SelectedObject = nil
  MenuInputClient.close("Settings")
end

local function updateCash(coins)
  if not cashLabel then
    return
  end
  local value = math.floor(tonumber(coins) or 0)
  cashLabel.Text = tostring(value)
  if lastCoins ~= nil and lastCoins ~= value then
    cashLabel.TextSize = 24
    tween(cashLabel, FAST_TWEEN, { TextSize = 22 })
  end
  lastCoins = value
end

local function updateBoss(state)
  if not bossPanel then
    return
  end
  local active = state.active == true and (tonumber(state.maxHP) or 0) > 0
  bossPanel.Visible = active
  if not active then
    return
  end
  local hp = tonumber(state.hp) or 0
  local maxHP = tonumber(state.maxHP) or 1
  local ratio = math.clamp(hp / maxHP, 0, 1)
  local color = if ratio > 0.5 then C.Cyan elseif ratio > 0.25 then C.Gold else C.Red
  if bossFillGradient then
    bossFillGradient.Color = ColorSequence.new({
      ColorSequenceKeypoint.new(0, color),
      ColorSequenceKeypoint.new(1, color:Lerp(C.Panel, 0.35)),
    })
  end
  local eggName = string.upper(tostring(state.eggName or "COLOSSUS EGG"))
  bossTitle.Text = string.format("%s  ·  TIER %d", eggName, state.tier or 1)
  bossHpLabel.Text = string.format("%.0f / %.0f HP", hp, maxHP)
  bossLayerLabel.Text = string.format("SCHICHT %d/%d", state.layer or 0, state.layerCount or 0)
  local rewardText = if state.rewardTier
    then string.format("Reward T%d", state.rewardTier)
    else "Reward: Schaden nötig"
  bossTotalLabel.Text = string.format(
    "Gesamt-HP: %.0f · Pets: %d · Boss-Luck +%d/%d · %s",
    state.totalHP or 0,
    state.petCount or 0,
    state.bossLuck or 0,
    state.bossLuckCap or 0,
    rewardText
  )
  tween(bossFill, FAST_TWEEN, {
    Size = UDim2.new(ratio, 0, 1, 0),
    BackgroundColor3 = color,
  })
end

local function updateOffers(state)
  local active = (tonumber(state.autoFire) or 0) > 0
  local paused = active and state.seated == true
  local percentage = math.floor((tonumber(state.autoFireMultiplier) or 0.8) * 100 + 0.5)
  local text = if paused
    then "AUTO pausiert · Manuell 100 %"
    elseif active then string.format("AUTO-TURRET · %d %% Schaden/Tempo", percentage)
    else "AUTO-TURRET INAKTIV · Im Marktplatz aktivieren"
  HudShellClient.setAutoStatus(text, if active and not paused then C.Green else C.Gold)
end

local function applyState(state)
  if type(state) ~= "table" then
    return
  end
  latestState = state
  updateCash(state.coins)
  HudShellClient.setGemBalance(state.gems)
  HudShellClient.setDps(state.dps)
  updateBoss(state)
  updateOffers(state)
  applyActionVisibility()
end

local function refreshState()
  local ok, state = pcall(function()
    return Remotes.waitFor("RequestState"):InvokeServer({})
  end)
  if ok and state then
    applyState(state)
  end
end

local function createMainInterface()
  local gui = makeScreen("ColossusHatchMainHUD", 10)
  local cashPanel = makePanel(gui, "Cash", UDim2.new(1, -16, 0, 16), UDim2.new(0, 190, 0, 56), C.Panel, C.Gold)
  cashPanel.AnchorPoint = Vector2.new(1, 0)
  makeLabel(
    cashPanel,
    "Caption",
    "COINS",
    UDim2.new(0, 14, 0, 7),
    UDim2.new(1, -64, 0, 16),
    10,
    Enum.Font.GothamBold,
    C.Gold
  )
  cashLabel = makeLabel(
    cashPanel,
    "Value",
    "0",
    UDim2.new(0, 14, 0, 24),
    UDim2.new(1, -64, 0, 28),
    22,
    Enum.Font.GothamBold,
    C.Text
  )
  local coinBadge = Instance.new("Frame")
  coinBadge.Name = "CoinBadge"
  coinBadge.BackgroundColor3 = C.Gold
  coinBadge.BorderSizePixel = 0
  coinBadge.Position = UDim2.new(1, -46, 0, 12)
  coinBadge.Size = UDim2.new(0, 32, 0, 32)
  coinBadge.Parent = cashPanel
  addCorner(coinBadge, 8)
  addStroke(coinBadge, C.Outline, 2)
  if UIAssetClient.Icons.Coins then
    local icon = UIAssetClient.createIcon(
      coinBadge,
      "Icon",
      UIAssetClient.Icons.Coins,
      UDim2.new(0.12, 0, 0.12, 0),
      UDim2.new(0.76, 0, 0.76, 0)
    )
    icon.ZIndex = cashPanel.ZIndex + 1
  else
    local coinLetter =
      makeLabel(coinBadge, "Letter", "C", UDim2.new(), UDim2.new(1, 0, 1, 0), 18, Enum.Font.GothamBold, C.Background)
    coinLetter.TextXAlignment = Enum.TextXAlignment.Center
    coinLetter.TextStrokeTransparency = 1
  end

  bossPanel = makePanel(gui, "BossHP", UDim2.new(0.5, 0, 0, 16), UDim2.new(0.34, 0, 0, 82), C.Panel, C.Cyan)
  bossPanel.AnchorPoint = Vector2.new(0.5, 0)
  bossPanel.Visible = false
  local bossConstraint = Instance.new("UISizeConstraint")
  bossConstraint.MaxSize = Vector2.new(470, 82)
  bossConstraint.MinSize = Vector2.new(300, 82)
  bossConstraint.Parent = bossPanel
  bossTitle = makeLabel(
    bossPanel,
    "Title",
    "COLOSSUS EGG",
    UDim2.new(0, 14, 0, 7),
    UDim2.new(1, -200, 0, 22),
    14,
    Enum.Font.GothamBold,
    C.Text
  )
  bossHpLabel = makeLabel(
    bossPanel,
    "HP",
    "0 / 0 HP",
    UDim2.new(1, -186, 0, 7),
    UDim2.new(0, 172, 0, 22),
    13,
    Enum.Font.GothamBold,
    C.Text
  )
  bossHpLabel.TextXAlignment = Enum.TextXAlignment.Right
  local bar = Instance.new("Frame")
  bar.BackgroundColor3 = C.Background
  bar.BorderSizePixel = 0
  bar.Position = UDim2.new(0, 14, 0, 37)
  bar.Size = UDim2.new(1, -28, 0, 18)
  bar.Parent = bossPanel
  addCorner(bar, 8)
  addStroke(bar, C.Outline, 1)
  bossFill = Instance.new("Frame")
  bossFill.BackgroundColor3 = C.Cyan
  bossFill.BorderSizePixel = 0
  bossFill.Size = UDim2.new(1, 0, 1, 0)
  bossFill.Parent = bar
  addCorner(bossFill, 8)
  bossFillGradient = addGradient(bossFill, C.Cyan, C.Cyan:Lerp(C.Panel, 0.35))
  bossLayerLabel = makeLabel(
    bar,
    "Layer",
    "SCHICHT 0/0",
    UDim2.new(0, 8, 0, 0),
    UDim2.new(1, -16, 1, 0),
    11,
    Enum.Font.GothamBold,
    C.Text
  )
  bossLayerLabel.TextXAlignment = Enum.TextXAlignment.Center
  bossLayerLabel.TextStrokeColor3 = C.Background
  bossLayerLabel.TextStrokeTransparency = 0.10
  bossTotalLabel =
    makeLabel(bossPanel, "Total", "", UDim2.new(0, 14, 0, 60), UDim2.new(1, -28, 0, 16), 11, Enum.Font.Gotham, C.Muted)
end

local function createSettingsInterface()
  local gui = makeScreen("ColossusHatchSettings", 45)
  settingsPanel =
    makePanel(gui, "SettingsPanel", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.82, 0, 0.72, 0), C.Panel, C.Purple)
  settingsPanel.AnchorPoint = Vector2.new(0.5, 0.5)
  settingsPanel.Active = true
  settingsPanel.Visible = false
  local constraint = Instance.new("UISizeConstraint")
  constraint.MaxSize = Vector2.new(600, 460)
  constraint.Parent = settingsPanel
  makeLabel(
    settingsPanel,
    "Title",
    "EINSTELLUNGEN",
    UDim2.new(0, 20, 0, 16),
    UDim2.new(1, -90, 0, 34),
    22,
    Enum.Font.GothamBold,
    C.Text
  )
  settingsCloseButton =
    makeButton(settingsPanel, "Close", "X", UDim2.new(1, -62, 0, 16), UDim2.new(0, 42, 0, 32), C.Red)
  settingsCloseButton.Activated:Connect(function()
    setSettingsOpen(false)
  end)
  settingButtons.Animations = makeButton(
    settingsPanel,
    "Animations",
    "HUD-Animationen: AN",
    UDim2.new(0, 20, 0, 70),
    UDim2.new(1, -40, 0, 40),
    C.Cyan
  )
  settingButtons.Animations.Activated:Connect(function()
    settings.Animations = not settings.Animations
    applySettings()
  end)
  settingButtons.Tooltips = makeButton(
    settingsPanel,
    "Tooltips",
    "Pet-Tooltips: AN",
    UDim2.new(0, 20, 0, 120),
    UDim2.new(1, -40, 0, 40),
    C.Cyan
  )
  settingButtons.Tooltips.Activated:Connect(function()
    settings.Tooltips = not settings.Tooltips
    applySettings()
  end)
  settingButtons.Compact = makeButton(
    settingsPanel,
    "Compact",
    "Kompaktes HUD: AUS",
    UDim2.new(0, 20, 0, 170),
    UDim2.new(1, -40, 0, 40),
    C.Purple
  )
  settingButtons.Compact.Activated:Connect(function()
    settings.Compact = not settings.Compact
    applySettings()
  end)
  local info = makeLabel(
    settingsPanel,
    "CameraInfo",
    "KAMERA / MAUS\nDein Zustand vor dem Turret wird beim Absteigen wiederhergestellt.",
    UDim2.new(0, 20, 0, 224),
    UDim2.new(1, -40, 0, 48),
    12,
    Enum.Font.Gotham,
    C.Muted
  )
  info.TextYAlignment = Enum.TextYAlignment.Top
  local help = makeLabel(
    settingsPanel,
    "Help",
    "STEUERUNG\nI Bag · 2 Markt · 3 Fusion · 4 Rebirth · 5 Index\n1 ist frei · E interagieren · LMB/F/R2 feuern · Esc/B schließen · F3 Debug\nQuests: Daily/Weekly/Normal · Belohnungen in Coins/Shards/Gems.",
    UDim2.new(0, 20, 0, 278),
    UDim2.new(1, -40, 0, 68),
    11,
    Enum.Font.Gotham,
    C.Text
  )
  help.TextYAlignment = Enum.TextYAlignment.Top
  local credit = makeLabel(
    settingsPanel,
    "Credit",
    "UIverse Main HUD Kit (Free) by BeePlayz000 · Simulator GUI Pack by Vexyron_PluginDev (nur Stilreferenz).\nEigene Luau-Umsetzung · keine Original-Skripte, Decals oder Asset-Dateien.",
    UDim2.new(0, 20, 0, 356),
    UDim2.new(1, -40, 0, 58),
    11,
    Enum.Font.Gotham,
    C.Gold
  )
  credit.TextYAlignment = Enum.TextYAlignment.Top
end

local function createToastInterface()
  local gui = makeScreen("ColossusHatchToasts", 60)
  toastList = Instance.new("Frame")
  toastList.Name = "ToastList"
  toastList.AnchorPoint = Vector2.new(1, 1)
  toastList.Position = UDim2.new(1, -16, 1, -110)
  toastList.Size = UDim2.new(0.9, 0, 0, 220)
  toastList.BackgroundTransparency = 1
  toastList.BorderSizePixel = 0
  toastList.Parent = gui
  local constraint = Instance.new("UISizeConstraint")
  constraint.MaxSize = Vector2.new(380, 220)
  constraint.Parent = toastList
  local layout = Instance.new("UIListLayout")
  layout.Padding = UDim.new(0, 8)
  layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Parent = toastList
end

local function createInterface()
  createMainInterface()
  createSettingsInterface()
  createToastInterface()
  HudShellClient.init({
    onBackpack = function()
      InventoryClient.toggle()
    end,
    onCollection = openCollection,
    onShop = openShop,
    onOptions = function()
      setSettingsOpen(not settingsPanel.Visible)
    end,
    onCompact = function()
      settings.Compact = false
      applySettings()
    end,
  })
  applySettings()
  if latestState then
    applyState(latestState)
  end
end

function GameHudClient.toast(message, kind)
  showToast(message, kind)
end

function GameHudClient.setCollectionHandler(handler)
  collectionHandler = if type(handler) == "function" then handler else nil
end

function GameHudClient.init()
  if initialized then
    return
  end
  initialized = true
  createInterface()
  MenuInputClient.register("Settings", setSettingsOpen)
  GamepadNavigationClient.NotificationRequested.Event:Connect(function(message)
    showToast(tostring(message), "info")
  end)
  Remotes.waitFor("StateChanged").OnClientEvent:Connect(applyState)
  Remotes.waitFor("InventoryChanged").OnClientEvent:Connect(function(inventory)
    if type(inventory) == "table" then
      if inventory.coins ~= nil then
        updateCash(inventory.coins)
      end
      if inventory.gems ~= nil then
        HudShellClient.setGemBalance(inventory.gems)
      end
    end
  end)
  Remotes.waitFor("Notice").OnClientEvent:Connect(function(notice)
    showToast(tostring(notice.message or notice.code or "Hinweis"), "warning")
  end)
  Remotes.waitFor("LayerBroken").OnClientEvent:Connect(function(result)
    showToast(string.format("Schicht %d gebrochen!", result.layer or 0), "success")
  end)
  Remotes.waitFor("HatchResult").OnClientEvent:Connect(function(result)
    local message = "Neues Pet: " .. tostring(result.petId or "Unbekannt")
    if result.trait then
      message ..= string.format(" · Trait: %s", result.trait)
    end
    if result.index and result.index.ok and result.index.newProgressEntry then
      message ..= string.format(" · Index %d/%d", result.index.progressCount, result.index.progressTotal)
    end
    showToast(message, "success")
  end)
  MarketplaceClient.PurchaseCompleted.Event:Connect(function(result)
    local message = if result.slotIndex
      then string.format("Pet-Sockel %d freigeschaltet", result.slotIndex)
      else "Turret-Upgrade · Level " .. tostring(result.level or "?")
    showToast(message, "success")
    task.spawn(refreshState)
  end)
  task.spawn(refreshState)
end

return GameHudClient

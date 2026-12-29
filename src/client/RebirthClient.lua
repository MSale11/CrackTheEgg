local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local RebirthConfig = require(Shared.RebirthConfig)
local Remotes = require(Shared.Remotes)
local MenuInputClient = require(script.Parent.MenuInputClient)
local UIStyleClient = require(script.Parent.UIStyleClient)
local UIAssetClient = require(script.Parent.UIAssetClient)
local GamepadNavigationClient = require(script.Parent.GamepadNavigationClient)

local RebirthClient = {}
local player = Players.LocalPlayer
local panel = nil
local requirementsLabel = nil
local bonusLabel = nil
local statusLabel = nil
local confirmButton = nil
local closeButton = nil
local latestStatus = nil
local requestInFlight = false
local confirmArmed = false
local overrideMessage = nil
local openGeneration = 0
local initialized = false

local reasonMessages = {
  InvalidData = "Player data is currently unavailable.",
  InvalidPayload = "Invalid request.",
  Unavailable = "Rebirth is currently unavailable.",
  ArchiveFailed = "The Index history could not be archived; nothing was reset.",
  MaxRebirth = "The maximum Rebirth Level has been reached.",
  CycleActive = "Rebirth is only possible between two Egg cycles.",
  RewardsPending = "Claim all pending Hatch Rewards first.",
  HatchesRequired = "More lifetime Hatches are required.",
  NotEnoughCoins = "More Coins are required for this Rebirth.",
  TooFar = "Move closer to the Rebirth Console.",
  RebirthInFlight = "A Rebirth is already being processed.",
}

local function createTextLabel(parent, name, text, position, size, textSize, font, color)
  local label = Instance.new("TextLabel")
  label.Name = name
  label.BackgroundTransparency = 1
  label.BorderSizePixel = 0
  label.Position = position
  label.Size = size
  label.Font = font or Enum.Font.Gotham
  label.TextSize = textSize or 14
  label.TextColor3 = color or Color3.fromRGB(255, 255, 255)
  label.Text = text
  label.TextWrapped = true
  label.TextXAlignment = Enum.TextXAlignment.Left
  label.TextYAlignment = Enum.TextYAlignment.Top
  label.Parent = parent
  return label
end

local function createPane(parent, name, header, body, position, accent)
  local pane = Instance.new("Frame")
  pane.Name = name
  pane.Position = position
  pane.Size = UDim2.new(0.5, -24, 0, 168)
  pane.BackgroundColor3 = accent:Lerp(UIStyleClient.Colors.InnerDark, 0.82)
  pane.BackgroundTransparency = 0.05
  pane.BorderSizePixel = 0
  pane.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 12)
  corner.Parent = pane
  local stroke = Instance.new("UIStroke")
  stroke.Color = accent
  stroke.Thickness = 3
  stroke.Transparency = 0.1
  stroke.Parent = pane
  local gradient = Instance.new("UIGradient")
  gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, accent:Lerp(UIStyleClient.Colors.InnerDark, 0.55)),
    ColorSequenceKeypoint.new(1, UIStyleClient.Colors.InnerDark),
  })
  gradient.Rotation = 90
  gradient.Parent = pane

  local headerBadge = Instance.new("Frame")
  headerBadge.Name = "HeaderBadge"
  headerBadge.Position = UDim2.new(0, 0, 0, 0)
  headerBadge.Size = UDim2.new(1, 0, 0, 36)
  headerBadge.BackgroundColor3 = accent
  headerBadge.BorderSizePixel = 0
  headerBadge.Parent = pane
  local headerCorner = Instance.new("UICorner")
  headerCorner.CornerRadius = UDim.new(0, 12)
  headerCorner.Parent = headerBadge
  local headerStroke = Instance.new("UIStroke")
  headerStroke.Color = Color3.fromRGB(255, 255, 255)
  headerStroke.Thickness = 2
  headerStroke.Transparency = 0.25
  headerStroke.Parent = headerBadge
  local headerGradient = Instance.new("UIGradient")
  headerGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, accent),
    ColorSequenceKeypoint.new(1, accent:Lerp(UIStyleClient.Colors.Outline, 0.45)),
  })
  headerGradient.Rotation = 90
  headerGradient.Parent = headerBadge
  UIAssetClient.createIcon(
    headerBadge,
    "HeaderIcon",
    nil,
    UDim2.new(0.02, 0, 0.08, 0),
    UDim2.new(0, 32, 0, 32),
    if name == "ResetPane" then "Warning" else "Check"
  )
  createTextLabel(
    headerBadge,
    "Header",
    header,
    UDim2.new(0, 42, 0, 3),
    UDim2.new(1, -50, 0, 30),
    16,
    Enum.Font.FredokaOne,
    Color3.fromRGB(255, 255, 255)
  )
  createTextLabel(
    pane,
    "Body",
    body,
    UDim2.new(0, 12, 0, 44),
    UDim2.new(1, -24, 1, -52),
    13,
    Enum.Font.Gotham,
    Color3.fromRGB(185, 205, 245)
  )
end

local function renderStatusContent()
  if not panel then
    return
  end
  local status = latestStatus
  if not status or not status.ok then
    requirementsLabel.Text = "Loading Rebirth Status ..."
    bonusLabel.Text = "Current Bonus: –\nNext Bonus: –"
    statusLabel.Text = overrideMessage or "The Server is checking the requirements."
    confirmButton.Active = false
    confirmButton.Selectable = false
    confirmButton.AutoButtonColor = false
    confirmButton.BackgroundColor3 = Color3.fromRGB(70, 78, 98)
    confirmButton.Text = "LOADING STATUS"
    return
  end
  if status.maxReached then
    requirementsLabel.Text =
      string.format("REBIRTH %d / %d · MAXIMUM REACHED", status.rebirths, RebirthConfig.MaxRebirths)
    bonusLabel.Text = string.format(
      "Permanent Bonus: Damage ×%.2f · Layer Coins ×%.2f",
      status.damageMultiplier,
      status.coinMultiplier
    )
  else
    requirementsLabel.Text = string.format(
      "NEXT REBIRTH: %d\nHatches %d / %d  ·  Coins %d / %d",
      status.rebirths + 1,
      status.totalHatches,
      status.requiredHatches,
      status.coins,
      status.coinCost
    )
    bonusLabel.Text = string.format(
      "Current: Damage ×%.2f · Coins ×%.2f\nAfter: Damage ×%.2f · Coins ×%.2f",
      status.damageMultiplier,
      status.coinMultiplier,
      status.nextDamageMultiplier,
      status.nextCoinMultiplier
    )
  end
  if not status.canRebirth then
    confirmArmed = false
  end
  if requestInFlight then
    statusLabel.Text = "The Server is performing the Rebirth atomically ..."
  elseif confirmArmed then
    statusLabel.Text = "FINAL WARNING: Click again to delete all Pets and reset Coins and Upgrades."
  elseif overrideMessage then
    statusLabel.Text = overrideMessage
  elseif status.canRebirth then
    statusLabel.Text = "Requirements met. The first click prepares the Reset."
  else
    statusLabel.Text = reasonMessages[status.reason] or tostring(status.reason or "Unavailable")
  end
  local canConfirm = status.canRebirth and not requestInFlight
  confirmButton.Active = canConfirm
  confirmButton.Selectable = canConfirm
  confirmButton.AutoButtonColor = canConfirm
  confirmButton.BackgroundColor3 = if requestInFlight or not canConfirm
    then Color3.fromRGB(70, 78, 98)
    elseif confirmArmed then Color3.fromRGB(255, 95, 95)
    else Color3.fromRGB(255, 225, 75)
  confirmButton.Text = if requestInFlight
    then "REBIRTH IN PROGRESS ..."
    elseif confirmArmed then "RESET NOW — FINAL CONFIRMATION"
    elseif status.maxReached then "MAXIMUM"
    elseif canConfirm then "PREPARE REBIRTH"
    else "REQUIREMENTS MISSING"
end

local function renderStatus()
  renderStatusContent()
  if panel then
    UIStyleClient.styleRenderedTree(panel)
  end
end

local function refreshStatus(generation)
  if requestInFlight or not panel.Visible or generation ~= openGeneration then
    return
  end
  local ok, response = pcall(function()
    return Remotes.waitFor("RequestRebirthStatus"):InvokeServer({})
  end)
  if not panel.Visible or generation ~= openGeneration then
    return
  end
  if ok and response then
    latestStatus = response
    overrideMessage = if response.ok then nil else reasonMessages[response.reason] or tostring(response.reason)
  elseif not ok then
    overrideMessage = "Connection error: " .. tostring(response)
  end
  renderStatus()
end

local function refreshLoop(generation)
  while panel.Visible and generation == openGeneration do
    refreshStatus(generation)
    if panel.Visible and generation == openGeneration then
      task.wait(1)
    end
  end
end

local function setOpen(open)
  if not panel then
    return
  end
  if open then
    if panel.Visible then
      return
    end
    MenuInputClient.open("Rebirth")
    latestStatus = nil
    confirmArmed = false
    overrideMessage = nil
    panel.Visible = true
    GuiService.AutoSelectGuiEnabled = UserInputService.GamepadEnabled
    GuiService.SelectedObject = closeButton
    openGeneration += 1
    renderStatus()
    task.spawn(refreshLoop, openGeneration)
    return
  end
  if not panel.Visible and not MenuInputClient.isOpen("Rebirth") then
    return
  end
  openGeneration += 1
  confirmArmed = false
  requestInFlight = false
  panel.Visible = false
  GuiService.AutoSelectGuiEnabled = false
  GuiService.SelectedObject = nil
  MenuInputClient.close("Rebirth")
end

local function performRebirth()
  if requestInFlight or not latestStatus or not latestStatus.canRebirth then
    return
  end
  requestInFlight = true
  confirmArmed = false
  overrideMessage = nil
  renderStatus()
  local generation = openGeneration
  task.spawn(function()
    local ok, response = pcall(function()
      return Remotes.waitFor("Rebirth"):InvokeServer({})
    end)
    if generation ~= openGeneration then
      return
    end
    requestInFlight = false
    if ok and response and response.ok then
      latestStatus = nil
      setOpen(false)
      return
    end
    if ok and response then
      latestStatus = nil
      overrideMessage = reasonMessages[response.reason] or tostring(response.reason or "Unavailable")
    else
      overrideMessage = "Connection error: " .. tostring(response)
    end
    renderStatus()
    refreshStatus(generation)
  end)
end

local function isNearRebirthStation()
  local world = workspace:FindFirstChild("ColossusHatch-World")
  local station = world and world:FindFirstChild("RebirthStation") or nil
  local console = station and station:FindFirstChild("RebirthConsole", true) or station and station.PrimaryPart or nil
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  return root ~= nil
    and console ~= nil
    and (root.Position - console.Position).Magnitude <= GameConfig.RebirthStation.PromptDistance
end

local function createInterface()
  local gui = Instance.new("ScreenGui")
  gui.Name = "RebirthStationUI"
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.DisplayOrder = 56
  gui.Parent = player:WaitForChild("PlayerGui")

  panel = Instance.new("Frame")
  panel.Name = "RebirthStationPanel"
  panel.Active = true
  panel.AnchorPoint = Vector2.new(0.5, 0.5)
  panel.Position = UDim2.new(0.5, 0, 0.5, 0)
  panel.Size = UDim2.new(0.92, 0, 0.86, 0)
  panel.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
  panel.BackgroundTransparency = 0.04
  panel.BorderSizePixel = 0
  panel.Visible = false
  panel.Parent = gui
  local panelCorner = Instance.new("UICorner")
  panelCorner.CornerRadius = UDim.new(0, 12)
  panelCorner.Parent = panel
  local panelStroke = Instance.new("UIStroke")
  panelStroke.Color = Color3.fromRGB(247, 200, 67)
  panelStroke.Thickness = 2
  panelStroke.Parent = panel
  local sizeConstraint = Instance.new("UISizeConstraint")
  sizeConstraint.MaxSize = Vector2.new(720, 650)
  sizeConstraint.Parent = panel

  local title = createTextLabel(
    panel,
    "Title",
    "REBIRTH STATION",
    UDim2.new(0, 18, 0, 12),
    UDim2.new(1, -90, 0, 34),
    24,
    Enum.Font.GothamBold,
    Color3.fromRGB(247, 200, 67)
  )
  title.TextYAlignment = Enum.TextYAlignment.Center
  closeButton = Instance.new("TextButton")
  closeButton.Name = "Close"
  closeButton.AnchorPoint = Vector2.new(1, 0)
  closeButton.Position = UDim2.new(1, -16, 0, 12)
  closeButton.Size = UDim2.new(0, 42, 0, 32)
  closeButton.BackgroundColor3 = Color3.fromRGB(100, 116, 139)
  closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
  closeButton.Font = Enum.Font.GothamBold
  closeButton.TextSize = 16
  closeButton.Text = "X"
  closeButton.Parent = panel
  local closeCorner = Instance.new("UICorner")
  closeCorner.CornerRadius = UDim.new(0, 8)
  closeCorner.Parent = closeButton
  closeButton.Activated:Connect(function()
    setOpen(false)
  end)

  requirementsLabel = createTextLabel(
    panel,
    "Requirements",
    "Loading Status ...",
    UDim2.new(0, 18, 0, 52),
    UDim2.new(1, -36, 0, 46),
    16,
    Enum.Font.GothamBold,
    Color3.fromRGB(255, 255, 255)
  )
  bonusLabel = createTextLabel(
    panel,
    "Bonuses",
    "",
    UDim2.new(0, 18, 0, 102),
    UDim2.new(1, -36, 0, 44),
    14,
    Enum.Font.GothamBold,
    Color3.fromRGB(39, 229, 242)
  )
  createPane(
    panel,
    "ResetPane",
    "WILL BE RESET",
    "• Coins set to 0\n• All Pets, variants, Traits and Trait Items\n• All Equipment assignments\n• Cannon set to Level 1, Auto-Fire off\n• Index Progress and Claims",
    UDim2.new(0, 18, 0, 154),
    Color3.fromRGB(248, 113, 113)
  )
  createPane(
    panel,
    "KeepPane",
    "KEPT",
    "• Unlocked Pet Slots\n• Shards, Rarity Shards and Gems\n• Lifetime Hatches and Tier Record\n• Pity\n• Server/Rarity Luck and Receipts\n• Pass data, Team Slot purchases and Monetization\n• Discovered Pet Index Collection",
    UDim2.new(0.5, 6, 0, 154),
    Color3.fromRGB(52, 211, 153)
  )
  statusLabel = createTextLabel(
    panel,
    "Status",
    "",
    UDim2.new(0, 18, 0, 332),
    UDim2.new(1, -36, 0, 58),
    14,
    Enum.Font.GothamBold,
    Color3.fromRGB(253, 224, 71)
  )
  createTextLabel(
    panel,
    "CycleHint",
    "Only between Egg cycles and with no pending Rewards. The Celebration after Reward distribution counts as an intermission.",
    UDim2.new(0, 18, 0, 394),
    UDim2.new(1, -36, 0, 42),
    12,
    Enum.Font.Gotham,
    Color3.fromRGB(148, 163, 184)
  )

  confirmButton = Instance.new("TextButton")
  confirmButton.Name = "ConfirmRebirth"
  confirmButton.AnchorPoint = Vector2.new(0, 1)
  confirmButton.Position = UDim2.new(0, 18, 1, -54)
  confirmButton.Size = UDim2.new(1, -36, 0, 42)
  confirmButton.BackgroundColor3 = Color3.fromRGB(70, 78, 98)
  confirmButton.TextColor3 = Color3.fromRGB(255, 255, 255)
  confirmButton.Font = Enum.Font.GothamBold
  confirmButton.TextSize = 15
  confirmButton.Text = "LOADING STATUS"
  confirmButton.Active = false
  confirmButton.Selectable = false
  confirmButton.Parent = panel
  local confirmCorner = Instance.new("UICorner")
  confirmCorner.CornerRadius = UDim.new(0, 9)
  confirmCorner.Parent = confirmButton
  confirmButton.Activated:Connect(function()
    if not confirmButton.Active then
      return
    end
    if confirmArmed then
      performRebirth()
    else
      confirmArmed = true
      overrideMessage = nil
      renderStatus()
    end
  end)

  local footer = createTextLabel(
    panel,
    "Footer",
    "4 / E / Esc / Gamepad B: close · Two clicks to confirm",
    UDim2.new(0, 18, 1, -10),
    UDim2.new(1, -36, 0, 20),
    11,
    Enum.Font.Gotham,
    Color3.fromRGB(148, 163, 184)
  )
  footer.AnchorPoint = Vector2.new(0, 1)
  UIStyleClient.fitPanelToViewport(panel, 720, 650, 0.92, 0.86)
  UIStyleClient.styleScreen(gui, panel, UIStyleClient.Colors.Gold)
end

function RebirthClient.setOpen(open)
  setOpen(open)
end

function RebirthClient.init()
  if initialized then
    return
  end
  createInterface()
  MenuInputClient.register("Rebirth", setOpen)
  GamepadNavigationClient.register("Rebirth", function()
    if not isNearRebirthStation() then
      return false
    end
    setOpen(true)
    return true
  end)
  Remotes.waitFor("RebirthStationOpened").OnClientEvent:Connect(function()
    setOpen(true)
  end)
  UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if input.KeyCode == Enum.KeyCode.Four then
      if panel.Visible then
        setOpen(false)
      elseif not gameProcessed and isNearRebirthStation() then
        setOpen(true)
      end
      return
    end
    if panel.Visible then
      return
    end
    if not gameProcessed and input.KeyCode == Enum.KeyCode.E and isNearRebirthStation() then
      setOpen(true)
    end
  end)
  initialized = true
  print("[ColossusHatch] RebirthClient initialized")
end

return RebirthClient

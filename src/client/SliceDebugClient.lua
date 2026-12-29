local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local UIStyleClient = require(script.Parent.UIStyleClient)

local SliceDebugClient = {}
local player = Players.LocalPlayer
local stateLabel = nil
local seatButton = nil
local debugFrame = nil

local function setMessage(message)
  if stateLabel then
    stateLabel.Text = message
  end
end

local function renderState(state)
  if not stateLabel then
    return
  end
  seatButton.Text = if state.seated then "Vom Turret aufstehen" else "Auf Turret setzen"
  stateLabel.Text = string.format(
    "Cycle %d | Tier %d | Layer %d/%d\nHP %.0f/%.0f | Gesamt %.0f | HP-Pets %d\nAvg %.2f | Eff %d | Coins %d | Shards %d\nPity %d | Hatches %d | Caliber %d | FireRate %d\nTurret: %s | E sitzen/absteigen | LMB/R2/F feuern",
    state.cycleId,
    state.tier,
    state.layer,
    state.layerCount,
    state.hp,
    state.maxHP,
    state.totalHP or 0,
    state.petCount or 0,
    state.averageTier,
    state.effectiveTier,
    state.coins,
    state.shards,
    state.pity,
    state.totalHatches,
    state.caliber,
    state.fireRate,
    if state.seated then "Ja" else "Nein"
  )
end

local function refresh()
  local ok, state = pcall(function()
    return Remotes.waitFor("RequestState"):InvokeServer({})
  end)
  if ok and state then
    renderState(state)
  end
  return ok, state
end

local function toggleSeat()
  local ok, result = pcall(function()
    return Remotes.waitFor("ToggleTurretSeat"):InvokeServer({})
  end)
  if not ok then
    setMessage("SeatUnavailable: " .. tostring(result))
    return
  end
  task.spawn(refresh)
  if result.ok then
    return
  end
  local messages = {
    TooFar = "Geh näher an deinen Turret",
    SeatOccupied = "Der Sitz ist bereits belegt",
    SeatCooldown = "Roblox-Sitzpause: kurz warten und erneut versuchen",
    DismountFailed = "Absteigen nicht bestätigt (Details im Server-Output)",
    NoCharacter = "Dein Charakter ist noch nicht bereit",
  }
  setMessage(messages[result.reason] or result.reason or "Sitzen fehlgeschlagen")
end

local function submitStarterEgg()
  local ok, result = pcall(function()
    return Remotes.waitFor("SubmitEgg"):InvokeServer({ eggId = "BasicEgg" })
  end)
  if ok and result.ok then
    refresh()
  elseif ok then
    setMessage("SubmitEgg: " .. tostring(result.reason))
  end
end

local function upgradeCaliber()
  local ok, result = pcall(function()
    return Remotes.waitFor("UpgradeCannon"):InvokeServer({ upgrade = "Caliber" })
  end)
  if ok and result.ok then
    refresh()
  elseif ok then
    setMessage("Upgrade: " .. tostring(result.reason))
  end
end

local function button(parent, name, text, position, callback)
  local instance = Instance.new("TextButton")
  instance.Name = name
  instance.Text = text
  instance.Size = UDim2.new(0, 220, 0, 34)
  instance.Position = position
  instance.BackgroundColor3 = Color3.fromRGB(79, 70, 229)
  instance.TextColor3 = Color3.fromRGB(255, 255, 255)
  instance.Font = Enum.Font.GothamBold
  instance.TextSize = 14
  instance.Parent = parent
  instance.Activated:Connect(callback)
  return instance
end

local function setOpen(open)
  if not debugFrame then
    return
  end
  debugFrame.Visible = open
  if open then
    task.spawn(refresh)
  end
end

local function createDebugGui()
  local playerGui = player:WaitForChild("PlayerGui")
  local gui = Instance.new("ScreenGui")
  gui.Name = "ColossusHatchDebug"
  gui.ResetOnSpawn = false
  gui.DisplayOrder = 15
  gui.Parent = playerGui

  local frame = Instance.new("Frame")
  debugFrame = frame
  frame.Size = UDim2.new(0, 260, 0, 300)
  frame.Position = UDim2.new(0, 16, 1, -316)
  frame.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
  frame.BackgroundTransparency = 0.15
  frame.Visible = false
  frame.Parent = gui
  local frameCorner = Instance.new("UICorner")
  frameCorner.CornerRadius = UDim.new(0, 10)
  frameCorner.Parent = frame
  local frameStroke = Instance.new("UIStroke")
  frameStroke.Color = Color3.fromRGB(139, 92, 246)
  frameStroke.Transparency = 0.35
  frameStroke.Parent = frame
  local frameGradient = Instance.new("UIGradient")
  frameGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 41, 59)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 10, 24)),
  })
  frameGradient.Rotation = 90
  frameGradient.Parent = frame

  local closeButton = Instance.new("TextButton")
  closeButton.Name = "Close"
  closeButton.AnchorPoint = Vector2.new(1, 0)
  closeButton.Position = UDim2.new(1, -8, 0, 8)
  closeButton.Size = UDim2.new(0, 28, 0, 28)
  closeButton.BackgroundColor3 = Color3.fromRGB(100, 116, 139)
  closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
  closeButton.Font = Enum.Font.GothamBold
  closeButton.TextSize = 14
  closeButton.Text = "X"
  closeButton.Parent = frame
  closeButton.Activated:Connect(function()
    setOpen(false)
  end)

  stateLabel = Instance.new("TextLabel")
  stateLabel.Name = "State"
  stateLabel.Size = UDim2.new(1, -48, 0, 100)
  stateLabel.Position = UDim2.new(0, 8, 0, 8)
  stateLabel.BackgroundTransparency = 1
  stateLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
  stateLabel.TextXAlignment = Enum.TextXAlignment.Left
  stateLabel.TextYAlignment = Enum.TextYAlignment.Top
  stateLabel.Font = Enum.Font.Gotham
  stateLabel.TextSize = 13
  stateLabel.Text = "Waiting for server..."
  stateLabel.Parent = frame

  seatButton = button(frame, "Seat", "Auf Turret setzen", UDim2.new(0, 20, 0, 110), toggleSeat)
  button(frame, "Submit", "Submit Commun Egg", UDim2.new(0, 20, 0, 150), submitStarterEgg)
  button(frame, "Upgrade", "Upgrade Caliber", UDim2.new(0, 20, 0, 190), upgradeCaliber)
  button(frame, "Refresh", "Refresh", UDim2.new(0, 20, 0, 230), refresh)

  Remotes.waitFor("StateChanged").OnClientEvent:Connect(renderState)
  Remotes.waitFor("Notice").OnClientEvent:Connect(function(notice)
    setMessage(notice.code .. ": " .. notice.message)
  end)
  UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if input.KeyCode == Enum.KeyCode.F3 and not gameProcessed then
      setOpen(not debugFrame.Visible)
    end
  end)
  task.spawn(refresh)
  UIStyleClient.styleScreen(gui, debugFrame, UIStyleClient.Colors.Purple)
end

function SliceDebugClient.toggle()
  setOpen(not SliceDebugClient.isOpen())
end

function SliceDebugClient.isOpen()
  return debugFrame ~= nil and debugFrame.Visible
end

function SliceDebugClient.init()
  createDebugGui()
end

return SliceDebugClient

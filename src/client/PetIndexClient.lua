local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local Remotes = require(Shared.Remotes)
local MenuInputClient = require(script.Parent.MenuInputClient)
local UIStyleClient = require(script.Parent.UIStyleClient)
local UIPetCardClient = require(script.Parent.UIPetCardClient)
local GamepadNavigationClient = require(script.Parent.GamepadNavigationClient)

local PetIndexClient = {}
local player = Players.LocalPlayer
local panel = nil
local summaryLabel = nil
local statusLabel = nil
local list = nil
local closeButton = nil
local latestSnapshot = nil
local initialized = false
local render = nil
local applySnapshot = nil

local reasonMessages = {
  InvalidData = "Index data is currently unavailable.",
  InvalidPayload = "Invalid Index request.",
  Unavailable = "The Pet Index is currently unavailable.",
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

local function setStatus(message)
  if statusLabel then
    statusLabel.Text = message
  end
end

local function createRow(parent, name, height, layoutOrder, accent)
  local row = Instance.new("Frame")
  row.Name = name
  row.Size = UDim2.new(1, -8, 0, height)
  row.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
  row.BackgroundTransparency = 0.08
  row.BorderSizePixel = 0
  row.LayoutOrder = layoutOrder
  row.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 9)
  corner.Parent = row
  local stroke = Instance.new("UIStroke")
  stroke.Color = accent
  stroke.Transparency = 0.5
  stroke.Parent = row
  return row
end

local function createSection(parent, text, layoutOrder)
  local label = createTextLabel(
    parent,
    "Section_" .. tostring(layoutOrder),
    text,
    UDim2.new(0, 12, 0, 4),
    UDim2.new(1, -24, 0, 28),
    15,
    Enum.Font.GothamBold,
    Color3.fromRGB(247, 200, 67)
  )
  label.LayoutOrder = layoutOrder
end

local function renderContent()
  if not list or not latestSnapshot then
    return
  end
  for _, child in ipairs(list:GetChildren()) do
    child:Destroy()
  end
  local layout = Instance.new("UIListLayout")
  layout.Padding = UDim.new(0, 7)
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Parent = list
  summaryLabel.Text = string.format(
    "Collection %d / %d (%d %%) · Rebirth Progress %d / %d (%d %%)",
    latestSnapshot.collectionCount,
    latestSnapshot.collectionTotal,
    latestSnapshot.collectionPercent,
    latestSnapshot.progressCount,
    latestSnapshot.progressTotal,
    latestSnapshot.progressPercent
  )
  createSection(
    list,
    string.format(
      "PET COLLECTION · %d ACTIVE PETS + %d LEGACY",
      latestSnapshot.progressTotal,
      latestSnapshot.collectionTotal - latestSnapshot.progressTotal
    ),
    0
  )
  for index, pet in ipairs(latestSnapshot.pets) do
    local accent = if pet.discovered then Color3.fromRGB(52, 211, 153) else Color3.fromRGB(71, 85, 105)
    local row = createRow(list, "Pet_" .. pet.petId, 62, index, accent)
    local portrait = UIPetCardClient.createPetViewport(
      row,
      { petId = pet.petId, variant = "Base", discovered = pet.discovered },
      "PetViewport",
      UDim2.new(0, 8, 0.5, 0),
      UDim2.new(0, 48, 0, 48)
    )
    portrait.AnchorPoint = Vector2.new(0, 0.5)
    createTextLabel(
      row,
      "Name",
      if pet.discovered
        then pet.displayName .. (if pet.legacy then " · Legacy" else "")
        else if pet.legacy then "??? · Legacy" else "??? · Undiscovered",
      UDim2.new(0, 60, 0, 7),
      UDim2.new(1, -72, 0, 23),
      15,
      Enum.Font.GothamBold,
      if pet.discovered then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(148, 163, 184)
    )
    createTextLabel(
      row,
      "Details",
      if pet.legacy
        then if pet.discovered
          then string.format(
            "%s · %d Hatch%s · Legacy stock, no Active Pool Progress",
            pet.element,
            pet.hatchCount,
            if pet.hatchCount == 1 then "" else "es"
          )
          else "Legacy Pet from old stock; not in active Egg Pools"
        elseif pet.discovered then string.format(
          "%s · %d Hatch%s · This Rebirth: %s",
          pet.element,
          pet.hatchCount,
          if pet.hatchCount == 1 then "" else "es",
          if pet.progressDiscovered then "recorded" else "still pending"
        )
        else "Discover by destroying a Boss Egg",
      UDim2.new(0, 60, 0, 33),
      UDim2.new(1, -72, 0, 20),
      12,
      Enum.Font.Gotham,
      Color3.fromRGB(203, 213, 225)
    )
  end
end

render = function()
  renderContent()
  if panel then
    UIStyleClient.styleRenderedTree(panel)
  end
end

function applySnapshot(snapshot)
  if
    type(snapshot) ~= "table"
    or not snapshot.ok
    or type(snapshot.pets) ~= "table"
    or type(snapshot.milestones) ~= "table"
  then
    return
  end
  latestSnapshot = snapshot
  if panel and panel.Visible then
    render()
  end
end

local function refreshSnapshot()
  local ok, response = pcall(function()
    return Remotes.waitFor("RequestPetIndex"):InvokeServer({})
  end)
  if ok and response then
    if response.ok then
      applySnapshot(response)
    else
      setStatus(reasonMessages[response.reason] or tostring(response.reason))
    end
  elseif not ok then
    setStatus("Connection error: " .. tostring(response))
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
    MenuInputClient.open("PetIndex")
    panel.Visible = true
    GuiService.AutoSelectGuiEnabled = UserInputService.GamepadEnabled
    GuiService.SelectedObject = closeButton
    render()
    setStatus("The Collection is kept through Rebirth; Progress and Claims start over.")
    task.spawn(refreshSnapshot)
    return
  end
  if not panel.Visible and not MenuInputClient.isOpen("PetIndex") then
    return
  end
  panel.Visible = false
  GuiService.AutoSelectGuiEnabled = false
  GuiService.SelectedObject = nil
  MenuInputClient.close("PetIndex")
end

local function isNearIndexWall()
  local world = workspace:FindFirstChild("ColossusHatch-World")
  local wall = world and world:FindFirstChild("IndexWall") or nil
  local console = wall and wall:FindFirstChild("IndexWallConsole", true) or wall and wall.PrimaryPart or nil
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  return root ~= nil
    and console ~= nil
    and (root.Position - console.Position).Magnitude <= GameConfig.PetIndexStation.PromptDistance
end

local function createInterface()
  local gui = Instance.new("ScreenGui")
  gui.Name = "PetIndexUI"
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.DisplayOrder = 57
  gui.Parent = player:WaitForChild("PlayerGui")
  panel = Instance.new("Frame")
  panel.Name = "PetIndexPanel"
  panel.Active = true
  panel.AnchorPoint = Vector2.new(0.5, 0.5)
  panel.Position = UDim2.new(0.5, 0, 0.5, 0)
  panel.Size = UDim2.new(0.94, 0, 0.92, 0)
  panel.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
  panel.BackgroundTransparency = 0.04
  panel.BorderSizePixel = 0
  panel.Visible = false
  panel.Parent = gui
  local panelCorner = Instance.new("UICorner")
  panelCorner.CornerRadius = UDim.new(0, 12)
  panelCorner.Parent = panel
  local panelStroke = Instance.new("UIStroke")
  panelStroke.Color = Color3.fromRGB(39, 229, 242)
  panelStroke.Thickness = 2
  panelStroke.Parent = panel
  local sizeConstraint = Instance.new("UISizeConstraint")
  sizeConstraint.MaxSize = Vector2.new(850, 650)
  sizeConstraint.Parent = panel
  local title = createTextLabel(
    panel,
    "Title",
    "PET INDEX",
    UDim2.new(0, 18, 0, 12),
    UDim2.new(1, -90, 0, 34),
    24,
    Enum.Font.GothamBold,
    Color3.fromRGB(39, 229, 242)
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
  summaryLabel = createTextLabel(
    panel,
    "Summary",
    "Loading Index ...",
    UDim2.new(0, 18, 0, 52),
    UDim2.new(1, -36, 0, 28),
    15,
    Enum.Font.GothamBold,
    Color3.fromRGB(247, 200, 67)
  )
  createTextLabel(
    panel,
    "Rules",
    "5/E/Esc/B: close · Current Pet Collection · Rebirth Milestones: Quests",
    UDim2.new(0, 18, 0, 80),
    UDim2.new(1, -36, 0, 22),
    11,
    Enum.Font.Gotham,
    Color3.fromRGB(148, 163, 184)
  )
  statusLabel = createTextLabel(
    panel,
    "Status",
    "",
    UDim2.new(0, 18, 0, 104),
    UDim2.new(1, -36, 0, 24),
    11,
    Enum.Font.GothamBold,
    Color3.fromRGB(165, 180, 252)
  )
  list = Instance.new("ScrollingFrame")
  list.Name = "PetIndexList"
  list.Position = UDim2.new(0, 12, 0, 136)
  list.Size = UDim2.new(1, -24, 1, -148)
  list.BackgroundColor3 = Color3.fromRGB(2, 6, 23)
  list.BackgroundTransparency = 0.2
  list.BorderSizePixel = 0
  list.ScrollBarThickness = 6
  list.AutomaticCanvasSize = Enum.AutomaticSize.Y
  list.CanvasSize = UDim2.new()
  list.Parent = panel
  UIStyleClient.fitPanelToViewport(panel, 850, 620, 0.94, 0.88)
  UIStyleClient.styleScreen(gui, panel, UIStyleClient.Colors.Cyan)
end

function PetIndexClient.setOpen(open)
  setOpen(open)
end

function PetIndexClient.init()
  if initialized then
    return
  end
  createInterface()
  MenuInputClient.register("PetIndex", setOpen)
  GamepadNavigationClient.register("PetIndex", function()
    if not isNearIndexWall() then
      return false
    end
    setOpen(true)
    return true
  end)
  Remotes.waitFor("PetIndexStationOpened").OnClientEvent:Connect(function()
    setOpen(true)
  end)
  Remotes.waitFor("PetIndexChanged").OnClientEvent:Connect(applySnapshot)
  UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if input.KeyCode == Enum.KeyCode.Five then
      if panel.Visible then
        setOpen(false)
      elseif not gameProcessed and isNearIndexWall() then
        setOpen(true)
      end
      return
    end
    if panel.Visible then
      return
    end
    if not gameProcessed and input.KeyCode == Enum.KeyCode.E and isNearIndexWall() then
      setOpen(true)
    end
  end)
  initialized = true
  task.spawn(refreshSnapshot)
  print("[ColossusHatch] PetIndexClient initialized")
end

return PetIndexClient

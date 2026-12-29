local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local InterfaceShellMath = require(Shared.InterfaceShellMath)
local Remotes = require(Shared.Remotes)
local MenuInputClient = require(script.Parent.MenuInputClient)
local UIStyleClient = require(script.Parent.UIStyleClient)

local QuestClient = {}
local player = Players.LocalPlayer
local C = UIStyleClient.Colors
local Orange = Color3.fromRGB(249, 115, 22)
local panel = nil
local closeButton = nil
local list = nil
local statusLabel = nil
local tabButtons = {}
local activeTab = "Daily"
local latestSnapshot = nil
local initialized = false
local requestInFlight = false
local claimInFlight = {}
local openGeneration = 0
local onSnapshot = nil
local renderQuests = nil
local requestSnapshot = nil
local claimReward = nil
local setActiveTab = nil

local function addCorner(instance, radius)
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, radius)
  corner.Parent = instance
end

local function addStroke(instance, color, thickness)
  local stroke = Instance.new("UIStroke")
  stroke.Color = color or C.Outline
  stroke.Thickness = thickness or 3
  stroke.Parent = instance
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

local function makeButton(parent, name, text, position, size, accent)
  local button = Instance.new("TextButton")
  button.Name = name
  button.Position = position
  button.Size = size
  button.BackgroundColor3 = accent or C.Cyan
  button.BorderSizePixel = 0
  button.AutoButtonColor = false
  button.Font = Enum.Font.GothamBold
  button.TextSize = 13
  button.TextColor3 = C.Text
  button.TextStrokeColor3 = C.Outline
  button.TextStrokeTransparency = 0.1
  button.TextWrapped = true
  button.Text = text
  button.Parent = parent
  addCorner(button, 9)
  addStroke(button, C.Outline, 2)
  return button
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
  addCorner(frame, 10)
  addStroke(frame, C.Outline, 2)
  local header = Instance.new("Frame")
  header.Name = "AccentHeader"
  header.BackgroundColor3 = accent or C.Cyan
  header.BorderSizePixel = 0
  header.Size = UDim2.new(1, 0, 0, 5)
  header.Parent = frame
  addCorner(header, 3)
  return frame
end

local function setStatus(text, color)
  if statusLabel then
    statusLabel.Text = tostring(text or "")
    statusLabel.TextColor3 = color or C.Muted
  end
end

local function updateTabButtons()
  for tabId, button in pairs(tabButtons) do
    local active = tabId == activeTab
    button.BackgroundColor3 = if active then Orange else C.PanelLight
    button.TextColor3 = if active then C.Text else C.Muted
  end
end

local function notifySnapshot()
  if onSnapshot and latestSnapshot then
    local ok, err = pcall(onSnapshot, latestSnapshot)
    if not ok then
      warn("[Quests] Snapshot callback failed: " .. tostring(err))
    end
  end
end

renderQuests = function()
  if not list then
    return
  end
  for _, child in ipairs(list:GetChildren()) do
    if child:IsA("GuiObject") then
      child:Destroy()
    end
  end
  updateTabButtons()
  if not latestSnapshot or latestSnapshot.ok ~= true then
    setStatus("Quests werden geladen ...", C.Muted)
    return
  end
  local group = latestSnapshot.groups and latestSnapshot.groups[activeTab]
  if not group then
    setStatus("Quest-Gruppe nicht verfügbar.", C.Red)
    return
  end
  local claimableCount = 0
  for _, quest in ipairs(group.quests) do
    if quest.claimable then
      claimableCount += 1
    end
  end
  setStatus(
    string.format("%d von %d Belohnungen bereit · %s", claimableCount, #group.quests, group.resetLabel),
    C.Gold
  )
  for index, quest in ipairs(group.quests) do
    local accent = if quest.claimed then C.PanelLight elseif quest.claimable then C.Green else C.Cyan
    local row = makePanel(list, "Quest_" .. quest.id, UDim2.new(), UDim2.new(1, -8, 0, 110), accent)
    row.LayoutOrder = index
    makeLabel(row, "Name", quest.name, UDim2.new(0, 12, 0, 8), UDim2.new(0.58, -18, 0, 28), 16, C.Text)
    local reward =
      makeLabel(row, "Reward", quest.rewardText, UDim2.new(0.58, 0, 0, 8), UDim2.new(0.42, -24, 0, 28), 12, C.Gold)
    reward.TextXAlignment = Enum.TextXAlignment.Right
    local description =
      makeLabel(row, "Description", quest.description, UDim2.new(0, 12, 0, 38), UDim2.new(1, -24, 0, 26), 12, C.Muted)
    description.TextYAlignment = Enum.TextYAlignment.Top
    local bar = Instance.new("Frame")
    bar.Name = "ProgressBar"
    bar.BackgroundColor3 = C.Background
    bar.BorderSizePixel = 0
    bar.Position = UDim2.new(0, 12, 0, 72)
    bar.Size = UDim2.new(1, -150, 0, 16)
    bar.Parent = row
    addCorner(bar, 7)
    local ratio = if quest.target > 0 then math.clamp(quest.progress / quest.target, 0, 1) else 0
    local fill = Instance.new("Frame")
    fill.Name = "ProgressFill"
    fill.BackgroundColor3 = accent
    fill.BorderSizePixel = 0
    fill.Size = UDim2.new(ratio, 0, 1, 0)
    fill.Parent = bar
    addCorner(fill, 7)
    local progress = makeLabel(
      bar,
      "Progress",
      string.format("%d/%d", quest.progress, quest.target),
      UDim2.new(0, 6, 0, 0),
      UDim2.new(1, -12, 1, 0),
      10,
      C.Text
    )
    progress.TextXAlignment = Enum.TextXAlignment.Center
    local claiming = claimInFlight[quest.id] == true
    local enabled = quest.claimable and not claiming
    local text = if quest.claimed
      then "ABGEHOLT"
      elseif claiming then "LÄDT ..."
      elseif quest.claimable then "BELOHNING"
      else "IN ARBEIT"
    local claim = makeButton(
      row,
      "Claim_" .. quest.id,
      text,
      UDim2.new(1, -126, 0, 70),
      UDim2.new(0, 116, 0, 34),
      if enabled then C.Green else C.PanelLight
    )
    claim.TextSize = 11
    claim.Active = enabled
    claim.Selectable = enabled
    claim.AutoButtonColor = enabled
    claim.Activated:Connect(function()
      if quest.claimable and not claimInFlight[quest.id] and claimReward then
        claimReward(quest.id)
      end
    end)
  end
  UIStyleClient.styleRenderedTree(list)
  notifySnapshot()
end

claimReward = function(questId)
  if claimInFlight[questId] then
    return
  end
  claimInFlight[questId] = true
  renderQuests()
  local ok, response = pcall(function()
    return Remotes.waitFor("ClaimQuestReward"):InvokeServer({ questId = questId })
  end)
  claimInFlight[questId] = nil
  if ok and type(response) == "table" and response.ok then
    if response.snapshot then
      latestSnapshot = response.snapshot
    end
    renderQuests()
    setStatus("Belohnung gutgeschrieben: " .. tostring(response.rewardText), C.Green)
    return
  end
  if requestSnapshot then
    requestSnapshot()
  end
  local reason = if ok and type(response) == "table" then response.reason or "Unavailable" else "Unavailable"
  setStatus("Claim abgelehnt: " .. tostring(reason), C.Red)
end

requestSnapshot = function()
  if requestInFlight or not panel or not panel.Visible then
    return
  end
  requestInFlight = true
  local generation = openGeneration
  local ok, snapshot = pcall(function()
    return Remotes.waitFor("RequestQuests"):InvokeServer({})
  end)
  requestInFlight = false
  if generation ~= openGeneration then
    return
  end
  if ok and type(snapshot) == "table" then
    latestSnapshot = snapshot
  else
    latestSnapshot = nil
  end
  renderQuests()
  if not ok then
    setStatus("Quests konnten nicht geladen werden.", C.Red)
  elseif type(snapshot) == "table" and snapshot.ok == false then
    setStatus("Quests abgelehnt: " .. tostring(snapshot.reason or "Unavailable"), C.Red)
  end
end

setActiveTab = function(tabId)
  for _, tab in ipairs(InterfaceShellMath.QuestTabs) do
    if tab.Id == tabId and tab.Enabled then
      activeTab = tabId
      renderQuests()
      if not latestSnapshot then
        requestSnapshot()
      end
      return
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
    openGeneration += 1
    MenuInputClient.open("Quests")
    panel.Visible = true
    GuiService.AutoSelectGuiEnabled = UserInputService.GamepadEnabled
    GuiService.SelectedObject = closeButton
    requestSnapshot()
    return
  end
  if not panel.Visible and not MenuInputClient.isOpen("Quests") then
    return
  end
  openGeneration += 1
  panel.Visible = false
  GuiService.AutoSelectGuiEnabled = false
  GuiService.SelectedObject = nil
  MenuInputClient.close("Quests")
end

local function createInterface()
  local gui = Instance.new("ScreenGui")
  gui.Name = "ColossusHatchQuests"
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.DisplayOrder = 58
  gui.Parent = player:WaitForChild("PlayerGui")
  panel = makePanel(gui, "QuestsPanel", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.92, 0, 0.86, 0), Orange)
  panel.AnchorPoint = Vector2.new(0.5, 0.5)
  panel.Active = true
  panel.Visible = false
  local constraint = Instance.new("UISizeConstraint")
  constraint.MaxSize = Vector2.new(760, 540)
  constraint.Parent = panel
  makeLabel(panel, "Title", "QUESTS", UDim2.new(0, 20, 0, 14), UDim2.new(1, -92, 0, 34), 23, C.Text)
  closeButton = makeButton(panel, "Close", "X", UDim2.new(1, -62, 0, 14), UDim2.new(0, 42, 0, 34), C.Red)
  closeButton.Activated:Connect(function()
    setOpen(false)
  end)
  makeLabel(
    panel,
    "Subtitle",
    "Daily: täglich 00:00 UTC · Weekly: montags 00:00 UTC · Normal: persistent",
    UDim2.new(0, 20, 0, 52),
    UDim2.new(1, -40, 0, 28),
    12,
    C.Gold
  )
  local tabRow = Instance.new("Frame")
  tabRow.Name = "QuestTabs"
  tabRow.BackgroundTransparency = 1
  tabRow.BorderSizePixel = 0
  tabRow.Position = UDim2.new(0, 20, 0, 88)
  tabRow.Size = UDim2.new(1, -40, 0, 40)
  tabRow.Parent = panel
  for index, tab in ipairs(InterfaceShellMath.QuestTabs) do
    local button = makeButton(
      tabRow,
      "Tab_Quest_" .. tab.Id,
      tab.Label,
      UDim2.new((index - 1) / 3, 4, 0, 0),
      UDim2.new(1 / 3, -8, 1, 0),
      C.PanelLight
    )
    button.Active = tab.Enabled
    button.Selectable = tab.Enabled
    button.TextSize = 12
    button.Activated:Connect(function()
      setActiveTab(tab.Id)
    end)
    tabButtons[tab.Id] = button
  end
  statusLabel = makeLabel(
    panel,
    "Status",
    "Quests werden geladen ...",
    UDim2.new(0, 20, 0, 134),
    UDim2.new(1, -40, 0, 24),
    12,
    C.Muted
  )
  list = Instance.new("ScrollingFrame")
  list.Name = "QuestList"
  list.Position = UDim2.new(0, 20, 0, 164)
  list.Size = UDim2.new(1, -40, 1, -204)
  list.BackgroundColor3 = C.Background
  list.BackgroundTransparency = 0.2
  list.BorderSizePixel = 0
  list.ScrollBarThickness = 6
  list.AutomaticCanvasSize = Enum.AutomaticSize.Y
  list.CanvasSize = UDim2.new()
  list.Parent = panel
  local layout = Instance.new("UIListLayout")
  layout.Padding = UDim.new(0, 8)
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Parent = list
  local footer = makeLabel(
    panel,
    "Footer",
    "Esc / B / X schließen · Fortschritte und Belohnungen werden serverseitig geprüft.",
    UDim2.new(0, 20, 1, -32),
    UDim2.new(1, -40, 0, 24),
    11,
    C.Muted
  )
  footer.TextXAlignment = Enum.TextXAlignment.Center
  updateTabButtons()
  UIStyleClient.styleScreen(gui, panel, Orange)
end

function QuestClient.setOpen(open)
  setOpen(open == true)
end

function QuestClient.init(options)
  if initialized then
    return
  end
  initialized = true
  onSnapshot = options and options.onSnapshot or nil
  createInterface()
  MenuInputClient.register("Quests", setOpen)
  Remotes.waitFor("QuestChanged").OnClientEvent:Connect(function(snapshot)
    latestSnapshot = snapshot
    if panel.Visible then
      renderQuests()
    else
      notifySnapshot()
    end
  end)
  for _, eventName in ipairs({ "HatchResult", "LayerBroken", "InventoryChanged", "StateChanged", "PetIndexChanged" }) do
    Remotes.waitFor(eventName).OnClientEvent:Connect(function()
      if panel.Visible and not requestInFlight then
        requestSnapshot()
      end
    end)
  end
end

return QuestClient

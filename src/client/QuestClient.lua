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
local subtitleLabel = nil
local tabButtons = {}
local activeTab = "Daily"
local latestSnapshot = nil
local latestIndexSnapshot = nil
local initialized = false
local requestInFlight = false
local indexRequestInFlight = false
local indexClaimInFlight = false
local indexClaimId = nil
local claimInFlight = {}
local openGeneration = 0
local onSnapshot = nil
local renderQuests = nil
local requestSnapshot = nil
local requestIndexSnapshot = nil
local claimReward = nil
local claimIndexReward = nil
local setActiveTab = nil

local indexReasonMessages = {
  InvalidData = "Index data is currently unavailable.",
  InvalidPayload = "Invalid Index request.",
  InvalidReward = "This Reward is configured incorrectly.",
  Unavailable = "Rebirth Milestones are currently unavailable.",
  UnknownMilestone = "Unknown Milestone.",
  AlreadyClaimed = "This Reward was already claimed in the current Rebirth round.",
  MilestoneLocked = "This Milestone requires more different active Pets in the current Rebirth round.",
  TooFar = "Move closer to the Index Wall Console.",
  ClaimInFlight = "A Reward is already being processed.",
}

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
  if subtitleLabel then
    subtitleLabel.Text = if activeTab == "Rebirth"
      then "Rebirth Milestones · Progress and Claims reset after Rebirth."
      else "Daily: 00:00 UTC · Weekly: Mondays 00:00 UTC · Normal: persistent"
  end
  for tabId, button in pairs(tabButtons) do
    local active = tabId == activeTab
    button.BackgroundColor3 = if active then C.Cyan else C.PanelLight
    button.TextColor3 = C.Text
    UIStyleClient.refreshTextContrast(button)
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

local function renderRebirthMilestones()
  if not latestIndexSnapshot then
    setStatus("Loading Rebirth Milestones ...", C.Muted)
    return
  end
  if latestIndexSnapshot.ok ~= true then
    local reason = latestIndexSnapshot.reason or "Unavailable"
    setStatus(indexReasonMessages[reason] or tostring(reason), C.Red)
    return
  end
  local milestones = latestIndexSnapshot.milestones
  if type(milestones) ~= "table" then
    setStatus("Rebirth Milestones are currently unavailable.", C.Red)
    return
  end
  local claimedCount = 0
  for _, milestone in ipairs(milestones) do
    if milestone.claimed then
      claimedCount += 1
    end
  end
  setStatus(
    string.format(
      "Rebirth Progress %d / %d (%d %%) · %d / %d claimed",
      latestIndexSnapshot.progressCount or 0,
      latestIndexSnapshot.progressTotal or 0,
      latestIndexSnapshot.progressPercent or 0,
      claimedCount,
      #milestones
    ),
    C.Gold
  )
  local section = makeLabel(
    list,
    "Section_Rebirth",
    "REBIRTH MILESTONES · CLAIM AGAIN AFTER REBIRTH",
    UDim2.new(0, 12, 0, 4),
    UDim2.new(1, -24, 0, 28),
    15,
    C.Gold
  )
  section.LayoutOrder = 0
  section.TextScaled = true
  section.TextWrapped = false
  local sectionConstraint = Instance.new("UITextSizeConstraint")
  sectionConstraint.MinTextSize = 11
  sectionConstraint.MaxTextSize = 15
  sectionConstraint.Parent = section
  for index, milestone in ipairs(milestones) do
    local accent = if milestone.claimed then C.Green elseif milestone.canClaim then C.Gold else C.Cyan
    local row = makePanel(list, "Milestone_" .. milestone.id, UDim2.new(), UDim2.new(1, -8, 0, 110), accent)
    row.LayoutOrder = index
    makeLabel(
      row,
      "Name",
      string.format("%s · %d different active Pets", milestone.name, milestone.requiredUnique or 0),
      UDim2.new(0, 12, 0, 8),
      UDim2.new(0.58, -18, 0, 28),
      16,
      C.Text
    )
    local reward =
      makeLabel(row, "Reward", milestone.rewardText, UDim2.new(0.58, 0, 0, 8), UDim2.new(0.42, -24, 0, 28), 12, C.Gold)
    reward.TextXAlignment = Enum.TextXAlignment.Right
    local description = makeLabel(
      row,
      "Description",
      "Active Pets in the current Rebirth round · Claim again after Rebirth.",
      UDim2.new(0, 12, 0, 38),
      UDim2.new(1, -24, 0, 26),
      12,
      C.Muted
    )
    description.TextYAlignment = Enum.TextYAlignment.Top
    local bar = Instance.new("Frame")
    bar.Name = "ProgressBar"
    bar.BackgroundColor3 = C.Background
    bar.BorderSizePixel = 0
    bar.Position = UDim2.new(0, 12, 0, 72)
    bar.Size = UDim2.new(1, -150, 0, 16)
    bar.Parent = row
    addCorner(bar, 7)
    local required = milestone.requiredUnique or 0
    local progress = math.min(latestIndexSnapshot.progressCount or 0, required)
    local ratio = if required > 0 then math.clamp(progress / required, 0, 1) else 0
    local fill = Instance.new("Frame")
    fill.Name = "ProgressFill"
    fill.BackgroundColor3 = accent
    fill.BorderSizePixel = 0
    fill.Size = UDim2.new(ratio, 0, 1, 0)
    fill.Parent = bar
    addCorner(fill, 7)
    local progressLabel = makeLabel(
      bar,
      "Progress",
      string.format("%d/%d", progress, required),
      UDim2.new(0, 6, 0, 0),
      UDim2.new(1, -12, 1, 0),
      10,
      C.Text
    )
    progressLabel.TextXAlignment = Enum.TextXAlignment.Center
    local claiming = indexClaimInFlight and indexClaimId == milestone.id
    local enabled = milestone.canClaim and not indexClaimInFlight
    local text = if milestone.claimed
      then "CLAIMED"
      elseif claiming then "LOADING ..."
      elseif milestone.canClaim then "CLAIM"
      else "LOCKED"
    local claim = makeButton(
      row,
      "Claim_" .. milestone.id,
      text,
      UDim2.new(1, -126, 0, 70),
      UDim2.new(0, 116, 0, 34),
      if enabled then C.Green elseif milestone.claimed then C.PanelLight else C.LockedGrey
    )
    claim.TextSize = 11
    claim.Active = enabled
    claim.Selectable = enabled
    claim.AutoButtonColor = enabled
    claim.Activated:Connect(function()
      if milestone.canClaim and not indexClaimInFlight and claimIndexReward then
        claimIndexReward(milestone.id)
      end
    end)
  end
  UIStyleClient.styleRenderedTree(list)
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
  if activeTab == "Rebirth" then
    renderRebirthMilestones()
    return
  end
  if not latestSnapshot or latestSnapshot.ok ~= true then
    setStatus("Loading Quests ...", C.Muted)
    return
  end
  local group = latestSnapshot.groups and latestSnapshot.groups[activeTab]
  if not group then
    setStatus("Quest group unavailable.", C.Red)
    return
  end
  local claimableCount = 0
  for _, quest in ipairs(group.quests) do
    if quest.claimable then
      claimableCount += 1
    end
  end
  setStatus(string.format("%d of %d rewards ready · %s", claimableCount, #group.quests, group.resetLabel), C.Gold)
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
      then "CLAIMED"
      elseif claiming then "LOADING ..."
      elseif quest.claimable then "CLAIM"
      else "IN PROGRESS"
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
    setStatus("Reward credited: " .. tostring(response.rewardText), C.Green)
    return
  end
  if requestSnapshot then
    requestSnapshot()
  end
  local reason = if ok and type(response) == "table" then response.reason or "Unavailable" else "Unavailable"
  setStatus("Claim rejected: " .. tostring(reason), C.Red)
end

claimIndexReward = function(milestoneId)
  if indexClaimInFlight then
    return
  end
  indexClaimInFlight = true
  indexClaimId = milestoneId
  renderQuests()
  local ok, response = pcall(function()
    return Remotes.waitFor("ClaimPetIndexReward"):InvokeServer({ milestoneId = milestoneId })
  end)
  indexClaimInFlight = false
  indexClaimId = nil
  if ok and type(response) == "table" and response.ok then
    if response.snapshot then
      latestIndexSnapshot = response.snapshot
    end
    renderQuests()
    setStatus("Reward credited: " .. tostring(response.rewardText or "Reward"), C.Green)
    return
  end
  renderQuests()
  local reason = if ok and type(response) == "table" then response.reason or "Unavailable" else "Unavailable"
  local message = indexReasonMessages[reason] or ("Claim rejected: " .. tostring(reason))
  setStatus(message, C.Red)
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
    setStatus("Quests could not be loaded.", C.Red)
  elseif type(snapshot) == "table" and snapshot.ok == false then
    setStatus("Quests rejected: " .. tostring(snapshot.reason or "Unavailable"), C.Red)
  end
end

requestIndexSnapshot = function()
  if indexRequestInFlight or not panel or not panel.Visible or activeTab ~= "Rebirth" then
    return
  end
  indexRequestInFlight = true
  local generation = openGeneration
  local ok, snapshot = pcall(function()
    return Remotes.waitFor("RequestPetIndex"):InvokeServer({})
  end)
  indexRequestInFlight = false
  if generation ~= openGeneration or activeTab ~= "Rebirth" then
    return
  end
  if ok and type(snapshot) == "table" then
    latestIndexSnapshot = snapshot
  else
    latestIndexSnapshot = nil
  end
  renderQuests()
  if not ok then
    setStatus("Rebirth Milestones could not be loaded.", C.Red)
  elseif type(snapshot) == "table" and snapshot.ok == false then
    local reason = snapshot.reason or "Unavailable"
    setStatus(indexReasonMessages[reason] or tostring(reason), C.Red)
  end
end

setActiveTab = function(tabId)
  for _, tab in ipairs(InterfaceShellMath.QuestTabs) do
    if tab.Id == tabId and tab.Enabled then
      activeTab = tabId
      if list then
        list.CanvasPosition = Vector2.zero
      end
      renderQuests()
      if tabId == "Rebirth" then
        requestIndexSnapshot()
      elseif not latestSnapshot then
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
    if activeTab == "Rebirth" then
      requestIndexSnapshot()
    end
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
  subtitleLabel = makeLabel(
    panel,
    "Subtitle",
    "Daily: 00:00 UTC · Weekly: Mondays 00:00 UTC · Normal: persistent",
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
  local tabCount = #InterfaceShellMath.QuestTabs
  for index, tab in ipairs(InterfaceShellMath.QuestTabs) do
    local button = makeButton(
      tabRow,
      "Tab_Quest_" .. tab.Id,
      tab.Label,
      UDim2.new((index - 1) / tabCount, 4, 0, 0),
      UDim2.new(1 / tabCount, -8, 1, 0),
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
  statusLabel =
    makeLabel(panel, "Status", "Loading Quests ...", UDim2.new(0, 20, 0, 134), UDim2.new(1, -40, 0, 24), 12, C.Muted)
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
    "Esc / B / X close · Progress and rewards are verified by the Server.",
    UDim2.new(0, 20, 1, -32),
    UDim2.new(1, -40, 0, 24),
    11,
    C.Muted
  )
  footer.TextXAlignment = Enum.TextXAlignment.Center
  updateTabButtons()
  UIStyleClient.fitPanelToViewport(panel, 760, 540, 0.92, 0.86)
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
  Remotes.waitFor("PetIndexChanged").OnClientEvent:Connect(function(snapshot)
    latestIndexSnapshot = snapshot
    if panel.Visible and activeTab == "Rebirth" then
      renderQuests()
    end
  end)
end

return QuestClient

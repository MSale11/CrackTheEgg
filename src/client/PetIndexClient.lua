local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local InterfaceShellMath = require(Shared.InterfaceShellMath)
local RebirthConfig = require(Shared.RebirthConfig)
local Remotes = require(Shared.Remotes)
local MenuInputClient = require(script.Parent.MenuInputClient)
local UIStyleClient = require(script.Parent.UIStyleClient)
local GamepadNavigationClient = require(script.Parent.GamepadNavigationClient)

local PetIndexClient = {}
local player = Players.LocalPlayer
local panel = nil
local summaryLabel = nil
local statusLabel = nil
local list = nil
local closeButton = nil
local latestSnapshot = nil
local latestPetLookup = {}
local latestHistoryLookup = {}
local claimInFlight = false
local initialized = false
local render = nil
local applySnapshot = nil
local activeTab = 1
local tabButtons = {}
local tabList = nil

local reasonMessages = {
  InvalidData = "Index-Daten sind derzeit nicht verfügbar.",
  InvalidPayload = "Ungültige Index-Anfrage.",
  InvalidReward = "Diese Beispiel-Belohnung ist ungültig konfiguriert.",
  Unavailable = "Der Pet-Index ist derzeit nicht verfügbar.",
  UnknownMilestone = "Unbekannter Meilenstein.",
  AlreadyClaimed = "Diese Belohnung wurde in der aktuellen Rebirth-Runde bereits abgeholt.",
  MilestoneLocked = "Für diesen Meilenstein fehlen noch verschiedene aktive Animals in der aktuellen Rebirth-Runde.",
  TooFar = "Geh näher an die IndexWall-Konsole.",
  ClaimInFlight = "Eine Belohnung wird bereits verarbeitet.",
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

local function updateWall(snapshot)
  local world = workspace:FindFirstChild("ColossusHatch-World")
  local wall = world and world:FindFirstChild("IndexWall") or nil
  if not wall then
    return
  end
  local progress = wall:FindFirstChild("IndexWallProgress", true)
  if progress and progress:IsA("TextLabel") then
    progress.Text = string.format(
      "Sammlung %d / %d · Rebirth %d / %d",
      snapshot.collectionCount,
      snapshot.collectionTotal,
      snapshot.progressCount,
      snapshot.progressTotal
    )
  end
  for _, descendant in ipairs(wall:GetDescendants()) do
    local petId = descendant:GetAttribute("PetId")
    if petId and descendant:IsA("BasePart") then
      local pet = latestPetLookup[petId]
      local discovered = pet and pet.discovered
      descendant.Color = if discovered then Color3.fromRGB(52, 211, 153) else Color3.fromRGB(71, 85, 105)
      descendant.Transparency = if discovered then 0.1 else 0.55
    end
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

local function claimReward(milestoneId)
  if claimInFlight then
    return
  end
  claimInFlight = true
  setStatus("Belohnung wird serverseitig geprüft ...")
  render()
  task.spawn(function()
    local ok, response = pcall(function()
      return Remotes.waitFor("ClaimPetIndexReward"):InvokeServer({ milestoneId = milestoneId })
    end)
    claimInFlight = false
    if ok and response and response.ok then
      if response.snapshot then
        applySnapshot(response.snapshot)
      end
      setStatus("Abgeholt: " .. tostring(response.rewardText or "Belohnung"))
    elseif ok and response then
      setStatus(reasonMessages[response.reason] or tostring(response.reason or "Unavailable"))
    else
      setStatus("Verbindungsfehler: " .. tostring(response))
    end
    render()
  end)
end

local function createMilestoneRow(parent, milestone, index)
  local accent = if milestone.claimed
    then Color3.fromRGB(52, 211, 153)
    elseif milestone.canClaim then Color3.fromRGB(247, 200, 67)
    else Color3.fromRGB(100, 116, 139)
  local row = createRow(parent, "Milestone_" .. milestone.id, 92, 1000 + index, accent)
  createTextLabel(
    row,
    "Name",
    string.format("%s · %d verschiedene aktive Animals", milestone.name, milestone.requiredUnique),
    UDim2.new(0, 12, 0, 7),
    UDim2.new(1, -156, 0, 24),
    15,
    Enum.Font.GothamBold,
    Color3.fromRGB(255, 255, 255)
  )
  createTextLabel(
    row,
    "Reward",
    milestone.rewardText,
    UDim2.new(0, 12, 0, 34),
    UDim2.new(1, -156, 0, 22),
    13,
    Enum.Font.GothamBold,
    Color3.fromRGB(39, 229, 242)
  )
  local progress = math.min(latestSnapshot.progressCount, milestone.requiredUnique)
  createTextLabel(
    row,
    "Progress",
    string.format("Rebirth-Fortschritt %d / %d", progress, milestone.requiredUnique),
    UDim2.new(0, 12, 0, 61),
    UDim2.new(1, -156, 0, 20),
    12,
    Enum.Font.Gotham,
    Color3.fromRGB(203, 213, 225)
  )
  local button = Instance.new("TextButton")
  button.Name = "Claim_" .. milestone.id
  button.AnchorPoint = Vector2.new(1, 0.5)
  button.Position = UDim2.new(1, -12, 0.5, 0)
  button.Size = UDim2.new(0, 128, 0, 40)
  button.BackgroundColor3 = if milestone.canClaim and not claimInFlight
    then Color3.fromRGB(21, 128, 61)
    else Color3.fromRGB(71, 85, 105)
  button.TextColor3 = Color3.fromRGB(255, 255, 255)
  button.Font = Enum.Font.GothamBold
  button.TextSize = 13
  button.Text = if milestone.claimed then "ABGEHOLT" elseif milestone.canClaim then "ABHOLEN" else "GESPERRT"
  button.Active = milestone.canClaim and not claimInFlight
  button.Selectable = button.Active
  button.AutoButtonColor = button.Active
  button.Parent = row
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 8)
  corner.Parent = button
  button.Activated:Connect(function()
    if button.Active then
      claimReward(milestone.id)
    end
  end)
end

local function getCollectionTabState(tabIndex)
  local rebirth = math.max(0, tabIndex - 2)
  return InterfaceShellMath.getCollectionTabState(
    tabIndex,
    latestSnapshot and latestSnapshot.rebirths or 0,
    RebirthConfig.MaxRebirths,
    latestHistoryLookup[rebirth] ~= nil
  )
end

local function updateTabButtons()
  for tabIndex = 1, RebirthConfig.MaxRebirths + 2 do
    local button = tabButtons[tabIndex]
    if button then
      local state = getCollectionTabState(tabIndex)
      local selected = activeTab == tabIndex
      if tabIndex == 1 then
        button.Text = "PETS"
      elseif tabIndex == 2 then
        button.Text = "REBIRTH"
      elseif state.State == "Locked" then
        button.Text = string.format("R%d · OFF", state.Rebirth)
      elseif state.HasData then
        button.Text = string.format("R%d", state.Rebirth)
      else
        button.Text = string.format("R%d · ?", state.Rebirth)
      end
      button.BackgroundColor3 = if not state.Unlocked
        then Color3.fromRGB(71, 85, 105)
        elseif selected then Color3.fromRGB(59, 130, 246)
        elseif state.HasData then Color3.fromRGB(124, 58, 237)
        else UIStyleClient.Colors.PanelLight
      button.TextColor3 = if state.Unlocked and selected then UIStyleClient.Colors.Text else UIStyleClient.Colors.Muted
      button.Active = state.Unlocked
      button.Selectable = state.Unlocked
      button.AutoButtonColor = false
      local stroke = button:FindFirstChildOfClass("UIStroke")
      if stroke and GuiService.SelectedObject ~= button then
        stroke.Color = if selected and state.Unlocked then UIStyleClient.Colors.Cyan else UIStyleClient.Colors.Outline
      end
    end
  end
end

local function setActiveTab(tabIndex)
  local state = getCollectionTabState(tabIndex)
  if activeTab == tabIndex or not state.Unlocked then
    return
  end
  activeTab = tabIndex
  list.CanvasPosition = Vector2.zero
  updateTabButtons()
  if render then
    render()
  end
  if tabIndex == 1 then
    setStatus("Sammlung bleibt bei Rebirth erhalten; Fortschritt und Claims starten neu.")
  elseif tabIndex == 2 then
    setStatus("Aktuelle Rebirth-Meilensteine · Fortschritt und Claims starten nach Rebirth neu.")
  elseif state.HasData then
    setStatus(string.format("Rebirth %d · archivierter Sammlungs-Snapshot.", state.Rebirth))
  else
    setStatus(
      string.format("Rebirth %d liegt vor der Snapshot-Aufzeichnung · es werden keine Daten erfunden.", state.Rebirth)
    )
  end
  if UserInputService.GamepadEnabled then
    GuiService.SelectedObject = tabButtons[tabIndex] or closeButton
  end
end

local function createTabButton(parent, tabIndex)
  local button = Instance.new("TextButton")
  button.Name = "Tab_Collection_" .. tostring(tabIndex)
  button.Size = UDim2.new(0, 92, 1, 0)
  button.BackgroundColor3 = UIStyleClient.Colors.PanelLight
  button.BorderSizePixel = 0
  button.Font = Enum.Font.GothamBold
  button.TextSize = 11
  button.TextColor3 = UIStyleClient.Colors.Muted
  button.TextStrokeColor3 = UIStyleClient.Colors.Outline
  button.TextStrokeTransparency = 0.1
  button.LayoutOrder = tabIndex
  button.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 9)
  corner.Parent = button
  local stroke = Instance.new("UIStroke")
  stroke.Color = UIStyleClient.Colors.Outline
  stroke.Thickness = 3
  stroke.Parent = button
  tabButtons[tabIndex] = button
  button.Activated:Connect(function()
    setActiveTab(tabIndex)
  end)
  return button
end

local function renderHistoryPetRows(pets)
  for index, pet in ipairs(pets) do
    local accent = if pet.discovered then Color3.fromRGB(52, 211, 153) else Color3.fromRGB(71, 85, 105)
    local row = createRow(list, "HistoryPet_" .. pet.petId, 62, index, accent)
    createTextLabel(
      row,
      "Icon",
      if pet.discovered then "PET" else "?",
      UDim2.new(0, 10, 0, 10),
      UDim2.new(0, 42, 1, -20),
      13,
      Enum.Font.GothamBold,
      accent
    )
    createTextLabel(
      row,
      "Name",
      if pet.discovered then pet.displayName else "??? · Nicht entdeckt",
      UDim2.new(0, 60, 0, 7),
      UDim2.new(1, -72, 0, 23),
      15,
      Enum.Font.GothamBold,
      UIStyleClient.Colors.Text
    )
    createTextLabel(
      row,
      "Details",
      if pet.discovered
        then string.format(
          "%s · %d Hatches bis Rundenende · Rundenfund: %s%s",
          pet.element,
          pet.hatchCount,
          if pet.progressDiscovered then "ja" else "nein",
          if pet.legacy then " · Legacy" else ""
        )
        else "In dieser archivierten Runde noch nicht entdeckt",
      UDim2.new(0, 60, 0, 33),
      UDim2.new(1, -72, 0, 20),
      12,
      Enum.Font.Gotham,
      Color3.fromRGB(203, 213, 225)
    )
  end
end

local function renderRebirthHistory()
  local state = getCollectionTabState(activeTab)
  local history = latestHistoryLookup[state.Rebirth]
  if not history then
    summaryLabel.Text = string.format("REBIRTH %d · NICHT AUFGEZEICHNET", state.Rebirth)
    createSection(list, "HISTORIE VOR DER SNAPSHOT-AUFZEICHNUNG", 0)
    local row = createRow(list, "RebirthMissingHistory", 116, 1, UIStyleClient.Colors.Muted)
    createTextLabel(
      row,
      "Name",
      "Für diese Runde existiert kein archivierter Snapshot",
      UDim2.new(0, 12, 0, 10),
      UDim2.new(1, -24, 0, 28),
      17,
      Enum.Font.GothamBold,
      UIStyleClient.Colors.Text
    )
    createTextLabel(
      row,
      "Details",
      "Die Runde liegt vor DataStore v6 oder ihre Daten sind nicht rekonstruierbar. Es werden keine Funde erfunden. Jeder neue Rebirth archiviert die abgeschlossene Runde vor dem Reset.",
      UDim2.new(0, 12, 0, 42),
      UDim2.new(1, -24, 0, 60),
      12,
      Enum.Font.Gotham,
      UIStyleClient.Colors.Muted
    )
    return
  end
  local completedAt = if history.completedAt > 0
    then os.date("!%Y-%m-%d %H:%M UTC", history.completedAt)
    else "Zeit nicht aufgezeichnet"
  summaryLabel.Text = string.format(
    "R%d · Sammlung %d/%d · Rundenfunde %d/%d · %d Hatches · %s",
    history.rebirth,
    history.collectionCount,
    history.collectionTotal,
    history.progressCount,
    history.progressTotal,
    history.roundHatches,
    completedAt
  )
  createSection(list, "ARCHIVIERTE PET-SAMMLUNG ZUM RUNDENENDE", 0)
  renderHistoryPetRows(history.pets)
  createSection(list, "MEILENSTEINE DIESER RUNDE · NUR LESEND", 1000)
  for index, milestone in ipairs(history.milestones) do
    local row = createRow(list, "HistoryMilestone_" .. milestone.id, 62, 1000 + index, UIStyleClient.Colors.Purple)
    createTextLabel(
      row,
      "Name",
      string.format("%s · %d aktive Animals", milestone.name, milestone.requiredUnique),
      UDim2.new(0, 12, 0, 6),
      UDim2.new(1, -24, 0, 23),
      14,
      Enum.Font.GothamBold,
      UIStyleClient.Colors.Text
    )
    createTextLabel(
      row,
      "Details",
      string.format(
        "%s · %s",
        milestone.rewardText,
        if milestone.claimed
          then "abgeholt"
          elseif milestone.unlocked then "freigeschaltet, nicht abgeholt"
          else "gesperrt"
      ),
      UDim2.new(0, 12, 0, 32),
      UDim2.new(1, -24, 0, 22),
      12,
      Enum.Font.Gotham,
      UIStyleClient.Colors.Muted
    )
  end
end

local function renderMilestones()
  summaryLabel.Text = string.format(
    "REBIRTH MILESTONES · Progress %d / %d (%d %%)",
    latestSnapshot.progressCount,
    latestSnapshot.progressTotal,
    latestSnapshot.progressPercent
  )
  createSection(list, "REBIRTH MILESTONES · CLAIM AGAIN AFTER REBIRTH", 0)
  for index, milestone in ipairs(latestSnapshot.milestones) do
    createMilestoneRow(list, milestone, index)
  end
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
  if activeTab >= 3 then
    renderRebirthHistory()
    return
  end
  if activeTab == 2 then
    renderMilestones()
    return
  end
  summaryLabel.Text = string.format(
    "Sammlung %d / %d (%d %%) · Rebirth-Fortschritt %d / %d (%d %%)",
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
      "PET-SAMMLUNG · %d AKTIVE ANIMALS + %d LEGACY",
      latestSnapshot.progressTotal,
      latestSnapshot.collectionTotal - latestSnapshot.progressTotal
    ),
    0
  )
  for index, pet in ipairs(latestSnapshot.pets) do
    local accent = if pet.discovered then Color3.fromRGB(52, 211, 153) else Color3.fromRGB(71, 85, 105)
    local row = createRow(list, "Pet_" .. pet.petId, 62, index, accent)
    local icon = createTextLabel(
      row,
      "Icon",
      if pet.discovered then "PET" else "?",
      UDim2.new(0, 10, 0, 10),
      UDim2.new(0, 42, 1, -20),
      13,
      Enum.Font.GothamBold,
      accent
    )
    icon.TextXAlignment = Enum.TextXAlignment.Center
    icon.TextYAlignment = Enum.TextYAlignment.Center
    createTextLabel(
      row,
      "Name",
      if pet.discovered
        then pet.displayName .. (if pet.legacy then " · Legacy" else "")
        else if pet.legacy then "??? · Legacy" else "??? · Unentdeckt",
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
            "%s · %d Hatch%s · Legacy-Bestand, kein Active-Pool-Fortschritt",
            pet.element,
            pet.hatchCount,
            if pet.hatchCount == 1 then "" else "es"
          )
          else "Legacy-Pet aus altem Bestand; nicht in aktiven Egg-Pools"
        elseif pet.discovered then string.format(
          "%s · %d Hatch%s · Diese Rebirth: %s",
          pet.element,
          pet.hatchCount,
          if pet.hatchCount == 1 then "" else "es",
          if pet.progressDiscovered then "erfasst" else "noch offen"
        )
        else "Bei der Zerstörung eines Boss-Eis entdecken",
      UDim2.new(0, 60, 0, 33),
      UDim2.new(1, -72, 0, 20),
      12,
      Enum.Font.Gotham,
      Color3.fromRGB(203, 213, 225)
    )
  end
end

render = function()
  updateTabButtons()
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
  latestPetLookup = {}
  latestHistoryLookup = {}
  for _, pet in ipairs(snapshot.pets) do
    latestPetLookup[pet.petId] = pet
  end
  for _, history in ipairs(snapshot.history or {}) do
    if type(history.rebirth) == "number" then
      latestHistoryLookup[history.rebirth] = history
    end
  end
  if not getCollectionTabState(activeTab).Unlocked then
    activeTab = 1
  end
  updateTabButtons()
  updateWall(snapshot)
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
    setStatus("Verbindungsfehler: " .. tostring(response))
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
    if activeTab == 1 then
      setStatus("Sammlung bleibt bei Rebirth erhalten; Fortschritt und Claims starten neu.")
    elseif activeTab == 2 then
      setStatus("Aktuelle Rebirth-Meilensteine · Fortschritt und Claims starten nach Rebirth neu.")
    else
      local state = getCollectionTabState(activeTab)
      if state.HasData then
        setStatus(string.format("Rebirth %d · archivierter Sammlungs-Snapshot.", state.Rebirth))
      else
        setStatus(string.format("Rebirth %d · keine historische Aufzeichnung vorhanden.", state.Rebirth))
      end
    end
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
    "INDEX",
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
    "Index wird geladen ...",
    UDim2.new(0, 18, 0, 52),
    UDim2.new(1, -36, 0, 28),
    15,
    Enum.Font.GothamBold,
    Color3.fromRGB(247, 200, 67)
  )
  createTextLabel(
    panel,
    "Rules",
    "5/E/Esc/B: schließen · Pets: aktuelle Sammlung · Rebirth: aktuelle Meilensteine · R1–R10: Archive",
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
  tabList = Instance.new("ScrollingFrame")
  tabList.Name = "CollectionTabs"
  tabList.Position = UDim2.new(0, 12, 0, 132)
  tabList.Size = UDim2.new(1, -24, 0, 38)
  tabList.BackgroundColor3 = UIStyleClient.Colors.Background
  tabList.BackgroundTransparency = 0.15
  tabList.BorderSizePixel = 0
  tabList.ScrollBarThickness = 4
  tabList.AutomaticCanvasSize = Enum.AutomaticSize.X
  tabList.CanvasSize = UDim2.new()
  tabList.Parent = panel
  local tabLayout = Instance.new("UIListLayout")
  tabLayout.FillDirection = Enum.FillDirection.Horizontal
  tabLayout.Padding = UDim.new(0, 6)
  tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
  tabLayout.Parent = tabList
  for tabIndex = 1, RebirthConfig.MaxRebirths + 2 do
    createTabButton(tabList, tabIndex)
  end
  updateTabButtons()
  list = Instance.new("ScrollingFrame")
  list.Name = "PetIndexList"
  list.Position = UDim2.new(0, 12, 0, 178)
  list.Size = UDim2.new(1, -24, 1, -190)
  list.BackgroundColor3 = Color3.fromRGB(2, 6, 23)
  list.BackgroundTransparency = 0.2
  list.BorderSizePixel = 0
  list.ScrollBarThickness = 6
  list.AutomaticCanvasSize = Enum.AutomaticSize.Y
  list.CanvasSize = UDim2.new()
  list.Parent = panel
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

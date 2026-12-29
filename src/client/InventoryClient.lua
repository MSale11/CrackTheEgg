local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local InterfaceShellMath = require(Shared.InterfaceShellMath)
local PetCombatMath = require(Shared.PetCombatMath)
local PetItemConfig = require(Shared.PetItemConfig)
local Remotes = require(Shared.Remotes)
local MenuInputClient = require(script.Parent.MenuInputClient)
local UIStyleClient = require(script.Parent.UIStyleClient)

local InventoryClient = {}
local player = Players.LocalPlayer
local latestInventory = nil
local selectedSlotIndex = nil
local panel = nil
local toggleButton = nil
local closeButton = nil
local summaryLabel = nil
local statusLabel = nil
local list = nil
local unlockButton = nil
local autoEquipButton = nil
local autoEquipInFlight = false
local initialized = false
local refreshInventory = nil
local activeTab = "Pets"
local tabButtons = {}

local function getAvailableSlots(inventory)
  if type(inventory.availableSlots) == "table" then
    return inventory.availableSlots
  end
  local slots = {}
  for slotIndex = 1, tonumber(inventory.unlockedSlots) or 0 do
    table.insert(slots, slotIndex)
  end
  return slots
end

local function isSlotAvailable(inventory, slotIndex)
  for _, availableSlot in ipairs(getAvailableSlots(inventory)) do
    if availableSlot == slotIndex then
      return true
    end
  end
  return false
end

local function isNearMarketplace()
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  local world = workspace:FindFirstChild("ColossusHatch-World")
  local marketplace = world and world:FindFirstChild("Marketplace")
  local counter = marketplace and (marketplace:FindFirstChild("MarketplaceCounter", true) or marketplace.PrimaryPart)
  return root ~= nil
    and counter ~= nil
    and (root.Position - counter.Position).Magnitude <= GameConfig.Marketplace.PromptDistance + 2
end

local reasonMessages = {
  UnknownPet = "Pet nicht gefunden",
  NoFreeSlot = "Kein freier freigeschalteter Slot",
  SlotLocked = "Dieser Slot ist noch gesperrt",
  SlotOccupied = "Dieser Slot ist bereits belegt",
  InvalidSlot = "Ungültiger Slot",
  NotEquipped = "Das Pet ist nicht ausgerüstet",
  InvalidPayload = "Ungültige Anfrage",
  NotEnoughCoins = "Nicht genug Coins",
  MilestoneRequired = "Noch nicht genug Hatches",
  RebirthRequired = "Die nötige Rebirth-Stufe fehlt",
  ProgressionRequired = "Diese Freischaltung ist derzeit nicht verfügbar",
  TooFar = "Geh für diese Freischaltung zum Marktplatz",
  NoUnlockedSlots = "Schalte zuerst einen Pet-Sockel frei",
  NoPets = "Du hast noch keine gültigen Pets",
  Unavailable = "Aktion vorübergehend nicht verfügbar",
}

local function setStatus(message)
  if statusLabel then
    statusLabel.Text = message
  end
end

local function sendPetAction(pet)
  local remoteName = if pet.slotIndex then "UnequipPet" else "EquipPet"
  local payload = { petUid = pet.uid }
  if remoteName == "EquipPet" and selectedSlotIndex then
    payload.slotIndex = selectedSlotIndex
  end
  setStatus(if pet.slotIndex then "Pet wird abgelegt ..." else "Pet wird ausgerüstet ...")
  task.spawn(function()
    local ok, response = pcall(function()
      return Remotes.waitFor(remoteName):InvokeServer(payload)
    end)
    if not ok then
      setStatus("Verbindungsfehler: " .. tostring(response))
      return
    end
    if not response or not response.ok then
      local reason = response and response.reason or "Unavailable"
      setStatus(reasonMessages[reason] or tostring(reason))
      return
    end
    setStatus(
      if pet.slotIndex
        then "Pet liegt jetzt im Inventar."
        elseif selectedSlotIndex then string.format("Pet feuert jetzt von Sockel %d.", selectedSlotIndex)
        else "Pet feuert jetzt vom Podest."
    )
    if refreshInventory then
      task.spawn(refreshInventory)
    end
  end)
end

local function sendUnlockSlot()
  if not latestInventory then
    return
  end
  local slotIndex = latestInventory.unlockedSlots + 1
  if slotIndex > latestInventory.maxSlots then
    return
  end
  if not isNearMarketplace() then
    setStatus(reasonMessages.TooFar)
    return
  end
  local evaluation = PetCombatMath.evaluateInventorySlotUnlock(latestInventory, slotIndex, GameConfig)
  if not evaluation.ok then
    setStatus(PetCombatMath.getSlotProgressText(evaluation))
    return
  end
  setStatus("Slot wird freigeschaltet ...")
  task.spawn(function()
    local ok, response = pcall(function()
      return Remotes.waitFor("UnlockSlot"):InvokeServer({ slotIndex = slotIndex })
    end)
    if not ok then
      setStatus("Verbindungsfehler: " .. tostring(response))
      return
    end
    if not response or not response.ok then
      local reason = response and response.reason or "Unavailable"
      setStatus(reasonMessages[reason] or tostring(reason))
      return
    end
    setStatus(string.format("Slot %d ist jetzt freigeschaltet.", slotIndex))
    if refreshInventory then
      task.spawn(refreshInventory)
    end
  end)
end

local function sendAutoEquipBest()
  if autoEquipInFlight then
    return
  end
  autoEquipInFlight = true
  if autoEquipButton then
    autoEquipButton.Active = false
    autoEquipButton.Selectable = false
    autoEquipButton.AutoButtonColor = false
    autoEquipButton.Text = "OPTIMIERE ..."
  end
  setStatus("Beste Pets werden nach DPS und Element-Bonus sortiert ...")
  task.spawn(function()
    local ok, response = pcall(function()
      return Remotes.waitFor("AutoEquipBest"):InvokeServer({})
    end)
    autoEquipInFlight = false
    if autoEquipButton then
      autoEquipButton.Active = true
      autoEquipButton.Selectable = true
      autoEquipButton.AutoButtonColor = true
      autoEquipButton.Text = "AUTO-EQUIP BEST"
    end
    if not ok then
      setStatus("Verbindungsfehler: " .. tostring(response))
      return
    end
    if not response or not response.ok then
      local reason = response and response.reason or "Unavailable"
      setStatus(reasonMessages[reason] or tostring(reason))
      return
    end
    setStatus(
      string.format(
        "%d beste Pets ausgerüstet · Ziel: %s",
        response.equippedCount or 0,
        tostring(response.targetElement or "Neutral")
      )
    )
    if refreshInventory then
      task.spawn(refreshInventory)
    end
  end)
end

local function clearList()
  for _, child in ipairs(list:GetChildren()) do
    if not child:IsA("UIListLayout") then
      child:Destroy()
    end
  end
end

local function createPetRow(parent, pet, index)
  local row = Instance.new("Frame")
  row.Name = "Pet_" .. pet.uid
  row.Size = UDim2.new(1, -8, 0, 76)
  row.BackgroundColor3 = if index % 2 == 0 then Color3.fromRGB(30, 41, 59) else Color3.fromRGB(15, 23, 42)
  row.BackgroundTransparency = 0.1
  row.BorderSizePixel = 0
  row.LayoutOrder = index
  row.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 10)
  corner.Parent = row

  local slotText = if pet.slotIndex then string.format("  |  Slot %d", pet.slotIndex) else "  |  Inventar"
  local nameLabel = Instance.new("TextLabel")
  nameLabel.BackgroundTransparency = 1
  nameLabel.Position = UDim2.new(0, 12, 0, 7)
  nameLabel.Size = UDim2.new(1, -150, 0, 24)
  nameLabel.Font = Enum.Font.GothamBold
  nameLabel.TextSize = 16
  nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
  nameLabel.TextXAlignment = Enum.TextXAlignment.Left
  nameLabel.Text = (pet.displayName or pet.petId) .. slotText
  nameLabel.Parent = row

  local statsLabel = Instance.new("TextLabel")
  statsLabel.BackgroundTransparency = 1
  statsLabel.Position = UDim2.new(0, 12, 0, 33)
  statsLabel.Size = UDim2.new(1, -150, 0, 38)
  statsLabel.Font = Enum.Font.Gotham
  statsLabel.TextSize = 12
  statsLabel.TextColor3 = Color3.fromRGB(203, 213, 225)
  statsLabel.TextXAlignment = Enum.TextXAlignment.Left
  statsLabel.TextYAlignment = Enum.TextYAlignment.Top
  statsLabel.TextWrapped = true
  statsLabel.Text = string.format(
    "%s | Tier %d | %s | Trait: %s\n%s | DPS %.1f | Schlag %.1f | %.2fs",
    pet.rarity,
    pet.tier,
    pet.variant,
    pet.trait or "Keiner",
    pet.element,
    pet.dps,
    pet.damage,
    pet.attackInterval
  )
  statsLabel.Parent = row

  local actionButton = Instance.new("TextButton")
  actionButton.AnchorPoint = Vector2.new(1, 0.5)
  actionButton.Position = UDim2.new(1, -12, 0.5, 0)
  actionButton.Size = UDim2.new(0, 122, 0, 36)
  actionButton.BackgroundColor3 = if pet.slotIndex then Color3.fromRGB(100, 116, 139) else Color3.fromRGB(79, 70, 229)
  actionButton.TextColor3 = Color3.fromRGB(255, 255, 255)
  actionButton.Font = Enum.Font.GothamBold
  actionButton.TextSize = 14
  actionButton.Text = if pet.slotIndex then "Ablegen" else "Ausrüsten"
  actionButton.Parent = row
  local actionCorner = Instance.new("UICorner")
  actionCorner.CornerRadius = UDim.new(0, 8)
  actionCorner.Parent = actionButton
  local actionStroke = Instance.new("UIStroke")
  actionStroke.Color = if pet.slotIndex then Color3.fromRGB(148, 163, 184) else Color3.fromRGB(39, 229, 242)
  actionStroke.Transparency = 0.35
  actionStroke.Parent = actionButton
  local actionGradient = Instance.new("UIGradient")
  actionGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, if pet.slotIndex then Color3.fromRGB(100, 116, 139) else Color3.fromRGB(139, 92, 246)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(15, 23, 42)),
  })
  actionGradient.Rotation = 90
  actionGradient.Parent = actionButton
  actionButton.Activated:Connect(function()
    sendPetAction(pet)
  end)
  return actionButton
end

local function updateUnlockButton()
  local inventory = latestInventory
  if activeTab ~= "Pets" then
    unlockButton.Visible = false
    return
  end
  if not inventory then
    unlockButton.Visible = false
    return
  end
  local slotIndex = inventory.unlockedSlots + 1
  if slotIndex > inventory.maxSlots then
    unlockButton.Visible = false
    return
  end
  unlockButton.Visible = true
  local passAvailable = isSlotAvailable(inventory, slotIndex) and slotIndex > inventory.unlockedSlots
  local evaluation = PetCombatMath.evaluateInventorySlotUnlock(inventory, slotIndex, GameConfig)
  if passAvailable then
    unlockButton.Text = string.format("Slot %d: Pass aktiv · Gratis-Fortschritt bleibt optional", slotIndex)
  elseif evaluation.ok then
    unlockButton.Text = string.format("Slot %d: Jetzt freischalten · %d Coins", slotIndex, evaluation.cost or 0)
  else
    unlockButton.Text = string.format("Slot %d: %s", slotIndex, PetCombatMath.getSlotProgressText(evaluation))
  end
end

local function createEggLabel(parent, name, text, position, size, textSize, color)
  local label = Instance.new("TextLabel")
  label.Name = name
  label.BackgroundTransparency = 1
  label.BorderSizePixel = 0
  label.Position = position
  label.Size = size
  label.Font = Enum.Font.GothamBold
  label.TextSize = textSize
  label.TextColor3 = color
  label.TextStrokeColor3 = UIStyleClient.Colors.Outline
  label.TextStrokeTransparency = 0.15
  label.TextXAlignment = Enum.TextXAlignment.Left
  label.TextYAlignment = Enum.TextYAlignment.Center
  label.TextWrapped = true
  label.Text = text
  label.Parent = parent
  return label
end

local function createEggRow(parent, egg, index)
  local accent = Color3.fromHSV((egg.tier - 1) / 8, 0.62, 1)
  local row = Instance.new("Frame")
  row.Name = "Egg_" .. egg.eggId
  row.Size = UDim2.new(1, -8, 0, 64)
  row.BackgroundColor3 = UIStyleClient.Colors.Panel
  row.BackgroundTransparency = 0.08
  row.BorderSizePixel = 0
  row.LayoutOrder = index
  row.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 10)
  corner.Parent = row
  local stroke = Instance.new("UIStroke")
  stroke.Color = UIStyleClient.Colors.Outline
  stroke.Thickness = 3
  stroke.Parent = row
  createEggLabel(
    row,
    "Name",
    string.format("TIER %d · %s%s", egg.tier, egg.displayName, if egg.submitted then " · EINGELEGT" else ""),
    UDim2.new(0, 12, 0, 6),
    UDim2.new(1, -110, 0, 25),
    16,
    accent
  )
  createEggLabel(
    row,
    "Details",
    string.format("Ei-ID: %s · Bestand serverseitig synchronisiert", egg.eggId),
    UDim2.new(0, 12, 0, 33),
    UDim2.new(1, -110, 0, 20),
    11,
    UIStyleClient.Colors.Muted
  )
  local count = createEggLabel(
    row,
    "Count",
    string.format("×%d", egg.count),
    UDim2.new(1, -92, 0, 0),
    UDim2.new(0, 80, 1, 0),
    20,
    UIStyleClient.Colors.Text
  )
  count.TextXAlignment = Enum.TextXAlignment.Center
  return row
end

local function renderEggContent()
  autoEquipButton.Visible = false
  unlockButton.Visible = false
  local inventory = latestInventory
  if not inventory then
    summaryLabel.Text = "Eier werden geladen ..."
    return
  end
  if type(inventory.eggs) ~= "table" then
    summaryLabel.Text = "Eierbestände sind derzeit nicht verfügbar."
    return
  end
  local total = 0
  local submittedName = "Keins"
  for _, egg in ipairs(inventory.eggs) do
    total += tonumber(egg.count) or 0
    if egg.submitted then
      submittedName = egg.displayName
    end
    createEggRow(list, egg, egg.tier)
  end
  summaryLabel.Text = string.format("%d Eier in %d Tiers · Einglegt: %s", total, #inventory.eggs, submittedName)
  if #inventory.eggs == 0 then
    local empty = Instance.new("TextLabel")
    empty.Size = UDim2.new(1, -8, 0, 60)
    empty.BackgroundTransparency = 1
    empty.Font = Enum.Font.Gotham
    empty.TextSize = 15
    empty.TextColor3 = UIStyleClient.Colors.Muted
    empty.Text = "Keine Ei-Daten erhalten."
    empty.TextWrapped = true
    empty.Parent = list
  end
  if panel.Visible and UserInputService.GamepadEnabled then
    GuiService.SelectedObject = closeButton
  end
end

local function renderInventoryContent()
  if not list then
    return
  end
  clearList()
  if activeTab == "Eggs" then
    renderEggContent()
    return
  end
  if activeTab == "Items" then
    autoEquipButton.Visible = false
    unlockButton.Visible = false
    if not latestInventory then
      summaryLabel.Text = "ITEMS · WIRD GELADEN"
      return
    end
    local items = latestInventory.traitItems or {}
    summaryLabel.Text = string.format("%d Trait-Item-Stapel · Rarity-Shards und Gems", #items)
    if #items == 0 then
      local empty = Instance.new("TextLabel")
      empty.Size = UDim2.new(1, -8, 0, 52)
      empty.BackgroundTransparency = 1
      empty.Font = Enum.Font.Gotham
      empty.TextSize = 15
      empty.TextColor3 = UIStyleClient.Colors.Muted
      empty.Text = "Noch keine Trait-Items. Ziehe einen Trait im Fusionslab von einem Pet ab."
      empty.TextWrapped = true
      empty.Parent = list
    end
    for index, item in ipairs(items) do
      local row = Instance.new("TextLabel")
      row.Name = "TraitItem_" .. item.traitId
      row.Size = UDim2.new(1, -8, 0, 68)
      row.BackgroundTransparency = 1
      row.Font = Enum.Font.GothamBold
      row.TextSize = 14
      row.TextColor3 = UIStyleClient.Colors.Text
      row.TextXAlignment = Enum.TextXAlignment.Left
      row.TextYAlignment = Enum.TextYAlignment.Top
      row.TextWrapped = true
      row.Text = string.format("%s ×%d\n%s", item.displayName, item.count, item.description)
      row.LayoutOrder = index
      row.Parent = list
    end
    local shardRow = Instance.new("TextLabel")
    shardRow.Name = "RarityShards"
    shardRow.Size = UDim2.new(1, -8, 0, 92)
    shardRow.BackgroundTransparency = 1
    shardRow.Font = Enum.Font.GothamBold
    shardRow.TextSize = 14
    shardRow.TextColor3 = UIStyleClient.Colors.Gold
    shardRow.TextWrapped = true
    shardRow.TextYAlignment = Enum.TextYAlignment.Top
    local parts = { string.format("Gems: %d", tonumber(latestInventory.gems) or 0) }
    for _, rarity in ipairs(PetItemConfig.RarityOrder) do
      table.insert(parts, string.format("%s: %d", rarity, tonumber((latestInventory.rarityShards or {})[rarity]) or 0))
    end
    shardRow.Text = table.concat(parts, " · ")
    shardRow.LayoutOrder = #items + 1
    shardRow.Parent = list
    return
  end
  if activeTab ~= "Pets" then
    return
  end
  local inventory = latestInventory
  if not inventory then
    summaryLabel.Text = "Inventar wird geladen ..."
    unlockButton.Visible = false
    autoEquipButton.Visible = false
    return
  end
  local availableSlots = getAvailableSlots(inventory)
  local freeSlots = math.max(0, #availableSlots - inventory.equippedCount)
  summaryLabel.Text = string.format(
    "%d Pets | %d ausgerüstet | %d im Inventar | %d freie Slots | %d verfügbar | %d/%d gratis",
    #inventory.pets,
    inventory.equippedCount,
    inventory.inventoryCount,
    freeSlots,
    #availableSlots,
    inventory.unlockedSlots,
    inventory.maxSlots
  )
  updateUnlockButton()
  autoEquipButton.Visible = #inventory.pets > 0 and #availableSlots > 0
  local firstAction = nil
  if #inventory.pets == 0 then
    local empty = Instance.new("TextLabel")
    empty.Size = UDim2.new(1, -8, 0, 60)
    empty.BackgroundTransparency = 1
    empty.Font = Enum.Font.Gotham
    empty.TextSize = 16
    empty.TextColor3 = Color3.fromRGB(203, 213, 225)
    empty.Text = "Noch keine Pets. Knacke ein Ei, um dein erstes Pet zu erhalten."
    empty.TextWrapped = true
    empty.Parent = list
  else
    for index, pet in ipairs(inventory.pets) do
      local action = createPetRow(list, pet, index)
      firstAction = firstAction or action
    end
  end
  if panel.Visible and UserInputService.GamepadEnabled then
    GuiService.SelectedObject = firstAction or closeButton
  end
end

local function renderInventory()
  renderInventoryContent()
  if panel then
    UIStyleClient.styleRenderedTree(panel)
  end
end

local function updateTabButtons()
  for _, tab in ipairs(InterfaceShellMath.BackpackTabs) do
    local button = tabButtons[tab.Id]
    if button then
      local selected = activeTab == tab.Id
      button.BackgroundColor3 = if not tab.Enabled
        then Color3.fromRGB(71, 85, 105)
        elseif selected then Color3.fromRGB(59, 130, 246)
        else UIStyleClient.Colors.PanelLight
      button.TextColor3 = if tab.Enabled and selected then UIStyleClient.Colors.Text else UIStyleClient.Colors.Muted
      button.Active = tab.Enabled
      button.Selectable = tab.Enabled
      button.AutoButtonColor = false
      local stroke = button:FindFirstChildOfClass("UIStroke")
      if stroke and GuiService.SelectedObject ~= button then
        stroke.Color = if selected and tab.Enabled then UIStyleClient.Colors.Cyan else UIStyleClient.Colors.Outline
      end
      local gradient = button:FindFirstChildOfClass("UIGradient")
      if gradient then
        local first = button.BackgroundColor3
        gradient.Color = ColorSequence.new({
          ColorSequenceKeypoint.new(0, first),
          ColorSequenceKeypoint.new(1, first:Lerp(UIStyleClient.Colors.Panel, 0.35)),
        })
      end
    end
  end
end

local function setActiveTab(tabId)
  if activeTab == tabId or not InterfaceShellMath.isBackpackTabEnabled(tabId) then
    return
  end
  activeTab = tabId
  list.CanvasPosition = Vector2.zero
  if tabId == "Eggs" then
    setStatus("Echte Ei-Bestände aus RequestInventory · dieser Tab verändert den eingereichten Egg nicht.")
  elseif tabId == "Items" then
    setStatus("Trait-Items aus dem Fusionslab · Rarity-Shards aus Recycling und Gems.")
  else
    setStatus("Wähle ein Pet zum Ausrüsten oder ein ausgerüstetes Pet zum Ablegen.")
  end
  updateTabButtons()
  renderInventory()
end

local function createTabButton(parent, tab, index)
  local button = Instance.new("TextButton")
  button.Name = "Tab_Backpack_" .. tab.Id
  button.Position = UDim2.new((index - 1) / 3, 4, 0, 110)
  button.Size = UDim2.new(1 / 3, -8, 0, 34)
  button.BackgroundColor3 = UIStyleClient.Colors.PanelLight
  button.BorderSizePixel = 0
  button.Font = Enum.Font.GothamBold
  button.TextSize = 12
  button.Text = tab.Label
  button.TextColor3 = UIStyleClient.Colors.Muted
  button.TextStrokeColor3 = UIStyleClient.Colors.Outline
  button.TextStrokeTransparency = 0.1
  button.Active = tab.Enabled
  button.Selectable = tab.Enabled
  button.AutoButtonColor = false
  button.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 9)
  corner.Parent = button
  local stroke = Instance.new("UIStroke")
  stroke.Color = UIStyleClient.Colors.Outline
  stroke.Thickness = 3
  stroke.Parent = button
  local gradient = Instance.new("UIGradient")
  gradient.Rotation = 90
  gradient.Parent = button
  tabButtons[tab.Id] = button
  button.Activated:Connect(function()
    setActiveTab(tab.Id)
  end)
  return button
end

local function applyInventory(inventory)
  if type(inventory) ~= "table" or type(inventory.pets) ~= "table" then
    return
  end
  latestInventory = inventory
  if panel.Visible then
    renderInventory()
  end
  if not panel.Visible then
    toggleButton.Text = string.format("Inventar (%d)", inventory.inventoryCount)
  end
end

refreshInventory = function()
  local ok, response = pcall(function()
    return Remotes.waitFor("RequestInventory"):InvokeServer({})
  end)
  if ok and response and response.ok then
    applyInventory(response.inventory)
  elseif ok and response then
    setStatus(reasonMessages[response.reason] or tostring(response.reason))
  elseif not ok then
    setStatus("Verbindungsfehler: " .. tostring(response))
  end
end

local function setOpen(open)
  if open then
    if panel.Visible then
      return
    end
    MenuInputClient.open("Inventory")
    panel.Visible = true
    GuiService.AutoSelectGuiEnabled = UserInputService.GamepadEnabled
    GuiService.SelectedObject = closeButton
    renderInventory()
    if selectedSlotIndex and activeTab == "Pets" then
      setStatus(
        string.format(
          "Sockel %d ausgewählt · %s",
          selectedSlotIndex,
          PetCombatMath.getSlotUnlockText(selectedSlotIndex, GameConfig)
        )
      )
    elseif activeTab == "Eggs" then
      setStatus("Echte Ei-Bestände aus RequestInventory · dieser Tab verändert den eingereichten Egg nicht.")
    else
      setStatus("Wähle ein Pet zum Ausrüsten oder ein ausgerüstetes Pet zum Ablegen.")
    end
    task.spawn(refreshInventory)
  else
    if not panel.Visible and not MenuInputClient.isOpen("Inventory") then
      return
    end
    panel.Visible = false
    GuiService.AutoSelectGuiEnabled = false
    GuiService.SelectedObject = nil
    MenuInputClient.close("Inventory")
    selectedSlotIndex = nil
  end
  toggleButton.Text = if open
    then "Inventar schließen"
    else string.format("Inventar (%d)", latestInventory and latestInventory.inventoryCount or 0)
end

function InventoryClient.toggle()
  if not panel.Visible then
    selectedSlotIndex = nil
  end
  setOpen(not panel.Visible)
end

local function createInterface()
  local gui = Instance.new("ScreenGui")
  gui.Name = "PetInventory"
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.DisplayOrder = 40
  gui.Parent = player:WaitForChild("PlayerGui")

  toggleButton = Instance.new("TextButton")
  toggleButton.Name = "InventoryToggle"
  toggleButton.AnchorPoint = Vector2.new(1, 0)
  toggleButton.Position = UDim2.new(1, -16, 0, 88)
  toggleButton.Size = UDim2.new(0, 174, 0, 40)
  toggleButton.BackgroundColor3 = Color3.fromRGB(79, 70, 229)
  toggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
  toggleButton.Font = Enum.Font.GothamBold
  toggleButton.TextSize = 15
  toggleButton.Text = "Inventar (0)"
  toggleButton.Parent = gui
  toggleButton.Activated:Connect(function()
    InventoryClient.toggle()
  end)
  toggleButton.Visible = false

  panel = Instance.new("Frame")
  panel.Name = "InventoryPanel"
  panel.Active = true
  panel.AnchorPoint = Vector2.new(0.5, 0.5)
  panel.Position = UDim2.new(0.5, 0, 0.5, 0)
  panel.Size = UDim2.new(0.92, 0, 0.88, 0)
  panel.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
  panel.BackgroundTransparency = 0.04
  panel.BorderSizePixel = 0
  panel.Visible = false
  panel.Parent = gui
  local panelCorner = Instance.new("UICorner")
  panelCorner.CornerRadius = UDim.new(0, 10)
  panelCorner.Parent = panel
  local stroke = Instance.new("UIStroke")
  stroke.Color = Color3.fromRGB(39, 229, 242)
  stroke.Thickness = 2
  stroke.Parent = panel
  local panelGradient = Instance.new("UIGradient")
  panelGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 41, 59)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 10, 24)),
  })
  panelGradient.Rotation = 90
  panelGradient.Parent = panel
  local sizeConstraint = Instance.new("UISizeConstraint")
  sizeConstraint.MaxSize = Vector2.new(900, 680)
  sizeConstraint.Parent = panel

  local title = Instance.new("TextLabel")
  title.BackgroundTransparency = 1
  title.Position = UDim2.new(0, 16, 0, 12)
  title.Size = UDim2.new(1, -90, 0, 32)
  title.Font = Enum.Font.GothamBold
  title.TextSize = 20
  title.TextColor3 = Color3.fromRGB(39, 229, 242)
  title.TextXAlignment = Enum.TextXAlignment.Left
  title.Text = "BAG"
  title.Parent = panel

  closeButton = Instance.new("TextButton")
  closeButton.AnchorPoint = Vector2.new(1, 0)
  closeButton.Position = UDim2.new(1, -16, 0, 12)
  closeButton.Size = UDim2.new(0, 42, 0, 32)
  closeButton.BackgroundColor3 = Color3.fromRGB(100, 116, 139)
  closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
  closeButton.Font = Enum.Font.GothamBold
  closeButton.TextSize = 16
  closeButton.Text = "X"
  closeButton.Parent = panel
  closeButton.Activated:Connect(function()
    setOpen(false)
  end)

  summaryLabel = Instance.new("TextLabel")
  summaryLabel.BackgroundTransparency = 1
  summaryLabel.Position = UDim2.new(0, 16, 0, 48)
  summaryLabel.Size = UDim2.new(1, -32, 0, 32)
  summaryLabel.Font = Enum.Font.Gotham
  summaryLabel.TextSize = 14
  summaryLabel.TextColor3 = Color3.fromRGB(203, 213, 225)
  summaryLabel.TextXAlignment = Enum.TextXAlignment.Left
  summaryLabel.TextWrapped = true
  summaryLabel.Text = "Inventar wird geladen ..."
  summaryLabel.Parent = panel

  statusLabel = Instance.new("TextLabel")
  statusLabel.BackgroundTransparency = 1
  statusLabel.Position = UDim2.new(0, 16, 0, 82)
  statusLabel.Size = UDim2.new(1, -32, 0, 24)
  statusLabel.Font = Enum.Font.Gotham
  statusLabel.TextSize = 13
  statusLabel.TextColor3 = Color3.fromRGB(165, 180, 252)
  statusLabel.TextXAlignment = Enum.TextXAlignment.Left
  statusLabel.TextWrapped = true
  statusLabel.Text = "Ausrüsten wählt den ersten freien Slot."
  statusLabel.Parent = panel

  for index, tab in ipairs(InterfaceShellMath.BackpackTabs) do
    createTabButton(panel, tab, index)
  end
  updateTabButtons()

  list = Instance.new("ScrollingFrame")
  list.Name = "PetList"
  list.Position = UDim2.new(0, 16, 0, 152)
  list.Size = UDim2.new(1, -32, 1, -272)
  list.BackgroundColor3 = Color3.fromRGB(2, 6, 23)
  list.BackgroundTransparency = 0.25
  list.BorderSizePixel = 0
  list.ScrollBarThickness = 6
  list.AutomaticCanvasSize = Enum.AutomaticSize.Y
  list.CanvasSize = UDim2.new()
  list.Parent = panel
  local layout = Instance.new("UIListLayout")
  layout.Padding = UDim.new(0, 8)
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Parent = list

  autoEquipButton = Instance.new("TextButton")
  autoEquipButton.Name = "AutoEquipBest"
  autoEquipButton.AnchorPoint = Vector2.new(0, 1)
  autoEquipButton.Position = UDim2.new(0, 16, 1, -84)
  autoEquipButton.Size = UDim2.new(1, -32, 0, 32)
  autoEquipButton.BackgroundColor3 = Color3.fromRGB(79, 70, 229)
  autoEquipButton.TextColor3 = Color3.fromRGB(255, 255, 255)
  autoEquipButton.Font = Enum.Font.GothamBold
  autoEquipButton.TextSize = 13
  autoEquipButton.Text = "AUTO-EQUIP BEST"
  autoEquipButton.Visible = false
  autoEquipButton.Parent = panel
  local autoEquipCorner = Instance.new("UICorner")
  autoEquipCorner.CornerRadius = UDim.new(0, 8)
  autoEquipCorner.Parent = autoEquipButton
  local autoEquipStroke = Instance.new("UIStroke")
  autoEquipStroke.Color = Color3.fromRGB(39, 229, 242)
  autoEquipStroke.Transparency = 0.35
  autoEquipStroke.Parent = autoEquipButton
  local autoEquipGradient = Instance.new("UIGradient")
  autoEquipGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(139, 92, 246)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(15, 23, 42)),
  })
  autoEquipGradient.Rotation = 90
  autoEquipGradient.Parent = autoEquipButton
  autoEquipButton.Activated:Connect(sendAutoEquipBest)

  unlockButton = Instance.new("TextButton")
  unlockButton.Name = "UnlockSlot"
  unlockButton.AnchorPoint = Vector2.new(0, 1)
  unlockButton.Position = UDim2.new(0, 16, 1, -44)
  unlockButton.Size = UDim2.new(1, -32, 0, 32)
  unlockButton.BackgroundColor3 = Color3.fromRGB(180, 83, 9)
  unlockButton.TextColor3 = Color3.fromRGB(255, 255, 255)
  unlockButton.Font = Enum.Font.GothamBold
  unlockButton.TextSize = 13
  unlockButton.Text = "Nächsten Slot freischalten"
  unlockButton.Visible = false
  unlockButton.Parent = panel
  local unlockCorner = Instance.new("UICorner")
  unlockCorner.CornerRadius = UDim.new(0, 8)
  unlockCorner.Parent = unlockButton
  local unlockGradient = Instance.new("UIGradient")
  unlockGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(247, 200, 67)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 83, 9)),
  })
  unlockGradient.Rotation = 90
  unlockGradient.Parent = unlockButton
  unlockButton.Activated:Connect(sendUnlockSlot)

  local footer = Instance.new("TextLabel")
  footer.BackgroundTransparency = 1
  footer.AnchorPoint = Vector2.new(0, 1)
  footer.Position = UDim2.new(0, 16, 1, -12)
  footer.Size = UDim2.new(1, -32, 0, 24)
  footer.Font = Enum.Font.Gotham
  footer.TextSize = 12
  footer.TextColor3 = Color3.fromRGB(148, 163, 184)
  footer.TextXAlignment = Enum.TextXAlignment.Left
  footer.Text = "I/Esc: schließen · Pets + Eier + Trait-Items: echte Bestände · Auto-Equip: DPS + Element-Bonus."
  footer.Parent = panel
  UIStyleClient.styleScreen(gui, panel, UIStyleClient.Colors.Cyan)
end

function InventoryClient.init()
  if initialized then
    return
  end
  initialized = true
  createInterface()
  MenuInputClient.register("Inventory", setOpen)
  GuiService.AutoSelectGuiEnabled = false
  GuiService.SelectedObject = nil
  Remotes.waitFor("InventoryChanged").OnClientEvent:Connect(applyInventory)
  Remotes.waitFor("PetStationOpened").OnClientEvent:Connect(function(payload)
    if type(payload) ~= "table" then
      return
    end
    local slotIndex = PetCombatMath.normalizeSlotIndex(payload.slotIndex, GameConfig.Slots.MaxSlots)
    if not slotIndex then
      return
    end
    selectedSlotIndex = slotIndex
    setActiveTab("Pets")
    setOpen(true)
    setStatus(
      string.format("Sockel %d ausgewählt · %s", slotIndex, PetCombatMath.getSlotUnlockText(slotIndex, GameConfig))
    )
  end)
  UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if input.KeyCode == Enum.KeyCode.I or input.KeyCode == Enum.KeyCode.ButtonY then
      if panel.Visible or not gameProcessed then
        if not panel.Visible then
          selectedSlotIndex = nil
        end
        setOpen(not panel.Visible)
      end
      return
    end
  end)
  task.spawn(refreshInventory)
end

return InventoryClient

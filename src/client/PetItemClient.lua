local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetItemConfig = require(Shared.PetItemConfig)
local TraitConfig = require(Shared.TraitConfig)
local Remotes = require(Shared.Remotes)
local MenuInputClient = require(script.Parent.MenuInputClient)

local PetItemClient = {}
local player = Players.LocalPlayer
local initialized = false
local latestInventory = nil
local activeTab = "Extract"
local selectedPetUid = nil
local selectedTraitId = nil
local recycleUid = nil
local inFlight = false
local fusionHandler = nil
local panel = nil
local recyclePanel = nil
local tabButtons = {}
local petList = nil
local traitList = nil
local detailLabel = nil
local summaryLabel = nil
local statusLabel = nil
local actionButton = nil
local recycleList = nil
local recycleDetail = nil
local recycleSummary = nil
local recycleStatus = nil
local recycleButton = nil

local reasonMessages = {
  InvalidPayload = "Ungültige Anfrage",
  UnknownPet = "Pet nicht mehr im Inventar",
  PetEquipped = "Lege das Pet zuerst ab",
  NoTrait = "Dieses Pet hat keinen Trait",
  InvalidTrait = "Unbekannter Trait",
  TraitOccupied = "Das Pet hat bereits einen Trait",
  ItemMissing = "Trait-Item nicht vorhanden",
  NotEnoughGems = "Nicht genug Gems",
  NotEnoughShards = "Nicht genug Shards dieser Rarity",
  InvalidRarity = "Unbekannte Rarity",
  MaxRarity = "Godly ist die höchste Rarity",
  TooFar = "Gehe näher an die Station",
  InvalidData = "Die Daten wurden nicht verändert",
  Unavailable = "Aktion vorübergehend nicht verfügbar",
}

local function setStatus(message)
  if statusLabel then
    statusLabel.Text = message
  end
end

local function setRecycleStatus(message)
  if recycleStatus then
    recycleStatus.Text = message
  end
end

local function findPet(uid)
  if not latestInventory then
    return nil
  end
  for _, pet in ipairs(latestInventory.pets) do
    if pet.uid == uid then
      return pet
    end
  end
  return nil
end

local function textLabel(parent, name, text, position, size, textSize, color)
  local label = Instance.new("TextLabel")
  label.Name = name
  label.BackgroundTransparency = 1
  label.BorderSizePixel = 0
  label.Position = position
  label.Size = size
  label.Font = Enum.Font.GothamBold
  label.TextSize = textSize
  label.TextColor3 = color or Color3.fromRGB(255, 255, 255)
  label.TextWrapped = true
  label.TextXAlignment = Enum.TextXAlignment.Left
  label.TextYAlignment = Enum.TextYAlignment.Top
  label.Text = text
  label.Parent = parent
  return label
end

local function textButton(parent, name, text, position, size, callback)
  local button = Instance.new("TextButton")
  button.Name = name
  button.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
  button.BorderSizePixel = 0
  button.Position = position
  button.Size = size
  button.Font = Enum.Font.GothamBold
  button.TextSize = 13
  button.TextColor3 = Color3.fromRGB(226, 232, 240)
  button.TextWrapped = true
  button.Text = text
  button.AutoButtonColor = true
  button.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 8)
  corner.Parent = button
  local stroke = Instance.new("UIStroke")
  stroke.Color = Color3.fromRGB(100, 116, 139)
  stroke.Transparency = 0.35
  stroke.Parent = button
  button.Activated:Connect(callback)
  return button
end

local function scrollingFrame(parent, name, position, size)
  local frame = Instance.new("ScrollingFrame")
  frame.Name = name
  frame.BackgroundColor3 = Color3.fromRGB(2, 6, 23)
  frame.BackgroundTransparency = 0.2
  frame.BorderSizePixel = 0
  frame.Position = position
  frame.Size = size
  frame.ScrollBarThickness = 6
  frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
  frame.CanvasSize = UDim2.new()
  frame.Parent = parent
  local layout = Instance.new("UIListLayout")
  layout.Padding = UDim.new(0, 8)
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Parent = frame
  return frame
end

local function clearList(list)
  for _, child in ipairs(list:GetChildren()) do
    if not child:IsA("UIListLayout") then
      child:Destroy()
    end
  end
end

local function createPanel(guiName, title, displayOrder)
  local gui = Instance.new("ScreenGui")
  gui.Name = guiName
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.DisplayOrder = displayOrder
  gui.Parent = player:WaitForChild("PlayerGui")
  local root = Instance.new("Frame")
  root.Name = guiName .. "Panel"
  root.Active = true
  root.AnchorPoint = Vector2.new(0.5, 0.5)
  root.Position = UDim2.new(0.5, 0, 0.5, 0)
  root.Size = UDim2.new(0.92, 0, 0.86, 0)
  root.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
  root.BorderSizePixel = 0
  root.Visible = false
  root.Parent = gui
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 12)
  corner.Parent = root
  local stroke = Instance.new("UIStroke")
  stroke.Color = Color3.fromRGB(139, 92, 246)
  stroke.Thickness = 2
  stroke.Parent = root
  local constraint = Instance.new("UISizeConstraint")
  constraint.MaxSize = Vector2.new(850, 650)
  constraint.Parent = root
  textLabel(root, "Title", title, UDim2.new(0, 18, 0, 12), UDim2.new(1, -90, 0, 34), 23, Color3.fromRGB(196, 181, 253))
  local close = textButton(root, "Close", "X", UDim2.new(1, -58, 0, 12), UDim2.new(0, 42, 0, 32), function()
    root.Visible = false
    GuiService.SelectedObject = nil
    if guiName == "RecycleStationUI" then
      MenuInputClient.close("Recycle")
    else
      MenuInputClient.close("PetItems")
    end
  end)
  close.AnchorPoint = Vector2.new(1, 0)
  close.Position = UDim2.new(1, -16, 0, 12)
  return root
end

local function petButtonText(pet)
  return string.format(
    "%s\n%s · %s · Tier %d · Trait: %s%s",
    pet.displayName or pet.petId,
    pet.rarity or "Common",
    pet.variant or "Base",
    pet.tier or 1,
    pet.trait or "Keiner",
    if pet.slotIndex then " · AUSGERÜSTET" else ""
  )
end

local function shardText()
  if not latestInventory or type(latestInventory.rarityShards) ~= "table" then
    return "Shards werden geladen ..."
  end
  local parts = {}
  for _, rarity in ipairs(PetItemConfig.RarityOrder) do
    table.insert(parts, string.format("%s %d", rarity, tonumber(latestInventory.rarityShards[rarity]) or 0))
  end
  return table.concat(parts, " · ")
end

local function updateTabButtons()
  for tabId, button in pairs(tabButtons) do
    button.BackgroundColor3 = if tabId == activeTab then Color3.fromRGB(124, 58, 237) else Color3.fromRGB(30, 41, 59)
  end
end

local function renderDetail()
  local pet = findPet(selectedPetUid)
  if activeTab == "Apply" then
    traitList.Visible = true
    detailLabel.Visible = true
    detailLabel.Position = UDim2.new(0.52, 6, 1, -142)
    detailLabel.Size = UDim2.new(0.48, -12, 0, 82)
    local trait = selectedTraitId and TraitConfig.Traits[selectedTraitId] or nil
    detailLabel.Text = string.format(
      "%s\nTrait-Item: %s\nKosten: %d Gems",
      if pet then petButtonText(pet) else "Wähle links ein Pet ohne Trait.",
      if trait then trait.DisplayName else "Rechts ein Item wählen",
      PetItemConfig.ApplyGems
    )
    return
  end
  traitList.Visible = false
  detailLabel.Visible = true
  detailLabel.Position = UDim2.new(0.52, 6, 0, 88)
  detailLabel.Size = UDim2.new(0.48, -12, 1, -148)
  if not pet then
    detailLabel.Text = "Wähle links ein nicht ausgerüstetes Pet."
  elseif activeTab == "Extract" then
    detailLabel.Text = string.format(
      "%s\n\nTrait: %s\nKosten: %d Gems\nDas Pet bleibt erhalten und verliert diesen Trait. Das Item erscheint unter BAG → ITEMS.",
      petButtonText(pet),
      pet.trait or "Keiner",
      PetItemConfig.ExtractGems
    )
  else
    local current = pet.rarity or "Common"
    local nextRarity = PetItemConfig.getNextRarity(current)
    local cost = PetItemConfig.UpgradeCosts[current]
    detailLabel.Text = string.format(
      "%s\n\n%s → %s\nKosten: %d %s-Shards\nVorhanden: %d\nUID, Tier, Variante und Trait bleiben erhalten.",
      petButtonText(pet),
      current,
      nextRarity or "MAX",
      cost or 0,
      current,
      tonumber((latestInventory.rarityShards or {})[current]) or 0
    )
  end
end

local function render()
  if not panel or not latestInventory then
    return
  end
  updateTabButtons()
  summaryLabel.Text = string.format("Gems: %d\n%s", tonumber(latestInventory.gems) or 0, shardText())
  clearList(petList)
  clearList(traitList)
  local firstButton = nil
  for index, pet in ipairs(latestInventory.pets) do
    local uid = pet.uid
    local button = textButton(
      petList,
      "Pet_" .. uid,
      petButtonText(pet),
      UDim2.new(),
      UDim2.new(1, -8, 0, 64),
      function()
        if not pet.slotIndex and not inFlight then
          selectedPetUid = uid
          if activeTab ~= "Apply" then
            selectedTraitId = nil
          end
          render()
        end
      end
    )
    button.LayoutOrder = index
    button.Active = not pet.slotIndex and not inFlight
    button.Selectable = button.Active
    button.BackgroundColor3 = if uid == selectedPetUid then Color3.fromRGB(76, 29, 149) else Color3.fromRGB(30, 41, 59)
    firstButton = firstButton or button
  end
  if activeTab == "Apply" then
    for index, item in ipairs(latestInventory.traitItems or {}) do
      local traitId = item.traitId
      local button = textButton(
        traitList,
        "Trait_" .. traitId,
        string.format("%s ×%d\n%s", item.displayName, item.count, item.description),
        UDim2.new(),
        UDim2.new(1, -8, 0, 76),
        function()
          if not inFlight then
            selectedTraitId = traitId
            render()
          end
        end
      )
      button.LayoutOrder = index
      button.BackgroundColor3 = if traitId == selectedTraitId
        then Color3.fromRGB(76, 29, 149)
        else Color3.fromRGB(30, 41, 59)
    end
  end
  renderDetail()
  local selectedPet = findPet(selectedPetUid)
  local ready = selectedPet ~= nil
    and not selectedPet.slotIndex
    and not inFlight
    and (activeTab ~= "Apply" or selectedTraitId ~= nil)
  actionButton.Active = ready
  actionButton.Selectable = ready
  actionButton.AutoButtonColor = ready
  actionButton.BackgroundColor3 = if ready then Color3.fromRGB(124, 58, 237) else Color3.fromRGB(71, 85, 105)
  actionButton.Text = if activeTab == "Extract"
    then string.format("TRAIT FÜR %d GEMS ABZIEHEN", PetItemConfig.ExtractGems)
    elseif activeTab == "Apply" then string.format("TRAIT FÜR %d GEMS ANLEGEN", PetItemConfig.ApplyGems)
    else "RARITY UM EINE STUFE ERHÖHEN"
  if GuiService.SelectedObject == nil then
    GuiService.SelectedObject = firstButton
  end
end

local function renderRecycle()
  if not recyclePanel or not latestInventory then
    return
  end
  recycleSummary.Text = string.format("Gems: %d\n%s", tonumber(latestInventory.gems) or 0, shardText())
  clearList(recycleList)
  for index, pet in ipairs(latestInventory.pets) do
    local uid = pet.uid
    local rarity = pet.rarity or "Common"
    local button = textButton(
      recycleList,
      "RecyclePet_" .. uid,
      petButtonText(pet)
        .. string.format("\nRecycling: +%d %s-Shards", PetItemConfig.RecycleYields[rarity] or 0, rarity),
      UDim2.new(),
      UDim2.new(1, -8, 0, 76),
      function()
        if not pet.slotIndex and not inFlight then
          recycleUid = uid
          renderRecycle()
        end
      end
    )
    button.LayoutOrder = index
    button.Active = not pet.slotIndex and not inFlight
    button.Selectable = button.Active
    button.BackgroundColor3 = if uid == recycleUid then Color3.fromRGB(76, 29, 149) else Color3.fromRGB(30, 41, 59)
  end
  local pet = findPet(recycleUid)
  if pet then
    local rarity = pet.rarity or "Common"
    recycleDetail.Text = string.format(
      "ZERSTÖREN: %s\n\n+%d %s-Shards\nDiese Aktion kann nicht rückgängig gemacht werden.",
      petButtonText(pet),
      PetItemConfig.RecycleYields[rarity] or 0,
      rarity
    )
  else
    recycleDetail.Text = "Wähle ein nicht ausgerüstetes Pet zum Recycling."
  end
  local ready = pet ~= nil and not pet.slotIndex and not inFlight
  recycleButton.Active = ready
  recycleButton.Selectable = ready
  recycleButton.AutoButtonColor = ready
  recycleButton.BackgroundColor3 = if ready then Color3.fromRGB(190, 50, 70) else Color3.fromRGB(71, 85, 105)
end

local function applyInventory(inventory)
  if type(inventory) ~= "table" or type(inventory.pets) ~= "table" then
    return
  end
  latestInventory = inventory
  if not findPet(selectedPetUid) then
    selectedPetUid = nil
    selectedTraitId = nil
  end
  if not findPet(recycleUid) then
    recycleUid = nil
  end
  if panel and panel.Visible then
    render()
  end
  if recyclePanel and recyclePanel.Visible then
    renderRecycle()
  end
end

local function refreshInventory()
  local ok, response = pcall(function()
    return Remotes.waitFor("RequestInventory"):InvokeServer({})
  end)
  if ok and response and response.ok then
    applyInventory(response.inventory)
  elseif ok and response then
    setStatus(reasonMessages[response.reason] or tostring(response.reason))
    setRecycleStatus(reasonMessages[response.reason] or tostring(response.reason))
  else
    setStatus("Verbindungsfehler: " .. tostring(response))
    setRecycleStatus("Verbindungsfehler: " .. tostring(response))
  end
end

local function performAction(recycle)
  if inFlight then
    return
  end
  local remoteName, payload
  if recycle then
    if not findPet(recycleUid) then
      return
    end
    remoteName = "RecyclePet"
    payload = { petUid = recycleUid }
  elseif activeTab == "Extract" then
    if not findPet(selectedPetUid) then
      return
    end
    remoteName = "ExtractTrait"
    payload = { petUid = selectedPetUid }
  elseif activeTab == "Apply" then
    if not findPet(selectedPetUid) or not selectedTraitId then
      return
    end
    remoteName = "ApplyTrait"
    payload = { petUid = selectedPetUid, traitId = selectedTraitId }
  else
    if not findPet(selectedPetUid) then
      return
    end
    remoteName = "UpgradeRarity"
    payload = { petUid = selectedPetUid }
  end
  local actionTab = activeTab
  inFlight = true
  if recycle then
    setRecycleStatus("Server prüft das Recycling ...")
    renderRecycle()
  else
    setStatus("Server prüft die Aktion ...")
    render()
  end
  task.spawn(function()
    local ok, response = pcall(function()
      return Remotes.waitFor(remoteName):InvokeServer(payload)
    end)
    inFlight = false
    if not ok then
      setStatus("Verbindungsfehler: " .. tostring(response))
      setRecycleStatus("Verbindungsfehler: " .. tostring(response))
    elseif not response or not response.ok then
      local message = reasonMessages[response and response.reason]
        or tostring(response and response.reason or "Unavailable")
      setStatus(message)
      setRecycleStatus(message)
    elseif recycle then
      recycleUid = nil
      setRecycleStatus(string.format("Pet recicelt: +%d %s-Shards", response.yield or 0, response.rarity or ""))
    elseif actionTab == "Extract" then
      selectedPetUid = nil
      setStatus(
        string.format("%s als Item erhalten · %d Gems bezahlt", response.traitId or "Trait", response.cost or 0)
      )
    elseif actionTab == "Apply" then
      selectedPetUid = nil
      selectedTraitId = nil
      setStatus(string.format("%s angelegt · %d Gems bezahlt", response.traitId or "Trait", response.cost or 0))
    else
      selectedPetUid = nil
      setStatus(string.format("Rarity erhöht: %s → %s", response.currentRarity or "", response.rarity or ""))
    end
    refreshInventory()
    if recycle then
      renderRecycle()
    else
      render()
    end
  end)
end

local function setOpen(open, tab)
  if not panel then
    return
  end
  if open and tab == "Fusion" then
    setOpen(false)
    if fusionHandler then
      fusionHandler()
    end
    return
  end
  if open then
    if tab and tab ~= "Fusion" then
      activeTab = tab
    end
    recyclePanel.Visible = false
    MenuInputClient.open("PetItems")
    panel.Visible = true
    selectedPetUid = nil
    selectedTraitId = nil
    setStatus("Wähle Pet und gegebenenfalls ein Trait-Item. Der Server prüft die Aktion.")
    render()
    task.spawn(refreshInventory)
    return
  end
  panel.Visible = false
  GuiService.SelectedObject = nil
  MenuInputClient.close("PetItems")
end

local function setRecycleOpen(open)
  if not recyclePanel then
    return
  end
  if open then
    panel.Visible = false
    MenuInputClient.open("Recycle")
    recyclePanel.Visible = true
    recycleUid = nil
    setRecycleStatus("Wähle ein Pet. Es wird endgültig zerstört.")
    renderRecycle()
    task.spawn(refreshInventory)
    return
  end
  recyclePanel.Visible = false
  GuiService.SelectedObject = nil
  MenuInputClient.close("Recycle")
end

function PetItemClient.setOpen(open, tab)
  setOpen(open, tab)
end

function PetItemClient.setRecycleOpen(open)
  setRecycleOpen(open)
end

function PetItemClient.setFusionHandler(handler)
  fusionHandler = handler
end

local function createInterface()
  panel = createPanel("PetItemStationUI", "FUSIONSLAB · TRAITS & RARITY", 55)
  local content = Instance.new("Frame")
  content.Name = "ItemContent"
  content.BackgroundTransparency = 1
  content.Position = UDim2.new(0, 18, 0, 90)
  content.Size = UDim2.new(1, -36, 1, -126)
  content.Parent = panel
  for index, tab in ipairs(PetItemConfig.Tabs) do
    local tabId = tab.Id
    local button = textButton(
      panel,
      "Tab_" .. tabId,
      tab.Label,
      UDim2.new((index - 1) / #PetItemConfig.Tabs, if index == 1 then 18 else 0, 0, 48),
      UDim2.new(1 / #PetItemConfig.Tabs, -24, 0, 34),
      function()
        setOpen(true, tabId)
      end
    )
    button.TextScaled = true
    tabButtons[tabId] = button
  end
  summaryLabel =
    textLabel(content, "Summary", "", UDim2.new(), UDim2.new(1, 0, 0, 42), 12, Color3.fromRGB(247, 200, 67))
  summaryLabel.TextScaled = true
  statusLabel =
    textLabel(content, "Status", "", UDim2.new(0, 0, 0, 46), UDim2.new(1, 0, 0, 36), 13, Color3.fromRGB(165, 180, 252))
  petList = scrollingFrame(content, "ItemPetList", UDim2.new(0, 0, 0, 88), UDim2.new(0.48, -12, 1, -148))
  traitList = scrollingFrame(content, "TraitItemList", UDim2.new(0.52, 6, 0, 88), UDim2.new(0.48, -12, 1, -232))
  detailLabel = textLabel(
    content,
    "Detail",
    "",
    UDim2.new(0.52, 6, 0, 88),
    UDim2.new(0.48, -12, 1, -148),
    14,
    Color3.fromRGB(226, 232, 240)
  )
  actionButton = textButton(
    content,
    "ItemAction",
    "AUSFÜHREN",
    UDim2.new(0, 0, 1, -12),
    UDim2.new(1, 0, 0, 40),
    function()
      performAction(false)
    end
  )
  actionButton.AnchorPoint = Vector2.new(0, 1)
  actionButton.Active = false
  actionButton.Selectable = false
  actionButton.AutoButtonColor = false

  recyclePanel = createPanel("RecycleStationUI", "MARKTPLATZ · RECYCLING", 56)
  local recycleContent = Instance.new("Frame")
  recycleContent.BackgroundTransparency = 1
  recycleContent.Position = UDim2.new(0, 18, 0, 62)
  recycleContent.Size = UDim2.new(1, -36, 1, -98)
  recycleContent.Parent = recyclePanel
  recycleSummary =
    textLabel(recycleContent, "Summary", "", UDim2.new(), UDim2.new(1, 0, 0, 42), 12, Color3.fromRGB(247, 200, 67))
  recycleSummary.TextScaled = true
  recycleStatus = textLabel(
    recycleContent,
    "Status",
    "",
    UDim2.new(0, 0, 0, 46),
    UDim2.new(1, 0, 0, 36),
    13,
    Color3.fromRGB(165, 180, 252)
  )
  recycleList = scrollingFrame(recycleContent, "RecyclePetList", UDim2.new(0, 0, 0, 88), UDim2.new(0.48, -12, 1, -148))
  recycleDetail = textLabel(
    recycleContent,
    "Detail",
    "",
    UDim2.new(0.52, 6, 0, 88),
    UDim2.new(0.48, -12, 1, -148),
    14,
    Color3.fromRGB(226, 232, 240)
  )
  recycleButton = textButton(
    recycleContent,
    "RecycleAction",
    "PET ENDGÜLTIG RECYCELN",
    UDim2.new(0, 0, 1, -12),
    UDim2.new(1, 0, 0, 40),
    function()
      performAction(true)
    end
  )
  recycleButton.AnchorPoint = Vector2.new(0, 1)
  recycleButton.Active = false
  recycleButton.Selectable = false
  recycleButton.AutoButtonColor = false
end

function PetItemClient.init()
  if initialized then
    return
  end
  initialized = true
  createInterface()
  MenuInputClient.register("PetItems", setOpen)
  MenuInputClient.register("Recycle", setRecycleOpen)
  Remotes.waitFor("RecycleStationOpened").OnClientEvent:Connect(function()
    setRecycleOpen(true)
  end)
  Remotes.waitFor("InventoryChanged").OnClientEvent:Connect(applyInventory)
end

return PetItemClient

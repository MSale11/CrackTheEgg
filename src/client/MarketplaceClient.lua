local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CannonConfig = require(Shared.CannonConfig)
local GameConfig = require(Shared.GameConfig)
local InterfaceShellMath = require(Shared.InterfaceShellMath)
local PetCombatMath = require(Shared.PetCombatMath)
local Remotes = require(Shared.Remotes)
local MenuInputClient = require(script.Parent.MenuInputClient)
local UIStyleClient = require(script.Parent.UIStyleClient)
local GamepadNavigationClient = require(script.Parent.GamepadNavigationClient)

local MarketplaceClient = {
  PurchaseCompleted = Instance.new("BindableEvent"),
}
local player = Players.LocalPlayer
local panel = nil
local list = nil
local coinsLabel = nil
local statusLabel = nil
local latestState = nil
local initialized = false
local purchaseInFlight = false
local refreshMarketplace = nil
local renderMarketplace = nil
local tabButtons = {}
local activeTab = "Turret"
local closeButton = nil
local latestCatalog = nil
local catalogInFlight = false
local interfaceMode = "Marketplace"
local titleLabel = nil

local upgradeDefinitions = {
  { id = "Caliber", stateKey = "caliber", displayName = "Kaliber", description = "Erhöht den Schaden pro Schuss." },
  {
    id = "FireRate",
    stateKey = "fireRate",
    displayName = "Feuerrate",
    description = "Verringert den Cooldown pro Schuss.",
  },
  {
    id = "ShellBreaker",
    stateKey = "shellBreaker",
    displayName = "Schalenbrecher",
    description = "Mehr Schaden gegen ShellLayer 1 und 2.",
  },
  {
    id = "AutoFire",
    stateKey = "autoFire",
    displayName = "Auto-Turret",
    description = "80 % Schaden/Tempo · Mastery: 100 % · pausiert im Sitz.",
  },
}

local reasonMessages = {
  InvalidPayload = "Ungültige Upgrade-Anfrage",
  UnknownUpgrade = "Unbekanntes Upgrade",
  MaxLevel = "Diese Maximalstufe ist bereits erreicht",
  NotEnoughCoins = "Nicht genug Coins für dieses Upgrade",
  InvalidSlot = "Schalte die Pet-Sockel der Reihe nach frei",
  MilestoneRequired = "Noch nicht genug Hatches für diesen Sockel",
  RebirthRequired = "Die nötige Rebirth-Stufe fehlt",
  ProgressionRequired = "Für diesen Sockel fehlt noch ein Fortschritt",
  NotConfigured = "Roblox Store ID fehlt noch; der Server hat keine Kaufanfrage angenommen",
  ContextRequired = "Dieses Angebot ist nur im passenden Spielkontext verfügbar",
  AlreadyOwned = "Dieses Angebot ist bereits aktiv",
  IncludedInBundle = "Dieser Effekt ist im Combat Bundle bereits enthalten",
  BundleRedundant = "Beide Einzel-Effekte sind bereits aktiv",
  TeamSlotSequence = "Zuerst muss Team Slot I gekauft werden",
  SlotProgressRequired = "Zuerst muss der erste Pet-Sockel freigeschaltet werden",
  NoLockedTeamSlot = "Alle Team-Sockel sind bereits freigeschaltet",
  TooFar = "Gehe näher an den Marktplatz",
  Cooldown = "Bitte warte einen Moment vor der nächsten Anfrage",
  PromptInFlight = "Ein Roblox-Kaufdialog ist bereits geöffnet",
  PromptFailed = "Der Roblox-Kaufdialog konnte nicht geöffnet werden",
  UnknownOffer = "Unbekanntes Angebot",
  Unavailable = "Der Kauf ist vorübergehend nicht verfügbar",
}

local function setStatus(message)
  if statusLabel then
    statusLabel.Text = message
  end
end

local function clearList()
  for _, child in ipairs(list:GetChildren()) do
    if not child:IsA("UIListLayout") then
      child:Destroy()
    end
  end
end

local function getUpgradeValues(definition)
  local level = latestState[definition.stateKey]
  local cost = CannonConfig.getUpgradeCost(definition.id, level)
  local currentValue = nil
  local nextValue = nil
  if definition.id == "Caliber" then
    currentValue = CannonConfig.getDamage(level)
    if cost then
      nextValue = CannonConfig.getDamage(level + 1)
    end
  elseif definition.id == "FireRate" then
    currentValue = CannonConfig.getCooldown(level)
    if cost then
      nextValue = CannonConfig.getCooldown(level + 1)
    end
  elseif definition.id == "ShellBreaker" then
    currentValue = CannonConfig.getShellBreakerMultiplier(level, 1)
    if cost then
      nextValue = CannonConfig.getShellBreakerMultiplier(level + 1, 1)
    end
  else
    currentValue = level
    if cost then
      nextValue = level + 1
    end
  end
  return level, cost, currentValue, nextValue
end

local function formatUpgradeValue(definition, currentValue, nextValue)
  local text = ""
  if definition.id == "Caliber" then
    text = string.format("Schaden: %.1f", currentValue)
    if nextValue then
      text = text .. string.format("  →  %.1f", nextValue)
    end
  elseif definition.id == "FireRate" then
    text = string.format("Cooldown: %.2fs", currentValue)
    if nextValue then
      text = text .. string.format("  →  %.2fs", nextValue)
    end
  elseif definition.id == "ShellBreaker" then
    text = string.format("ShellLayer 1/2: ×%.2f", currentValue)
    if nextValue then
      text = text .. string.format("  →  ×%.2f", nextValue)
    end
  else
    text = "Automatik: " .. (if currentValue > 0 then "An" else "Aus")
    if nextValue then
      text = text .. (if nextValue > 0 then "  →  An" else "  →  Aus")
    end
  end
  return text
end

local function performPurchase(remoteName, payload, pendingMessage, successMessage)
  if purchaseInFlight then
    return
  end
  purchaseInFlight = true
  setStatus(pendingMessage)
  task.spawn(function()
    local ok, response = pcall(function()
      return Remotes.waitFor(remoteName):InvokeServer(payload)
    end)
    if not ok then
      purchaseInFlight = false
      setStatus("Verbindungsfehler: " .. tostring(response))
      if renderMarketplace then
        renderMarketplace()
      end
      return
    end
    if not response or not response.ok then
      purchaseInFlight = false
      local reason = response and response.reason or "Unavailable"
      setStatus(reasonMessages[reason] or tostring(reason))
      if renderMarketplace then
        renderMarketplace()
      end
      return
    end
    setStatus(successMessage)
    MarketplaceClient.PurchaseCompleted:Fire(response)
    if refreshMarketplace then
      refreshMarketplace()
    end
    purchaseInFlight = false
    if renderMarketplace then
      renderMarketplace()
    end
  end)
end

local function purchaseUpgrade(upgradeId)
  performPurchase("UpgradeCannon", { upgrade = upgradeId }, "Upgrade wird gekauft ...", "Upgrade erfolgreich gekauft.")
end

local function unlockPetSlot(slotIndex)
  performPurchase(
    "UnlockSlot",
    { slotIndex = slotIndex },
    "Pet-Sockel wird freigeschaltet ...",
    string.format("Pet-Sockel %d erfolgreich freigeschaltet.", slotIndex)
  )
end

local function applyCatalog(catalog)
  if type(catalog) ~= "table" or type(catalog.offers) ~= "table" then
    return
  end
  latestCatalog = catalog
  if panel and panel.Visible and activeTab == "Offers" then
    renderMarketplace()
  end
end

local function refreshCatalog(refreshOwnership)
  if catalogInFlight then
    return
  end
  catalogInFlight = true
  task.spawn(function()
    local remoteName = if refreshOwnership == true then "RefreshMonetization" else "RequestMonetizationCatalog"
    local ok, response = pcall(function()
      return Remotes.waitFor(remoteName):InvokeServer({})
    end)
    catalogInFlight = false
    if not ok then
      setStatus("Katalog nicht erreichbar: " .. tostring(response))
      return
    end
    if not response or not response.ok then
      local reason = response and response.reason or "Unavailable"
      setStatus(reasonMessages[reason] or tostring(reason))
      return
    end
    applyCatalog(response)
  end)
end

local function promptMonetizationOffer(offerId)
  if purchaseInFlight then
    return
  end
  purchaseInFlight = true
  setStatus("Roblox-Kaufdialog wird geöffnet ...")
  task.spawn(function()
    local ok, response = pcall(function()
      return Remotes.waitFor("PromptMonetizationPurchase"):InvokeServer({ offerId = offerId })
    end)
    purchaseInFlight = false
    if not ok then
      setStatus("Verbindungsfehler: " .. tostring(response))
    elseif not response or not response.ok then
      local reason = response and response.reason or "Unavailable"
      setStatus(reasonMessages[reason] or tostring(reason))
    elseif response.prompted == true then
      setStatus("Kaufdialog angefordert. Der Kauf ist erst nach der Store-Bestätigung aktiv.")
    end
    if renderMarketplace then
      renderMarketplace()
    end
  end)
end

local function createTextLabel(parent, name, text, position, size, textSize, font, color)
  local label = Instance.new("TextLabel")
  label.Name = name
  label.BackgroundTransparency = 1
  label.BorderSizePixel = 0
  label.Position = position
  label.Size = size
  label.Font = font
  label.TextSize = textSize
  label.TextColor3 = color or Color3.fromRGB(255, 255, 255)
  label.TextXAlignment = Enum.TextXAlignment.Left
  label.TextYAlignment = Enum.TextYAlignment.Top
  label.TextWrapped = true
  label.Text = text
  label.Parent = parent
  return label
end

local function createUpgradeRow(parent, definition, index)
  local level, cost, currentValue, nextValue = getUpgradeValues(definition)
  local maxLevel = CannonConfig.MaxLevels[definition.id]
  local canBuy = cost ~= nil and latestState.coins >= cost and not purchaseInFlight
  local evolutionStage = if definition.id == "Caliber" then CannonConfig.getEvolutionStage(level) else nil
  local evolutionColor = if evolutionStage
    then Color3.new(evolutionStage.GlowColor.R, evolutionStage.GlowColor.G, evolutionStage.GlowColor.B)
    else nil
  local displayName = string.format("%s  |  Level %d/%d", definition.displayName, level, maxLevel)
  local description = definition.description
  if evolutionStage then
    displayName = string.format("%s  |  %s", displayName, evolutionStage.Name)
    local nextStage = if cost then CannonConfig.getEvolutionStage(level + 1) else nil
    if nextStage and nextStage.Id ~= evolutionStage.Id then
      description = string.format("%s Nächste Optik: %s ab Level %d.", description, nextStage.Name, nextStage.MinLevel)
    elseif not cost then
      description = string.format("%s %s-Endstufe erreicht.", description, evolutionStage.Name)
    end
  end
  local accentColor = evolutionColor
    or (if definition.id == "AutoFire" then Color3.fromRGB(247, 200, 67) else Color3.fromRGB(139, 92, 246))
  local row = Instance.new("Frame")
  row.Name = "Upgrade_" .. definition.id
  row.Size = UDim2.new(1, -8, 0, 112)
  row.BackgroundColor3 = if definition.id == "AutoFire"
    then Color3.fromRGB(55, 35, 90)
    elseif index % 2 == 0 then Color3.fromRGB(30, 41, 59)
    else Color3.fromRGB(15, 23, 42)
  row.BackgroundTransparency = 0.1
  row.BorderSizePixel = 0
  row.LayoutOrder = index
  row.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 10)
  corner.Parent = row
  local rowStroke = Instance.new("UIStroke")
  rowStroke.Color = accentColor
  rowStroke.Transparency = 0.45
  rowStroke.Parent = row
  local rowGradient = Instance.new("UIGradient")
  rowGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(
      0,
      if definition.id == "AutoFire" then Color3.fromRGB(91, 51, 140) else Color3.fromRGB(30, 41, 59)
    ),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 10, 24)),
  })
  rowGradient.Rotation = 90
  rowGradient.Parent = row

  createTextLabel(
    row,
    "Name",
    displayName,
    UDim2.new(0, 12, 0, 7),
    UDim2.new(1, -160, 0, 25),
    17,
    Enum.Font.GothamBold,
    Color3.fromRGB(255, 255, 255)
  )
  createTextLabel(
    row,
    "Description",
    description,
    UDim2.new(0, 12, 0, 34),
    UDim2.new(1, -160, 0, 22),
    13,
    Enum.Font.Gotham,
    Color3.fromRGB(203, 213, 225)
  )
  createTextLabel(
    row,
    "Value",
    formatUpgradeValue(definition, currentValue, nextValue),
    UDim2.new(0, 12, 0, 59),
    UDim2.new(1, -160, 0, 23),
    14,
    Enum.Font.GothamBold,
    evolutionColor or Color3.fromRGB(39, 229, 242)
  )
  createTextLabel(
    row,
    "Cost",
    if cost then string.format("Kosten: %d Coins", cost) else "Maximalstufe erreicht",
    UDim2.new(0, 12, 0, 85),
    UDim2.new(1, -160, 0, 20),
    12,
    Enum.Font.Gotham,
    Color3.fromRGB(247, 200, 67)
  )

  local button = Instance.new("TextButton")
  button.Name = "Buy_" .. definition.id
  button.AnchorPoint = Vector2.new(1, 0.5)
  button.Position = UDim2.new(1, -12, 0.5, 0)
  button.Size = UDim2.new(0, 128, 0, 42)
  button.BackgroundColor3 = if canBuy then Color3.fromRGB(34, 197, 94) else Color3.fromRGB(100, 116, 139)
  button.TextColor3 = Color3.fromRGB(255, 255, 255)
  button.Font = Enum.Font.GothamBold
  button.TextSize = 14
  button.Text = if not cost
    then "MAX"
    elseif definition.id == "AutoFire" then "AKTIVIEREN"
    elseif latestState.coins < cost then "ZU TEUER"
    else "KAUFEN"
  button.Active = canBuy
  button.Selectable = canBuy
  button.AutoButtonColor = canBuy
  button.Parent = row
  local buttonCorner = Instance.new("UICorner")
  buttonCorner.CornerRadius = UDim.new(0, 8)
  buttonCorner.Parent = button
  local buttonStroke = Instance.new("UIStroke")
  buttonStroke.Color = if canBuy then Color3.fromRGB(52, 211, 153) else Color3.fromRGB(100, 116, 139)
  buttonStroke.Transparency = 0.35
  buttonStroke.Parent = button
  local buttonGradient = Instance.new("UIGradient")
  buttonGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, if canBuy then Color3.fromRGB(52, 211, 153) else Color3.fromRGB(100, 116, 139)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(15, 23, 42)),
  })
  buttonGradient.Rotation = 90
  buttonGradient.Parent = button
  button.Activated:Connect(function()
    if canBuy then
      purchaseUpgrade(definition.id)
    end
  end)
end

local function createOfferRow(parent, offer, index)
  local canBuy = offer.configured == true and offer.available == true and not purchaseInFlight
  local accent = if canBuy
    then Color3.fromRGB(52, 211, 153)
    elseif offer.owned then Color3.fromRGB(39, 229, 242)
    else Color3.fromRGB(100, 116, 139)
  local row = Instance.new("Frame")
  row.Name = "Offer_" .. tostring(offer.id)
  row.Size = UDim2.new(1, -8, 0, 116)
  row.BackgroundColor3 = if index % 2 == 0 then Color3.fromRGB(30, 41, 59) else Color3.fromRGB(15, 23, 42)
  row.BackgroundTransparency = 0.1
  row.BorderSizePixel = 0
  row.LayoutOrder = index
  row.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 10)
  corner.Parent = row
  local stroke = Instance.new("UIStroke")
  stroke.Color = accent
  stroke.Transparency = 0.4
  stroke.Parent = row
  local title = if offer.kind == "Pass" then "GAME PASS" else "DEV PRODUCT"
  createTextLabel(
    row,
    "Name",
    string.format("%s  |  %s", offer.name, title),
    UDim2.new(0, 12, 0, 7),
    UDim2.new(1, -160, 0, 25),
    16,
    Enum.Font.GothamBold,
    Color3.fromRGB(255, 255, 255)
  )
  createTextLabel(
    row,
    "Description",
    offer.description,
    UDim2.new(0, 12, 0, 34),
    UDim2.new(1, -160, 0, 34),
    12,
    Enum.Font.Gotham,
    Color3.fromRGB(203, 213, 225)
  )
  local statusText = reasonMessages[offer.reason] or tostring(offer.reason or "Nicht verfügbar")
  if not offer.configured then
    statusText = "Store ID 0 · ID FEHLT · NotConfigured"
  elseif offer.owned then
    statusText = "Status: bereits aktiv"
  elseif offer.available then
    statusText = "Status: Server prüft Kontext und Receipt"
  end
  if offer.count ~= nil then
    statusText = statusText .. string.format("  |  Bestand: %d", offer.count)
  end
  createTextLabel(
    row,
    "Value",
    statusText,
    UDim2.new(0, 12, 0, 70),
    UDim2.new(1, -160, 0, 22),
    12,
    Enum.Font.GothamBold,
    accent
  )
  local priceText = if offer.priceRobux then string.format("%d Robux", offer.priceRobux) else "Preis im Roblox Store"
  createTextLabel(
    row,
    "Cost",
    priceText,
    UDim2.new(0, 12, 0, 93),
    UDim2.new(1, -160, 0, 18),
    11,
    Enum.Font.Gotham,
    Color3.fromRGB(247, 200, 67)
  )
  local button = Instance.new("TextButton")
  button.Name = "BuyOffer_" .. tostring(offer.id)
  button.AnchorPoint = Vector2.new(1, 0.5)
  button.Position = UDim2.new(1, -12, 0.5, 0)
  button.Size = UDim2.new(0, 128, 0, 42)
  button.BackgroundColor3 = if canBuy then Color3.fromRGB(34, 197, 94) else Color3.fromRGB(100, 116, 139)
  button.TextColor3 = Color3.fromRGB(255, 255, 255)
  button.Font = Enum.Font.GothamBold
  button.TextSize = 12
  button.Text = if not offer.configured
    then "ID FEHLT"
    elseif offer.owned then "AKTIV"
    elseif not offer.available then "GESPERRT"
    else "KAUFEN"
  button.Active = canBuy
  button.Selectable = canBuy
  button.AutoButtonColor = canBuy
  button.Parent = row
  local buttonCorner = Instance.new("UICorner")
  buttonCorner.CornerRadius = UDim.new(0, 8)
  buttonCorner.Parent = button
  button.Activated:Connect(function()
    if canBuy then
      promptMonetizationOffer(offer.id)
    end
  end)
end

local function updateTabButtons()
  for tab, button in pairs(tabButtons) do
    local selected = tab == activeTab
    button.BackgroundColor3 = if selected then Color3.fromRGB(29, 78, 216) else Color3.fromRGB(30, 41, 59)
    button.TextColor3 = if selected then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(148, 163, 184)
    local stroke = button:FindFirstChildOfClass("UIStroke")
    if stroke then
      stroke.Color = if selected then Color3.fromRGB(39, 229, 242) else Color3.fromRGB(100, 116, 139)
    end
  end
end

local function setActiveTab(tab)
  if interfaceMode ~= "Marketplace" or not tabButtons[tab] or activeTab == tab then
    return
  end
  activeTab = tab
  list.CanvasPosition = Vector2.zero
  setStatus(
    if tab == "PetSlots"
      then "Sockel 2/3: Coins · 4–6: Hatches oder Rebirth 1 · 7–10: Rebirth."
      elseif tab == "Offers" then "Store-Angebote werden ausschließlich vom Server freigegeben."
      else "Wähle ein Turret-Upgrade."
  )
  if tab == "Offers" then
    refreshCatalog(false)
  end
  updateTabButtons()
  if renderMarketplace then
    renderMarketplace()
  end
end

local function createTabButton(parent, tab, text, position)
  local button = Instance.new("TextButton")
  button.Name = "Tab_" .. tab
  button.Position = position
  button.Size = UDim2.new(1 / #InterfaceShellMath.MarketplaceTabs, -20, 0, 34)
  button.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
  button.BorderSizePixel = 0
  button.Font = Enum.Font.GothamBold
  button.TextSize = 13
  button.Text = text
  button.TextColor3 = Color3.fromRGB(148, 163, 184)
  button.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 8)
  corner.Parent = button
  local stroke = Instance.new("UIStroke")
  stroke.Color = Color3.fromRGB(100, 116, 139)
  stroke.Transparency = 0.35
  stroke.Parent = button
  tabButtons[tab] = button
  button.Activated:Connect(function()
    setActiveTab(tab)
  end)
  return button
end

local function isSlotAvailable(slotIndex)
  if type(latestState.availableSlots) == "table" then
    for _, availableSlot in ipairs(latestState.availableSlots) do
      if availableSlot == slotIndex then
        return true
      end
    end
    return false
  end
  return slotIndex <= (tonumber(latestState.unlockedSlots) or 0)
end

local function createPetSlotRow(parent, slotIndex, index)
  local unlockedSlots = math.clamp(math.floor(tonumber(latestState.unlockedSlots) or 0), 0, GameConfig.Slots.MaxSlots)
  local unlocked = isSlotAvailable(slotIndex)
  local evaluation = PetCombatMath.evaluateSlotUnlock({
    coins = latestState.coins,
    totalHatches = latestState.totalHatches,
    totalLayerBreaks = latestState.totalLayerBreaks,
    totalQuestClaims = latestState.totalQuestClaims,
    rebirths = latestState.rebirths,
    groupConfigured = latestState.groupConfigured,
    groupMember = latestState.groupMember,
    slots = { unlocked = unlockedSlots },
    monetization = { teamSlotsPurchased = latestState.teamSlotsPurchased or 0 },
  }, slotIndex, GameConfig)
  local passProgress = unlocked and evaluation.ok and evaluation.passUnlocked == true
  local canBuy = evaluation.ok and not purchaseInFlight
  local accent = if unlocked
    then Color3.fromRGB(52, 211, 153)
    elseif evaluation.ok then Color3.fromRGB(247, 200, 67)
    else Color3.fromRGB(139, 92, 246)
  local statusText = nil
  if passProgress then
    statusText = "Status: Zusatz-Slot aktiv · Gratis-Fortschritt bleibt optional"
  elseif unlocked then
    statusText = "Status: Freigeschaltet und bereit für ein Pet"
  elseif evaluation.ok then
    statusText = "Status: Nächster Sockel · jetzt freischaltbar"
  elseif evaluation.reason == "InvalidSlot" then
    statusText =
      string.format("Zuerst Sockel %02d freischalten", math.min(unlockedSlots + 1, GameConfig.Slots.MaxSlots))
  elseif type(evaluation.requirements) == "table" then
    statusText = PetCombatMath.getSlotProgressText(evaluation)
  else
    statusText = reasonMessages[evaluation.reason] or "Freischaltung derzeit nicht verfügbar"
  end
  local buttonText = if passProgress
    then "FORTSCHRITT"
    elseif unlocked then "AKTIV"
    elseif evaluation.ok then "FREISCHALTEN"
    elseif evaluation.reason == "NotEnoughCoins" then "ZU TEUER"
    elseif evaluation.reason == "InvalidSlot" then "GESPERRT"
    else "FORTSCHRITT"

  local row = Instance.new("Frame")
  row.Name = string.format("PetSlot_%02d", slotIndex)
  row.Size = UDim2.new(1, -8, 0, 112)
  row.BackgroundColor3 = if unlocked
    then Color3.fromRGB(20, 83, 45)
    elseif index % 2 == 0 then Color3.fromRGB(30, 41, 59)
    else Color3.fromRGB(15, 23, 42)
  row.BackgroundTransparency = 0.1
  row.BorderSizePixel = 0
  row.LayoutOrder = index
  row.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 10)
  corner.Parent = row
  local rowStroke = Instance.new("UIStroke")
  rowStroke.Color = accent
  rowStroke.Transparency = 0.45
  rowStroke.Parent = row
  local rowGradient = Instance.new("UIGradient")
  rowGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 41, 59)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 10, 24)),
  })
  rowGradient.Rotation = 90
  rowGradient.Parent = row

  createTextLabel(
    row,
    "Name",
    string.format("PET-SOCKEL %02d  |  %s", slotIndex, if unlocked then "FREI" else "GESPERRT"),
    UDim2.new(0, 12, 0, 7),
    UDim2.new(1, -160, 0, 25),
    17,
    Enum.Font.GothamBold,
    Color3.fromRGB(255, 255, 255)
  )
  createTextLabel(
    row,
    "Description",
    "Zusätzlicher Platz für ein Pet mit automatischem Feuer.",
    UDim2.new(0, 12, 0, 34),
    UDim2.new(1, -160, 0, 22),
    13,
    Enum.Font.Gotham,
    Color3.fromRGB(203, 213, 225)
  )
  createTextLabel(
    row,
    "Value",
    statusText,
    UDim2.new(0, 12, 0, 59),
    UDim2.new(1, -160, 0, 23),
    14,
    Enum.Font.GothamBold,
    accent
  )
  createTextLabel(
    row,
    "Cost",
    if passProgress
      then "Gratis-Fortschritt bestätigen · 0 Coins"
      elseif unlocked then "Pet im Inventar auf diesen Sockel setzen"
      elseif evaluation.ok and evaluation.cost > 0 then string.format("Kosten: %d Coins", evaluation.cost)
      elseif evaluation.ok then "Kosten: 0 Coins · Alternative erfüllt"
      else PetCombatMath.getSlotUnlockText(slotIndex, GameConfig),
    UDim2.new(0, 12, 0, 85),
    UDim2.new(1, -160, 0, 20),
    12,
    Enum.Font.Gotham,
    Color3.fromRGB(247, 200, 67)
  )

  local button = Instance.new("TextButton")
  button.Name = string.format("Unlock_PetSlot_%02d", slotIndex)
  button.AnchorPoint = Vector2.new(1, 0.5)
  button.Position = UDim2.new(1, -12, 0.5, 0)
  button.Size = UDim2.new(0, 128, 0, 42)
  button.BackgroundColor3 = if canBuy
    then Color3.fromRGB(34, 197, 94)
    elseif unlocked then Color3.fromRGB(21, 128, 61)
    else Color3.fromRGB(100, 116, 139)
  button.TextColor3 = Color3.fromRGB(255, 255, 255)
  button.Font = Enum.Font.GothamBold
  button.TextSize = 12
  button.Text = buttonText
  button.Active = canBuy
  button.Selectable = canBuy
  button.AutoButtonColor = canBuy
  button.Parent = row
  local buttonCorner = Instance.new("UICorner")
  buttonCorner.CornerRadius = UDim.new(0, 8)
  buttonCorner.Parent = button
  local buttonStroke = Instance.new("UIStroke")
  buttonStroke.Color = accent
  buttonStroke.Transparency = 0.35
  buttonStroke.Parent = button
  button.Activated:Connect(function()
    if canBuy then
      unlockPetSlot(slotIndex)
    end
  end)
end

local function renderMarketplaceContent()
  if not panel or not panel.Visible then
    return
  end
  clearList()
  updateTabButtons()
  if activeTab == "Offers" then
    local refreshButton = Instance.new("TextButton")
    refreshButton.Name = "RefreshMonetization"
    refreshButton.Size = UDim2.new(1, -8, 0, 36)
    refreshButton.BackgroundColor3 = Color3.fromRGB(29, 78, 216)
    refreshButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    refreshButton.Font = Enum.Font.GothamBold
    refreshButton.TextSize = 13
    refreshButton.Text = "STATUS AKTUALISIEREN"
    refreshButton.LayoutOrder = 0
    refreshButton.Parent = list
    refreshButton.Activated:Connect(function()
      refreshCatalog(true)
    end)
    if not latestCatalog then
      local loading = createTextLabel(
        list,
        "CatalogLoading",
        "Katalog wird vom Server geladen ...",
        UDim2.new(),
        UDim2.new(1, -8, 0, 48),
        14,
        Enum.Font.Gotham,
        Color3.fromRGB(203, 213, 225)
      )
      loading.LayoutOrder = 1
    else
      local luckLabel = createTextLabel(
        list,
        "LuckStatus",
        string.format(
          "Boss-Luck Lobby +%d/%d · dein Boost %ds · Rarity +%d/%d · %ds",
          latestCatalog.serverLuckStacks or 0,
          latestCatalog.serverLuckCap or 0,
          latestCatalog.serverLuckRemaining or 0,
          latestCatalog.rarityLuckStacks or 0,
          latestCatalog.rarityLuckCap or 0,
          latestCatalog.rarityLuckRemaining or 0
        ),
        UDim2.new(),
        UDim2.new(1, -8, 0, 42),
        12,
        Enum.Font.Gotham,
        Color3.fromRGB(165, 180, 252)
      )
      luckLabel.LayoutOrder = 1
      local visibleIndex = 1
      for _, offer in ipairs(latestCatalog.offers) do
        if offer.visible ~= false then
          visibleIndex += 1
          createOfferRow(list, offer, visibleIndex)
        end
      end
    end
    return
  end
  if not latestState then
    coinsLabel.Text = "Coins: ..."
    return
  end
  coinsLabel.Text = string.format("Coins: %d", latestState.coins)
  if activeTab == "PetSlots" then
    local unlockedSlots = math.clamp(math.floor(tonumber(latestState.unlockedSlots) or 0), 0, GameConfig.Slots.MaxSlots)
    local availableCount = if type(latestState.availableSlots) == "table"
      then #latestState.availableSlots
      else unlockedSlots
    local hintText = if availableCount < 1
      then "Sockel 1 kommt nach dem ersten Hatch. Danach kannst du Sockel 2 und 3 hier mit Coins freischalten."
      else string.format(
        "%d/%d Sockel verfügbar · %d gratis erspielt.",
        availableCount,
        GameConfig.Slots.MaxSlots,
        unlockedSlots
      )
    local hint = createTextLabel(
      list,
      "SlotHint",
      hintText,
      UDim2.new(),
      UDim2.new(1, -8, 0, 38),
      13,
      Enum.Font.Gotham,
      Color3.fromRGB(148, 163, 184)
    )
    hint.LayoutOrder = 0
    hint.TextYAlignment = Enum.TextYAlignment.Center
    for slotIndex = 2, GameConfig.Slots.MaxSlots do
      createPetSlotRow(list, slotIndex, slotIndex - 1)
    end
  else
    for index, definition in ipairs(upgradeDefinitions) do
      createUpgradeRow(list, definition, index)
    end
  end
end

renderMarketplace = function()
  renderMarketplaceContent()
  if panel then
    UIStyleClient.styleRenderedTree(panel)
  end
end

refreshMarketplace = function()
  local ok, state = pcall(function()
    return Remotes.waitFor("RequestState"):InvokeServer({})
  end)
  if ok and state then
    latestState = state
    renderMarketplace()
  elseif not ok then
    setStatus("Verbindungsfehler: " .. tostring(state))
  else
    setStatus("Marktplatzdaten sind vorübergehend nicht verfügbar.")
  end
end

local function applyInterfaceMode()
  local shop = interfaceMode == "Shop"
  titleLabel.Text = if shop then "ROBUX & PASSES" else "UPGRADE MARKT"
  for _, button in pairs(tabButtons) do
    button.Visible = not shop
  end
  list.Position = UDim2.new(0, 16, 0, if shop then 114 else 156)
  list.Size = UDim2.new(1, -32, 1, if shop then -150 else -192)
end

local function setOpen(open, mode)
  if open then
    if panel.Visible then
      return
    end
    interfaceMode = if mode == "Shop" then "Shop" else "Marketplace"
    if interfaceMode == "Shop" then
      activeTab = "Offers"
    elseif activeTab == "Offers" then
      activeTab = "Turret"
    end
    MenuInputClient.open("Marketplace")
    panel.Visible = true
    applyInterfaceMode()
    GuiService.AutoSelectGuiEnabled = UserInputService.GamepadEnabled
    GuiService.SelectedObject = closeButton
    setStatus(
      if activeTab == "PetSlots"
        then "Sockel 2/3: Coins · 4–6: Hatches oder Rebirth 1 · 7–10: Rebirth."
        elseif activeTab == "Offers" then "Store-Angebote werden ausschließlich vom Server freigegeben."
        else "Wähle ein Turret-Upgrade."
    )
    if activeTab == "Offers" then
      refreshCatalog(false)
    end
    coinsLabel.Text = if interfaceMode == "Shop"
      then "Server-Katalog · Ownership und Receipts serverseitig"
      else "Coins: ..."
    clearList()
    updateTabButtons()
    task.spawn(refreshMarketplace)
    return
  end
  if not panel.Visible and not MenuInputClient.isOpen("Marketplace") then
    return
  end
  panel.Visible = false
  GuiService.AutoSelectGuiEnabled = false
  GuiService.SelectedObject = nil
  MenuInputClient.close("Marketplace")
end

function MarketplaceClient.setOpen(open, mode)
  setOpen(open, mode)
end

function MarketplaceClient.toggleNearby()
  if not panel then
    return false
  end
  if panel.Visible then
    setOpen(false)
    return true
  end
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  local world = workspace:FindFirstChild("ColossusHatch-World")
  local marketplace = world and world:FindFirstChild("Marketplace")
  local counter = marketplace and marketplace:FindFirstChild("MarketplaceCounter", true)
  if
    not root
    or not counter
    or (root.Position - counter.Position).Magnitude > GameConfig.Marketplace.PromptDistance + 2
  then
    return false
  end
  setOpen(true, "Marketplace")
  return true
end

function MarketplaceClient.toggleShop()
  if not panel then
    return false
  end
  if panel.Visible then
    setOpen(false)
    return true
  end
  setOpen(true, "Shop")
  return true
end

local function createInterface()
  local gui = Instance.new("ScreenGui")
  gui.Name = "UpgradeMarketplace"
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.DisplayOrder = 50
  gui.Parent = player:WaitForChild("PlayerGui")

  panel = Instance.new("Frame")
  panel.Name = "MarketplacePanel"
  panel.Active = true
  panel.AnchorPoint = Vector2.new(0.5, 0.5)
  panel.Position = UDim2.new(0.5, 0, 0.5, 0)
  panel.Size = UDim2.new(0.9, 0, 0.84, 0)
  panel.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
  panel.BackgroundTransparency = 0.04
  panel.BorderSizePixel = 0
  panel.Visible = false
  panel.Parent = gui
  local panelCorner = Instance.new("UICorner")
  panelCorner.CornerRadius = UDim.new(0, 10)
  panelCorner.Parent = panel
  local stroke = Instance.new("UIStroke")
  stroke.Color = Color3.fromRGB(247, 200, 67)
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
  sizeConstraint.MaxSize = Vector2.new(720, 520)
  sizeConstraint.Parent = panel

  titleLabel = createTextLabel(
    panel,
    "Title",
    "UPGRADE MARKT",
    UDim2.new(0, 16, 0, 12),
    UDim2.new(1, -90, 0, 34),
    22,
    Enum.Font.GothamBold
  )
  titleLabel.TextColor3 = Color3.fromRGB(247, 200, 67)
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
  closeButton.Activated:Connect(function()
    setOpen(false)
  end)

  coinsLabel = createTextLabel(
    panel,
    "Coins",
    "Coins: ...",
    UDim2.new(0, 16, 0, 50),
    UDim2.new(1, -32, 0, 24),
    15,
    Enum.Font.GothamBold,
    Color3.fromRGB(247, 200, 67)
  )
  statusLabel = createTextLabel(
    panel,
    "Status",
    "Wähle ein Turret-Upgrade.",
    UDim2.new(0, 16, 0, 78),
    UDim2.new(1, -32, 0, 32),
    13,
    Enum.Font.Gotham,
    Color3.fromRGB(165, 180, 252)
  )
  for index, tab in ipairs(InterfaceShellMath.MarketplaceTabs) do
    createTabButton(
      panel,
      tab.Id,
      tab.Label,
      UDim2.new((index - 1) / #InterfaceShellMath.MarketplaceTabs, if index == 1 then 16 else 0, 0, 114)
    )
  end
  updateTabButtons()

  list = Instance.new("ScrollingFrame")
  list.Name = "UpgradeList"
  list.Position = UDim2.new(0, 16, 0, 156)
  list.Size = UDim2.new(1, -32, 1, -192)
  list.BackgroundColor3 = Color3.fromRGB(2, 6, 23)
  list.BackgroundTransparency = 0.25
  list.BorderSizePixel = 0
  list.ScrollBarThickness = 6
  list.AutomaticCanvasSize = Enum.AutomaticSize.Y
  list.CanvasSize = UDim2.new()
  list.Parent = panel
  local layout = Instance.new("UIListLayout")
  layout.Padding = UDim.new(0, 10)
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Parent = list

  local footer = createTextLabel(
    panel,
    "Footer",
    "2 / E / Esc / B: schließen · Server prüft Fortschritt, Kontext, Store-ID und Receipts · Prompt ≠ Kauf.",
    UDim2.new(0, 16, 1, -12),
    UDim2.new(1, -32, 0, 24),
    12,
    Enum.Font.Gotham,
    Color3.fromRGB(148, 163, 184)
  )
  footer.AnchorPoint = Vector2.new(0, 1)
  UIStyleClient.styleScreen(gui, panel, UIStyleClient.Colors.Gold)
end

function MarketplaceClient.init()
  if initialized then
    return
  end
  initialized = true
  createInterface()
  MenuInputClient.register("Marketplace", setOpen)
  GamepadNavigationClient.register("Marketplace", MarketplaceClient.toggleNearby)
  Remotes.waitFor("MarketplaceOpened").OnClientEvent:Connect(function()
    setOpen(true, "Marketplace")
  end)
  Remotes.waitFor("InventoryChanged").OnClientEvent:Connect(function(inventory)
    if type(inventory) ~= "table" or not latestState then
      return
    end
    latestState.coins = inventory.coins
    latestState.totalHatches = inventory.totalHatches
    latestState.totalLayerBreaks = inventory.totalLayerBreaks
    latestState.totalQuestClaims = inventory.totalQuestClaims
    latestState.rebirths = inventory.rebirths
    latestState.groupConfigured = inventory.groupConfigured
    latestState.groupMember = inventory.groupMember
    latestState.unlockedSlots = inventory.unlockedSlots
    latestState.availableSlots = inventory.availableSlots
    latestState.teamSlotsPurchased = inventory.teamSlotsPurchased
    if panel.Visible then
      renderMarketplace()
    end
  end)
  Remotes.waitFor("MonetizationPrompt").OnClientEvent:Connect(function(payload)
    if
      type(payload) ~= "table"
      or type(payload.offerId) ~= "string"
      or (payload.kind ~= "Product" and payload.kind ~= "Pass")
    then
      return
    end
    local storeId = tonumber(payload.storeId)
    if not storeId or storeId <= 0 or storeId % 1 ~= 0 then
      setStatus(reasonMessages.NotConfigured)
      return
    end
    local ok, err = pcall(function()
      if payload.kind == "Product" then
        MarketplaceService:PromptProductPurchase(player, storeId)
      else
        MarketplaceService:PromptGamePassPurchase(player, storeId)
      end
    end)
    if not ok then
      warn("[Marketplace] Prompt failed: " .. tostring(err))
      setStatus(reasonMessages.PromptFailed)
      return
    end
    setStatus("Roblox-Dialog geöffnet. Der Kauf ist erst nach der Store-Bestätigung aktiv.")
    task.delay(1.1, function()
      refreshCatalog(true)
    end)
  end)
  Remotes.waitFor("MonetizationChanged").OnClientEvent:Connect(function()
    task.spawn(refreshMarketplace)
    if panel.Visible and activeTab == "Offers" then
      refreshCatalog(false)
    end
  end)
  UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if input.KeyCode == Enum.KeyCode.Two and (panel.Visible or not gameProcessed) then
      MarketplaceClient.toggleNearby()
    end
  end)
end

return MarketplaceClient

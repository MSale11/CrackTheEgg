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
local UIAssetClient = require(script.Parent.UIAssetClient)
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
local shopTools = nil
local luckStatusLabel = nil

local upgradeDefinitions = {
  {
    id = "AutoFire",
    stateKey = "autoFire",
    displayName = "Auto-Turret Damage",
    description = "Unlocks Auto-Turret with 50% damage and 50% speed · Mastery: 100% damage.",
  },
  {
    id = "AutoFireSpeed",
    stateKey = "autoFireSpeed",
    displayName = "Auto-Turret Speed",
    description = "Level 1 is included with Damage · Upgrades reach 80% of normal Turret speed.",
  },
  { id = "Caliber", stateKey = "caliber", displayName = "Caliber", description = "Increases damage per shot." },
  {
    id = "FireRate",
    stateKey = "fireRate",
    displayName = "Fire Rate",
    description = "Reduces cooldown per shot.",
  },
  {
    id = "ShellBreaker",
    stateKey = "shellBreaker",
    displayName = "Shell Breaker",
    description = "More damage against ShellLayer 1 and 2.",
  },
}

local reasonMessages = {
  InvalidPayload = "Invalid Upgrade request",
  UnknownUpgrade = "Unknown Upgrade",
  AutoFireRequired = "Buy Auto-Turret Damage Level 1 first; it includes Speed Level 1",
  MaxLevel = "This maximum Level has already been reached",
  NotEnoughCoins = "Not enough Coins for this Upgrade",
  InvalidSlot = "Unlock the Pet Slots in sequence",
  MilestoneRequired = "Not enough Hatches for this Slot yet",
  RebirthRequired = "The required Rebirth Level is missing",
  ProgressionRequired = "This Slot requires more Progress",
  NotConfigured = "Roblox Store ID is missing; the Server did not accept a purchase request",
  ContextRequired = "This Offer is only available in the correct game context",
  AlreadyOwned = "This Offer is already active",
  IncludedInBundle = "This effect is already included in Combat Bundle",
  BundleRedundant = "Both individual effects are already active",
  TeamSlotSequence = "Team Slot I must be purchased first",
  SlotProgressRequired = "The first Pet Slot must be unlocked first",
  NoLockedTeamSlot = "All Team Slots are already unlocked",
  TooFar = "Move closer to the Marketplace",
  Cooldown = "Please wait a moment before the next request",
  PromptInFlight = "A Roblox purchase dialog is already open",
  PromptFailed = "The Roblox purchase dialog could not be opened",
  UnknownOffer = "Unknown Offer",
  Unavailable = "Purchases are temporarily unavailable",
}

local function setStatus(message)
  if statusLabel then
    statusLabel.Text = message
  end
end

local function clearList()
  for _, child in ipairs(list:GetChildren()) do
    if not child:IsA("UIListLayout") and not child:IsA("UIGridLayout") then
      child:Destroy()
    end
  end
end

local function configureMarketplaceLayout(offers)
  for _, child in ipairs(list:GetChildren()) do
    if child:IsA("UIListLayout") or child:IsA("UIGridLayout") then
      child:Destroy()
    end
  end
  if offers then
    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.new(0.5, -12, 0, 148)
    grid.CellPadding = UDim2.new(0, 8, 0, 8)
    grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
    grid.SortOrder = Enum.SortOrder.LayoutOrder
    grid.Parent = list
  else
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 10)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = list
  end
  list.AutomaticCanvasSize = Enum.AutomaticSize.Y
  list.CanvasSize = UDim2.new()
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
  elseif definition.id == "AutoFire" then
    currentValue = CannonConfig.getAutoFireDamageMultiplier(level)
    if cost then
      nextValue = CannonConfig.getAutoFireDamageMultiplier(level + 1)
    end
  elseif definition.id == "AutoFireSpeed" then
    currentValue = CannonConfig.getAutoFireSpeedMultiplier(level)
    if cost and level >= 1 then
      nextValue = CannonConfig.getAutoFireSpeedMultiplier(level + 1)
    end
  else
    currentValue = level
    if cost then
      nextValue = level + 1
    end
  end
  return level, cost, currentValue, nextValue
end

local function formatPercent(value)
  return string.format("%d%%", math.floor((tonumber(value) or 0) * 100 + 0.5))
end

local function formatUpgradeValue(definition, currentValue, nextValue)
  local text = ""
  if definition.id == "Caliber" then
    text = string.format("Damage: %.1f", currentValue)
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
  elseif definition.id == "AutoFire" then
    text = if currentValue > 0 then "Damage: " .. formatPercent(currentValue) else "Damage: Locked"
    if nextValue then
      text = text .. "  →  " .. formatPercent(nextValue)
    end
  elseif definition.id == "AutoFireSpeed" then
    text = "Turret speed: " .. formatPercent(currentValue)
    if nextValue then
      text = text .. "  →  " .. formatPercent(nextValue)
    end
  else
    text = "Level: " .. tostring(currentValue)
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
      setStatus("Connection error: " .. tostring(response))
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
  performPurchase("UpgradeCannon", { upgrade = upgradeId }, "Purchasing Upgrade ...", "Upgrade purchased successfully.")
end

local function unlockPetSlot(slotIndex)
  performPurchase(
    "UnlockSlot",
    { slotIndex = slotIndex },
    "Unlocking Pet Slot ...",
    string.format("Pet Slot %d unlocked successfully.", slotIndex)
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
      setStatus("Catalog unavailable: " .. tostring(response))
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
  setStatus("Opening Roblox purchase dialog ...")
  task.spawn(function()
    local ok, response = pcall(function()
      return Remotes.waitFor("PromptMonetizationPurchase"):InvokeServer({ offerId = offerId })
    end)
    purchaseInFlight = false
    if not ok then
      setStatus("Connection error: " .. tostring(response))
    elseif not response or not response.ok then
      local reason = response and response.reason or "Unavailable"
      setStatus(reasonMessages[reason] or tostring(reason))
    elseif response.prompted == true then
      setStatus("Purchase dialog requested. The purchase becomes active only after Store confirmation.")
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

local function layoutRowWithIcon(row, iconName, accent)
  local badge = Instance.new("Frame")
  badge.Name = "IconBadge"
  badge.AnchorPoint = Vector2.new(0, 0.5)
  badge.Position = UDim2.new(0, 12, 0.5, 0)
  badge.Size = UDim2.new(0, 72, 0, 72)
  badge.BackgroundColor3 = accent
  badge.BorderSizePixel = 0
  badge.Parent = row
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 12)
  corner.Parent = badge
  local stroke = Instance.new("UIStroke")
  stroke.Color = Color3.fromRGB(255, 255, 255)
  stroke.Thickness = 2
  stroke.Transparency = 0.25
  stroke.Parent = badge
  local gradient = Instance.new("UIGradient")
  gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, accent),
    ColorSequenceKeypoint.new(1, accent:Lerp(UIStyleClient.Colors.Outline, 0.45)),
  })
  gradient.Rotation = 90
  gradient.Parent = badge
  local icon =
    UIAssetClient.createIcon(badge, "Icon", nil, UDim2.new(0.08, 0, 0.08, 0), UDim2.new(0.84, 0, 0.84, 0), iconName)
  icon.ZIndex = badge.ZIndex + 2
  for _, child in ipairs(row:GetChildren()) do
    if child:IsA("TextLabel") and child ~= badge then
      child.Position = UDim2.new(0, 96, child.Position.Y.Scale, child.Position.Y.Offset)
      child.Size = UDim2.new(1, -244, child.Size.Y.Scale, child.Size.Y.Offset)
    end
  end
end

local function createUpgradeRow(parent, definition, index)
  local level, cost, currentValue, nextValue = getUpgradeValues(definition)
  local maxLevel = CannonConfig.MaxLevels[definition.id]
  local lockReason = CannonConfig.getUpgradeLockReason(definition.id, level, latestState.autoFire)
  local canBuy = cost ~= nil and not lockReason and latestState.coins >= cost and not purchaseInFlight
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
      description =
        string.format("%s Next appearance: %s from Level %d.", description, nextStage.Name, nextStage.MinLevel)
    elseif not cost then
      description = string.format("%s %s max Level reached.", description, evolutionStage.Name)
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
    if definition.id == "AutoFireSpeed" and level == 0
      then "Included with Damage Level 1"
      elseif cost then string.format("Cost: %d Coins", cost)
      else "Maximum Level reached",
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
  button.Text = if lockReason
    then "LOCKED"
    elseif not cost then "MAX"
    elseif latestState.coins < cost then "TOO EXPENSIVE"
    else "BUY"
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
  layoutRowWithIcon(row, definition.id, accentColor)
end

local function scaleLabel(label, minimum, maximum)
  label.TextScaled = true
  local constraint = Instance.new("UITextSizeConstraint")
  constraint.MinTextSize = minimum
  constraint.MaxTextSize = maximum
  constraint.Parent = label
  return label
end

local function createOfferRow(parent, offer, index)
  local canBuy = offer.configured == true and offer.available == true and not purchaseInFlight
  local accent = if canBuy
    then Color3.fromRGB(115, 235, 75)
    elseif offer.owned then Color3.fromRGB(65, 165, 255)
    else Color3.fromRGB(110, 120, 145)
  local iconAccent = if offer.id == "CombatBundle" or offer.id == "CoinBoost"
    then UIStyleClient.Colors.Gold
    elseif offer.id == "DamageBoost" then UIStyleClient.Colors.Red
    elseif offer.id == "TeamSlotI" or offer.id == "TeamSlotII" then UIStyleClient.Colors.Cyan
    elseif offer.id == "ServerLuckBoost" then UIStyleClient.Colors.Green
    else UIStyleClient.Colors.Purple
  local row = Instance.new("Frame")
  row.Name = "Offer_" .. tostring(offer.id)
  row.Size = UDim2.new(1, 0, 0, 148)
  row.BackgroundColor3 = UIStyleClient.Colors.InnerPanel
  row.BackgroundTransparency = 0.05
  row.BorderSizePixel = 0
  row.LayoutOrder = index
  row.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 12)
  corner.Parent = row
  local stroke = Instance.new("UIStroke")
  stroke.Color = accent
  stroke.Thickness = 3
  stroke.Transparency = 0.1
  stroke.Parent = row
  local rowGradient = Instance.new("UIGradient")
  rowGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, UIStyleClient.Colors.InnerPanel),
    ColorSequenceKeypoint.new(1, UIStyleClient.Colors.InnerDark),
  })
  rowGradient.Rotation = 90
  rowGradient.Parent = row

  local badge = Instance.new("Frame")
  badge.Name = "IconBadge"
  badge.Position = UDim2.new(0, 10, 0, 10)
  badge.Size = UDim2.new(0, 56, 0, 56)
  badge.BackgroundColor3 = iconAccent
  badge.BorderSizePixel = 0
  badge.Parent = row
  local badgeCorner = Instance.new("UICorner")
  badgeCorner.CornerRadius = UDim.new(0, 12)
  badgeCorner.Parent = badge
  local badgeStroke = Instance.new("UIStroke")
  badgeStroke.Color = Color3.fromRGB(255, 255, 255)
  badgeStroke.Thickness = 2
  badgeStroke.Transparency = 0.25
  badgeStroke.Parent = badge
  local badgeGradient = Instance.new("UIGradient")
  badgeGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, iconAccent),
    ColorSequenceKeypoint.new(1, iconAccent:Lerp(UIStyleClient.Colors.Outline, 0.45)),
  })
  badgeGradient.Rotation = 90
  badgeGradient.Parent = badge
  UIAssetClient.createIcon(
    badge,
    "Icon",
    nil,
    UDim2.new(0.08, 0, 0.08, 0),
    UDim2.new(0.84, 0, 0.84, 0),
    tostring(offer.id)
  )

  local title = if offer.kind == "Pass" then "GAME PASS" else "DEV PRODUCT"
  local nameLabel = createTextLabel(
    row,
    "Name",
    string.format("%s\n%s", offer.name, title),
    UDim2.new(0, 74, 0, 8),
    UDim2.new(1, -84, 0, 52),
    14,
    Enum.Font.FredokaOne,
    Color3.fromRGB(255, 255, 255)
  )
  scaleLabel(nameLabel, 10, 14)
  local descriptionLabel = createTextLabel(
    row,
    "Description",
    offer.description,
    UDim2.new(0, 10, 0, 66),
    UDim2.new(1, -20, 0, 36),
    11,
    Enum.Font.Gotham,
    Color3.fromRGB(185, 205, 245)
  )
  scaleLabel(descriptionLabel, 8, 11)

  local statusText = reasonMessages[offer.reason] or tostring(offer.reason or "Unavailable")
  if not offer.configured then
    statusText = "Store ID 0 · ID MISSING · NotConfigured"
  elseif offer.owned then
    statusText = "Status: already active"
  elseif offer.available then
    statusText = "Status: Server checks context and receipt"
  end
  if offer.count ~= nil then
    statusText = statusText .. string.format("  |  Count: %d", offer.count)
  end
  local offerStatusLabel = createTextLabel(
    row,
    "Value",
    statusText,
    UDim2.new(0, 10, 0, 103),
    UDim2.new(1, -116, 0, 18),
    10,
    Enum.Font.GothamBlack,
    accent
  )
  offerStatusLabel.TextWrapped = false
  scaleLabel(offerStatusLabel, 8, 10)
  local priceText = if offer.priceRobux
    then string.format("%d Robux", offer.priceRobux)
    else "Price in the Roblox Store"
  local costLabel = createTextLabel(
    row,
    "Cost",
    priceText,
    UDim2.new(0, 10, 0, 122),
    UDim2.new(1, -116, 0, 18),
    10,
    Enum.Font.GothamBlack,
    Color3.fromRGB(255, 215, 65)
  )
  costLabel.TextWrapped = false
  scaleLabel(costLabel, 8, 10)

  local button = Instance.new("TextButton")
  button.Name = "BuyOffer_" .. tostring(offer.id)
  button.AnchorPoint = Vector2.new(1, 1)
  button.Position = UDim2.new(1, -10, 1, -10)
  button.Size = UDim2.new(0, 96, 0, 32)
  button.BackgroundColor3 = if canBuy then Color3.fromRGB(115, 235, 75) else Color3.fromRGB(70, 78, 98)
  button.TextColor3 = Color3.fromRGB(255, 255, 255)
  button.Font = Enum.Font.FredokaOne
  button.TextSize = 11
  button.Text = if not offer.configured
    then "ID MISSING"
    elseif offer.owned then "ACTIVE"
    elseif not offer.available then "LOCKED"
    else "BUY"
  button.Active = canBuy
  button.Selectable = canBuy
  button.AutoButtonColor = canBuy
  button.Parent = row
  local buttonCorner = Instance.new("UICorner")
  buttonCorner.CornerRadius = UDim.new(0, 10)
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
    button.TextColor3 = UIStyleClient.Colors.Text
    UIStyleClient.refreshTextContrast(button)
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
      then "Slots 2/3: Coins · 4–6: Hatches or Rebirth 1 · 7–10: Rebirth."
      elseif tab == "Offers" then "Store Offers are approved exclusively by the Server."
      else "Choose a Turret Upgrade."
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
  button.TextColor3 = UIStyleClient.Colors.Text
  button.TextStrokeColor3 = UIStyleClient.Colors.Outline
  button.TextStrokeTransparency = 1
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
    statusText = "Status: Bonus Slot active · Free progression remains optional"
  elseif unlocked then
    statusText = "Status: Unlocked and ready for a Pet"
  elseif evaluation.ok then
    statusText = "Status: Next Slot · can be unlocked now"
  elseif evaluation.reason == "InvalidSlot" then
    statusText = string.format("Unlock Slot %02d first", math.min(unlockedSlots + 1, GameConfig.Slots.MaxSlots))
  elseif type(evaluation.requirements) == "table" then
    statusText = PetCombatMath.getSlotProgressText(evaluation)
  else
    statusText = reasonMessages[evaluation.reason] or "Unlock currently unavailable"
  end
  local buttonText = if passProgress
    then "PROGRESS"
    elseif unlocked then "ACTIVE"
    elseif evaluation.ok then "UNLOCK"
    elseif evaluation.reason == "NotEnoughCoins" then "TOO EXPENSIVE"
    elseif evaluation.reason == "InvalidSlot" then "LOCKED"
    else "PROGRESS"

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
    string.format("PET SLOT %02d  |  %s", slotIndex, if unlocked then "FREE" else "LOCKED"),
    UDim2.new(0, 12, 0, 7),
    UDim2.new(1, -160, 0, 25),
    17,
    Enum.Font.GothamBold,
    Color3.fromRGB(255, 255, 255)
  )
  createTextLabel(
    row,
    "Description",
    "Additional space for a Pet with automatic fire.",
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
      then "Bonus Slot active · No coin payment"
      elseif unlocked then "Equip a Pet from your Inventory to this Slot"
      elseif evaluation.ok and evaluation.cost > 0 then string.format("Cost: %d Coins", evaluation.cost)
      elseif evaluation.ok and evaluation.coinCost and evaluation.coinCost > 0 then string.format(
        "Cost: %s",
        PetCombatMath.getSlotUnlockText(slotIndex, GameConfig)
      )
      elseif evaluation.ok then "Free progression · Alternative met"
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
  layoutRowWithIcon(row, "PetSlots", accent)
end

local function renderMarketplaceContent()
  if not panel or not panel.Visible then
    return
  end
  clearList()
  configureMarketplaceLayout(activeTab == "Offers")
  updateTabButtons()
  if activeTab == "Offers" then
    shopTools.Visible = true
    if not latestCatalog then
      luckStatusLabel.Text = "Loading Catalog from the Server ..."
      local loading = createTextLabel(
        list,
        "CatalogLoading",
        "Loading Catalog from the Server ...",
        UDim2.new(),
        UDim2.new(1, -8, 0, 48),
        14,
        Enum.Font.Gotham,
        Color3.fromRGB(185, 205, 245)
      )
      loading.LayoutOrder = 1
    else
      luckStatusLabel.Text = string.format(
        "Boss Luck Lobby +%d/%d · your Boost %ds · Rarity +%d/%d · %ds",
        latestCatalog.serverLuckStacks or 0,
        latestCatalog.serverLuckCap or 0,
        latestCatalog.serverLuckRemaining or 0,
        latestCatalog.rarityLuckStacks or 0,
        latestCatalog.rarityLuckCap or 0,
        latestCatalog.rarityLuckRemaining or 0
      )
      local visibleIndex = 1
      for _, offer in ipairs(latestCatalog.offers) do
        if offer.visible ~= false then
          createOfferRow(list, offer, visibleIndex)
          visibleIndex += 1
        end
      end
    end
    return
  end
  shopTools.Visible = false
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
      then "Slot 1 unlocks after the first Hatch. You can then unlock Slots 2 and 3 here with Coins."
      else string.format(
        "%d/%d Slots available · %d earned for free.",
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
    setStatus("Connection error: " .. tostring(state))
  else
    setStatus("Marketplace data is temporarily unavailable.")
  end
end

local function applyInterfaceMode()
  local shop = interfaceMode == "Shop"
  titleLabel.Text = if shop then "SHOP · ROBUX & PASSES" else "UPGRADE MARKET"
  for _, button in pairs(tabButtons) do
    button.Visible = not shop
  end
  shopTools.Visible = shop
  list.Position = UDim2.new(0, 16, 0, if shop then 186 else 156)
  list.Size = UDim2.new(1, -32, 1, if shop then -222 else -192)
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
        then "Slots 2/3: Coins · 4–6: Hatches or Rebirth 1 · 7–10: Rebirth."
        elseif activeTab == "Offers" then "Store Offers are approved exclusively by the Server."
        else "Choose a Turret Upgrade."
    )
    if activeTab == "Offers" then
      refreshCatalog(false)
    end
    coinsLabel.Text = if interfaceMode == "Shop"
      then "Server Catalog · Ownership and Receipts verified by the Server"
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
    "UPGRADE MARKET",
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
    "Choose a Turret Upgrade.",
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

  shopTools = Instance.new("Frame")
  shopTools.Name = "ShopTools"
  shopTools.Position = UDim2.new(0, 16, 0, 114)
  shopTools.Size = UDim2.new(1, -32, 0, 64)
  shopTools.BackgroundTransparency = 1
  shopTools.BorderSizePixel = 0
  shopTools.Visible = false
  shopTools.Parent = panel
  local refreshButton = Instance.new("TextButton")
  refreshButton.Name = "RefreshMonetization"
  refreshButton.Position = UDim2.new(0, 0, 0, 4)
  refreshButton.Size = UDim2.new(0, 142, 0, 36)
  refreshButton.BackgroundColor3 = UIStyleClient.Colors.Cyan
  refreshButton.TextColor3 = Color3.fromRGB(255, 255, 255)
  refreshButton.Font = Enum.Font.FredokaOne
  refreshButton.TextSize = 13
  refreshButton.Text = "REFRESH STATUS"
  refreshButton.Parent = shopTools
  refreshButton:SetAttribute("UIThemeRole", "PrimaryBlue")
  local refreshCorner = Instance.new("UICorner")
  refreshCorner.CornerRadius = UDim.new(0, 10)
  refreshCorner.Parent = refreshButton
  local refreshStroke = Instance.new("UIStroke")
  refreshStroke.Color = UIStyleClient.Colors.Outline
  refreshStroke.Thickness = 3
  refreshStroke.Parent = refreshButton
  refreshButton.Activated:Connect(function()
    refreshCatalog(true)
  end)
  luckStatusLabel = createTextLabel(
    shopTools,
    "LuckStatus",
    "",
    UDim2.new(0, 152, 0, 0),
    UDim2.new(1, -152, 1, 0),
    11,
    Enum.Font.GothamBlack,
    Color3.fromRGB(185, 205, 245)
  )
  luckStatusLabel.TextYAlignment = Enum.TextYAlignment.Center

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
    "2 / E / Esc / B: close · Server checks Progress, context, Store ID and Receipts · Prompt ≠ Purchase.",
    UDim2.new(0, 16, 1, -12),
    UDim2.new(1, -32, 0, 24),
    12,
    Enum.Font.Gotham,
    Color3.fromRGB(148, 163, 184)
  )
  footer.AnchorPoint = Vector2.new(0, 1)
  UIStyleClient.fitPanelToViewport(panel, 720, 520, 0.9, 0.84)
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
    setStatus("Roblox dialog opened. The purchase becomes active only after Store confirmation.")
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

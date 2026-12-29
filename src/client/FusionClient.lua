local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EggTiers = require(Shared.EggTiers)
local GameConfig = require(Shared.GameConfig)
local FusionMath = require(Shared.FusionMath)
local PetItemConfig = require(Shared.PetItemConfig)
local TraitConfig = require(Shared.TraitConfig)
local Remotes = require(Shared.Remotes)
local MenuInputClient = require(script.Parent.MenuInputClient)
local PetItemClient = require(script.Parent.PetItemClient)
local UIStyleClient = require(script.Parent.UIStyleClient)
local GamepadNavigationClient = require(script.Parent.GamepadNavigationClient)

local FusionClient = {}
local player = Players.LocalPlayer
local panel = nil
local list = nil
local dropZone = nil
local previewSlots = {}
local previewSlotLabels = {}
local resultLabel = nil
local statusLabel = nil
local selectionLabel = nil
local fuseButton = nil
local autoFillButton = nil
local closeButton = nil
local latestInventory = nil
local selectedUids = {}
local selectedLookup = {}
local initialized = false
local fusionInFlight = false
local activeDrag = nil
local dragGhost = nil
local suppressClickUntil = 0
local renderFusion = nil
local refreshInventory = nil

local reasonMessages = {
  InvalidPayload = "Invalid Fusion request",
  InvalidResult = "The Fusion result could not be created",
  InvalidPetUids = "Invalid Pet selection",
  InvalidCount = "Choose exactly three matching Pets",
  DuplicatePetUid = "The Pet data is inconsistent",
  UidConflict = "The Pet UID is already assigned",
  UnknownPet = "At least one Pet is no longer in the Inventory",
  MaxVariant = "This variant is the highest available Fusion stage for that Pet",
  MixedPets = "All Pets need the same Pet ID and variant",
  InvalidTrait = "Unknown Trait",
  PetEquipped = "Unequip the Pets in your Inventory first",
  InvalidRarity = "A Pet Rarity is invalid",
  InvalidData = "The Pet data was not changed",
  TooFar = "Move closer to the Fusion Lab",
  Unavailable = "Fusion is temporarily unavailable",
}

local function setStatus(message)
  if statusLabel then
    statusLabel.Text = message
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

local function getSelectedTraitLabel()
  local first = findPet(selectedUids[1])
  if not first then
    return "None"
  end
  for _, uid in ipairs(selectedUids) do
    local pet = findPet(uid)
    if pet and pet.trait ~= first.trait then
      return "Mixed → None"
    end
  end
  return first.trait or "None"
end

local function getAutoFillUids()
  if not latestInventory then
    return nil
  end
  return FusionMath.findAutoFillUids(latestInventory.pets, EggTiers, GameConfig, TraitConfig)
end

local function getRequiredCount()
  local first = findPet(selectedUids[1])
  local fusion = GameConfig.Hatch.Fusion
  if first then
    local variant = EggTiers.normalizeVariant(first.petId, first.variant)
    return FusionMath.getRequiredCount(GameConfig, variant)
      or math.max(fusion.BaseToGoldCount, fusion.GoldToDiamondCount, fusion.DiamondToRainbowCount)
  end
  return math.max(fusion.BaseToGoldCount, fusion.GoldToDiamondCount, fusion.DiamondToRainbowCount)
end

local function getNextVariant(petId, variant)
  return EggTiers.getNextVariant(petId, variant) or "Max"
end

local function getVariantMultiplier(variant)
  local fusion = GameConfig.Hatch.Fusion
  if variant == "Gold" then
    return fusion.GoldMultiplier
  elseif variant == "Diamond" then
    return fusion.DiamondMultiplier
  elseif variant == "Rainbow" then
    return fusion.RainbowMultiplier
  end
  return fusion.BaseMultiplier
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

local function clearList()
  for _, child in ipairs(list:GetChildren()) do
    if not child:IsA("UIListLayout") then
      child:Destroy()
    end
  end
end

local function updateSelectionSummary()
  local required = getRequiredCount()
  local first = findPet(selectedUids[1])
  local traitLabel = getSelectedTraitLabel()
  if first then
    local variant = first.variant or "Base"
    selectionLabel.Text = string.format(
      "%d/%d selected  |  %s  |  %s → %s  |  Trait: %s",
      #selectedUids,
      required,
      first.displayName or first.petId,
      variant,
      getNextVariant(first.petId, variant),
      traitLabel
    )
  else
    selectionLabel.Text = string.format("0/%d selected  |  Same Pet ID and variant · Any Traits", required)
  end
  local ready = latestInventory ~= nil and #selectedUids == required and not fusionInFlight
  fuseButton.Active = ready
  fuseButton.Selectable = ready
  fuseButton.AutoButtonColor = ready
  fuseButton.BackgroundColor3 = if ready then Color3.fromRGB(124, 58, 237) else Color3.fromRGB(71, 85, 105)
  fuseButton.Text = if fusionInFlight
    then "FUSION IN PROGRESS ..."
    elseif ready then "FUSE 3 PETS"
    else string.format("%d/%d SELECTED", #selectedUids, required)
  if autoFillButton then
    local autoFillUids = getAutoFillUids()
    local autoFillReady = autoFillUids ~= nil and not fusionInFlight
    autoFillButton.Active = autoFillReady
    autoFillButton.Selectable = autoFillReady
    autoFillButton.AutoButtonColor = autoFillReady
    autoFillButton.BackgroundColor3 = if autoFillReady
      then Color3.fromRGB(39, 229, 242)
      else Color3.fromRGB(71, 85, 105)
    autoFillButton.TextColor3 = if autoFillReady then Color3.fromRGB(5, 8, 18) else Color3.fromRGB(148, 163, 184)
    autoFillButton.Text = if fusionInFlight
      then "AUTO-SELECT PAUSED"
      elseif not latestInventory then "LOADING INVENTORY ..."
      elseif autoFillReady then string.format("AUTO-SELECT %d MATCHING PETS", #autoFillUids)
      else "NO COMBINATION AVAILABLE"
  end
end

local function findSelectedIndex(uid)
  for index, selectedUid in ipairs(selectedUids) do
    if selectedUid == uid then
      return index
    end
  end
  return nil
end

local function selectPet(uid, onlyAdd)
  if fusionInFlight then
    return
  end
  local pet = findPet(uid)
  if not pet then
    setStatus(reasonMessages.UnknownPet)
    renderFusion()
    return
  end
  local selectedIndex = findSelectedIndex(uid)
  if selectedIndex then
    if onlyAdd then
      setStatus("This Pet is already in the Fusion preview.")
    else
      table.remove(selectedUids, selectedIndex)
      selectedLookup[uid] = nil
      setStatus("Pet removed from the Fusion preview.")
    end
    renderFusion()
    return
  end
  local variant = EggTiers.normalizeVariant(pet.petId, pet.variant)
  if pet.slotIndex then
    setStatus(reasonMessages.PetEquipped)
  elseif not EggTiers.getNextVariant(pet.petId, variant) then
    setStatus(reasonMessages.MaxVariant)
  else
    local first = findPet(selectedUids[1])
    local firstVariant = first and EggTiers.normalizeVariant(first.petId, first.variant) or "Base"
    if first and (first.petId ~= pet.petId or firstVariant ~= variant) then
      setStatus(reasonMessages.MixedPets)
    elseif #selectedUids >= getRequiredCount() then
      setStatus(reasonMessages.InvalidCount)
    else
      table.insert(selectedUids, uid)
      selectedLookup[uid] = true
      setStatus("Pet placed in the preview. The Server performs the final Fusion check.")
    end
  end
  renderFusion()
end

local function renderPreview()
  for index, slot in ipairs(previewSlots) do
    local uid = selectedUids[index]
    local pet = uid and findPet(uid) or nil
    local label = previewSlotLabels[index]
    if label then
      if pet then
        label.Text = string.format(
          "%d  %s\n%s · Tier %d\n%s · Trait: %s",
          index,
          pet.displayName or pet.petId,
          pet.variant,
          pet.tier,
          pet.rarity,
          pet.trait or "None"
        )
      else
        label.Text = string.format("%d\nEMPTY", index)
      end
    end
    slot.BackgroundColor3 = if pet then Color3.fromRGB(76, 29, 149) else Color3.fromRGB(15, 23, 42)
    local stroke = slot:FindFirstChildOfClass("UIStroke")
    if stroke then
      stroke.Color = if pet then Color3.fromRGB(247, 200, 67) else Color3.fromRGB(139, 92, 246)
    end
  end
  if not resultLabel then
    return
  end
  local first = findPet(selectedUids[1])
  if not first then
    resultLabel.Text = "RESULT\nDrag Pets into the preview"
    resultLabel.TextColor3 = Color3.fromRGB(148, 163, 184)
    return
  end
  local variant = EggTiers.normalizeVariant(first.petId, first.variant)
  local nextVariant = getNextVariant(first.petId, variant)
  local multiplier = getVariantMultiplier(nextVariant)
  local highestTier = 0
  local lowestRarity = first.rarity or "Common"
  local lowestRank = math.huge
  local traitLabel = getSelectedTraitLabel()
  for _, uid in ipairs(selectedUids) do
    local pet = findPet(uid)
    if pet then
      highestTier = math.max(highestTier, tonumber(pet.tier) or 1)
      local rank = EggTiers.getRarityRank(pet.rarity)
      if rank > 0 and rank < lowestRank then
        lowestRank = rank
        lowestRarity = pet.rarity
      end
    end
  end
  local missing = getRequiredCount() - #selectedUids
  if missing > 0 then
    resultLabel.Text = string.format(
      "RESULT: %s ×%.1f\nNeed %d more Pets · Tier %d · %s\nTrait: %s",
      nextVariant,
      multiplier,
      missing,
      highestTier,
      lowestRarity,
      traitLabel
    )
    resultLabel.TextColor3 = Color3.fromRGB(39, 229, 242)
  else
    resultLabel.Text = string.format(
      "READY: %s ×%.1f\n%s · Tier %d · %s\nTrait: %s",
      nextVariant,
      multiplier,
      first.displayName or first.petId,
      highestTier,
      lowestRarity,
      traitLabel
    )
    resultLabel.TextColor3 = Color3.fromRGB(247, 200, 67)
  end
end

local function setDropZoneActive(active)
  if not dropZone then
    return
  end
  dropZone.BackgroundColor3 = if active then Color3.fromRGB(76, 29, 149) else Color3.fromRGB(15, 23, 42)
  local stroke = dropZone:FindFirstChildOfClass("UIStroke")
  if stroke then
    stroke.Color = if active then Color3.fromRGB(247, 200, 67) else Color3.fromRGB(139, 92, 246)
  end
end

local function isPositionInside(position, gui)
  if not position or not gui then
    return false
  end
  local minimum = gui.AbsolutePosition
  local maximum = minimum + gui.AbsoluteSize
  return position.X >= minimum.X and position.X <= maximum.X and position.Y >= minimum.Y and position.Y <= maximum.Y
end

local function beginPetDrag(pet, input)
  if fusionInFlight or pet.slotIndex or not input.Position then
    return
  end
  if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
    activeDrag = {
      uid = pet.uid,
      startPosition = input.Position,
      moved = false,
    }
  end
end

local function updatePetDrag(input)
  if not activeDrag or not input.Position then
    return
  end
  if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
    return
  end
  if not activeDrag.moved and (input.Position - activeDrag.startPosition).Magnitude >= 8 then
    activeDrag.moved = true
  end
  if not activeDrag.moved then
    return
  end
  local pet = findPet(activeDrag.uid)
  if dragGhost then
    dragGhost.Visible = true
    dragGhost.Text = pet
        and string.format("%s · %s · %s", pet.displayName or pet.petId, pet.variant, pet.trait or "No Trait")
      or activeDrag.uid
    dragGhost.Position = UDim2.fromOffset(input.Position.X + 14, input.Position.Y + 14)
  end
  setDropZoneActive(isPositionInside(input.Position, dropZone))
end

local function endPetDrag(input)
  if not activeDrag then
    return
  end
  if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
    return
  end
  local drag = activeDrag
  activeDrag = nil
  if dragGhost then
    dragGhost.Visible = false
  end
  setDropZoneActive(false)
  if not drag.moved then
    return
  end
  suppressClickUntil = os.clock() + 0.25
  if input.Position and panel.Visible and isPositionInside(input.Position, dropZone) then
    selectPet(drag.uid, true)
  end
end

local function createPetRow(parent, pet, index)
  local selected = selectedLookup[pet.uid] == true
  local equipped = pet.slotIndex ~= nil
  local row = Instance.new("TextButton")
  row.Name = "Pet_" .. pet.uid
  row.Text = ""
  row.AutoButtonColor = false
  row.Size = UDim2.new(1, -8, 0, 76)
  row.BackgroundColor3 = if selected
    then Color3.fromRGB(76, 29, 149)
    elseif index % 2 == 0 then Color3.fromRGB(30, 41, 59)
    else Color3.fromRGB(15, 23, 42)
  row.BackgroundTransparency = 0.08
  row.BorderSizePixel = 0
  row.LayoutOrder = index
  row.Active = not equipped and not fusionInFlight
  row.Selectable = row.Active
  row.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 10)
  corner.Parent = row
  local stroke = Instance.new("UIStroke")
  stroke.Color = if selected then Color3.fromRGB(247, 200, 67) else Color3.fromRGB(139, 92, 246)
  stroke.Transparency = if selected then 0.1 else 0.5
  stroke.Parent = row

  local slotText = if equipped then string.format("Slot %d", pet.slotIndex) else "Inventory"
  createTextLabel(
    row,
    "Name",
    string.format("%s  |  %s  |  Tier %d", pet.displayName or pet.petId, pet.rarity, pet.tier),
    UDim2.new(0, 12, 0, 7),
    UDim2.new(1, -116, 0, 24),
    15,
    Enum.Font.GothamBold
  )
  createTextLabel(
    row,
    "Stats",
    string.format(
      "%s  |  %s  |  %s  |  Trait: %s\nDPS %.1f  |  Hit %.1f  |  %.2fs",
      pet.variant,
      pet.element,
      slotText,
      pet.trait or "None",
      pet.dps or 0,
      pet.damage or 0,
      pet.attackInterval or 0
    ),
    UDim2.new(0, 12, 0, 33),
    UDim2.new(1, -116, 0, 38),
    11,
    Enum.Font.Gotham,
    Color3.fromRGB(203, 213, 225)
  )
  local action = createTextLabel(
    row,
    "Action",
    if equipped then "EQUIPPED" elseif selected then "CLICK = REMOVE" else "DRAG / CLICK",
    UDim2.new(1, -8, 0, 8),
    UDim2.new(0, 104, 0, 20),
    10,
    Enum.Font.GothamBold,
    if selected
      then Color3.fromRGB(247, 200, 67)
      elseif equipped then Color3.fromRGB(148, 163, 184)
      else Color3.fromRGB(39, 229, 242)
  )
  action.AnchorPoint = Vector2.new(1, 0)
  action.TextXAlignment = Enum.TextXAlignment.Right
  row.InputBegan:Connect(function(input)
    if row.Active then
      beginPetDrag(pet, input)
    end
  end)
  row.Activated:Connect(function()
    if row.Active and os.clock() >= suppressClickUntil then
      selectPet(pet.uid, false)
    end
  end)
  return row
end

local function renderFusionContent()
  if not list then
    return
  end
  clearList()
  updateSelectionSummary()
  renderPreview()
  local firstAction = nil
  if not latestInventory then
    local loading = createTextLabel(
      list,
      "Loading",
      "Loading Inventory ...",
      UDim2.new(0, 12, 0, 12),
      UDim2.new(1, -24, 0, 40),
      16,
      Enum.Font.Gotham
    )
    loading.TextXAlignment = Enum.TextXAlignment.Center
    return
  end
  if #latestInventory.pets == 0 then
    local empty = createTextLabel(
      list,
      "Empty",
      "No Pets yet.",
      UDim2.new(0, 12, 0, 12),
      UDim2.new(1, -24, 0, 40),
      16,
      Enum.Font.Gotham
    )
    empty.TextXAlignment = Enum.TextXAlignment.Center
    return
  end
  for index, pet in ipairs(latestInventory.pets) do
    local action = createPetRow(list, pet, index)
    if action.Active then
      firstAction = firstAction or action
    end
  end
  if panel.Visible and UserInputService.GamepadEnabled and not GuiService.SelectedObject then
    GuiService.SelectedObject = firstAction or closeButton
  end
end

renderFusion = function()
  renderFusionContent()
  if panel then
    UIStyleClient.styleRenderedTree(panel)
  end
end

local function applyInventory(inventory)
  if type(inventory) ~= "table" or type(inventory.pets) ~= "table" then
    return
  end
  latestInventory = inventory
  local validSelection = {}
  selectedLookup = {}
  for _, uid in ipairs(selectedUids) do
    local pet = findPet(uid)
    if pet and not pet.slotIndex then
      table.insert(validSelection, uid)
      selectedLookup[uid] = true
    end
  end
  selectedUids = validSelection
  if panel.Visible then
    renderFusion()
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
    setStatus("Connection error: " .. tostring(response))
  end
end

local function performAutoFill()
  if fusionInFlight then
    return
  end
  local uids = getAutoFillUids()
  if not uids then
    setStatus("No combinable Pets available in your Inventory.")
    renderFusion()
    return
  end
  selectedUids = table.clone(uids)
  selectedLookup = {}
  for _, uid in ipairs(selectedUids) do
    selectedLookup[uid] = true
  end
  local first = findPet(selectedUids[1])
  local traitLabel = getSelectedTraitLabel()
  setStatus(
    string.format(
      "Auto-select: %s · %s · Trait: %s. Preview filled; Fusion has not started.",
      first and (first.displayName or first.petId) or "Pets",
      first and (first.variant or "Base") or "Base",
      traitLabel
    )
  )
  renderFusion()
end

local function performFusion()
  local required = getRequiredCount()
  if fusionInFlight or not latestInventory or #selectedUids ~= required then
    return
  end
  local petUids = table.clone(selectedUids)
  fusionInFlight = true
  setStatus("Verifying Fusion with the Server ...")
  renderFusion()
  task.spawn(function()
    local ok, response = pcall(function()
      return Remotes.waitFor("FusePets"):InvokeServer({ petUids = petUids })
    end)
    if not ok then
      setStatus("Connection error: " .. tostring(response))
    elseif not response or not response.ok then
      local reason = response and response.reason or "Unavailable"
      setStatus(reasonMessages[reason] or tostring(reason))
    else
      selectedUids = {}
      selectedLookup = {}
      local result = response.result
      local definition = result and EggTiers.Pets[result.petId] or nil
      if result then
        setStatus(
          string.format(
            "%s fused! %s · Tier %d · %s · Trait: %s. It is now in your Inventory.",
            definition and definition.DisplayName or result.petId,
            result.rarity,
            result.tier,
            result.variant,
            result.trait or "None"
          )
        )
      end
    end
    refreshInventory()
    fusionInFlight = false
    renderFusion()
  end)
end

local function isNearFusionStation()
  local world = workspace:FindFirstChild("ColossusHatch-World")
  local station = world and world:FindFirstChild("FusionStation") or nil
  local console = station and station:FindFirstChild("FusionConsole", true) or station and station.PrimaryPart or nil
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  return root ~= nil
    and console ~= nil
    and (root.Position - console.Position).Magnitude <= GameConfig.FusionStation.PromptDistance
end

local function setOpen(open)
  if open then
    if panel.Visible then
      return
    end
    MenuInputClient.open("Fusion")
    selectedUids = {}
    selectedLookup = {}
    panel.Visible = true
    GuiService.AutoSelectGuiEnabled = UserInputService.GamepadEnabled
    GuiService.SelectedObject = closeButton
    setStatus("Drag three matching Pets into the preview, click them, or use AUTO-SELECT.")
    renderFusion()
    task.spawn(refreshInventory)
    return
  end
  if not panel.Visible and not MenuInputClient.isOpen("Fusion") then
    return
  end
  activeDrag = nil
  suppressClickUntil = 0
  if dragGhost then
    dragGhost.Visible = false
  end
  setDropZoneActive(false)
  panel.Visible = false
  GuiService.AutoSelectGuiEnabled = false
  GuiService.SelectedObject = nil
  MenuInputClient.close("Fusion")
end

function FusionClient.setOpen(open)
  setOpen(open)
end

local function createInterface()
  local gui = Instance.new("ScreenGui")
  gui.Name = "FusionStationUI"
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.DisplayOrder = 55
  gui.Parent = player:WaitForChild("PlayerGui")

  panel = Instance.new("Frame")
  panel.Name = "FusionStationPanel"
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
  panelStroke.Color = Color3.fromRGB(139, 92, 246)
  panelStroke.Thickness = 2
  panelStroke.Parent = panel
  local sizeConstraint = Instance.new("UISizeConstraint")
  sizeConstraint.MaxSize = Vector2.new(850, 650)
  sizeConstraint.Parent = panel

  local title = createTextLabel(
    panel,
    "Title",
    "FUSION LAB",
    UDim2.new(0, 18, 0, 12),
    UDim2.new(1, -90, 0, 34),
    24,
    Enum.Font.GothamBold
  )
  title.TextColor3 = Color3.fromRGB(196, 181, 253)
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

  for index, tab in ipairs(PetItemConfig.Tabs) do
    local tabId = tab.Id
    local tabButton = Instance.new("TextButton")
    tabButton.Name = "Tab_" .. tabId
    tabButton.Position = UDim2.new((index - 1) / #PetItemConfig.Tabs, if index == 1 then 18 else 0, 0, 48)
    tabButton.Size = UDim2.new(1 / #PetItemConfig.Tabs, -24, 0, 34)
    tabButton.BackgroundColor3 = if tabId == "Fusion" then Color3.fromRGB(124, 58, 237) else Color3.fromRGB(30, 41, 59)
    tabButton.BorderSizePixel = 0
    tabButton.Font = Enum.Font.GothamBold
    tabButton.TextSize = 13
    tabButton.TextScaled = true
    tabButton.TextWrapped = true
    tabButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    tabButton.Text = tab.Label
    tabButton.Parent = panel
    local tabCorner = Instance.new("UICorner")
    tabCorner.CornerRadius = UDim.new(0, 8)
    tabCorner.Parent = tabButton
    tabButton.Activated:Connect(function()
      if tabId ~= "Fusion" then
        setOpen(false)
        PetItemClient.setOpen(true, tabId)
      end
    end)
  end

  createTextLabel(
    panel,
    "Rules",
    "Base → Gold ×1.6  |  Gold → Diamond ×2.8  |  Diamond → Rainbow ×5\n3 Pets each · Lowest Rarity · Trait kept only when all match · Snail max. Diamond",
    UDim2.new(0, 18, 0, 90),
    UDim2.new(1, -36, 0, 38),
    12,
    Enum.Font.GothamBold,
    Color3.fromRGB(247, 200, 67)
  )
  statusLabel = createTextLabel(
    panel,
    "Status",
    "Choose three Pets.",
    UDim2.new(0, 18, 0, 132),
    UDim2.new(1, -36, 0, 34),
    13,
    Enum.Font.Gotham,
    Color3.fromRGB(165, 180, 252)
  )
  selectionLabel = createTextLabel(
    panel,
    "Selection",
    "0/3 selected",
    UDim2.new(0, 18, 0, 168),
    UDim2.new(1, -36, 0, 28),
    15,
    Enum.Font.GothamBold,
    Color3.fromRGB(39, 229, 242)
  )

  previewSlots = {}
  previewSlotLabels = {}
  local inventoryPane = Instance.new("Frame")
  inventoryPane.Name = "InventoryPane"
  inventoryPane.Position = UDim2.new(0, 18, 0, 204)
  inventoryPane.Size = UDim2.new(0.48, -24, 1, -340)
  inventoryPane.BackgroundTransparency = 1
  inventoryPane.BorderSizePixel = 0
  inventoryPane.Parent = panel
  local inventoryHeader = createTextLabel(
    inventoryPane,
    "Header",
    "INVENTORY · DRAG OR CLICK",
    UDim2.new(0, 4, 0, 4),
    UDim2.new(1, -8, 0, 24),
    13,
    Enum.Font.GothamBold,
    Color3.fromRGB(39, 229, 242)
  )
  inventoryHeader.TextXAlignment = Enum.TextXAlignment.Center

  list = Instance.new("ScrollingFrame")
  list.Name = "FusionPetList"
  list.Position = UDim2.new(0, 0, 0, 34)
  list.Size = UDim2.new(1, 0, 1, -34)
  list.BackgroundColor3 = Color3.fromRGB(2, 6, 23)
  list.BackgroundTransparency = 0.25
  list.BorderSizePixel = 0
  list.ScrollBarThickness = 6
  list.AutomaticCanvasSize = Enum.AutomaticSize.Y
  list.CanvasSize = UDim2.new()
  list.Parent = inventoryPane
  local layout = Instance.new("UIListLayout")
  layout.Padding = UDim.new(0, 8)
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Parent = list

  dropZone = Instance.new("Frame")
  dropZone.Name = "FusionDropZone"
  dropZone.Position = UDim2.new(0.52, 6, 0, 204)
  dropZone.Size = UDim2.new(0.48, -24, 1, -340)
  dropZone.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
  dropZone.BackgroundTransparency = 0.05
  dropZone.BorderSizePixel = 0
  dropZone.Parent = panel
  local dropCorner = Instance.new("UICorner")
  dropCorner.CornerRadius = UDim.new(0, 10)
  dropCorner.Parent = dropZone
  local dropStroke = Instance.new("UIStroke")
  dropStroke.Name = "DropStroke"
  dropStroke.Color = Color3.fromRGB(139, 92, 246)
  dropStroke.Thickness = 2
  dropStroke.Parent = dropZone
  local dropHeader = createTextLabel(
    dropZone,
    "Header",
    "FUSION PREVIEW · DROP HERE",
    UDim2.new(0, 8, 0, 10),
    UDim2.new(1, -16, 0, 26),
    13,
    Enum.Font.GothamBold,
    Color3.fromRGB(196, 181, 253)
  )
  dropHeader.TextXAlignment = Enum.TextXAlignment.Center

  local slotContainer = Instance.new("Frame")
  slotContainer.Name = "PreviewSlots"
  slotContainer.Position = UDim2.new(0, 12, 0, 46)
  slotContainer.Size = UDim2.new(1, -24, 0, 112)
  slotContainer.BackgroundTransparency = 1
  slotContainer.BorderSizePixel = 0
  slotContainer.Parent = dropZone
  local slotLayout = Instance.new("UIListLayout")
  slotLayout.FillDirection = Enum.FillDirection.Horizontal
  slotLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
  slotLayout.VerticalAlignment = Enum.VerticalAlignment.Center
  slotLayout.Padding = UDim.new(0, 8)
  slotLayout.SortOrder = Enum.SortOrder.LayoutOrder
  slotLayout.Parent = slotContainer
  local previewCount = math.max(
    GameConfig.Hatch.Fusion.BaseToGoldCount,
    GameConfig.Hatch.Fusion.GoldToDiamondCount,
    GameConfig.Hatch.Fusion.DiamondToRainbowCount
  )
  for index = 1, previewCount do
    local slot = Instance.new("Frame")
    slot.Name = "PreviewSlot_" .. tostring(index)
    slot.Size = UDim2.new(0.3, -8, 1, 0)
    slot.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
    slot.BorderSizePixel = 0
    slot.LayoutOrder = index
    slot.Parent = slotContainer
    local slotCorner = Instance.new("UICorner")
    slotCorner.CornerRadius = UDim.new(0, 8)
    slotCorner.Parent = slot
    local slotStroke = Instance.new("UIStroke")
    slotStroke.Color = Color3.fromRGB(139, 92, 246)
    slotStroke.Transparency = 0.25
    slotStroke.Parent = slot
    local label = Instance.new("TextLabel")
    label.Name = "PetLabel"
    label.BackgroundTransparency = 1
    label.Size = UDim2.new(1, -8, 1, -8)
    label.Position = UDim2.new(0, 4, 0, 4)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 12
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Center
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.Text = string.format("%d\nEMPTY", index)
    label.Parent = slot
    table.insert(previewSlots, slot)
    table.insert(previewSlotLabels, label)
  end

  resultLabel = createTextLabel(
    dropZone,
    "ResultPreview",
    "RESULT\nDrag Pets into the preview",
    UDim2.new(0, 12, 0, 172),
    UDim2.new(1, -24, 0, 74),
    14,
    Enum.Font.GothamBold,
    Color3.fromRGB(148, 163, 184)
  )
  resultLabel.TextXAlignment = Enum.TextXAlignment.Center
  resultLabel.TextYAlignment = Enum.TextYAlignment.Center
  local dropHint = createTextLabel(
    dropZone,
    "DropHint",
    "Drop Pets here\nSame Pet ID + variant · Traits may differ",
    UDim2.new(0, 12, 1, -58),
    UDim2.new(1, -24, 0, 44),
    12,
    Enum.Font.Gotham,
    Color3.fromRGB(148, 163, 184)
  )
  dropHint.AnchorPoint = Vector2.new(0, 1)
  dropHint.TextXAlignment = Enum.TextXAlignment.Center

  dragGhost = Instance.new("TextLabel")
  dragGhost.Name = "FusionDragGhost"
  dragGhost.Size = UDim2.new(0, 190, 0, 46)
  dragGhost.BackgroundColor3 = Color3.fromRGB(124, 58, 237)
  dragGhost.BackgroundTransparency = 0.05
  dragGhost.BorderSizePixel = 0
  dragGhost.Font = Enum.Font.GothamBold
  dragGhost.TextSize = 14
  dragGhost.TextColor3 = Color3.fromRGB(255, 255, 255)
  dragGhost.TextWrapped = true
  dragGhost.TextXAlignment = Enum.TextXAlignment.Center
  dragGhost.TextYAlignment = Enum.TextYAlignment.Center
  dragGhost.Text = ""
  dragGhost.Visible = false
  dragGhost.ZIndex = 100
  dragGhost.Parent = gui
  local ghostCorner = Instance.new("UICorner")
  ghostCorner.CornerRadius = UDim.new(0, 9)
  ghostCorner.Parent = dragGhost
  local ghostStroke = Instance.new("UIStroke")
  ghostStroke.Color = Color3.fromRGB(247, 200, 67)
  ghostStroke.Parent = dragGhost

  autoFillButton = Instance.new("TextButton")
  autoFillButton.Name = "AutoFillFusion"
  autoFillButton.AnchorPoint = Vector2.new(0, 1)
  autoFillButton.Position = UDim2.new(0, 18, 1, -102)
  autoFillButton.Size = UDim2.new(1, -36, 0, 36)
  autoFillButton.BackgroundColor3 = Color3.fromRGB(71, 85, 105)
  autoFillButton.TextColor3 = Color3.fromRGB(148, 163, 184)
  autoFillButton.Font = Enum.Font.GothamBold
  autoFillButton.TextSize = 15
  autoFillButton.Text = "NO COMBINATION AVAILABLE"
  autoFillButton.Active = false
  autoFillButton.Selectable = false
  autoFillButton.AutoButtonColor = false
  autoFillButton.Parent = panel
  local autoFillCorner = Instance.new("UICorner")
  autoFillCorner.CornerRadius = UDim.new(0, 9)
  autoFillCorner.Parent = autoFillButton
  autoFillButton.Activated:Connect(performAutoFill)

  fuseButton = Instance.new("TextButton")
  fuseButton.Name = "FusePets"
  fuseButton.AnchorPoint = Vector2.new(0, 1)
  fuseButton.Position = UDim2.new(0, 18, 1, -54)
  fuseButton.Size = UDim2.new(1, -36, 0, 40)
  fuseButton.BackgroundColor3 = Color3.fromRGB(71, 85, 105)
  fuseButton.TextColor3 = Color3.fromRGB(255, 255, 255)
  fuseButton.Font = Enum.Font.GothamBold
  fuseButton.TextSize = 16
  fuseButton.Text = "0/3 SELECTED"
  fuseButton.Active = false
  fuseButton.Selectable = false
  fuseButton.Parent = panel
  local fuseCorner = Instance.new("UICorner")
  fuseCorner.CornerRadius = UDim.new(0, 9)
  fuseCorner.Parent = fuseButton
  fuseButton.Activated:Connect(performFusion)

  local footer = createTextLabel(
    panel,
    "Footer",
    "3 / X / Esc / B: close · Highest Tier · Lowest Rarity · Trait only when all match.",
    UDim2.new(0, 18, 1, -12),
    UDim2.new(1, -36, 0, 22),
    11,
    Enum.Font.Gotham,
    Color3.fromRGB(148, 163, 184)
  )
  footer.AnchorPoint = Vector2.new(0, 1)
  UIStyleClient.styleScreen(gui, panel, UIStyleClient.Colors.Purple)
end

function FusionClient.init()
  if initialized then
    return
  end
  createInterface()
  MenuInputClient.register("Fusion", setOpen)
  GamepadNavigationClient.register("Fusion", function()
    if not isNearFusionStation() then
      return false
    end
    setOpen(true)
    return true
  end)
  Remotes.waitFor("FusionStationOpened").OnClientEvent:Connect(function()
    setOpen(true)
  end)
  Remotes.waitFor("InventoryChanged").OnClientEvent:Connect(applyInventory)
  UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if input.KeyCode == Enum.KeyCode.Three then
      if panel.Visible then
        setOpen(false)
      elseif not gameProcessed and isNearFusionStation() then
        setOpen(true)
      end
      return
    end
    if panel.Visible then
      return
    end
    if not gameProcessed and input.KeyCode == Enum.KeyCode.E and isNearFusionStation() then
      setOpen(true)
    end
  end)
  UserInputService.InputChanged:Connect(updatePetDrag)
  UserInputService.InputEnded:Connect(endPetDrag)
  initialized = true
  print("[ColossusHatch] FusionClient initialized")
end

return FusionClient

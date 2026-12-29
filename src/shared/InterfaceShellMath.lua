local InterfaceShellMath = {
  BackpackTabs = {
    { Id = "Pets", Label = "PETS", Enabled = true },
    { Id = "Items", Label = "ITEMS", Enabled = true },
  },
  QuestTabs = {
    { Id = "Daily", Label = "DAILY", Enabled = true },
    { Id = "Weekly", Label = "WEEKLY", Enabled = true },
    { Id = "Normal", Label = "NORMAL", Enabled = true },
    { Id = "Rebirth", Label = "REBIRTH", Enabled = true },
  },
  MarketplaceTabs = {
    { Id = "Turret", Label = "TURRET" },
    { Id = "PetSlots", Label = "PET SLOTS" },
  },
  PanelViewport = {
    HorizontalAllowance = 16,
    TopAllowance = 40,
    BottomAllowance = 20,
    CenterOffsetY = 10,
  },
  Navigation = {
    Width = 76,
    HorizontalMargin = 16,
    ButtonHeight = 76,
    ButtonInset = 0,
    Padding = 10,
    IconSize = 54,
    IconHeightRatio = 0.7,
    LabelHeightRatio = 0.3,
    LabelTextSize = 14,
    LabelMinTextSize = 9,
    Labels = {
      Backpack = "BAG",
      Collection = "INDEX",
      Quests = "QUESTS",
      Shop = "SHOP",
    },
  },
}

local function normalizeInteger(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge or number % 1 ~= 0 then
    return nil
  end
  return number
end

local function finiteNonnegative(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge or number < 0 then
    return nil
  end
  return number
end

local function finitePositive(value)
  local number = finiteNonnegative(value)
  if not number or number <= 0 then
    return nil
  end
  return number
end

function InterfaceShellMath.getVisibleViewportDimension(cameraValue, guiValue)
  local camera = finitePositive(cameraValue)
  local gui = finitePositive(guiValue)
  if camera == nil then
    return gui
  elseif gui == nil then
    return camera
  end
  return math.min(camera, gui)
end

function InterfaceShellMath.getPanelSize(viewportWidth, viewportHeight, maxWidth, maxHeight, widthScale, heightScale)
  local maximumWidth = finiteNonnegative(maxWidth) or 0
  local maximumHeight = finiteNonnegative(maxHeight) or 0
  local width = finiteNonnegative(viewportWidth)
  local height = finiteNonnegative(viewportHeight)
  if not width or not height then
    return 0, 0
  end
  local horizontalScale = finiteNonnegative(widthScale) or 1
  local verticalScale = finiteNonnegative(heightScale) or 1
  local allowances = InterfaceShellMath.PanelViewport
  local availableWidth = math.max(0, width - 2 * allowances.HorizontalAllowance)
  local availableHeight = math.max(0, height - allowances.TopAllowance - allowances.BottomAllowance)
  return math.max(0, math.min(maximumWidth, width * horizontalScale, availableWidth)),
    math.max(0, math.min(maximumHeight, height * verticalScale, availableHeight))
end

function InterfaceShellMath.getNavigationWidth(viewportWidth)
  local navigation = InterfaceShellMath.Navigation
  local width = tonumber(viewportWidth)
  if not width or width ~= width or width == math.huge or width == -math.huge then
    return navigation.Width
  end
  return math.max(0, math.min(navigation.Width, width - 2 * navigation.HorizontalMargin))
end

function InterfaceShellMath.getBackpackTab(tabId)
  for _, tab in ipairs(InterfaceShellMath.BackpackTabs) do
    if tab.Id == tabId then
      return tab
    end
  end
  return nil
end

function InterfaceShellMath.isBackpackTabEnabled(tabId)
  local tab = InterfaceShellMath.getBackpackTab(tabId)
  return tab ~= nil and tab.Enabled == true
end

function InterfaceShellMath.getCollectionTabState(tabIndex, rebirths, maxRebirths, hasData)
  local index = normalizeInteger(tabIndex)
  local maximum = normalizeInteger(maxRebirths)
  if not index or index < 1 or not maximum or maximum < 0 then
    return { State = "Invalid", Unlocked = false, HasData = false }
  end
  local rebirthCount = math.max(0, normalizeInteger(rebirths) or 0)
  if index == 1 then
    return { State = "Collection", Unlocked = true, HasData = true, Rebirth = 0, RequiredRebirths = 0 }
  end
  local rebirth = index - 1
  if rebirth > maximum then
    return { State = "Invalid", Unlocked = false, HasData = false, Rebirth = rebirth, RequiredRebirths = rebirth }
  end
  if rebirthCount < rebirth then
    return {
      State = "Locked",
      Unlocked = false,
      HasData = false,
      Rebirth = rebirth,
      RequiredRebirths = rebirth,
    }
  end
  return {
    State = if hasData == true then "History" else "MissingHistory",
    Unlocked = true,
    HasData = hasData == true,
    Rebirth = rebirth,
    RequiredRebirths = rebirth,
  }
end

function InterfaceShellMath.getContrastingTextRole(luminance)
  local value = tonumber(luminance)
  if not value or value ~= value or value == math.huge or value == -math.huge then
    return "Light"
  end
  return if value >= 0.55 then "Dark" else "Light"
end

return InterfaceShellMath

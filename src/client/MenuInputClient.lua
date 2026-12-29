local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ContextActionService = game:GetService("ContextActionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MenuInputMath = require(Shared.MenuInputMath)
local TurretClient = require(script.Parent.TurretClient)

local MenuInputClient = {}
local player = Players.LocalPlayer
local activeMenu = nil
local interfaceState = nil
local closeHandlers = {}
local closeActionBound = false
local modalGui = nil
local modalBlocker = nil
local modalConnections = {}
local initialized = false
local focusedStroke = nil
local focusOriginal = nil
local focusStrokeCreated = false
local focusColor = Color3.fromRGB(39, 229, 242)
local focusThickness = 3

local function getCameraContext()
  local camera = workspace.CurrentCamera
  local character = player.Character
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  local root = character and character:FindFirstChild("HumanoidRootPart")
  return camera, humanoid, root
end

local function captureInterfaceState()
  local camera = workspace.CurrentCamera
  return {
    CameraMode = player.CameraMode,
    CameraType = camera and camera.CameraType or nil,
    CameraSubject = camera and camera.CameraSubject or nil,
    MouseBehavior = UserInputService.MouseBehavior,
    MouseIconEnabled = UserInputService.MouseIconEnabled,
  }
end

local function releaseInterfaceInput()
  TurretClient.setInterfaceProtectionSuspended(true)
  player.CameraMode = Enum.CameraMode.Classic
  local camera, humanoid, root = getCameraContext()
  if camera then
    camera.CameraType = Enum.CameraType.Custom
    camera.CameraSubject = humanoid or root or camera.CameraSubject
  end
  UserInputService.MouseBehavior = Enum.MouseBehavior.Default
  UserInputService.MouseIconEnabled = true
end

local function restoreInterfaceInput()
  local state = interfaceState
  interfaceState = nil
  if state then
    local camera, humanoid, root = getCameraContext()
    if state.CameraMode then
      player.CameraMode = state.CameraMode
    end
    if camera then
      if state.CameraType then
        camera.CameraType = state.CameraType
      end
      local subject = state.CameraSubject
      if subject and subject.Parent then
        camera.CameraSubject = subject
      else
        camera.CameraSubject = humanoid or root or camera.CameraSubject
      end
    end
    if state.MouseBehavior then
      UserInputService.MouseBehavior = state.MouseBehavior
    end
    if state.MouseIconEnabled ~= nil then
      UserInputService.MouseIconEnabled = state.MouseIconEnabled
    end
  end
  TurretClient.setInterfaceProtectionSuspended(false)
end

local function setModalBlockerVisible(visible)
  if not modalGui then
    modalGui = Instance.new("ScreenGui")
    modalGui.Name = "ColossusHatchModalInput"
    modalGui.ResetOnSpawn = false
    modalGui.IgnoreGuiInset = true
    modalGui.DisplayOrder = 35
    modalGui.Parent = player:WaitForChild("PlayerGui")
    modalBlocker = Instance.new("Frame")
    modalBlocker.Name = "ModalInputBlocker"
    modalBlocker.Size = UDim2.new(1, 0, 1, 0)
    modalBlocker.BackgroundTransparency = 1
    modalBlocker.BorderSizePixel = 0
    modalBlocker.Active = true
    modalBlocker.Visible = false
    modalBlocker.Parent = modalGui
  end
  modalBlocker.Visible = visible == true
end

local function disconnectModalProtection()
  for _, connection in ipairs(modalConnections) do
    connection:Disconnect()
  end
  modalConnections = {}
end

local function protectModalProperty(getValue, setValue, expectedValue)
  return function()
    local currentValue = getValue()
    if MenuInputMath.shouldCorrectModalValue(activeMenu, currentValue, expectedValue) then
      print(
        string.format(
          "[ColossusHatch] Modal input corrected for %s: %s -> %s",
          tostring(activeMenu),
          tostring(currentValue),
          tostring(expectedValue)
        )
      )
      setValue(expectedValue)
    end
  end
end

local function connectModalProtection()
  disconnectModalProtection()
  local function connect(instance, property, getValue, setValue, expectedValue)
    local connection =
      instance:GetPropertyChangedSignal(property):Connect(protectModalProperty(getValue, setValue, expectedValue))
    table.insert(modalConnections, connection)
  end
  connect(UserInputService, "MouseBehavior", function()
    return UserInputService.MouseBehavior
  end, function(value)
    UserInputService.MouseBehavior = value
  end, Enum.MouseBehavior.Default)
  connect(UserInputService, "MouseIconEnabled", function()
    return UserInputService.MouseIconEnabled
  end, function(value)
    UserInputService.MouseIconEnabled = value
  end, true)
  connect(player, "CameraMode", function()
    return player.CameraMode
  end, function(value)
    player.CameraMode = value
  end, Enum.CameraMode.Classic)
  local camera = workspace.CurrentCamera
  if camera then
    connect(camera, "CameraType", function()
      return camera.CameraType
    end, function(value)
      camera.CameraType = value
    end, Enum.CameraType.Custom)
  end
end

local function logInputState(action, menuName)
  local camera = workspace.CurrentCamera
  print(
    string.format(
      "[ColossusHatch] Menu %s: %s | CameraMode=%s | CameraType=%s | MouseBehavior=%s | MouseIconEnabled=%s",
      action,
      tostring(menuName),
      tostring(player.CameraMode),
      tostring(camera and camera.CameraType),
      tostring(UserInputService.MouseBehavior),
      tostring(UserInputService.MouseIconEnabled)
    )
  )
end

local function handleCloseAction(_, inputState)
  if inputState == Enum.UserInputState.Begin and activeMenu then
    local menuName = activeMenu
    local closeHandler = closeHandlers[menuName]
    if closeHandler then
      closeHandler(false)
    else
      MenuInputClient.close(menuName)
    end
  end
  return Enum.ContextActionResult.Sink
end

local function bindCloseAction()
  if closeActionBound then
    return
  end
  ContextActionService:BindAction(
    "ColossusHatchCloseMenu",
    handleCloseAction,
    false,
    Enum.KeyCode.E,
    Enum.KeyCode.Escape,
    Enum.KeyCode.ButtonB
  )
  closeActionBound = true
end

local function unbindCloseAction()
  if not closeActionBound then
    return
  end
  ContextActionService:UnbindAction("ColossusHatchCloseMenu")
  closeActionBound = false
end

local function clearFocusHighlight()
  local stroke = focusedStroke
  local original = focusOriginal
  local created = focusStrokeCreated
  focusedStroke = nil
  focusOriginal = nil
  focusStrokeCreated = false
  if not stroke then
    return
  end
  if created then
    if stroke.Parent then
      stroke:Destroy()
    end
    return
  end
  if stroke.Parent and original then
    stroke.Color = original.Color
    stroke.Thickness = original.Thickness
    stroke.Transparency = original.Transparency
    stroke.Enabled = original.Enabled
  end
end

local function updateFocusHighlight()
  clearFocusHighlight()
  local selected = GuiService.SelectedObject
  if not selected or not selected:IsA("GuiButton") or not selected.Visible then
    return
  end
  local stroke = selected:FindFirstChild("SelectionFocusStroke") or selected:FindFirstChild("ReferenceOuterStroke")
  if not stroke then
    for _, child in ipairs(selected:GetChildren()) do
      if child:IsA("UIStroke") and child.Name ~= "ReferenceGlossStroke" and child.Name ~= "ReferenceTextStroke" then
        stroke = child
        break
      end
    end
  end
  local created = stroke == nil
  if created then
    stroke = Instance.new("UIStroke")
    stroke.Name = "SelectionFocusStroke"
    stroke.Parent = selected
  end
  focusedStroke = stroke
  focusStrokeCreated = created
  focusOriginal = if created
    then nil
    else {
      Color = stroke.Color,
      Thickness = stroke.Thickness,
      Transparency = stroke.Transparency,
      Enabled = stroke.Enabled,
    }
  stroke.Color = focusColor
  stroke.Thickness = focusThickness
  stroke.Transparency = 0
  stroke.Enabled = true
end

function MenuInputClient.init()
  if initialized then
    return
  end
  initialized = true
  GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(updateFocusHighlight)
  updateFocusHighlight()
end

function MenuInputClient.register(menuName, closeHandler)
  closeHandlers[menuName] = closeHandler
end

function MenuInputClient.open(menuName)
  local nextMenu, previousMenu, changed = MenuInputMath.open(activeMenu, menuName)
  if not changed then
    return activeMenu ~= nil and activeMenu == menuName
  end
  if previousMenu then
    local closeHandler = closeHandlers[previousMenu]
    if closeHandler then
      closeHandler(false)
    end
    if activeMenu == previousMenu then
      MenuInputClient.close(previousMenu)
    end
  end
  interfaceState = captureInterfaceState()
  activeMenu = nextMenu
  connectModalProtection()
  releaseInterfaceInput()
  setModalBlockerVisible(true)
  bindCloseAction()
  logInputState("opened", menuName)
  return true
end

function MenuInputClient.close(menuName)
  local nextMenu, changed = MenuInputMath.close(activeMenu, menuName)
  if not changed then
    return false
  end
  activeMenu = nextMenu
  disconnectModalProtection()
  if modalBlocker then
    modalBlocker.Visible = false
  end
  unbindCloseAction()
  restoreInterfaceInput()
  GuiService.AutoSelectGuiEnabled = false
  logInputState("closed", menuName)
  return true
end

function MenuInputClient.isOpen(menuName)
  if menuName ~= nil then
    return activeMenu == menuName
  end
  return activeMenu ~= nil
end

function MenuInputClient.getActiveMenu()
  return activeMenu
end

return MenuInputClient

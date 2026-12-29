local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local BossMath = require(Shared.BossMath)
local ComboMath = require(Shared.ComboMath)
local TurretMath = require(Shared.TurretMath)
local CrossPlatformMath = require(Shared.CrossPlatformMath)
local MenuInputMath = require(Shared.MenuInputMath)
local Remotes = require(Shared.Remotes)
local UIStyleClient = require(script.Parent.UIStyleClient)

local TurretClient = {}
local C = UIStyleClient.Colors
local player = Players.LocalPlayer
local latestState = nil
local crosshair = nil
local crosshairParts = {}
local targetLabel = nil
local hintLabel = nil
local fireButton = nil
local fireHeld = false
local mobileHeld = false
local lastAttempt = 0
local lastAimUpdate = 0
local noticeUntil = 0
local wasSeated = false
local initialized = false
local dismountInFlight = false
local outsideSeatState = nil
local interfaceProtectionSuspended = false
local interfaceSyncNeeded = false
local comboPanel = nil
local comboLabel = nil
local comboTimerLabel = nil
local comboTimerFill = nil
local comboTimeRemaining = 0
local comboTimerUpdatedAt = 0
local renderedCycleId = nil
local rotationSound = nil
local powerDownSound = nil
local powerDownArmed = false
local comboBevel = nil
local comboScale = nil
local comboPopTween = nil
local updateComboPanelVisibility = nil
local weakspotTimerRings = {}
local weakspotTimerKey = ""

local function setCrosshairColor(color)
  for _, part in ipairs(crosshairParts) do
    part.BackgroundColor3 = color
  end
  targetLabel.TextColor3 = color
end

local function setHudVisible(visible)
  if not crosshair then
    return
  end
  crosshair.Visible = visible
  targetLabel.Visible = visible
  hintLabel.Visible = visible
  fireButton.Visible = visible
  if updateComboPanelVisibility then
    updateComboPanelVisibility()
  end
  if not visible then
    fireHeld = false
    mobileHeld = false
    powerDownArmed = false
    if rotationSound then
      rotationSound:Stop()
    end
  end
end

local function getCameraContext()
  local camera = workspace.CurrentCamera
  local character = player.Character
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  local root = character and character:FindFirstChild("HumanoidRootPart")
  return camera, humanoid, root
end

local function captureOutsideSeatState()
  local camera = workspace.CurrentCamera
  outsideSeatState = {
    CameraMode = player.CameraMode,
    CameraType = camera and camera.CameraType or nil,
    CameraSubject = camera and camera.CameraSubject or nil,
    MouseBehavior = UserInputService.MouseBehavior,
    MouseIconEnabled = UserInputService.MouseIconEnabled,
  }
end

local function applySeatMouseMode(seated)
  if seated then
    UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
    UserInputService.MouseIconEnabled = false
  else
    UserInputService.MouseBehavior = Enum.MouseBehavior.Default
    UserInputService.MouseIconEnabled = true
  end
end

local function restoreOutsideSeatState()
  local camera, humanoid, root = getCameraContext()
  local state = outsideSeatState
  if not state then
    player.CameraMode = Enum.CameraMode.Classic
    if camera then
      camera.CameraType = Enum.CameraType.Custom
      camera.CameraSubject = humanoid or root or camera.CameraSubject
    end
    applySeatMouseMode(false)
    return
  end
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

local function configureCameraForSeat(seated, preserveOutsideState)
  if not MenuInputMath.shouldConfigureSeat(interfaceProtectionSuspended) then
    return
  end
  if not seated then
    restoreOutsideSeatState()
    return
  end
  if preserveOutsideState ~= true then
    captureOutsideSeatState()
  end
  local camera, humanoid, root = getCameraContext()
  player.CameraMode = Enum.CameraMode.LockFirstPerson
  if camera then
    camera.CameraType = Enum.CameraType.Custom
    camera.CameraSubject = humanoid or root or camera.CameraSubject
  end
  applySeatMouseMode(true)
end

local function protectOutsideSeatState()
  if interfaceProtectionSuspended then
    return
  end
  if latestState and latestState.seated then
    return
  end
  local state = outsideSeatState
  if not state then
    return
  end
  if state.CameraMode and player.CameraMode ~= state.CameraMode then
    player.CameraMode = state.CameraMode
  end
  if
    state.MouseBehavior
    and UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
    and state.MouseBehavior ~= Enum.MouseBehavior.LockCenter
  then
    UserInputService.MouseBehavior = state.MouseBehavior
    if state.MouseIconEnabled ~= nil then
      UserInputService.MouseIconEnabled = state.MouseIconEnabled
    end
  end
end

local function snapCameraToTarget()
  task.delay(0.12, function()
    local camera = workspace.CurrentCamera
    if
      camera
      and latestState
      and latestState.seated
      and latestState.aimPosition
      and not interfaceProtectionSuspended
    then
      camera.CFrame = CFrame.lookAt(camera.CFrame.Position, latestState.aimPosition)
    end
  end)
end

local function updateWeakspotTimerFraction(remaining)
  local fraction = ComboMath.getRemainingFraction(remaining, GameConfig.Boss.Combo)
  for _, ring in ipairs(weakspotTimerRings) do
    ring.Visible = remaining > 0
    local scale = ring:FindFirstChildOfClass("UIScale")
    if scale then
      scale.Scale = math.max(0.05, fraction)
    end
  end
end

local function updateWeakspotTimerRings(state)
  local key = tostring(state.cycleId) .. ":" .. tostring(state.layer)
  if key ~= weakspotTimerKey or #weakspotTimerRings == 0 then
    weakspotTimerKey = key
    weakspotTimerRings = {}
    local world = workspace:FindFirstChild("ColossusHatch-World")
    local model = world and world:FindFirstChild("EggBoss") or nil
    if model then
      for _, descendant in ipairs(model:GetDescendants()) do
        if descendant:IsA("SurfaceGui") and descendant.Name == "WeakspotGui" and descendant.Enabled then
          local ring = descendant:FindFirstChild("WeakspotTimerRing", true)
          if ring then
            table.insert(weakspotTimerRings, ring)
          end
        end
      end
    end
  end
  updateWeakspotTimerFraction(tonumber(state.comboTimeRemaining) or 0)
end

updateComboPanelVisibility = function()
  if not comboPanel then
    return
  end
  local state = latestState
  local visible = state ~= nil and state.seated == true and state.active == true and not interfaceProtectionSuspended
  if comboBevel then
    comboBevel.Visible = visible
  end
  if not visible then
    if comboPopTween then
      comboPopTween:Cancel()
      comboPopTween = nil
    end
    comboPanel.Visible = false
    if comboScale then
      comboScale.Scale = 1
    end
    return
  end
  if not comboPanel.Visible then
    comboPanel.Visible = true
    if comboScale then
      comboScale.Scale = 0.8
      if comboPopTween then
        comboPopTween:Cancel()
      end
      comboPopTween = TweenService:Create(
        comboScale,
        TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        { Scale = 1 }
      )
      comboPopTween:Play()
    end
  end
end

local function updateComboTimer(now)
  if not comboPanel or not comboPanel.Visible or not comboTimerFill or not comboTimerLabel then
    return
  end
  local remaining = math.max(0, comboTimeRemaining - (now - comboTimerUpdatedAt))
  comboTimerFill.Size = UDim2.new(ComboMath.getRemainingFraction(remaining, GameConfig.Boss.Combo), 0, 1, 0)
  comboTimerLabel.Text = string.format("COMBO TIMER  •  %.1fs", remaining)
  updateWeakspotTimerFraction(remaining)
end

local function renderComboState(state)
  if renderedCycleId ~= state.cycleId then
    renderedCycleId = state.cycleId
    powerDownArmed = false
    if rotationSound then
      rotationSound:Stop()
    end
  end
  comboTimeRemaining = tonumber(state.comboTimeRemaining) or 0
  comboTimerUpdatedAt = os.clock()
  if comboLabel then
    comboLabel.Text = ComboMath.formatComboText(state.combo, state.comboDamageMultiplier, state.comboSpinMultiplier)
  end
  updateWeakspotTimerRings(state)
  if updateComboPanelVisibility then
    updateComboPanelVisibility()
  end
  updateComboTimer(comboTimerUpdatedAt)
end

local function updateComboAudio()
  local state = latestState
  if not state or state.seated ~= true or state.active ~= true or interfaceProtectionSuspended then
    powerDownArmed = false
    if rotationSound then
      rotationSound:Stop()
    end
    return
  end
  local config = GameConfig.Boss.Combo
  local lobbyCombo = tonumber(state.lobbyCombo) or 0
  local spinMultiplier = tonumber(state.comboSpinMultiplier) or 1
  if rotationSound then
    rotationSound.PlaybackSpeed = ComboMath.getPlaybackSpeed(spinMultiplier, config)
    local continuingPowerDown = lobbyCombo <= 0 and rotationSound.Playing and spinMultiplier > 1.02
    local shouldPlay = spinMultiplier > 1.02
      and ((lobbyCombo > 0 and ComboMath.isHighSpeed(spinMultiplier, config)) or continuingPowerDown)
    if shouldPlay and not rotationSound.Playing then
      rotationSound:Play()
    elseif not shouldPlay and rotationSound.Playing then
      rotationSound:Stop()
    end
  end
  if lobbyCombo > 0 then
    powerDownArmed = true
  elseif powerDownArmed then
    powerDownArmed = false
    if powerDownSound then
      powerDownSound:Play()
    end
  end
end

local function createConfiguredSound(id, name, looped, volume)
  if type(id) ~= "string" or id == "" then
    return nil
  end
  local sound = Instance.new("Sound")
  sound.Name = name
  sound.SoundId = id
  sound.Looped = looped
  sound.Volume = volume
  sound.Parent = SoundService
  return sound
end

local function createComboAudio()
  local config = GameConfig.Boss.Combo
  rotationSound = createConfiguredSound(config.RotationSoundId, "ComboRotation", true, config.RotationSoundVolume)
  powerDownSound = createConfiguredSound(config.PowerDownSoundId, "ComboPowerDown", false, config.PowerDownSoundVolume)
end

local function renderState(state)
  latestState = state
  local seated = state.seated == true
  setHudVisible(seated and not interfaceProtectionSuspended)
  if seated ~= wasSeated then
    if not MenuInputMath.shouldConfigureSeat(interfaceProtectionSuspended) then
      interfaceSyncNeeded = true
    end
    configureCameraForSeat(seated)
    if seated then
      snapCameraToTarget()
    elseif GuiService.SelectedObject == fireButton then
      GuiService.SelectedObject = nil
    end
  end
  wasSeated = seated
  renderComboState(state)
end

local function refresh()
  local ok, state = pcall(function()
    return Remotes.waitFor("RequestState"):InvokeServer({})
  end)
  if ok and state then
    renderState(state)
  end
end

local function dismountTurret()
  if interfaceProtectionSuspended or dismountInFlight or not latestState or not latestState.seated then
    return
  end
  dismountInFlight = true
  local ok, result = pcall(function()
    return Remotes.waitFor("ToggleTurretSeat"):InvokeServer({})
  end)
  if ok and result and result.ok then
    refresh()
    dismountInFlight = false
    return
  end
  dismountInFlight = false
  local reason = if ok and result then result.reason else result
  targetLabel.Text = "Dismount failed: " .. tostring(reason or "Unavailable")
  noticeUntil = os.clock() + 2
  setCrosshairColor(Color3.fromRGB(248, 113, 113))
end

local function getTouchWeakspotAssist(camera)
  if
    not UserInputService.TouchEnabled
    or not latestState
    or (not latestState.weakspotPositions and not latestState.weakspotPosition)
  then
    return nil
  end
  local positions = latestState.weakspotPositions
    or if latestState.weakspotPosition then { latestState.weakspotPosition } else {}
  local viewportSize = camera.ViewportSize
  local center = Vector2.new(viewportSize.X / 2, viewportSize.Y / 2)
  local bestPosition = nil
  local bestDistance = math.huge
  for _, worldPosition in ipairs(positions) do
    local screenPosition, onScreen = camera:WorldToViewportPoint(worldPosition)
    if
      CrossPlatformMath.isWeakspotAssistActive(
        screenPosition.X,
        screenPosition.Y,
        viewportSize.X,
        viewportSize.Y,
        onScreen,
        GameConfig.Turret.TouchWeakspotAssistRadius
      )
    then
      local distance = (Vector2.new(screenPosition.X, screenPosition.Y) - center).Magnitude
      if distance < bestDistance then
        bestDistance = distance
        bestPosition = worldPosition
      end
    end
  end
  return bestPosition
end

local function getAim()
  local camera = workspace.CurrentCamera
  local world = workspace:FindFirstChild("ColossusHatch-World")
  local boss = world and world:FindFirstChild("EggBoss") or nil
  if not camera or not boss or not latestState or not latestState.seated or not latestState.active then
    return nil, nil
  end
  local assistedPosition = getTouchWeakspotAssist(camera)
  if assistedPosition then
    return assistedPosition, nil
  end
  local viewportSize = camera.ViewportSize
  local ray = camera:ViewportPointToRay(viewportSize.X / 2, viewportSize.Y / 2)
  local params = RaycastParams.new()
  params.FilterType = Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances = {}
  if player.Character then
    table.insert(params.FilterDescendantsInstances, player.Character)
  end
  for _, child in ipairs(world:GetChildren()) do
    if string.sub(child.Name, 1, 10) == "CannonPad_" then
      table.insert(params.FilterDescendantsInstances, child)
    end
  end
  local hit = workspace:Raycast(ray.Origin, ray.Direction * GameConfig.Turret.AimRayDistance, params)
  if hit and boss:IsAncestorOf(hit.Instance) then
    return hit.Position, hit.Instance
  end
  local center = latestState.aimPosition
  local size = latestState.layerSize
  if not center or not size then
    return nil, nil
  end
  local direction = ray.Direction.Unit
  local distance = TurretMath.getProjectionDistance(ray.Origin, direction, center, GameConfig.Turret.AimRayDistance)
  if not distance then
    return nil, nil
  end
  local projected = ray.Origin + direction * distance
  if BossMath.isAimOnLayer(projected, center, size, GameConfig.Boss.AimTolerance) then
    return projected, nil
  end
  return nil, nil
end

local function updateCrosshair()
  if interfaceProtectionSuspended or not latestState or not latestState.seated then
    return
  end
  if os.clock() < noticeUntil then
    return
  end
  local aim, hitInstance = getAim()
  if not aim then
    setCrosshairColor(Color3.fromRGB(255, 255, 255))
    targetLabel.Text = if latestState.active then "Aim at the Egg" else "No active Egg"
    return
  end
  if hitInstance and hitInstance:GetAttribute("ArmorPlate") == true then
    setCrosshairColor(Color3.fromRGB(185, 205, 245))
    targetLabel.Text = "ARMOR • BLOCKED"
    return
  end
  local weakspotRadius = tonumber(latestState.weakspotRadius) or GameConfig.Boss.WeakspotRadius
  local positions = latestState.weakspotPositions or { latestState.weakspotPosition }
  local isWeakspot = false
  for _, position in ipairs(positions) do
    if position and (aim - position).Magnitude <= weakspotRadius then
      isWeakspot = true
      break
    end
  end
  if isWeakspot then
    setCrosshairColor(Color3.fromRGB(255, 215, 65))
    targetLabel.Text = "WEAKSPOT"
  else
    setCrosshairColor(Color3.fromRGB(39, 229, 242))
    targetLabel.Text = "EGG"
  end
end

local function attemptFire()
  if interfaceProtectionSuspended then
    return false
  end
  local now = os.clock()
  if now - lastAttempt < GameConfig.Turret.ClientFireInterval then
    return false
  end
  lastAttempt = now
  if not latestState or not latestState.seated then
    targetLabel.Text = "Sit on the Turret first"
    noticeUntil = now + 1
    return false
  end
  if not latestState.active then
    targetLabel.Text = "No active Egg"
    noticeUntil = now + 1
    return false
  end
  local aim = getAim()
  if not aim then
    targetLabel.Text = "Hit the Egg with the crosshair"
    noticeUntil = now + 0.75
    return false
  end
  Remotes.waitFor("FireCannon"):FireServer({ aimPosition = aim })
  return true
end

local function crosshairPart(parent, size, position)
  local part = Instance.new("Frame")
  part.Size = size
  part.Position = position
  part.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
  part.BorderSizePixel = 0
  part.Parent = parent
  table.insert(crosshairParts, part)
  return part
end

local function fitComboPanel()
  if not comboPanel then
    return
  end
  comboPanel.AnchorPoint = Vector2.new(0.5, 1)
  comboPanel.Position = UDim2.new(0.5, 0, 0.96, 0)
  if comboBevel then
    comboBevel.AnchorPoint = Vector2.new(0.5, 1)
    comboBevel.Position = UDim2.new(0.5, 0, 0.96, 5)
    comboBevel.Size = comboPanel.Size
  end
end

local function createComboInterface(gui)
  comboBevel = Instance.new("Frame")
  comboBevel.Name = "ComboPanelBevel"
  comboBevel.Size = UDim2.new(0.42, 0, 0, 68)
  comboBevel.BackgroundColor3 = Color3.fromRGB(38, 20, 70)
  comboBevel.BackgroundTransparency = 0
  comboBevel.BorderSizePixel = 0
  comboBevel.Visible = false
  comboBevel.ZIndex = 1
  comboBevel.Parent = gui
  local bevelCorner = Instance.new("UICorner")
  bevelCorner.CornerRadius = UDim.new(0, 16)
  bevelCorner.Parent = comboBevel

  comboPanel = Instance.new("Frame")
  comboPanel.Name = "ComboPanel"
  comboPanel.Size = UDim2.new(0.42, 0, 0, 68)
  comboPanel.BackgroundColor3 = C.Gold
  comboPanel.BackgroundTransparency = 0
  comboPanel.BorderSizePixel = 0
  comboPanel.Visible = false
  comboPanel.ZIndex = 2
  comboPanel.Parent = gui
  comboScale = Instance.new("UIScale")
  comboScale.Parent = comboPanel
  local panelCorner = Instance.new("UICorner")
  panelCorner.CornerRadius = UDim.new(0, 16)
  panelCorner.Parent = comboPanel
  local sizeConstraint = Instance.new("UISizeConstraint")
  sizeConstraint.MinSize = Vector2.new(300, 68)
  sizeConstraint.MaxSize = Vector2.new(560, 68)
  sizeConstraint.Parent = comboPanel

  comboLabel = Instance.new("TextLabel")
  comboLabel.Name = "ComboStats"
  comboLabel.Position = UDim2.new(0, 10, 0, 4)
  comboLabel.Size = UDim2.new(1, -20, 0, 30)
  comboLabel.BackgroundTransparency = 1
  comboLabel.Font = Enum.Font.FredokaOne
  comboLabel.TextColor3 = C.Text
  comboLabel.TextStrokeColor3 = C.Outline
  comboLabel.TextStrokeTransparency = 0
  comboLabel.TextScaled = true
  comboLabel.TextWrapped = false
  comboLabel.TextXAlignment = Enum.TextXAlignment.Center
  comboLabel.TextYAlignment = Enum.TextYAlignment.Center
  comboLabel.Text = "COMBO x0  •  1.0x DMG  •  ⚡ 1.0x SPIN"
  comboLabel.ZIndex = 5
  comboLabel.Parent = comboPanel
  local comboTextConstraint = Instance.new("UITextSizeConstraint")
  comboTextConstraint.MinTextSize = 14
  comboTextConstraint.MaxTextSize = 28
  comboTextConstraint.Parent = comboLabel

  local timerBar = Instance.new("Frame")
  timerBar.Name = "ComboTimerBar"
  timerBar.Position = UDim2.new(0, 10, 0, 38)
  timerBar.Size = UDim2.new(1, -20, 0, 24)
  timerBar.BackgroundColor3 = Color3.fromRGB(28, 20, 55)
  timerBar.BackgroundTransparency = 0
  timerBar.BorderSizePixel = 0
  timerBar.ZIndex = 2
  timerBar.Parent = comboPanel
  local timerCorner = Instance.new("UICorner")
  timerCorner.CornerRadius = UDim.new(0, 12)
  timerCorner.Parent = timerBar

  comboTimerFill = Instance.new("Frame")
  comboTimerFill.Name = "ComboTimerFill"
  comboTimerFill.Size = UDim2.new(0, 0, 1, 0)
  comboTimerFill.BackgroundColor3 = C.Gold
  comboTimerFill.BorderSizePixel = 0
  comboTimerFill.ZIndex = 3
  comboTimerFill.Parent = timerBar
  local fillCorner = Instance.new("UICorner")
  fillCorner.CornerRadius = UDim.new(0, 12)
  fillCorner.Parent = comboTimerFill

  for index = 1, 11 do
    local segment = Instance.new("Frame")
    segment.Name = "ComboTimerSegment_" .. tostring(index)
    segment.AnchorPoint = Vector2.new(0.5, 0.5)
    segment.Position = UDim2.new(index / 12, 0, 0.5, 0)
    segment.Size = UDim2.new(0, 1, 0.55, 0)
    segment.BackgroundColor3 = C.Text
    segment.BackgroundTransparency = 0.35
    segment.BorderSizePixel = 0
    segment.ZIndex = 4
    segment.Parent = timerBar
  end

  comboTimerLabel = Instance.new("TextLabel")
  comboTimerLabel.Name = "ComboTimerLabel"
  comboTimerLabel.Position = UDim2.new()
  comboTimerLabel.Size = UDim2.new(1, 0, 1, 0)
  comboTimerLabel.BackgroundTransparency = 1
  comboTimerLabel.Font = Enum.Font.GothamBlack
  comboTimerLabel.TextColor3 = C.Text
  comboTimerLabel.TextStrokeColor3 = C.Outline
  comboTimerLabel.TextStrokeTransparency = 0.1
  comboTimerLabel.TextScaled = true
  comboTimerLabel.TextWrapped = false
  comboTimerLabel.TextXAlignment = Enum.TextXAlignment.Center
  comboTimerLabel.TextYAlignment = Enum.TextYAlignment.Center
  comboTimerLabel.Text = "COMBO TIMER"
  comboTimerLabel.ZIndex = 5
  comboTimerLabel.Parent = timerBar
  local timerTextConstraint = Instance.new("UITextSizeConstraint")
  timerTextConstraint.MinTextSize = 10
  timerTextConstraint.MaxTextSize = 14
  timerTextConstraint.Parent = comboTimerLabel

  fitComboPanel()
  local camera = workspace.CurrentCamera
  if camera then
    camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitComboPanel)
  end
end

local function styleComboInterface()
  local gradient = comboPanel:FindFirstChildOfClass("UIGradient")
  if not gradient then
    gradient = Instance.new("UIGradient")
    gradient.Parent = comboPanel
  end
  gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 225, 75)),
    ColorSequenceKeypoint.new(0.48, Color3.fromRGB(245, 145, 20)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(125, 45, 215)),
  })
  gradient.Rotation = 90
  comboPanel.BackgroundColor3 = Color3.fromRGB(255, 225, 75)
  local outerStroke = comboPanel:FindFirstChild("ReferenceOuterStroke") or comboPanel:FindFirstChildOfClass("UIStroke")
  if outerStroke then
    outerStroke.Color = Color3.fromRGB(255, 225, 75)
    outerStroke.Thickness = 2.5
    outerStroke.Transparency = 0
    outerStroke.Enabled = true
  end
  local internalBevel = comboPanel:FindFirstChild("ReferenceBottomBevel")
  if internalBevel then
    internalBevel.Visible = false
  end
  comboLabel.Font = Enum.Font.FredokaOne
  comboLabel.TextColor3 = C.Text
  comboLabel.TextStrokeTransparency = 0
  comboTimerLabel.Font = Enum.Font.GothamBlack
  comboTimerLabel.TextColor3 = C.Text
  comboTimerLabel.TextStrokeTransparency = 0.1
  local timerBar = comboPanel:FindFirstChild("ComboTimerBar")
  local timerStroke = timerBar:FindFirstChildOfClass("UIStroke")
  if not timerStroke then
    timerStroke = Instance.new("UIStroke")
    timerStroke.Parent = timerBar
  end
  timerStroke.Color = C.Gold
  timerStroke.Thickness = 1.5
  timerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
  UIStyleClient.applyGradient(comboTimerFill, "ActionGold", true)
end

local function createInterface()
  local gui = Instance.new("ScreenGui")
  gui.Name = "TurretHud"
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.DisplayOrder = 30
  gui.Parent = player:WaitForChild("PlayerGui")

  crosshair = Instance.new("Frame")
  crosshair.Name = "Crosshair"
  crosshair.Size = UDim2.new(0, 40, 0, 40)
  crosshair.Position = UDim2.new(0.5, -20, 0.5, -20)
  crosshair.BackgroundTransparency = 1
  crosshair.Visible = false
  crosshair.Parent = gui
  crosshairPart(crosshair, UDim2.new(0, 10, 0, 2), UDim2.new(0, 0, 0, 19))
  crosshairPart(crosshair, UDim2.new(0, 10, 0, 2), UDim2.new(0, 30, 0, 19))
  crosshairPart(crosshair, UDim2.new(0, 2, 0, 10), UDim2.new(0, 19, 0, 0))
  crosshairPart(crosshair, UDim2.new(0, 2, 0, 10), UDim2.new(0, 19, 0, 30))
  crosshairPart(crosshair, UDim2.new(0, 4, 0, 4), UDim2.new(0, 18, 0, 18))

  targetLabel = Instance.new("TextLabel")
  targetLabel.Name = "TargetLabel"
  targetLabel.AnchorPoint = Vector2.new(0.5, 0)
  targetLabel.Position = UDim2.new(0.5, 0, 0.5, 26)
  targetLabel.Size = UDim2.new(0, 240, 0, 24)
  targetLabel.BackgroundTransparency = 1
  targetLabel.Font = Enum.Font.GothamBold
  targetLabel.TextSize = 14
  targetLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
  targetLabel.Text = "Aim at the Egg"
  targetLabel.Visible = false
  targetLabel.Parent = gui

  hintLabel = Instance.new("TextLabel")
  hintLabel.Name = "ControlHint"
  hintLabel.AnchorPoint = Vector2.new(0.5, 0)
  hintLabel.Position = UDim2.new(0.5, 0, 0.88, 0)
  hintLabel.Size = UDim2.new(0, 420, 0, 26)
  hintLabel.BackgroundTransparency = 1
  hintLabel.Font = Enum.Font.Gotham
  hintLabel.TextSize = 15
  hintLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
  hintLabel.Text = if UserInputService.GamepadEnabled
    then "R2 = fire"
    elseif UserInputService.TouchEnabled then "Tap or hold FIRE"
    else "E = dismount  |  Left click or F = fire"
  hintLabel.Visible = false
  hintLabel.Parent = gui

  fireButton = Instance.new("TextButton")
  fireButton.Name = "FireButton"
  fireButton.AnchorPoint = Vector2.new(1, 1)
  fireButton.Position = UDim2.new(1, -24, 1, -24)
  fireButton.Size = UDim2.new(0, 120, 0, 64)
  fireButton.BackgroundColor3 = Color3.fromRGB(190, 55, 85)
  fireButton.TextColor3 = Color3.fromRGB(255, 255, 255)
  fireButton.Font = Enum.Font.GothamBold
  fireButton.TextSize = 20
  fireButton.Text = "FIRE"
  fireButton.Visible = false
  fireButton.Selectable = false
  fireButton.Parent = gui
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 10)
  corner.Parent = fireButton

  fireButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
      mobileHeld = true
      attemptFire()
    end
  end)
  fireButton.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
      mobileHeld = false
    end
  end)
  fireButton.Activated:Connect(attemptFire)
  createComboInterface(gui)
  UIStyleClient.styleTree(gui, true)
  UIStyleClient.stylePanel(comboPanel, C.Gold, false)
  styleComboInterface()
  createComboAudio()
end

function TurretClient.setInterfaceProtectionSuspended(suspended)
  local newValue = suspended == true
  if interfaceProtectionSuspended == newValue then
    return
  end
  interfaceProtectionSuspended = newValue
  if newValue then
    interfaceSyncNeeded = false
    fireHeld = false
    mobileHeld = false
  elseif interfaceSyncNeeded and latestState then
    interfaceSyncNeeded = false
    configureCameraForSeat(latestState.seated == true, true)
  end
  setHudVisible(latestState ~= nil and latestState.seated == true and not newValue)
end

function TurretClient.init()
  if initialized then
    return
  end
  initialized = true
  createInterface()
  captureOutsideSeatState()
  player:GetPropertyChangedSignal("CameraMode"):Connect(protectOutsideSeatState)
  UserInputService:GetPropertyChangedSignal("MouseBehavior"):Connect(protectOutsideSeatState)
  Remotes.waitFor("StateChanged").OnClientEvent:Connect(renderState)
  Remotes.waitFor("Notice").OnClientEvent:Connect(function(notice)
    noticeUntil = os.clock() + 2
    targetLabel.Text = notice.message
    setCrosshairColor(Color3.fromRGB(248, 113, 113))
  end)
  UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if interfaceProtectionSuspended or gameProcessed then
      return
    end
    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.E then
      if latestState and latestState.seated then
        task.spawn(dismountTurret)
      end
      return
    end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
      if latestState and latestState.seated then
        fireHeld = true
        attemptFire()
      end
    elseif input.KeyCode == Enum.KeyCode.F then
      attemptFire()
    end
  end)
  UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
      fireHeld = false
    end
    if input.UserInputType == Enum.UserInputType.Touch then
      mobileHeld = false
    end
  end)
  UserInputService.WindowFocusReleased:Connect(function()
    fireHeld = false
    mobileHeld = false
  end)
  RunService.RenderStepped:Connect(function()
    local now = os.clock()
    updateComboTimer(now)
    updateComboAudio()
    if now - lastAimUpdate < 0.03 then
      return
    end
    lastAimUpdate = now
    updateCrosshair()
  end)
  RunService.Heartbeat:Connect(function()
    if fireHeld or mobileHeld then
      attemptFire()
    end
  end)
  task.spawn(refresh)
end

return TurretClient

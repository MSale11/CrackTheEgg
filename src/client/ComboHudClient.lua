local ComboHudClient = {}

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ComboMath = require(Shared:WaitForChild("ComboMath"))

local comboConfig = GameConfig.Boss.Combo
local comboGui
local comboPanel
local comboScale
local statsLabel
local timerTrackStroke
local comboTimerFill
local comboTimerLabel
local comboState
local comboTimeRemaining = 0
local comboTimerUpdatedAt = 0
local comboMaxTime = comboConfig.ResetSeconds
local comboDisplayProgress = 0
local comboLastCombo = 0
local comboCycleId
local comboTween
local comboTweenVersion = 0
local comboHiding = false
local hudVisible = true
local interfaceSuspended = false
local renderConnection
local fitFrame = 0
local lastFitFrame = -1
local weakspotTimerRings = {}
local weakspotTimerKey = ""

local function finiteNumber(value, fallback)
  local number = tonumber(value)
  if number == nil or number ~= number or math.abs(number) == math.huge then
    return fallback
  end
  return number
end

local function getRemaining(now)
  local currentTime = finiteNumber(now, os.clock())
  return math.max(0, comboTimeRemaining - (currentTime - comboTimerUpdatedAt))
end

local function setFitAttribute(name, value)
  if comboPanel:GetAttribute(name) ~= value then
    comboPanel:SetAttribute(name, value)
  end
end

local function getSafeArea()
  local camera = workspace.CurrentCamera
  local viewport = camera and camera.ViewportSize or comboGui.AbsoluteSize
  local ok, area = pcall(function()
    return GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets)
  end)
  if ok and area and area.Width > 0 and area.Height > 0 then
    return area, "DeviceSafeInsets"
  end
  local topLeft, bottomRight = GuiService:GetGuiInset()
  local width = math.max(1, viewport.X - topLeft.X - bottomRight.X)
  local height = math.max(1, viewport.Y - topLeft.Y - bottomRight.Y)
  return Rect.new(0, 0, width, height), "CoreUISafeInsetsFallback"
end

local function fitComboBarToViewport()
  if not comboPanel or not comboGui or fitFrame == lastFitFrame then
    return
  end
  lastFitFrame = fitFrame
  local area, source = getSafeArea()
  local targetWidth = ComboMath.getComboBarWidth(area.Width, 0.46, 340, 640)
  if comboPanel.Size.X.Scale ~= 0 or math.abs(comboPanel.Size.X.Offset - targetWidth) > 0.01 then
    comboPanel.Size = UDim2.new(0, targetWidth, comboPanel.Size.Y.Scale, comboPanel.Size.Y.Offset)
  end
  local targetCenterX = (area.Min.X + area.Max.X) / 2
  local targetBottomY = area.Max.Y - 28
  local actualPosition = comboPanel.AbsolutePosition
  local actualSize = comboPanel.AbsoluteSize
  local actualCenterX = actualPosition.X + actualSize.X / 2
  local actualBottomY = actualPosition.Y + actualSize.Y
  local deltaX = 0
  local deltaY = 0
  if comboPanel.Visible and actualSize.X > 0 and actualSize.Y > 0 then
    deltaX, deltaY = ComboMath.getAbsoluteFitDelta(
      actualPosition.X,
      actualPosition.Y,
      actualSize.X,
      actualSize.Y,
      targetCenterX,
      targetBottomY,
      0.5
    )
    if deltaX ~= 0 or deltaY ~= 0 then
      local current = comboPanel.Position
      comboPanel.Position =
        UDim2.new(current.X.Scale, current.X.Offset + deltaX, current.Y.Scale, current.Y.Offset + deltaY)
    end
  else
    local height = if actualSize.Y > 0 then actualSize.Y else 92
    local offset = ComboMath.getViewportBottomOffset(height, 28)
    local position = UDim2.new(0.5, 0, 1, -offset)
    if comboPanel.Position ~= position then
      comboPanel.Position = position
    end
  end
  setFitAttribute("FitState", if comboPanel.Visible then "AbsoluteBounds" else "Fallback")
  setFitAttribute("FitSource", source)
  setFitAttribute("FitAreaWidth", area.Width)
  setFitAttribute("FitAreaHeight", area.Height)
  setFitAttribute("FitTargetCenterX", targetCenterX)
  setFitAttribute("FitTargetBottomY", targetBottomY)
  setFitAttribute("FitActualCenterX", actualCenterX)
  setFitAttribute("FitActualBottomY", actualBottomY)
  setFitAttribute("FitDeltaX", deltaX)
  setFitAttribute("FitDeltaY", deltaY)
  setFitAttribute("FitPositionX", comboPanel.Position.X.Offset)
  setFitAttribute("FitPositionY", comboPanel.Position.Y.Offset)
  setFitAttribute("FitCameraMode", tostring(Players.LocalPlayer.CameraMode))
end

local function cancelComboTween()
  comboTweenVersion += 1
  if comboTween then
    comboTween:Cancel()
    comboTween = nil
  end
end

local function tweenScale(target, duration, style, direction, onComplete)
  if not comboScale then
    return
  end
  cancelComboTween()
  local version = comboTweenVersion
  local tween = TweenService:Create(comboScale, TweenInfo.new(duration, style, direction), { Scale = target })
  comboTween = tween
  tween.Completed:Connect(function()
    if version ~= comboTweenVersion then
      return
    end
    if comboTween == tween then
      comboTween = nil
    end
    if onComplete then
      onComplete()
    end
  end)
  tween:Play()
end

local function playComboHitPop()
  if not comboPanel or not comboPanel.Visible or comboHiding then
    return
  end
  tweenScale(1.08, 0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, function()
    tweenScale(1, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
  end)
end

local function updateVisibility(remaining)
  if not comboPanel or not comboState then
    return
  end
  local timeLeft = remaining or getRemaining(os.clock())
  local shouldShow = ComboMath.shouldShowHud(
    comboState.combo,
    timeLeft,
    comboState.seated,
    comboState.active,
    interfaceSuspended,
    hudVisible
  )
  if shouldShow then
    local wasHiding = comboHiding
    if wasHiding then
      comboHiding = false
      cancelComboTween()
    end
    if not comboPanel.Visible or wasHiding then
      comboPanel.Visible = true
      if not wasHiding then
        comboScale.Scale = 0.85
      end
      tweenScale(1, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    end
    return
  end
  if comboHiding or not comboPanel.Visible then
    return
  end
  comboHiding = true
  tweenScale(0.85, 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In, function()
    comboPanel.Visible = false
    comboHiding = false
    comboScale.Scale = 1
  end)
end

local function updateWeakspotTimerFraction(remaining)
  local fraction = ComboMath.getRemainingFraction(remaining, comboConfig, comboMaxTime)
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

local function updateLowTimeWarning(remaining, now)
  if not timerTrackStroke then
    return
  end
  local fraction = ComboMath.getRemainingFraction(remaining, comboConfig, comboMaxTime)
  if remaining > 0 and fraction < 0.25 and comboPanel and comboPanel.Visible then
    local wave = (math.sin(now * 12) + 1) / 2
    timerTrackStroke.Color = Color3.fromRGB(201, 146, 42):Lerp(Color3.fromRGB(255, 94, 94), wave)
    timerTrackStroke.Transparency = 0.1 + wave * 0.25
  else
    timerTrackStroke.Color = Color3.fromRGB(201, 146, 42)
    timerTrackStroke.Transparency = 0
  end
end

function ComboHudClient.updateTimer(now, deltaTime)
  if not comboPanel or not comboState then
    return
  end
  fitComboBarToViewport()
  local currentTime = finiteNumber(now, os.clock())
  local remaining = getRemaining(currentTime)
  local target = ComboMath.getRemainingFraction(remaining, comboConfig, comboMaxTime)
  comboDisplayProgress = ComboMath.smoothFraction(comboDisplayProgress, target, finiteNumber(deltaTime, 0), comboConfig)
  comboTimerFill.Size = UDim2.fromScale(comboDisplayProgress, 1)
  comboTimerLabel.Text = string.format("COMBO TIMER  •  %.1fs", remaining)
  updateLowTimeWarning(remaining, currentTime)
  updateWeakspotTimerFraction(remaining)
  updateVisibility(remaining)
end

local function createCorner(parent, radius)
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(radius, 0)
  corner.Parent = parent
  return corner
end

local function createStroke(parent, name, thickness, color, transparency)
  local stroke = Instance.new("UIStroke")
  stroke.Name = name
  stroke.Thickness = thickness
  stroke.Color = color
  stroke.Transparency = transparency or 0
  stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
  stroke.Parent = parent
  return stroke
end

local function createSparkles(parent)
  local sparkles = Instance.new("Folder")
  sparkles.Name = "Sparkles"
  sparkles.Parent = parent
  local positions = {
    UDim2.new(0, -6, 0, -4),
    UDim2.new(1, 6, 0, 2),
    UDim2.new(0, -4, 1, 6),
    UDim2.new(1, 4, 1, -2),
  }
  local sizes = { 18, 14, 14, 18 }
  for index = 1, 4 do
    local sparkle = Instance.new("ImageLabel")
    sparkle.Name = "Sparkle_" .. index
    sparkle.AnchorPoint = Vector2.new(0.5, 0.5)
    sparkle.Position = positions[index]
    sparkle.Size = UDim2.new(0, sizes[index], 0, sizes[index])
    sparkle.BackgroundTransparency = 1
    sparkle.Image = ""
    sparkle.ImageTransparency = 0.15
    sparkle.ImageColor3 = Color3.fromRGB(255, 243, 176)
    sparkle.ZIndex = 4
    sparkle.Parent = sparkles
    local glyph = Instance.new("TextLabel")
    glyph.Name = "SparkleGlyph"
    glyph.Size = UDim2.fromScale(1, 1)
    glyph.BackgroundTransparency = 1
    glyph.Font = Enum.Font.GothamBlack
    glyph.Text = "✦"
    glyph.TextColor3 = Color3.fromRGB(255, 243, 176)
    glyph.TextScaled = true
    glyph.TextStrokeColor3 = Color3.fromRGB(27, 11, 46)
    glyph.TextStrokeTransparency = 0.25
    glyph.ZIndex = 5
    glyph.Parent = sparkle
  end
end

local function createInterface()
  local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
  comboGui = Instance.new("ScreenGui")
  comboGui.Name = "ComboHudGui"
  comboGui.ResetOnSpawn = false
  comboGui.IgnoreGuiInset = true
  comboGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
  comboGui.DisplayOrder = 31
  comboGui.Parent = playerGui

  comboPanel = Instance.new("Frame")
  comboPanel.Name = "ComboBar"
  comboPanel.AnchorPoint = Vector2.new(0.5, 0)
  comboPanel.Position = UDim2.new(0.5, 0, 1, -120)
  comboPanel.Size = UDim2.new(0.46, 0, 0, 92)
  comboPanel.BackgroundColor3 = Color3.fromRGB(42, 26, 66)
  comboPanel.BackgroundTransparency = 0
  comboPanel.BorderSizePixel = 0
  comboPanel.Visible = false
  comboPanel.ZIndex = 1
  comboPanel.Parent = comboGui
  createCorner(comboPanel, 16)

  local sizeConstraint = Instance.new("UISizeConstraint")
  sizeConstraint.MinSize = Vector2.new(340, 78)
  sizeConstraint.MaxSize = Vector2.new(640, 104)
  sizeConstraint.Parent = comboPanel

  comboScale = Instance.new("UIScale")
  comboScale.Scale = 1
  comboScale.Parent = comboPanel

  local backgroundGradient = Instance.new("UIGradient")
  backgroundGradient.Name = "BgGradient"
  backgroundGradient.Rotation = 90
  backgroundGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(59, 41, 84)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(34, 20, 54)),
  })
  backgroundGradient.Parent = comboPanel

  local outerStroke = createStroke(comboPanel, "OuterGold", 3, Color3.fromRGB(247, 201, 72), 0)
  local outerGradient = Instance.new("UIGradient")
  outerGradient.Name = "OuterGoldGradient"
  outerGradient.Rotation = 90
  outerGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 225, 75)),
    ColorSequenceKeypoint.new(0.55, Color3.fromRGB(247, 201, 72)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 145, 20)),
  })
  outerGradient.Parent = outerStroke

  local innerBevel = Instance.new("Frame")
  innerBevel.Name = "InnerBevel"
  innerBevel.Size = UDim2.new(1, -6, 1, -6)
  innerBevel.Position = UDim2.fromScale(0.5, 0.5)
  innerBevel.AnchorPoint = Vector2.new(0.5, 0.5)
  innerBevel.BackgroundTransparency = 1
  innerBevel.ZIndex = 2
  innerBevel.Parent = comboPanel
  createCorner(innerBevel, 13)
  local innerHighlight = createStroke(innerBevel, "InnerHighlight", 1.5, Color3.fromRGB(255, 242, 178), 0.35)
  innerHighlight.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

  local padding = Instance.new("UIPadding")
  padding.PaddingTop = UDim.new(0, 8)
  padding.PaddingBottom = UDim.new(0, 8)
  padding.PaddingLeft = UDim.new(0, 14)
  padding.PaddingRight = UDim.new(0, 14)
  padding.Parent = innerBevel

  local layout = Instance.new("UIListLayout")
  layout.FillDirection = Enum.FillDirection.Vertical
  layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
  layout.VerticalAlignment = Enum.VerticalAlignment.Center
  layout.Padding = UDim.new(0, 6)
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Parent = innerBevel

  statsLabel = Instance.new("TextLabel")
  statsLabel.Name = "StatsLabel"
  statsLabel.Size = UDim2.new(1, 0, 0, 34)
  statsLabel.BackgroundTransparency = 1
  statsLabel.Font = Enum.Font.GothamBlack
  pcall(function()
    statsLabel.Font = Enum.Font.FredokaOne
  end)
  statsLabel.Text = ComboMath.formatComboRichText(0, 1, 1)
  statsLabel.TextColor3 = Color3.fromRGB(255, 216, 77)
  statsLabel.TextScaled = true
  statsLabel.TextWrapped = false
  statsLabel.TextXAlignment = Enum.TextXAlignment.Center
  statsLabel.TextYAlignment = Enum.TextYAlignment.Center
  statsLabel.TextStrokeTransparency = 1
  statsLabel.RichText = true
  statsLabel.ZIndex = 3
  statsLabel.LayoutOrder = 1
  statsLabel.Parent = innerBevel
  local statsStroke = createStroke(statsLabel, "TextOutline", 3, Color3.fromRGB(27, 11, 46), 0)
  statsStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
  local statsTextConstraint = Instance.new("UITextSizeConstraint")
  statsTextConstraint.MinTextSize = 16
  statsTextConstraint.MaxTextSize = 30
  statsTextConstraint.Parent = statsLabel

  local timerHolder = Instance.new("Frame")
  timerHolder.Name = "TimerHolder"
  timerHolder.Size = UDim2.new(0.92, 0, 0, 26)
  timerHolder.BackgroundTransparency = 1
  timerHolder.ZIndex = 3
  timerHolder.LayoutOrder = 2
  timerHolder.Parent = innerBevel

  local timerTrack = Instance.new("Frame")
  timerTrack.Name = "TimerTrack"
  timerTrack.Size = UDim2.new(1, 0, 0, 18)
  timerTrack.Position = UDim2.new(0.5, 0, 0, 0)
  timerTrack.AnchorPoint = Vector2.new(0.5, 0)
  timerTrack.BackgroundColor3 = Color3.fromRGB(29, 17, 48)
  timerTrack.BorderSizePixel = 0
  timerTrack.ZIndex = 3
  timerTrack.Parent = timerHolder
  createCorner(timerTrack, 1)
  timerTrackStroke = createStroke(timerTrack, "TimerTrackStroke", 2, Color3.fromRGB(201, 146, 42), 0)

  local clipFrame = Instance.new("Frame")
  clipFrame.Name = "ClipFrame"
  clipFrame.Size = UDim2.fromScale(1, 1)
  clipFrame.BackgroundTransparency = 1
  clipFrame.ClipsDescendants = true
  clipFrame.ZIndex = 4
  clipFrame.Parent = timerTrack
  createCorner(clipFrame, 1)

  comboTimerFill = Instance.new("Frame")
  comboTimerFill.Name = "TimerFill"
  comboTimerFill.Size = UDim2.fromScale(1, 1)
  comboTimerFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
  comboTimerFill.BorderSizePixel = 0
  comboTimerFill.ZIndex = 4
  comboTimerFill.Parent = clipFrame
  createCorner(comboTimerFill, 1)
  local fillGradient = Instance.new("UIGradient")
  fillGradient.Name = "FillGradient"
  fillGradient.Rotation = 0
  fillGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(124, 77, 255)),
    ColorSequenceKeypoint.new(0.55, Color3.fromRGB(245, 158, 11)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(253, 224, 71)),
  })
  fillGradient.Parent = comboTimerFill

  local ticksOverlay = Instance.new("Frame")
  ticksOverlay.Name = "TicksOverlay"
  ticksOverlay.Size = UDim2.fromScale(1, 1)
  ticksOverlay.BackgroundTransparency = 1
  ticksOverlay.ZIndex = 4
  ticksOverlay.Parent = timerTrack
  for index = 1, 7 do
    local tick = Instance.new("Frame")
    tick.Name = "TimerTick_" .. index
    tick.AnchorPoint = Vector2.new(0.5, 0.5)
    tick.Position = UDim2.new(index / 8, 0, 0.5, 0)
    tick.Size = UDim2.new(0, 2, 1, 0)
    tick.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    tick.BackgroundTransparency = 0.72
    tick.BorderSizePixel = 0
    tick.ZIndex = 4
    tick.Parent = ticksOverlay
  end

  comboTimerLabel = Instance.new("TextLabel")
  comboTimerLabel.Name = "TimerLabel"
  comboTimerLabel.Size = UDim2.new(1, 0, 0, 14)
  comboTimerLabel.Position = UDim2.new(0.5, 0, 1, 0)
  comboTimerLabel.AnchorPoint = Vector2.new(0.5, 0)
  comboTimerLabel.BackgroundTransparency = 1
  comboTimerLabel.Font = Enum.Font.GothamBlack
  comboTimerLabel.Text = "COMBO TIMER"
  comboTimerLabel.TextColor3 = Color3.fromRGB(255, 247, 214)
  comboTimerLabel.TextScaled = true
  comboTimerLabel.TextXAlignment = Enum.TextXAlignment.Center
  comboTimerLabel.TextYAlignment = Enum.TextYAlignment.Center
  comboTimerLabel.TextStrokeTransparency = 1
  comboTimerLabel.ZIndex = 5
  comboTimerLabel.Parent = timerHolder
  local timerLabelStroke = createStroke(comboTimerLabel, "TextOutline", 2, Color3.fromRGB(27, 11, 46), 0)
  timerLabelStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
  local timerTextConstraint = Instance.new("UITextSizeConstraint")
  timerTextConstraint.MinTextSize = 9
  timerTextConstraint.MaxTextSize = 13
  timerTextConstraint.Parent = comboTimerLabel

  createSparkles(comboPanel)
  fitComboBarToViewport()
  comboGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitComboBarToViewport)
  comboPanel:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitComboBarToViewport)
  GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fitComboBarToViewport)
  local camera = workspace.CurrentCamera
  if camera then
    camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitComboBarToViewport)
  end
end

function ComboHudClient.init()
  if comboGui and comboGui.Parent then
    return
  end
  createInterface()
  if not renderConnection then
    renderConnection = RunService.RenderStepped:Connect(function(deltaTime)
      fitFrame += 1
      ComboHudClient.updateTimer(os.clock(), deltaTime)
    end)
  end
end

function ComboHudClient.renderState(state, maxTime)
  if type(state) ~= "table" then
    return
  end
  ComboHudClient.init()
  local wasVisible = comboPanel.Visible and not comboHiding
  local previousCombo = comboLastCombo
  local cycleId = tonumber(state.cycleId) or 0
  local cycleChanged = comboCycleId ~= cycleId
  local currentCombo = ComboMath.normalizeCombo(state.combo)
  comboState = state
  comboCycleId = cycleId
  comboLastCombo = currentCombo
  comboMaxTime = math.max(0.001, finiteNumber(maxTime, comboConfig.ResetSeconds))
  comboTimeRemaining = math.max(0, finiteNumber(state.comboTimeRemaining, 0))
  comboTimerUpdatedAt = os.clock()
  local target = ComboMath.getRemainingFraction(comboTimeRemaining, comboConfig, comboMaxTime)
  if cycleChanged or not wasVisible then
    comboDisplayProgress = target
  end
  statsLabel.Text = ComboMath.formatComboRichText(
    currentCombo,
    finiteNumber(state.comboDamageMultiplier, 1),
    finiteNumber(state.comboSpinMultiplier, 1)
  )
  updateWeakspotTimerRings(state)
  ComboHudClient.updateTimer(comboTimerUpdatedAt, 0)
  if not cycleChanged and currentCombo > previousCombo then
    playComboHitPop()
  end
end

function ComboHudClient.setHudVisible(visible)
  hudVisible = visible ~= false
  updateVisibility()
end

function ComboHudClient.setInterfaceProtectionSuspended(suspended)
  interfaceSuspended = suspended == true
  updateVisibility()
end

function ComboHudClient.updateCombo(combo, dmgMult, spinMult, timeLeft, maxTime)
  ComboHudClient.init()
  local state = table.clone(comboState or {})
  if comboState == nil then
    state.cycleId = 0
    state.seated = true
    state.active = true
  end
  state.combo = ComboMath.normalizeCombo(combo)
  state.comboDamageMultiplier = finiteNumber(dmgMult, 1)
  state.comboSpinMultiplier = finiteNumber(spinMult, 1)
  state.comboTimeRemaining = math.max(0, finiteNumber(timeLeft, 0))
  ComboHudClient.renderState(state, maxTime)
end

return ComboHudClient

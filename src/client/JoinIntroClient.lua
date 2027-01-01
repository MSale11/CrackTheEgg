local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JoinIntroConfig = require(Shared.JoinIntroConfig)
local JoinIntroMath = require(Shared.JoinIntroMath)
local MenuInputClient = require(script.Parent.MenuInputClient)
local JuiceClient = require(script.Parent.JuiceClient)

local JoinIntroClient = {}
local player = Players.LocalPlayer
local renderName = "ColossusHatchJoinIntro"
local initialized = false
local waiting = false
local active = false
local cancelled = false
local completed = false
local startedAt = nil
local intro = nil
local renderBound = false
local characterPresent = false

local function isSeated()
  local character = player.Character
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  return humanoid ~= nil and humanoid.SeatPart ~= nil
end

local function unbindRender()
  if not renderBound then
    return
  end
  renderBound = false
  RunService:UnbindFromRenderStep(renderName)
end

local function finish(reason)
  if completed then
    return
  end
  completed = true
  waiting = false
  active = false
  startedAt = nil
  intro = nil
  unbindRender()
  print("[ColossusHatch] JoinIntro finished: " .. tostring(reason))
end

local function cancel(reason)
  if completed or cancelled then
    return
  end
  cancelled = true
  waiting = false
  active = false
  startedAt = nil
  intro = nil
  unbindRender()
  print("[ColossusHatch] JoinIntro cancelled: " .. tostring(reason))
end

local function shouldCancel()
  return JoinIntroMath.shouldCancel(MenuInputClient.isOpen(), isSeated(), JuiceClient.isEffectActive(), cancelled)
end

local function buildIntro(cannonPosition, bossPosition)
  local offset = bossPosition - cannonPosition
  if offset.Magnitude < 0.01 then
    return nil
  end
  local forward = offset.Unit
  local right = forward:Cross(Vector3.yAxis)
  right = if right.Magnitude > 0.01 then right.Unit else Vector3.xAxis
  return {
    CannonPosition = cannonPosition,
    BossPosition = bossPosition,
    Forward = forward,
    BasePosition = cannonPosition
      - forward * JoinIntroConfig.CameraDistance
      + right * JoinIntroConfig.CameraSide
      + Vector3.new(0, JoinIntroConfig.CameraHeight, 0),
  }
end

local function getIntroCFrame(elapsed)
  local alpha = JoinIntroMath.getPanAlpha(elapsed, JoinIntroConfig.Duration)
  local position = intro.BasePosition
    + intro.Forward * (JoinIntroConfig.DollyDistance * alpha)
    + Vector3.new(0, JoinIntroConfig.DollyHeight * alpha, 0)
  local target = intro.CannonPosition:Lerp(intro.BossPosition, alpha)
  return CFrame.lookAt(position, target)
end

local function renderIntro()
  if not active or not startedAt or not intro then
    return
  end
  if shouldCancel() then
    cancel("ProtectedState")
    return
  end
  local elapsed = os.clock() - startedAt
  if elapsed >= JoinIntroConfig.Duration then
    finish("Completed")
    return
  end
  local weight = JoinIntroMath.getBlendWeight(elapsed, JoinIntroConfig)
  if weight <= 0 then
    return
  end
  local camera = workspace.CurrentCamera
  if not camera then
    cancel("CameraUnavailable")
    return
  end
  camera.CFrame = camera.CFrame:Lerp(getIntroCFrame(elapsed), weight)
end

local function waitForAnchors()
  waiting = true
  local startedWaitingAt = os.clock()
  while os.clock() - startedWaitingAt < JoinIntroConfig.AnchorTimeout do
    if shouldCancel() then
      cancel("ProtectedState")
      return nil
    end
    local world = workspace:FindFirstChild("ColossusHatch-World")
    local station = world and world:FindFirstChild("CannonPad_" .. tostring(player.UserId), true)
    local pivot = station and station:FindFirstChild("Cannon_Pivot", true)
    local boss = world and world:FindFirstChild("EggBoss", true)
    local bossAnchor = boss and boss:FindFirstChild("Boss_CorePetAnchor", true)
    if pivot and bossAnchor and player.Character then
      waiting = false
      return buildIntro(pivot.Position, bossAnchor.Position)
    end
    task.wait(JoinIntroConfig.AnchorPollInterval)
  end
  waiting = false
  return nil
end

local function startIntro()
  local anchors = waitForAnchors()
  if not anchors then
    if not cancelled and not completed then
      finish("AnchorsUnavailable")
    end
    return
  end
  if cancelled or completed then
    return
  end
  intro = anchors
  startedAt = os.clock()
  active = true
  RunService:BindToRenderStep(
    renderName,
    Enum.RenderPriority.Camera.Value + JoinIntroConfig.RenderPriorityOffset,
    renderIntro
  )
  renderBound = true
  print("[ColossusHatch] JoinIntro started")
end

local function isLookInput(input)
  if input.UserInputType == Enum.UserInputType.MouseMovement then
    return JoinIntroMath.exceedsLookThreshold(input.Delta.Magnitude, JoinIntroConfig.MouseCancelDelta)
  end
  if input.KeyCode == Enum.KeyCode.Thumbstick1 or input.KeyCode == Enum.KeyCode.Thumbstick2 then
    return JoinIntroMath.exceedsLookThreshold(input.Position.Magnitude, JoinIntroConfig.ThumbstickCancelDeadzone)
  end
  return false
end

function JoinIntroClient.isActive()
  return waiting or active
end

function JoinIntroClient.init()
  if initialized then
    return
  end
  initialized = true
  characterPresent = player.Character ~= nil
  UserInputService.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseMovement then
      cancel("Input")
    end
  end)
  UserInputService.InputChanged:Connect(function(input)
    if isLookInput(input) then
      cancel("LookInput")
    end
  end)
  player.CharacterAdded:Connect(function()
    if not characterPresent then
      -- The first spawn after client init is not a respawn and must not suppress the intro.
      characterPresent = true
      return
    end
    cancel("CharacterChanged")
  end)
  task.spawn(startIntro)
end

return JoinIntroClient

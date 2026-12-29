local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JuiceConfig = require(Shared.JuiceConfig)
local JuiceMath = require(Shared.JuiceMath)
local Remotes = require(Shared.Remotes)
local MenuInputClient = require(script.Parent.MenuInputClient)

local JuiceClient = {}
local initialized = false
local shakeStartedAt = nil
local zoomStartedAt = nil
local zoomTarget = nil

local function clearEffects()
  shakeStartedAt = nil
  zoomStartedAt = nil
  zoomTarget = nil
end

local function onLayerBroken()
  if MenuInputClient.isOpen() then
    return
  end
  shakeStartedAt = os.clock()
end

local function onHatchResult(reward)
  if MenuInputClient.isOpen() or type(reward) ~= "table" or not reward.revealPosition then
    return
  end
  zoomStartedAt = os.clock()
  zoomTarget = reward.revealPosition
end

local function renderStepped()
  if not shakeStartedAt and not zoomStartedAt then
    return
  end
  local menuOpen = MenuInputClient.isOpen()
  if menuOpen then
    clearEffects()
    return
  end
  local camera = workspace.CurrentCamera
  if not camera then
    clearEffects()
    return
  end
  local now = os.clock()
  if shakeStartedAt then
    if JuiceMath.isEffectActive(menuOpen, now, shakeStartedAt + JuiceConfig.ShakeDuration) then
      local offset = JuiceMath.getShakeOffset(now - shakeStartedAt, JuiceConfig)
      if offset then
        camera.CFrame = camera.CFrame
          * CFrame.new(offset.X, offset.Y, offset.Z)
          * CFrame.Angles(offset.Pitch, offset.Yaw, offset.Roll)
      end
    else
      shakeStartedAt = nil
    end
  end
  if zoomStartedAt and zoomTarget then
    if JuiceMath.isEffectActive(menuOpen, now, zoomStartedAt + JuiceConfig.HatchZoomDuration) then
      local weight =
        JuiceMath.getZoomWeight(now - zoomStartedAt, JuiceConfig.HatchZoomDuration, JuiceConfig.HatchZoomMaxWeight)
      if weight > 0 and (camera.CFrame.Position - zoomTarget).Magnitude > 0.01 then
        local targetCFrame = CFrame.lookAt(camera.CFrame.Position, zoomTarget)
        camera.CFrame = camera.CFrame:Lerp(targetCFrame, weight)
      end
    else
      zoomStartedAt = nil
      zoomTarget = nil
    end
  end
end

function JuiceClient.isEffectActive()
  return shakeStartedAt ~= nil or zoomStartedAt ~= nil
end

function JuiceClient.init()
  if initialized then
    return
  end
  Remotes.waitFor("LayerBroken").OnClientEvent:Connect(onLayerBroken)
  Remotes.waitFor("HatchResult").OnClientEvent:Connect(onHatchResult)
  RunService.RenderStepped:Connect(renderStepped)
  initialized = true
  print("[ColossusHatch] JuiceClient initialized")
end

return JuiceClient

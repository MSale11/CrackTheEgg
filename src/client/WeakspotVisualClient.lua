local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local WeakspotVisualMath = require(Shared.WeakspotVisualMath)
local Remotes = require(Shared.Remotes)

local WeakspotVisualClient = {}
local initialized = false
local visuals = {}
local latestTimes = {}
local latestLayer = 0
local latestActive = false
local timesUpdatedAt = 0

local function register(instance)
  if not instance:IsA("SurfaceGui") or visuals[instance] then
    return
  end
  local weakspot = instance.Name == "WeakspotGui"
  local armor = instance.Name == "ArmorGui"
  if not weakspot and not armor then
    return
  end
  local visual = instance.Parent
  if not visual or not visual:IsA("BasePart") then
    return
  end
  local root = instance:FindFirstChild("Root", true)
  local pulseName = if armor then "ArmorPulseScale" else "WeakspotPulseScale"
  local indexAttribute = if armor then "ArmorIndex" else "WeakspotIndex"
  local layerAttribute = if armor then "ArmorLayerIndex" else "WeakspotLayerIndex"
  local ring = nil
  local scale = nil
  if weakspot then
    ring = root and root:FindFirstChild("WeakspotLifetimeRing", true) or nil
    scale = ring and ring:FindFirstChild("WeakspotLifetimeScale", true) or nil
  end
  visuals[instance] = {
    Visual = visual,
    Pulse = root and root:FindFirstChild(pulseName, true) or nil,
    Ring = ring,
    Scale = scale,
    Index = tonumber(visual:GetAttribute(indexAttribute)) or 0,
    Layer = tonumber(visual:GetAttribute(layerAttribute)) or 0,
    Armor = armor,
  }
  instance.Destroying:Connect(function()
    visuals[instance] = nil
  end)
end

local function scan(root)
  if not root then
    return
  end
  for _, descendant in ipairs(root:GetDescendants()) do
    register(descendant)
  end
end

local function onStateChanged(state)
  if type(state) ~= "table" then
    return
  end
  latestTimes = state.weakspotTimesRemaining or {}
  latestLayer = tonumber(state.layer) or 0
  latestActive = state.active == true
  timesUpdatedAt = os.clock()
end

local function render(now)
  local elapsed = math.max(0, now - timesUpdatedAt)
  for gui, entry in pairs(visuals) do
    local active = gui.Enabled and latestActive and entry.Layer == latestLayer
    if entry.Pulse then
      local amplitude = if entry.Armor
        then GameConfig.Boss.ArmorPulseAmplitude
        else GameConfig.Boss.WeakspotPulseAmplitude
      local speed = if entry.Armor then GameConfig.Boss.ArmorPulseSpeed else GameConfig.Boss.WeakspotPulseSpeed
      entry.Pulse.Scale = if active then WeakspotVisualMath.getPulseScale(now, entry.Index, amplitude, speed) else 1
    end
    if entry.Ring and entry.Scale then
      local remaining = math.max(0, (tonumber(latestTimes[entry.Index]) or 0) - elapsed)
      entry.Ring.Visible = active and remaining > 0
      entry.Scale.Scale =
        math.max(0.001, WeakspotVisualMath.getLifetimeFraction(remaining, GameConfig.Boss.WeakspotLifetime))
    end
  end
end

function WeakspotVisualClient.init()
  if initialized then
    return
  end
  initialized = true
  scan(workspace:FindFirstChild("ColossusHatch-World") or workspace)
  workspace.DescendantAdded:Connect(register)
  Remotes.waitFor("StateChanged").OnClientEvent:Connect(onStateChanged)
  RunService.RenderStepped:Connect(function()
    render(os.clock())
  end)
end

return WeakspotVisualClient

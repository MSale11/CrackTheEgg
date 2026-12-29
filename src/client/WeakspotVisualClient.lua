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
  if not instance:IsA("SurfaceGui") or instance.Name ~= "WeakspotGui" or visuals[instance] then
    return
  end
  local visual = instance.Parent
  if not visual or not visual:IsA("BasePart") then
    return
  end
  local root = instance:FindFirstChild("Root", true)
  local ring = root and root:FindFirstChild("WeakspotLifetimeRing", true) or nil
  visuals[instance] = {
    Visual = visual,
    Pulse = root and root:FindFirstChild("WeakspotPulseScale", true) or nil,
    Ring = ring,
    Scale = ring and ring:FindFirstChild("WeakspotLifetimeScale", true) or nil,
    Index = tonumber(visual:GetAttribute("WeakspotIndex")) or 0,
    Layer = tonumber(visual:GetAttribute("WeakspotLayerIndex")) or 0,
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
      entry.Pulse.Scale = if active
        then WeakspotVisualMath.getPulseScale(
          now,
          entry.Index,
          GameConfig.Boss.WeakspotPulseAmplitude,
          GameConfig.Boss.WeakspotPulseSpeed
        )
        else 1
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

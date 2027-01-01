local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JuiceConfig = require(Shared.JuiceConfig)
local EffectPoolService = require(script.Parent.EffectPoolService)
local TeamService = require(script.Parent.TeamService)

local AudioService = {}

local function createAnchor(kind)
  local anchor = Instance.new("Part")
  anchor.Name = "GameplayAudioAnchor_" .. kind
  anchor.Size = Vector3.one
  anchor.Transparency = 1
  anchor.Anchored = true
  anchor.CanCollide = false
  anchor.CanQuery = false
  anchor.CanTouch = false
  local sound = Instance.new("Sound")
  sound.Name = "GameplayAudio_" .. kind
  sound.Looped = false
  sound.Parent = anchor
  return anchor
end

local function connectEnded(entry, sound)
  if entry.AudioEndedConnected then
    return
  end
  entry.AudioEndedConnected = true
  sound.Ended:Connect(function()
    if entry.Active == true then
      EffectPoolService.release(entry, entry.Generation)
    end
  end)
end

function AudioService.play(kind, position)
  local config = JuiceConfig.Audio[kind]
  if not config or typeof(position) ~= "Vector3" then
    return false
  end
  local entry = EffectPoolService.acquire("GameplayAudio_" .. kind, config.MaxActive, function()
    return createAnchor(kind)
  end)
  if not entry then
    return false
  end
  local anchor = entry.Instance
  local sound = anchor:FindFirstChild("GameplayAudio_" .. kind)
  connectEnded(entry, sound)
  anchor.CFrame = CFrame.new(position)
  sound.SoundId = config.SoundId
  sound.Volume = config.Volume
  sound.RollOffMaxDistance = JuiceConfig.Audio.MaxDistance
  sound.TimePosition = 0
  anchor.Parent = TeamService.getWorld()
  sound:Play()
  return true
end

return AudioService

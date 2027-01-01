local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local MusicMath = require(Shared.MusicMath)

local MusicClient = {}
local sounds = {}
local currentIndex = nil
local initialized = false

local function playTrack(index)
  local sound = sounds[index]
  if not sound then
    return
  end
  currentIndex = index
  for otherIndex, otherSound in ipairs(sounds) do
    if otherIndex ~= index then
      otherSound:Stop()
    end
  end
  sound.TimePosition = 0
  sound:Play()
end

local function createSound(track, index)
  local sound = Instance.new("Sound")
  sound.Name = "BackgroundMusic_" .. tostring(index)
  sound.SoundId = track.SoundId
  sound.Volume = GameConfig.Music.Volume
  sound.Looped = false
  sound.Parent = SoundService
  sound.Ended:Connect(function()
    if currentIndex ~= index then
      return
    end
    local nextIndex = MusicMath.getNextIndex(index, #sounds)
    if nextIndex then
      playTrack(nextIndex)
    end
  end)
  return sound
end

function MusicClient.init()
  if initialized or GameConfig.Music.Enabled ~= true then
    return
  end
  initialized = true
  for index, track in ipairs(GameConfig.Music.Tracks) do
    sounds[index] = createSound(track, index)
  end
  if #sounds > 0 then
    playTrack(1)
  end
end

return MusicClient

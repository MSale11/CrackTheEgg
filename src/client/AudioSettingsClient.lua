local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioSettingsMath = require(Shared.AudioSettingsMath)

local AudioSettingsClient = {}
local settings = AudioSettingsMath.createDefaultSettings()
local groups = {}
local registeredSounds = setmetatable({}, { __mode = "k" })
local initialized = false

local function applyGroupVolume(category)
  local group = groups[category]
  if group then
    group.Volume = AudioSettingsMath.getEffectiveVolume(settings, category)
  end
end

local function registerSound(instance)
  if not instance:IsA("Sound") or registeredSounds[instance] then
    return
  end
  local category = AudioSettingsMath.getCategory(instance.Name)
  local group = groups[category]
  if not group then
    return
  end
  instance.SoundGroup = group
  registeredSounds[instance] = true
end

local function connectRoot(root)
  for _, descendant in ipairs(root:GetDescendants()) do
    registerSound(descendant)
  end
  root.DescendantAdded:Connect(registerSound)
end

function AudioSettingsClient.getSettings()
  return AudioSettingsMath.normalizeSettings(settings)
end

function AudioSettingsClient.setVolume(category, volume)
  if not AudioSettingsMath.isCategory(category) then
    return AudioSettingsClient.getSettings()
  end
  settings = AudioSettingsMath.withVolume(settings, category, volume)
  applyGroupVolume(category)
  return AudioSettingsClient.getSettings()
end

function AudioSettingsClient.setEnabled(category, enabled)
  if not AudioSettingsMath.isCategory(category) then
    return AudioSettingsClient.getSettings()
  end
  settings = AudioSettingsMath.withEnabled(settings, category, enabled)
  applyGroupVolume(category)
  return AudioSettingsClient.getSettings()
end

function AudioSettingsClient.init()
  if initialized then
    return
  end
  initialized = true
  for _, category in ipairs({ "Music", "SFX" }) do
    local group = Instance.new("SoundGroup")
    group.Name = "ColossusHatch_" .. category
    group.Parent = SoundService
    groups[category] = group
    applyGroupVolume(category)
  end
  connectRoot(SoundService)
  connectRoot(workspace)
end

return AudioSettingsClient

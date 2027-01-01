local AudioSettingsMath = {}

local MUSIC_PREFIX = "BackgroundMusic_"
local DEFAULT_VOLUME = 1
local VOLUME_STEP = 0.05

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

function AudioSettingsMath.isCategory(category)
  return category == "Music" or category == "SFX"
end

function AudioSettingsMath.normalizeVolume(value, fallback)
  local fallbackVolume = finiteNumber(fallback)
  local safeFallback = DEFAULT_VOLUME
  if fallbackVolume ~= nil then
    safeFallback = math.clamp(fallbackVolume, 0, 1)
  end
  local volume = finiteNumber(value)
  if volume == nil then
    return safeFallback
  end
  return math.clamp(volume, 0, 1)
end

function AudioSettingsMath.normalizeEnabled(value, fallback)
  if type(value) == "boolean" then
    return value
  end
  if type(fallback) == "boolean" then
    return fallback
  end
  return true
end

function AudioSettingsMath.createDefaultSettings()
  return {
    Music = { Volume = DEFAULT_VOLUME, Enabled = true },
    SFX = { Volume = DEFAULT_VOLUME, Enabled = true },
  }
end

function AudioSettingsMath.normalizeSettings(raw)
  local defaults = AudioSettingsMath.createDefaultSettings()
  if type(raw) ~= "table" then
    return defaults
  end
  local normalized = {}
  for _, category in ipairs({ "Music", "SFX" }) do
    local source = if type(raw[category]) == "table" then raw[category] else {}
    local fallback = defaults[category]
    normalized[category] = {
      Volume = AudioSettingsMath.normalizeVolume(source.Volume, fallback.Volume),
      Enabled = AudioSettingsMath.normalizeEnabled(source.Enabled, fallback.Enabled),
    }
  end
  return normalized
end

function AudioSettingsMath.getEffectiveVolume(settings, category)
  if not AudioSettingsMath.isCategory(category) or type(settings) ~= "table" then
    return 0
  end
  local normalized = AudioSettingsMath.normalizeSettings(settings)
  local channel = normalized[category]
  if not channel.Enabled then
    return 0
  end
  return channel.Volume
end

function AudioSettingsMath.withVolume(settings, category, value)
  local normalized = AudioSettingsMath.normalizeSettings(settings)
  if not AudioSettingsMath.isCategory(category) then
    return normalized
  end
  normalized[category].Volume = AudioSettingsMath.normalizeVolume(value, normalized[category].Volume)
  return normalized
end

function AudioSettingsMath.withEnabled(settings, category, enabled)
  local normalized = AudioSettingsMath.normalizeSettings(settings)
  if not AudioSettingsMath.isCategory(category) then
    return normalized
  end
  normalized[category].Enabled = AudioSettingsMath.normalizeEnabled(enabled, normalized[category].Enabled)
  return normalized
end

function AudioSettingsMath.stepVolume(value, direction)
  local current = AudioSettingsMath.normalizeVolume(value)
  local step = finiteNumber(direction) or 0
  return AudioSettingsMath.normalizeVolume(current + step * VOLUME_STEP)
end

function AudioSettingsMath.getCategory(soundName)
  if type(soundName) == "string" and string.sub(soundName, 1, #MUSIC_PREFIX) == MUSIC_PREFIX then
    return "Music"
  end
  return "SFX"
end

return AudioSettingsMath

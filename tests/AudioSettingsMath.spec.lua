local AudioSettingsMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertNear(actual, expected)
	if math.abs(actual - expected) > 0.0001 then
		error("Expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function AudioSettingsMathSpec.run(AudioSettingsMath)
	local tests = {}

	function tests.defaultsPreserveExistingMixAtFullVolume()
		local settings = AudioSettingsMath.createDefaultSettings()
		assertNear(settings.Music.Volume, 1)
		assertNear(settings.SFX.Volume, 1)
		assertEqual(settings.Music.Enabled, true)
		assertEqual(settings.SFX.Enabled, true)
		assertNear(AudioSettingsMath.getEffectiveVolume(settings, "Music"), 1)
		assertNear(AudioSettingsMath.getEffectiveVolume(settings, "SFX"), 1)
	end

	function tests.volumesClampAndStepInFivePercentIncrements()
		assertNear(AudioSettingsMath.normalizeVolume(-0.5), 0)
		assertNear(AudioSettingsMath.normalizeVolume(1.5), 1)
		assertNear(AudioSettingsMath.stepVolume(0.5, 1), 0.55)
		assertNear(AudioSettingsMath.stepVolume(0.5, -1), 0.45)
		assertNear(AudioSettingsMath.stepVolume(0.98, 1), 1)
		assertNear(AudioSettingsMath.stepVolume(0.02, -1), 0)
	end

	function tests.invalidVolumesUseSafeFallbacks()
		assertNear(AudioSettingsMath.normalizeVolume(nil), 1)
		assertNear(AudioSettingsMath.normalizeVolume("invalid", 0.4), 0.4)
		assertNear(AudioSettingsMath.normalizeVolume(0 / 0, 0.25), 0.25)
		assertNear(AudioSettingsMath.normalizeVolume(math.huge, 0.75), 0.75)
		assertNear(AudioSettingsMath.normalizeVolume("0.65"), 0.65)
	end

	function tests.channelsAreIndependentAndTogglePreservesSliderValue()
		local initial = AudioSettingsMath.createDefaultSettings()
		local changed = AudioSettingsMath.withVolume(initial, "Music", 0.35)
		changed = AudioSettingsMath.withVolume(changed, "SFX", 0.8)
		changed = AudioSettingsMath.withEnabled(changed, "Music", false)
		assertNear(initial.Music.Volume, 1)
		assertNear(changed.Music.Volume, 0.35)
		assertNear(changed.SFX.Volume, 0.8)
		assertNear(AudioSettingsMath.getEffectiveVolume(changed, "Music"), 0)
		assertNear(AudioSettingsMath.getEffectiveVolume(changed, "SFX"), 0.8)
		changed = AudioSettingsMath.withEnabled(changed, "Music", true)
		assertNear(AudioSettingsMath.getEffectiveVolume(changed, "Music"), 0.35)
	end

	function tests.soundNamesRouteMusicAndEffectsToSeparateGroups()
		assertEqual(AudioSettingsMath.getCategory("BackgroundMusic_1"), "Music")
		assertEqual(AudioSettingsMath.getCategory("BackgroundMusic_2"), "Music")
		assertEqual(AudioSettingsMath.getCategory("ComboRotation"), "SFX")
		assertEqual(AudioSettingsMath.getCategory("CannonShotSound"), "SFX")
		assertEqual(AudioSettingsMath.getCategory("BackgroundMusic"), "SFX")
		assertEqual(AudioSettingsMath.getCategory(nil), "SFX")
	end

	function tests.normalizationHandlesPartialAndInvalidSettings()
		local normalized = AudioSettingsMath.normalizeSettings({
			Music = { Volume = 2, Enabled = "no" },
			SFX = { Volume = -1 },
		})
		assertNear(normalized.Music.Volume, 1)
		assertEqual(normalized.Music.Enabled, true)
		assertNear(normalized.SFX.Volume, 0)
		assertEqual(normalized.SFX.Enabled, true)
		assertNear(AudioSettingsMath.getEffectiveVolume(nil, "Music"), 0)
		assertNear(AudioSettingsMath.getEffectiveVolume({}, "Unknown"), 0)
	end

	function tests.invalidCategoriesAndEnabledValuesDoNotCorruptState()
		local initial = AudioSettingsMath.withVolume(nil, "Music", 0.4)
		local unchanged = AudioSettingsMath.withVolume(initial, "Unknown", 0.9)
		assertNear(unchanged.Music.Volume, 0.4)
		assertNear(unchanged.SFX.Volume, 1)
		unchanged = AudioSettingsMath.withEnabled(unchanged, "SFX", "invalid")
		assertEqual(unchanged.SFX.Enabled, true)
		assertEqual(AudioSettingsMath.isCategory("Music"), true)
		assertEqual(AudioSettingsMath.isCategory("SFX"), true)
		assertEqual(AudioSettingsMath.isCategory("sfx"), false)
	end

	return tests
end

return AudioSettingsMathSpec

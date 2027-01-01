import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

REQUIRED = {
    "src/shared/AudioSettingsMath.lua": [
        'local MUSIC_PREFIX = "BackgroundMusic_"',
        "local DEFAULT_VOLUME = 1",
        "local VOLUME_STEP = 0.05",
        "function AudioSettingsMath.createDefaultSettings()",
        "function AudioSettingsMath.getEffectiveVolume(settings, category)",
        "function AudioSettingsMath.withVolume(settings, category, value)",
        "function AudioSettingsMath.withEnabled(settings, category, enabled)",
        "function AudioSettingsMath.getCategory(soundName)",
    ],
    "src/client/AudioSettingsClient.lua": [
        'Instance.new("SoundGroup")',
        'group.Name = "ColossusHatch_" .. category',
        "group.Volume = AudioSettingsMath.getEffectiveVolume(settings, category)",
        "instance.SoundGroup = group",
        "root.DescendantAdded:Connect(registerSound)",
        "connectRoot(SoundService)",
        "connectRoot(workspace)",
        "function AudioSettingsClient.setVolume(category, volume)",
        "function AudioSettingsClient.setEnabled(category, enabled)",
    ],
    "src/client/UIStyleClient.lua": [
        'or name == "VolumeTrack"',
        'or name == "VolumeKnob"',
    ],
    "src/client/GameHudClient.lua": [
        'knob.Name = "VolumeKnob"',
        'createAudioRow("Music", "Music Volume", 4)',
        'createAudioRow("SFX", "Sound Effects Volume", 5)',
        "AudioSettingsMath.stepVolume(channel.Volume, -1)",
        "AudioSettingsMath.stepVolume(channel.Volume, 1)",
        "scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y",
        "UserInputService.InputChanged:Connect(function(input)",
        "UserInputService.InputEnded:Connect(function(input)",
        "UIStyleClient.fitPanelToViewport(settingsPanel, 600, 620, 0.86, 0.86)",
    ],
    "tests/AudioSettingsMath.spec.lua": [
        "function tests.defaultsPreserveExistingMixAtFullVolume()",
        "function tests.channelsAreIndependentAndTogglePreservesSliderValue()",
        "function tests.soundNamesRouteMusicAndEffectsToSeparateGroups()",
    ],
    "scripts/standalone-tests.lua": [
        "AudioSettingsMathSpec.run(AudioSettingsMath)",
    ],
    "tests/init.server.lua": [
        "AudioSettingsMathSpec.run(AudioSettingsMath)",
    ],
}

FORBIDDEN = {
    "src/shared/AudioSettingsMath.lua": [
        "RemoteEvent",
        "RemoteFunction",
        "DataStoreService",
        "game:GetService",
    ],
    "src/client/AudioSettingsClient.lua": [
        "RemoteEvent",
        "RemoteFunction",
        "FireServer",
        "InvokeServer",
        "DataStoreService",
        ":Stop()",
        ":Pause()",
    ],
}


def read(relative: str) -> str:
    return (ROOT / relative).read_text(encoding="utf-8")


def check_source() -> list[str]:
    errors = []
    for relative, snippets in REQUIRED.items():
        path = ROOT / relative
        if not path.is_file():
            errors.append(f"missing file: {relative}")
            continue
        text = path.read_text(encoding="utf-8")
        errors.extend(f"{relative}: missing {snippet!r}" for snippet in snippets if snippet not in text)
    for relative, snippets in FORBIDDEN.items():
        path = ROOT / relative
        if not path.is_file():
            continue
        text = path.read_text(encoding="utf-8")
        errors.extend(f"{relative}: forbidden {snippet!r}" for snippet in snippets if snippet in text)
    init = read("src/client/init.client.lua")
    audio_init = init.find("AudioSettingsClient.init()")
    if audio_init < 0:
        errors.append("AudioSettingsClient.init is missing")
    else:
        for snippet in ("TurretClient.init()", "GameHudClient.init()", 'InitGuard.runOptional("MusicClient"'):
            position = init.find(snippet)
            if position < 0 or position < audio_init:
                errors.append(f"audio initialization must precede {snippet}")
    return errors


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = check_source()
    built = False
    if args.place:
        if not args.place.is_file():
            errors.append(f"missing place: {args.place}")
        else:
            place = args.place.read_text(errors="replace")
            for snippet in (
                "AudioSettingsMath",
                "AudioSettingsClient",
                "SoundGroup",
                "ColossusHatch_",
                "Music Volume",
                "Sound Effects Volume",
                "SettingsContent",
                "VolumeTrack",
                "VolumeKnob",
            ):
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
            built = not errors
    if errors:
        for error in errors:
            print(f"AUDIO_SETTINGS_ERROR {error}")
        return 1
    print(
        "AUDIO_SETTINGS_OK groups=2 default_volume=1 step=0.05 independent_toggles=true "
        "session_local=true sound_service=true workspace=true descendant_sounds=true "
        "scrollable_options=true init_order=true "
        f"built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FIRST_ID = "1840485563"
SECOND_ID = "1843403987"
FIRST_URI = f"rbxassetid://{FIRST_ID}"
SECOND_URI = f"rbxassetid://{SECOND_ID}"
FIRST_URL = f"https://create.roblox.com/store/asset/{FIRST_ID}/Simply-Marimba"
SECOND_URL = f"https://create.roblox.com/store/asset/{SECOND_ID}/Happy-Song"
LICENSE_URL = "https://en.help.roblox.com/hc/en-us/articles/360000927163-Using-Licensed-Music-on-Roblox"

REQUIRED = {
    "src/client/MusicClient.lua": [
        'local SoundService = game:GetService("SoundService")',
        "if initialized or GameConfig.Music.Enabled ~= true then",
        'Instance.new("Sound")',
        'sound.Name = "BackgroundMusic_"',
        "sound.SoundId = track.SoundId",
        "sound.Volume = GameConfig.Music.Volume",
        "sound.Looped = false",
        "sound.Parent = SoundService",
        "sound.Ended:Connect(function()",
        "if currentIndex ~= index then",
        "MusicMath.getNextIndex(index, #sounds)",
        "playTrack(nextIndex)",
        "sound.TimePosition = 0",
        "playTrack(1)",
    ],
    "src/client/init.client.lua": [
        'InitGuard.runOptional("MusicClient", function()',
        "require(script.MusicClient)",
        "MusicClient.init()",
    ],
    "src/shared/MusicMath.lua": [
        "function MusicMath.getNextIndex(currentIndex, trackCount)",
        "if currentIndex == trackCount then",
        "return 1",
        "return currentIndex + 1",
    ],
    "tests/MusicMath.spec.lua": [
        "function tests.ownerSelectedTracksHaveStableOrderAndConservativeVolume()",
        "function tests.officialApmMusicIsEnabledWithDocumentedLicense()",
        "function tests.sequenceAlternatesAndWraps()",
        "function tests.invalidIndicesAndTrackCountsReturnNil()",
        FIRST_URI,
        SECOND_URI,
    ],
    "scripts/standalone-tests.lua": [
        "MusicMathSpec.run(MusicMath, GameConfig)",
    ],
    "tests/init.server.lua": [
        "MusicMathSpec.run(MusicMath, GameConfig)",
    ],
    "docs/background_music_v1.md": [
        FIRST_ID,
        SECOND_ID,
        "Ended",
        "0,35",
        "kein neues Remote",
        "Enabled = true",
        "APMOfficial",
        LICENSE_URL,
        "Roblox-Plattform",
        "UNVERIFIED",
    ],
    "docs/THIRD_PARTY_NOTICES.md": [
        FIRST_URL,
        SECOND_URL,
        LICENSE_URL,
        "APMOfficial",
        "royalty-free",
        "Roblox-Plattform",
    ],
}

FORBIDDEN = {
    "src/client/MusicClient.lua": [
        "Looped = true",
        "InvokeServer",
        "FireServer",
        "OnServerEvent",
        "RemoteEvent",
        "RemoteFunction",
        "task.delay",
        "task.spawn",
        "while true do",
    ],
}


def read(relative: str) -> str:
    return (ROOT / relative).read_text()


def check_required() -> list[str]:
    errors = []
    for relative, snippets in REQUIRED.items():
        path = ROOT / relative
        if not path.is_file():
            errors.append(f"missing file: {relative}")
            continue
        text = path.read_text()
        errors.extend(f"{relative}: missing {snippet!r}" for snippet in snippets if snippet not in text)
    for relative, snippets in FORBIDDEN.items():
        path = ROOT / relative
        if not path.is_file():
            continue
        text = path.read_text()
        errors.extend(f"{relative}: forbidden {snippet!r}" for snippet in snippets if snippet in text)
    return errors


def check_config_and_client() -> list[str]:
    errors = []
    config = read("src/shared/GameConfig.lua")
    start = config.find("  Music = {")
    end = config.find("  Marketplace = {", start)
    if start < 0 or end < 0:
        return ["GameConfig.Music block missing"]
    block = config[start:end]
    for snippet in ("Enabled = true", "Volume = 0.35", f'SoundId = "{FIRST_URI}"', f'SoundId = "{SECOND_URI}"'):
        if snippet not in block:
            errors.append(f"GameConfig.Music missing {snippet!r}")
    for retired_id in ("129345637953330", "86098854099019"):
        if retired_id in block:
            errors.append(f"GameConfig.Music retains retired track {retired_id}")
    first = block.find(FIRST_URI)
    second = block.find(SECOND_URI)
    if first < 0 or second < 0 or first >= second:
        errors.append("owner-selected track order must be Simply Marimba then Happy Song")
    client = read("src/client/MusicClient.lua")
    if "if initialized or GameConfig.Music.Enabled ~= true then" not in client:
        errors.append("MusicClient must retain the explicit Enabled guard")
    if client.count('Instance.new("Sound")') != 1:
        errors.append("MusicClient must use one reusable Sound factory for the configured tracks")
    if client.count("sound.Ended:Connect(function()") != 1:
        errors.append("MusicClient must connect Ended exactly once in the Sound factory")
    return errors


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = check_required()
    if not errors:
        errors.extend(check_config_and_client())
    built = False
    if args.place:
        if not args.place.is_file():
            errors.append(f"missing place: {args.place}")
        else:
            place = args.place.read_text(errors="replace")
            for snippet in (
                FIRST_URI,
                SECOND_URI,
                "BackgroundMusic_",
                "MusicClient",
                "Enabled = true",
                "GameConfig.Music.Enabled ~= true",
                "MusicMath",
                "getNextIndex",
                "sound.Ended:Connect",
                "Volume = 0.35",
            ):
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
            built = not errors
    if errors:
        for error in errors:
            print(f"MUSIC_ERROR {error}")
        return 1
    print(
        f"MUSIC_OK enabled=true license=APM-Roblox tracks={FIRST_ID}>{SECOND_ID}>{FIRST_ID} "
        "client_only=true ended_sequenced=true looped=false volume=0.35 "
        f"remotes=0 built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

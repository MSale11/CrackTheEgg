import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSET_URI = "rbxassetid://134876319507428"

REQUIRED = {
    "src/shared/GameConfig.lua": [
        "MaxPlayers = 8",
        f'ShotSoundId = "{ASSET_URI}"',
        "ShotSoundVolume = 0.3",
        "ShotSoundMaxDistance = 150",
    ],
    "src/server/TeamService.lua": [
        "function TeamService.getMuzzle(player)",
        "return TeamService.createStation(player).muzzle",
        "return TeamService.getMuzzle(player).Position",
    ],
    "src/server/CannonService.lua": [
        "local function playShotSound(player)",
        'muzzle:FindFirstChild("CannonShotSound")',
        'sound.Name = "CannonShotSound"',
        "sound.Looped = false",
        "sound.Parent = muzzle",
        "sound.SoundId = config.ShotSoundId",
        "sound.Volume = config.ShotSoundVolume",
        "sound.RollOffMaxDistance = config.ShotSoundMaxDistance",
        "sound:Stop()",
        "sound:Play()",
        "pcall(playShotSound, player)",
        "local shotAccepted = false",
        "shotAccepted = HatchPoolService.recordArmorBlock",
        "shotAccepted = shotOk",
        "if shotAccepted then",
        "[Cannon] Shot audio failed:",
        "pcall(fire, player, { aimPosition = target.layerPosition }, true)",
        "remotes.FireCannon.OnServerEvent:Connect",
    ],
    "tests/CannonConfig.spec.lua": [
        "function tests.shotAudioUsesOwnerSelectedAssetAndBoundedMix()",
        ASSET_URI,
    ],
    "scripts/standalone-tests.lua": [
        "CannonConfigSpec.run(CannonConfig, GameConfig)",
    ],
    "tests/init.server.lua": [
        "CannonConfigSpec.run(CannonConfig, GameConfig)",
    ],
    "docs/THIRD_PARTY_NOTICES.md": [
        "134876319507428",
        "https://mixkit.co/license/modal/sfxFree/",
        "Reupload-Risiko",
        "Owner",
    ],
}

FORBIDDEN = {
    "src/shared/GameConfig.lua": [
        'ShotSoundId = ""',
        "9112795295",
        "9117870273",
    ],
    "src/client/TurretClient.lua": [
        "CannonShotSound",
        "ShotSoundId",
    ],
}


def check_text(relative: str) -> list[str]:
    path = ROOT / relative
    if not path.is_file():
        return [f"missing file: {relative}"]
    text = path.read_text()
    errors = [f"{relative}: missing {snippet!r}" for snippet in REQUIRED.get(relative, []) if snippet not in text]
    errors.extend(f"{relative}: forbidden {snippet!r}" for snippet in FORBIDDEN.get(relative, []) if snippet in text)
    return errors


def check_accepted_shot_scope() -> list[str]:
    text = (ROOT / "src/server/CannonService.lua").read_text()
    errors = []
    if text.count('Instance.new("Sound")') != 1:
        errors.append("CannonService must create at most one reusable Sound per muzzle")
    if text.count("pcall(playShotSound, player)") != 1:
        errors.append("playShotSound must have exactly one fail-safe call site")
    start = text.find("local shotAccepted = false")
    end = text.find("local function upgrade", start)
    if start < 0 or end < 0:
        return errors + ["accepted-shot block boundary missing"]
    block = text[start:end]
    audio = block.find("pcall(playShotSound, player)")
    accepted = block.rfind("if shotAccepted then", 0, audio) if audio >= 0 else -1
    record = block.find("HatchPoolService.recordShot")
    armor = block.find("HatchPoolService.recordArmorBlock")
    if accepted < 0 or audio < 0 or audio < accepted:
        errors.append("shot audio must be inside the shotAccepted block")
    if record < 0 or armor < 0 or record > accepted or armor > accepted:
        errors.append("both damage and armor outcomes must precede the accepted-audio block")
    return errors


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = []
    for relative in REQUIRED:
        errors.extend(check_text(relative))
    for relative in FORBIDDEN:
        if relative not in REQUIRED:
            errors.extend(check_text(relative))
    errors.extend(check_accepted_shot_scope())
    built = False
    if args.place:
        if not args.place.is_file():
            errors.append(f"missing place: {args.place}")
        else:
            place = args.place.read_text(errors="replace")
            for snippet in (
                ASSET_URI,
                "CannonShotSound",
                "ShotSoundVolume",
                "ShotSoundMaxDistance",
                "playShotSound",
                "getMuzzle",
            ):
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
            built = not errors
    if errors:
        for error in errors:
            print(f"CANNON_AUDIO_ERROR {error}")
        return 1
    print(
        "CANNON_AUDIO_OK asset=134876319507428 accepted_only=true "
        "manual_and_auto=true one_sound_per_muzzle=true max_players=8 "
        f"volume=0.3 max_distance=150 built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

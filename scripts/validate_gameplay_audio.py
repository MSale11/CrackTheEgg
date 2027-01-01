import argparse
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
ASSET_IDS = {
    "Impact": "9118628948",
    "Crystal": "9126073011",
    "Weakspot": "9126072433",
    "Hatch": "1836370118",
}
UNSAFE_AUDIO_IDS = (
    "131554175554758",
    "5226834046",
    "76843646912123",
    "79394794551747",
)

REQUIRED = {
    "src/shared/JuiceConfig.lua": [
        "Audio = {",
        "MaxDistance = 250",
        'SoundId = "rbxassetid://9118628948"',
        "Volume = 0.35",
        "MaxActive = 6",
        'SoundId = "rbxassetid://9126073011"',
        "Volume = 0.45",
        'SoundId = "rbxassetid://9126072433"',
        "Volume = 0.55",
        "MaxActive = 4",
        'SoundId = "rbxassetid://1836370118"',
        "Volume = 0.70",
        "MaxActive = 1",
    ],
    "src/shared/JuiceMath.lua": [
        "function JuiceMath.getHitSoundKind(kind, element)",
        'if kind == "Weakspot" then',
        'return "Weakspot"',
        'if element == "Cryo" then',
        'return "Crystal"',
        'return "Impact"',
    ],
    "src/server/AudioService.lua": [
        "local JuiceConfig = require(Shared.JuiceConfig)",
        "local EffectPoolService = require(script.Parent.EffectPoolService)",
        "local TeamService = require(script.Parent.TeamService)",
        "function AudioService.play(kind, position)",
        "local config = JuiceConfig.Audio[kind]",
        'EffectPoolService.acquire("GameplayAudio_" .. kind, config.MaxActive',
        'anchor.Name = "GameplayAudioAnchor_" .. kind',
        'sound.Name = "GameplayAudio_" .. kind',
        "sound.Looped = false",
        "sound.Ended:Connect(function()",
        "EffectPoolService.release(entry, entry.Generation)",
        "sound.SoundId = config.SoundId",
        "sound.Volume = config.Volume",
        "sound.RollOffMaxDistance = JuiceConfig.Audio.MaxDistance",
        "sound.TimePosition = 0",
        "anchor.Parent = TeamService.getWorld()",
        "sound:Play()",
        "anchor.CanCollide = false",
        "anchor.CanQuery = false",
        "anchor.CanTouch = false",
    ],
    "src/server/EffectPoolService.lua": [
        "local function resetEntry(entry)",
        "entry.Instance:GetDescendants()",
        'descendant:IsA("Sound")',
        "descendant:Stop()",
        "entry.Instance.Parent = nil",
    ],
    "src/server/HatchPoolService.lua": [
        "local JuiceMath = require(Shared.JuiceMath)",
        "local AudioService = require(script.Parent.AudioService)",
        'pcall(AudioService.play, "Hatch", bossPosition())',
        "pcall(AudioService.play, JuiceMath.getHitSoundKind(kind, element), position)",
        "presentHitEffect(damagePosition, dealt, kind, layer.element)",
        'presentHitEffect(damagePosition, totalDealt, "Pet", layer.element)',
        'presentHitEffect(damagePosition, totalDealt, "Pet", targetLayer.element)',
        "[Audio] Hatch fanfare failed:",
        "[Audio] Hit sound failed:",
    ],
    "tests/JuiceMath.spec.lua": [
        "function tests.hitSoundKindsAreExclusiveAndElementAware()",
        "function tests.ownerAudioMixUsesOfficialAssetsAndCaps()",
        *list(f"rbxassetid://{asset_id}" for asset_id in ASSET_IDS.values()),
    ],
    "tests/ServerStabilityProduction.spec.lua": [
        "function tests.acceptedShellHitPlaysOneImpact()",
        "function tests.cryoShellHitPlaysOneCrystalPing()",
        "function tests.acceptedWeakspotOnCryoPlaysOnlyChime()",
        "function tests.healthyPetHitPlaysOneImpact()",
        "function tests.finishHatchPlaysOneFanfare()",
        "function tests.rejectedShellHitPlaysNoAudio()",
    ],
    "scripts/test_server_stability.py": [
        'mocks["Server/AudioService"]',
        'name = "GameplayAudio"',
    ],
    "docs/THIRD_PARTY_NOTICES.md": [
        *list(ASSET_IDS.values()),
        "ProSoundEffects",
        "APMOfficial",
        "Roblox-Plattform",
    ],
    "docs/owner_checklist_v1.md": [
        "9118628948",
        "9126073011",
        "9126072433",
        "1836370118",
        "1840485563",
        "1843403987",
        "Hör- und Geräte-Abnahme offen",
    ],
    "contracts/remotes_and_schemas.md": [
        "Gameplay-Audio 2027-01-01",
        "Weakspot hat Vorrang",
        "Cryo",
        "genau einmal pro abgeschlossenem Boss-Zyklus",
        "Music.Enabled = true",
    ],
}

FORBIDDEN = {
    "src/server/AudioService.lua": [
        "RemoteEvent",
        "RemoteFunction",
        "FireServer",
        "InvokeServer",
        "OnServerEvent",
        "DataStoreService",
        "Looped = true",
        "while true do",
    ],
    "src/server/CannonService.lua": [
        "AudioService",
        *list(ASSET_IDS.values()),
    ],
    "src/client/TurretClient.lua": [
        "AudioService",
        *list(ASSET_IDS.values()),
    ],
}


def read(relative):
    return (ROOT / relative).read_text()


def check_required():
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


def check_wiring():
    errors = []
    audio = read("src/server/AudioService.lua")
    if audio.count('Instance.new("Sound")') != 1:
        errors.append("AudioService must use one pooled Sound factory")
    if audio.count("sound.Ended:Connect(function()") != 1:
        errors.append("AudioService must connect Ended exactly once per pooled entry")
    hatch = read("src/server/HatchPoolService.lua")
    if hatch.count("pcall(AudioService.play,") != 2:
        errors.append("HatchPoolService must have exactly one hit and one hatch audio call")
    celebration_start = hatch.find("local function presentHatchCelebration()")
    celebration_end = hatch.find("local function presentHitEffect", celebration_start)
    celebration = hatch[celebration_start:celebration_end]
    if celebration.count('pcall(AudioService.play, "Hatch", bossPosition())') != 1:
        errors.append("Hatch celebration must play exactly one fanfare")
    finish_start = hatch.find("local function finishHatch()")
    finish_end = hatch.find("local function handleLayerBreak", finish_start)
    finish = hatch[finish_start:finish_end]
    if finish.count("presentHatchCelebration()") != 1:
        errors.append("finishHatch must invoke the celebration exactly once")
    hit_start = hatch.find("local function presentHitEffect")
    hit_end = hatch.find("local function createComboSpeedTrails", hit_start)
    hit = hatch[hit_start:hit_end]
    guard = hit.find("if not position or (tonumber(dealt) or 0) <= 0 then")
    audio_call = hit.find("pcall(AudioService.play, JuiceMath.getHitSoundKind(kind, element), position)")
    if guard < 0 or audio_call < 0 or guard > audio_call:
        errors.append("Hit audio must remain behind the accepted-positive-damage guard")
    math = read("src/shared/JuiceMath.lua")
    weakspot = math.find('if kind == "Weakspot" then')
    cryo = math.find('if element == "Cryo" then')
    if weakspot < 0 or cryo < 0 or weakspot > cryo:
        errors.append("Weakspot audio must take precedence over Cryo audio")
    pool = read("src/server/EffectPoolService.lua")
    reset_start = pool.find("local function resetEntry(entry)")
    reset_end = pool.find("local function getPool", reset_start)
    reset = pool[reset_start:reset_end]
    if reset.find("descendant:Stop()") > reset.find("entry.Instance.Parent = nil"):
        errors.append("Pooled sounds must stop before their anchor is unparented")
    for path in (ROOT / "src").rglob("*.lua"):
        text = path.read_text()
        for asset_id in UNSAFE_AUDIO_IDS:
            if asset_id in text:
                errors.append(f"{path.relative_to(ROOT)} contains unapproved audio ID {asset_id}")
    return errors


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = check_required()
    if not errors:
        errors.extend(check_wiring())
    built = False
    if args.place:
        if not args.place.is_file():
            errors.append(f"missing place: {args.place}")
        else:
            place = args.place.read_text(errors="replace")
            for snippet in (
                *list(f"rbxassetid://{asset_id}" for asset_id in ASSET_IDS.values()),
                "AudioService",
                "GameplayAudioAnchor_",
                "GameplayAudio_",
                "getHitSoundKind",
                "MaxDistance = 250",
                "MaxActive = 6",
                "MaxActive = 4",
                "MaxActive = 1",
            ):
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
            for asset_id in UNSAFE_AUDIO_IDS:
                if asset_id in place:
                    errors.append(f"built place contains unapproved audio ID {asset_id}")
            built = not errors
    if errors:
        for error in errors:
            print(f"GAMEPLAY_AUDIO_ERROR {error}", file=sys.stderr)
        return 1
    print(
        "GAMEPLAY_AUDIO_OK assets=4 accepted_hits=true weakspot_exclusive=true cryo=true "
        "hatch_once=true caps=6/4/4/1 distance=250 remotes=0 "
        f"built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

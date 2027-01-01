import argparse
import json
from pathlib import Path
import sys
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
UNSAFE_AUDIO_IDS = (
    "131554175554758",
    "5226834046",
    "76843646912123",
    "79394794551747",
)


def read(relative):
    return (ROOT / relative).read_text()


def check_source():
    errors = []
    project = json.loads(read("default.project.json"))
    lighting = project.get("tree", {}).get("Lighting", {})
    properties = lighting.get("$properties", {})
    if lighting.get("$className") != "Lighting" or properties.get("Technology") != "Voxel":
        errors.append("default.project.json must pin Lighting.Technology to Voxel")

    player_data = read("src/shared/PlayerDataMath.lua")
    for snippet in (
        "local totalHatches = tonumber(data.totalHatches)",
        "local derivedXp = normalizeCount(totalHatches) * xpPerHatch",
        "math.huge",
        "InvalidLegacyXpOverflow",
        "data.xp = derivedXp",
    ):
        if snippet not in player_data:
            errors.append(f"PlayerDataMath.lua missing {snippet!r}")
    if "data.xp = normalizeCount(data.totalHatches) * xpPerHatch" in player_data:
        errors.append("PlayerDataMath.lua retains the silent legacy XP assignment")

    config = read("src/shared/GameConfig.lua")
    music_start = config.find("  Music = {")
    music_end = config.find("  Marketplace = {", music_start)
    music = config[music_start:music_end] if music_start >= 0 and music_end >= 0 else ""
    if "Enabled = true" not in music:
        errors.append("GameConfig.Music must enable the documented APM tracks")
    for asset_id in ("1840485563", "1843403987"):
        if asset_id not in music:
            errors.append(f"GameConfig.Music is missing APM track {asset_id}")
    for retired_id in ("129345637953330", "86098854099019"):
        if retired_id in music:
            errors.append(f"GameConfig.Music retains retired track {retired_id}")
    client = read("src/client/MusicClient.lua")
    if "GameConfig.Music.Enabled ~= true" not in client:
        errors.append("MusicClient must retain the explicit Enabled guard")

    retention = read("src/shared/PetIndexConfig.lua")
    if "MaxProcessedRewards = 4096" not in retention:
        errors.append("MaxProcessedRewards must remain 4096 before test-copy measurement")
    for path in (ROOT / "src").rglob("*.lua"):
        text = path.read_text()
        if 'format = "r2"' in text:
            errors.append(f"{path.relative_to(ROOT)} implements R2 before test-copy approval")
        for asset_id in UNSAFE_AUDIO_IDS:
            if asset_id in text:
                errors.append(f"{path.relative_to(ROOT)} contains unapproved audio ID {asset_id}")

    required = {
        "tests/PlayerDataMath.spec.lua": ["function tests.v8RejectsXpOverflowWithoutMutatingLegacyData()"],
        "tests/ServerStabilityProduction.spec.lua": ["function tests.actualLoadRejectsXpOverflowWithoutOverwritingLegacyData()"],
        "tests/MusicMath.spec.lua": ["function tests.officialApmMusicIsEnabledWithDocumentedLicense()"],
        "docs/audits/release_decisions_2027-01-01.md": [
            "Voxel",
            "InvalidLegacyXpOverflow",
            "R2",
            "4096",
            "Geschlossener Test",
            *UNSAFE_AUDIO_IDS,
            "129345637953330",
            "86098854099019",
            "1840485563",
            "1843403987",
            "APMOfficial",
        ],
        "docs/owner_checklist_v1.md": [
            "7e. Precision-Policy",
            "7f. Lighting",
            "Geschlossener Test",
            "MaxProcessedRewards = 4096",
        ],
        "docs/release_readiness_v1.md": ["Geschlossener Test", "ready=true blocked=0"],
        "docs/THIRD_PARTY_NOTICES.md": [
            "Rechteprüfung 2027-01-01",
            "DistrokidOfficial",
            "APMOfficial",
            "ProSoundEffects",
            "Terraria",
            "straight from the files",
            *UNSAFE_AUDIO_IDS,
        ],
        "contracts/remotes_and_schemas.md": ["InvalidLegacyXpOverflow", "Music.Enabled = true"],
    }
    for relative, snippets in required.items():
        path = ROOT / relative
        if not path.is_file():
            errors.append(f"missing file: {relative}")
            continue
        text = path.read_text()
        for snippet in snippets:
            if snippet not in text:
                errors.append(f"{relative}: missing {snippet!r}")
    return errors


def check_built(place):
    errors = []
    if not place.is_file():
        return [f"missing place: {place}"]
    text = place.read_text(errors="replace")
    for snippet in ("InvalidLegacyXpOverflow", "GameConfig.Music.Enabled ~= true"):
        if snippet not in text:
            errors.append(f"built place missing {snippet!r}")
    for asset_id in UNSAFE_AUDIO_IDS:
        if asset_id in text:
            errors.append(f"built place contains unapproved audio ID {asset_id}")
    try:
        root = ET.parse(place).getroot()
    except ET.ParseError as error:
        return errors + [f"invalid place XML: {error}"]
    voxel = False
    for item in root.iter("Item"):
        if item.attrib.get("class") != "Lighting":
            continue
        for property_value in item.iter():
            if property_value.attrib.get("name") == "Technology" and (property_value.text or "") in ("Voxel", "1"):
                voxel = True
    if not voxel:
        errors.append("built place Lighting.Technology is not Voxel")
    return errors


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = check_source()
    if args.place:
        errors.extend(check_built(args.place))
    if errors:
        for error in errors:
            print(f"RELEASE_DECISIONS_ERROR {error}", file=sys.stderr)
        return 1
    print(
        "RELEASE_DECISIONS_OK "
        f"lighting=Voxel precision=fail-safe music=APM-enabled retention=4096 built={str(args.place is not None).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

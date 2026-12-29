import argparse
import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

REQUIRED = {
    "src/shared/GameConfig.lua": [
        "TrailSpeedThreshold = 1.2",
        "HighSpeedThreshold = 2",
        "ArmorAimTolerance = 2",
        "WeakspotRadius = 2.5",
    ],
    "src/shared/ComboMath.lua": [
        "function ComboMath.isTrailSpeed",
        "⚡ %.1fx SPIN",
    ],
    "src/shared/BossMath.lua": [
        "function BossMath.isAimOnArmor",
        "function BossMath.getArmorHit",
        "function BossMath.getWeakspotRadius",
        "function BossMath.getEllipsoidSurface",
    ],
    "src/shared/RemoteSchemas.lua": [
        "weakspotPositions = optionalVector3Array",
        "MinItems = 3",
        "MaxItems = 3",
    ],
    "src/server/AssetFactory.lua": [
        "local function createWeakspotGui",
        "local function createArmorGui",
        "local function createSpeedRing",
        "local function surfaceFrame(shell, direction, thickness, lift)",
        "BossMath.getEllipsoidSurface(direction, shell.Size)",
        "local surfaceLift = 0.02",
        "surfaceFrame(shell, direction, thickness, surfaceLift)",
        "local frame = surfaceFrame(shell, direction, thickness)",
        "createWeakspot(model, shell, 1, Vector3.new(0, 0.25, 1))",
        "createWeakspot(model, shell, 2, Vector3.new(-0.85, -0.35, -0.55))",
        "createWeakspot(model, shell, 3, Vector3.new(0.85, 0.35, -0.55))",
        "createArmorPlate(model, shell, 1, Vector3.new(-1, 0.55, 0.15))",
        "createArmorPlate(model, shell, 2, Vector3.new(0.35, -1, -0.25))",
        "Vector3.new(0.45, 0.45, thickness)",
        "Vector3.new(0.36, 0.475, thickness)",
        "local thickness = 0.004",
        "local thickness = 0.008",
        "gui.ZOffset = 0",
        'ringModel.Name = "ComboSpeedRing"',
        '"ComboSpeedSegment"',
        'Instance.new("WeldConstraint")',
        'model:SetAttribute("WeakspotNativeRadius", 0.275)',
        "shell.Reflectance = 0",
        "for index = 0, 23 do",
    ],
    "src/server/HatchPoolService.lua": [
        "weakspotPositions = if #weakspotPositions == 3",
        "function HatchPoolService.recordArmorBlock",
        "boss.combos[player.UserId] = nil",
        "ComboMath.isTrailSpeed",
        "boss.speedSegments",
        "descendant.Enabled = visible",
        "BossMath.getWeakspotRadius(nativeWeakspotRadius, scale)",
    ],
    "src/server/CannonService.lua": [
        "BossMath.getArmorHit",
        "HatchPoolService.recordArmorBlock",
        "not armorHit",
        "target.weakspotRadius",
        "local shotAccepted = false",
    ],
    "src/server/JuiceService.lua": [
        'critBurst.Name = "CritBurst"',
        "JuiceMath.formatDamageText",
        "function JuiceService.spawnArmorBlocked",
        'spawnPopup(position, "BLOCKED", "Armor", false)',
    ],
    "src/shared/JuiceMath.lua": [
        "function JuiceMath.formatDamageText",
        '"CRIT! " .. numberText',
    ],
    "src/client/TurretClient.lua": [
        "latestState.weakspotPositions",
        '"ARMOR • BLOCKED"',
        "comboPanel.Position = UDim2.new(0.5, 0, 0.96, 0)",
        "comboPanel.Size = UDim2.new(0.42, 0, 0, 68)",
        'comboBevel.Name = "ComboPanelBevel"',
        "outerStroke.Thickness = 2.5",
        "comboLabel.Font = Enum.Font.FredokaOne",
        '"ComboTimerSegment_"',
        "and combo > 0",
        "TweenService:Create",
        "updateWeakspotTimerFraction",
    ],
    "src/client/HudShellClient.lua": [
        'makeButton(questCurrencyPanel, "BuyGems", "+", UDim2.new(1, -40, 0.5, 0), UDim2.new(0, 32, 0, 32), C.Green)',
    ],
    "contracts/remotes_and_schemas.md": [
        "weakspotPositions = Vector3[3]?",
        "Layer-skaliert",
    ],
    "contracts/asset_anchors.md": [
        "Boss_WeakspotAnchor_2",
        "Boss_WeakspotAnchor_3",
        "ArmorPlate_1",
        "ArmorPlate_2",
        "ComboSpeedSegment",
    ],
    "tests/BossMath.spec.lua": [
        "function tests.armorBoxesUseOrientedBoundsAndFirstHit()",
        "function tests.weakspotRadiusScalesWithEveryLayer()",
        "function tests.ellipsoidSurfacePointsSitOnShellAndFaceOutward()",
    ],
    "tests/JuiceMath.spec.lua": [
        "function tests.damageTextFormatsCritsAndThousands()",
    ],
    "tests/ComboMath.spec.lua": [
        "ComboMath.isTrailSpeed(1.21, config)",
        "⚡ 2.1x SPIN",
    ],
}


def check_text(relative: str) -> list[str]:
    path = ROOT / relative
    if not path.is_file():
        return [f"missing file: {relative}"]
    text = path.read_text()
    return [f"{relative}: missing {snippet!r}" for snippet in REQUIRED.get(relative, []) if snippet not in text]


def check_surface_distribution(factory: str) -> list[str]:
    errors = []

    def directions(name: str, count: int) -> list[tuple[float, float, float]]:
        matches = re.findall(
            rf"{name}\(model, shell, [0-9]+, Vector3.new\(([^)]+)\)\)",
            factory,
        )
        if len(matches) != count:
            errors.append(f"expected {count} {name} surface directions, found {len(matches)}")
        return [tuple(float(value.strip()) for value in match.split(",")) for match in matches]

    weakspots = directions("createWeakspot", 3)
    armor = directions("createArmorPlate", 2)
    if len(weakspots) == 3:
        angles = sorted(math.degrees(math.atan2(direction[0], direction[2])) % 360 for direction in weakspots)
        gaps = [(angles[(index + 1) % 3] - angles[index]) % 360 for index in range(3)]
        if min(gaps) < 100 or max(gaps) > 140:
            errors.append(f"weakspots must be distributed around the rotation axis, gaps={gaps}")
        if not any(direction[2] > 0 for direction in weakspots) or not any(
            direction[2] < 0 for direction in weakspots
        ):
            errors.append("weakspots must occupy both front and back hemispheres")
    if len(armor) == 2 and not (any(direction[1] > 0.5 for direction in armor) and any(
        direction[1] < -0.5 for direction in armor
    )):
        errors.append("armor plates must be distributed across upper and lower shell regions")

    radii = (2.5559523 / 2, 3.2999997 / 2, 2.5559518 / 2)
    points = []
    for direction in weakspots + armor:
        length = math.sqrt(sum(component * component for component in direction))
        unit = tuple(component / length for component in direction)
        distance = 1 / math.sqrt(sum((unit[index] / radii[index]) ** 2 for index in range(3)))
        points.append(tuple(unit[index] * distance for index in range(3)))
    for first in range(len(points)):
        for second in range(first + 1, len(points)):
            if math.dist(points[first], points[second]) < 0.8:
                errors.append(f"boss targets {first + 1} and {second + 1} overlap on the shell")
    return errors


def check_visual_contracts() -> list[str]:
    errors = []
    factory = (ROOT / "src/server/AssetFactory.lua").read_text()
    for retired in (
        "ArmorPlateBevel_",
        "Vector3.new(0.9, 0.9, 0.08)",
        "Vector3.new(0.72, 0.95, 0.14)",
        "Vector3.new(0.80, 1.03, 0.10)",
        "gui.ZOffset = 0.15",
        'model:SetAttribute("WeakspotNativeRadius", 0.55)',
    ):
        if retired in factory:
            errors.append(f"retired raised or oversized boss visual remains: {retired}")
    weakspot_start = factory.find("local function createWeakspot(")
    weakspot_end = factory.find("local function createArmorPlate(", weakspot_start)
    if weakspot_start < 0 or weakspot_end < 0:
        errors.append("weakspot visual function boundary missing")
    else:
        weakspot = factory[weakspot_start:weakspot_end]
        if "Enum.Material.Neon" in weakspot or "    1,\n    false\n  )" not in weakspot:
            errors.append("weakspot carrier must be fully transparent so only the flat GUI remains visible")
    errors.extend(check_surface_distribution(factory))
    if factory.count("gui.AlwaysOnTop = false") < 2:
        errors.append("Weakspot and Armor SurfaceGuis must both disable AlwaysOnTop")
    for index in (1, 2, 3):
        if factory.count(f"createWeakspot(model, shell, {index},") != 1:
            errors.append(f"expected exactly one weakspot call for index {index}")
    for index in (1, 2):
        if factory.count(f"createArmorPlate(model, shell, {index},") != 1:
            errors.append(f"expected exactly one armor call for index {index}")
    service = (ROOT / "src/server/HatchPoolService.lua").read_text()
    start = service.find("function HatchPoolService.recordArmorBlock")
    end = service.find("function HatchPoolService.recordShot", start)
    if start < 0 or end < 0:
        errors.append("armor block function boundary missing")
    else:
        block = service[start:end]
        if "damageLayer" in block or "entry.damage +=" in block:
            errors.append("armor block must not deal damage")
        if "BossMath.getArmorHit" not in block:
            errors.append("armor block must revalidate the plate on the server")
        if "return true, 0" not in block:
            errors.append("armor block must return accepted with zero damage")
    client = (ROOT / "src/client/TurretClient.lua").read_text()
    if "comboPanel.Visible = state.seated" in client:
        errors.append("combo panel must not be visible solely from seat/active state")
    return errors


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = []
    for relative in REQUIRED:
        errors.extend(check_text(relative))
    errors.extend(check_visual_contracts())
    built = False
    if args.place:
        if not args.place.is_file():
            errors.append(f"missing place: {args.place}")
        else:
            place = args.place.read_text(errors="replace")
            for snippet in (
                "WeakspotGui",
                "ArmorGui",
                "ComboSpeedSegment",
                "ComboPanelBevel",
                "CritBurst",
                "weakspotPositions",
                "ARMOR • BLOCKED",
                '"Boss_WeakspotAnchor_"',
                '"WeakspotVisual_"',
            ):
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
            built = not errors
    if errors:
        for error in errors:
            print(f"BOSS_VISUALS_ERROR {error}")
        return 1
    print(
        "BOSS_VISUALS_OK weakspots=3 armor_plates=2 distributed=true half_size=true flat=true weakspot_lift=0.02 trail_threshold=1.2 "
        "audio_threshold=2 combo_bottom=true crit=true blocked=true "
        f"built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

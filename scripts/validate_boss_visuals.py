import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

REQUIRED = {
    "src/shared/GameConfig.lua": [
        "TrailSpeedThreshold = 1.2",
        "HighSpeedThreshold = 2",
        "ArmorAimTolerance = 2",
    ],
    "src/shared/ComboMath.lua": [
        "function ComboMath.isTrailSpeed",
        "⚡ %.1fx SPIN",
    ],
    "src/shared/BossMath.lua": [
        "function BossMath.isAimOnArmor",
        "function BossMath.getArmorHit",
        "function BossMath.getWeakspotRadius",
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
        "createWeakspot(model, shell, 1,",
        "createWeakspot(model, shell, 2,",
        "createWeakspot(model, shell, 3,",
        "createArmorPlate(model, shell, 1,",
        "createArmorPlate(model, shell, 2,",
        'ringModel.Name = "ComboSpeedRing"',
        '"ComboSpeedSegment"',
        'Instance.new("WeldConstraint")',
        'model:SetAttribute("WeakspotNativeRadius", 0.55)',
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


def check_visual_contracts() -> list[str]:
    errors = []
    factory = (ROOT / "src/server/AssetFactory.lua").read_text()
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
        "BOSS_VISUALS_OK weakspots=3 armor_plates=2 trail_threshold=1.2 "
        "audio_threshold=2 combo_bottom=true crit=true blocked=true "
        f"built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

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
        "WeakspotCount = 5",
        "WeakspotHitsToRespawn = 2",
        "WeakspotRespawnDelay = 0.65",
        "SpawnCapExclusionFraction = 0.1",
        "ArmorBaseCount = 3",
        "ArmorMaxCount = 8",
        "ArmorVisualScale = 1.45",
        "ArmorSurfaceLift = 0.05",
        "ArmorPopDuration = 0.35",
        "ArmorHitDuration = 0.18",
        "ArmorHitScale = 1.35",
        "ArmorPulseAmplitude = 0.035",
        "ArmorPulseSpeed = 3",
    ],
    "src/shared/ComboMath.lua": [
        "function ComboMath.isTrailSpeed",
        "function ComboMath.getViewportBottomOffset",
        "function ComboMath.getArmorPlateCount",
        "⚡ %.1fx SPIN",
    ],
    "src/shared/BossMath.lua": [
        "function BossMath.isAimOnArmor",
        "function BossMath.getArmorHit",
        "function BossMath.getWeakspotRadius",
        "function BossMath.getEllipsoidSurface",
        "function BossMath.isInSpawnCap",
        "function BossMath.getSpawnSurface",
        "function BossMath.isOutsideWeakspotEquator",
        "function BossMath.getWeakspotSpawnSurface",
    ],
    "src/shared/RemoteSchemas.lua": [
        "weakspotPositions = optionalVector3Array",
        "MinItems = 0",
        "MaxItems = 5",
    ],
    "src/server/AssetFactory.lua": [
        "local function createWeakspotGui",
        "local function createArmorGui",
        '"ArmorGlowOuter"',
        '"ArmorGlowMiddle"',
        '"ArmorGlowInner"',
        '"ArmorPresentationScale"',
        '"ArmorPulseScale"',
        '"ArmorHitFlash"',
        "guiStroke(border, glowColor, 6, 0.05)",
        "function AssetFactory.playArmorSpawnAnimation",
        "function AssetFactory.playArmorHitAnimation",
        "GameConfig.Boss.ArmorVisualScale",
        "GameConfig.Boss.ArmorPopDuration",
        "GameConfig.Boss.ArmorHitDuration",
        "GameConfig.Boss.ArmorHitScale",
        "local function createSpeedRing",
        "local function raycastArmorSurface(shell, direction)",
        "local insideCap = BossMath.isInSpawnCap(",
        "local anchorPosition = hit.Position + normal * GameConfig.Boss.ArmorSurfaceLift",
        "function AssetFactory.alignArmorPlates(layerModel)",
        "plate.CFrame = surface.Frame",
        'plate:SetAttribute("ArmorSurfaceValid", false)',
        'plate:SetAttribute("ArmorSurfaceValid", true)',
        'plate:SetAttribute("ArmorSurfaceSource", "RaycastFailed")',
        'plate:SetAttribute("ArmorSurfaceSource", "Raycast")',
        "for index = 1, GameConfig.Boss.ArmorMaxCount do",
        "createArmorPlate(model, shell, index)",
        "function AssetFactory.spawnWeakspots",
        "function AssetFactory.relocateWeakspot",
        "function AssetFactory.playWeakspotSpawnAnimation",
        "function AssetFactory.playWeakspotHitAnimation",
        "instance:SetAttribute(\"WeakspotActive\", true)",
        "plate:SetAttribute(\"ArmorActive\", active)",
        "plate:SetAttribute(\"ArmorLayerIndex\", model:GetAttribute(\"LayerIndex\") or 0)",
        "plate:SetAttribute(\"ArmorBaseScale\", GameConfig.Boss.ArmorVisualScale)",
        "plate:SetAttribute(\"ArmorPopPending\", active)",
        "Vector3.new(0.36, 0.475, thickness)",
        "local thickness = 0.008",
        "gui.ZOffset = 0",
        'ringModel.Name = "ComboSpeedRing"',
        '"ComboSpeedSegment"',
        'Instance.new("WeldConstraint")',
        'model:SetAttribute("WeakspotNativeRadius", GameConfig.Boss.WeakspotNativeRadius)',
        "shell.Reflectance = 0",
        "for index = 0, 23 do",
    ],
    "src/server/HatchPoolService.lua": [
        "weakspotTargets = weakspotTargets",
        "function HatchPoolService.getWeakspotHit",
        "local function registerWeakspotHit",
        "local function respawnWeakspot",
        "WeakspotMath.recordHit",
        "AssetFactory.relocateWeakspot",
        "BossMath.getWeakspotSpawnSurface",
        "keeping equator-excluded or invalid position inactive",
        "if attemptNumber < 3 then",
        "ComboMath.getArmorPlateCount",
        "function HatchPoolService.recordArmorBlock",
        "boss.combos[player.UserId] = nil",
        "AssetFactory.playArmorHitAnimation",
        "AssetFactory.playArmorSpawnAnimation",
        "AssetFactory.alignArmorPlates(layerModel)",
        "local surfaceValid = descendant:GetAttribute(\"ArmorSurfaceValid\") ~= false",
        "and descendant:GetAttribute(\"ArmorSurfaceValid\") ~= false",
        "Instance = descendant",
        "ArmorPopPending",
        "ComboMath.isTrailSpeed",
        "boss.speedSegments",
        "descendant.Enabled = visible and isTargetActive(descendant.Parent)",
        "BossMath.getWeakspotRadius(nativeWeakspotRadius, scale)",
    ],
    "src/server/CannonService.lua": [
        "BossMath.getArmorHit",
        "HatchPoolService.recordArmorBlock",
        "not armorHit",
        "HatchPoolService.getWeakspotHit",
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
        "ComboHudClient.renderState(state)",
    ],
    "src/client/ComboHudClient.lua": [
        "comboPanel.Position = UDim2.new(0.5, 0, 1, -120)",
        "comboPanel.Size = UDim2.new(0.46, 0, 0, 92)",
        "local function fitComboBarToViewport()",
        "local offset = ComboMath.getViewportBottomOffset(height, 28)",
        'createStroke(comboPanel, "OuterGold", 3',
        "statsLabel.Font = Enum.Font.FredokaOne",
        '"TimerTick_"',
        "ComboMath.shouldShowHud(",
        "comboState.active,",
        "TweenService:Create",
        "updateWeakspotTimerFraction",
        'descendant.Name == "WeakspotGui"',
        'descendant:FindFirstChild("WeakspotTimerRing", true)',
    ],
    "src/client/WeakspotVisualClient.lua": [
        'local armor = instance.Name == "ArmorGui"',
        '"ArmorPulseScale"',
        "GameConfig.Boss.ArmorPulseAmplitude",
        "GameConfig.Boss.ArmorPulseSpeed",
        "WeakspotVisualMath.getPulseScale",
    ],
    "src/client/HudShellClient.lua": [
        'makeButton(questCurrencyPanel, "BuyGems", "+", UDim2.new(1, -40, 0.5, 0), UDim2.new(0, 32, 0, 32), C.Green)',
    ],
    "docs/armor_presentation_v1.md": [
        "0,36 × 0,475 × 0,008",
        "ArmorPresentationScale",
        "ArmorPulseScale",
        "1,45",
        "0,35 Sekunden",
        "0,18-sekündigen",
        "0 Schaden",
        "hitbox_size_unchanged=true",
        "surface_raycast=true",
        "ArmorSurfaceLift",
    ],
    "contracts/remotes_and_schemas.md": [
        "weakspotPositions = Vector3[0..5]?",
        "Layer-skaliert",
    ],
    "contracts/asset_anchors.md": [
        "Boss_WeakspotAnchor_2",
        "Boss_WeakspotAnchor_3",
        "Boss_WeakspotAnchor_4",
        "Boss_WeakspotAnchor_5",
        "ArmorPlate_1",
        "ArmorPlate_8",
        "ArmorPresentationScale = 1.45",
        "ArmorPulseScale",
        "ComboSpeedSegment",
        "25–75 % der lokalen Ei-Höhe",
        "10-%-Kappe",
    ],
    "tests/BossMath.spec.lua": [
        "function tests.armorBoxesUseOrientedBoundsAndFirstHit()",
        "function tests.weakspotRadiusScalesWithEveryLayer()",
        "function tests.ellipsoidSurfacePointsSitOnShellAndFaceOutward()",
        "function tests.spawnCapsExcludeTopAndBottomTenPercent()",
        "function tests.armorCapAllowsSurfaceBandsOutsideWeakspotEquator()",
        "function tests.configuredSpawnDirectionsStayInHeightBands()",
    ],
    "tests/WeakspotVisualMath.spec.lua": [
        "function tests.armorPresentationMatchesWeakspotFeedbackWithoutChangingArmorRules()",
        "function tests.armorSurfaceAlignmentUsesWeakspotLiftAndIndependentCap()",
        "GameConfig.Boss.ArmorVisualScale",
        "GameConfig.Boss.ArmorSurfaceLift",
        "GameConfig.Boss.ArmorBaseCount",
    ],
    "tests/JuiceMath.spec.lua": [
        "function tests.damageTextFormatsCritsAndThousands()",
    ],
    "tests/ComboMath.spec.lua": [
        "ComboMath.isTrailSpeed(1.21, config)",
        "⚡ 2.1x SPIN",
        "function tests.armorPlateCountScalesFromThreeToEightWithLobbyCombo()",
    ],
    "src/shared/WeakspotMath.lua": [
        "function WeakspotMath.createStates",
        "function WeakspotMath.recordHit",
        "function WeakspotMath.chooseRespawnDirection",
    ],
    "tests/WeakspotMath.spec.lua": [
        "function tests.secondHitRequestsRespawnOnlyForActiveWeakspot()",
        "function tests.respawnChoosesDifferentFreeDirectionAwayFromArmor()",
        "function tests.respawnSkipsOutsideEquatorDirections()",
    ],
}


def check_text(relative: str) -> list[str]:
    path = ROOT / relative
    if not path.is_file():
        return [f"missing file: {relative}"]
    text = path.read_text()
    return [f"{relative}: missing {snippet!r}" for snippet in REQUIRED.get(relative, []) if snippet not in text]


def check_surface_distribution() -> list[str]:
    errors = []
    config = (ROOT / "src/shared/GameConfig.lua").read_text()

    def directions(name: str) -> list[tuple[float, float, float]]:
        match = re.search(rf"    {name} = \{{\n(.*?)\n    \}},", config, re.S)
        if not match:
            return []
        return [
            tuple(float(value) for value in values)
            for values in re.findall(
                r"\{ X = ([-0-9.]+), Y = ([-0-9.]+), Z = ([-0-9.]+) \}",
                match.group(1),
            )
        ]

    weakspots = directions("WeakspotDirections")
    armor = directions("ArmorDirections")
    if len(weakspots) != 12:
        errors.append(f"expected 12 weakspot respawn directions, found {len(weakspots)}")
    if len(armor) != 8:
        errors.append(f"expected 8 armor directions, found {len(armor)}")
    if len(weakspots) < 5 or len(armor) < 8:
        return errors

    cap_match = re.search(r"SpawnCapExclusionFraction = ([-0-9.]+)", config)
    cap_fraction = float(cap_match.group(1)) if cap_match else 0
    if cap_fraction != 0.1:
        errors.append(f"expected 0.1 cap exclusion, found {cap_fraction}")

    radii = (2.5559523 / 2, 3.2999997 / 2, 2.5559518 / 2)

    def point(
        direction: tuple[float, float, float], active_radii: tuple[float, float, float]
    ) -> tuple[float, float, float]:
        length = math.sqrt(sum(component * component for component in direction))
        unit = tuple(component / length for component in direction)
        distance = 1 / math.sqrt(sum((unit[index] / active_radii[index]) ** 2 for index in range(3)))
        return tuple(unit[index] * distance for index in range(3))

    geometries = (
        (radii, "imported"),
        ((2.5 / 2, 4.1 / 2, 2.5 / 2), "fallback"),
    )
    for active_radii, geometry in geometries:
        for group_name, group in (("weakspot", weakspots), ("armor", armor)):
            for index, direction in enumerate(group, 1):
                position = point(direction, active_radii)
                normalized_y = abs(position[1]) / active_radii[1]
                if normalized_y >= 1 - 2 * cap_fraction - 1e-9:
                    errors.append(
                        f"{geometry} {group_name} direction {index} lies in an excluded cap: "
                        f"abs(normalizedY)={normalized_y:.6f}"
                    )

    weakspot_points = [point(direction, radii) for direction in weakspots]
    armor_points = [point(direction, radii) for direction in armor]
    initial = weakspots[:5]
    for axis, label in ((0, "left/right"), (1, "upper/lower"), (2, "front/back")):
        if not any(direction[axis] < 0 for direction in initial) or not any(
            direction[axis] > 0 for direction in initial
        ):
            errors.append(f"initial weakspots must cover {label} shell regions")
    for first, second in ((0, 1), (0, 2), (0, 3), (0, 4), (1, 2), (1, 3), (1, 4), (2, 3), (2, 4), (3, 4)):
        if math.dist(weakspot_points[first], weakspot_points[second]) < 0.8:
            errors.append(f"initial weakspots {first + 1} and {second + 1} overlap")
    for first in range(8):
        for second in range(first + 1, 8):
            if math.dist(armor_points[first], armor_points[second]) < 0.8:
                errors.append(f"armor plates {first + 1} and {second + 1} overlap")
    for weakspot in range(5):
        for armor_index in range(8):
            if math.dist(weakspot_points[weakspot], armor_points[armor_index]) < 0.8:
                errors.append(f"initial weakspot {weakspot + 1} overlaps armor plate {armor_index + 1}")
    return errors


def check_armor_alignment() -> list[str]:
    errors = []
    factory = (ROOT / "src/server/AssetFactory.lua").read_text()
    raycast_start = factory.find("local function raycastArmorSurface")
    raycast_end = factory.find("local function createArmorPlate", raycast_start)
    raycast = factory[raycast_start:raycast_end] if raycast_start >= 0 and raycast_end >= 0 else ""
    for snippet in (
        "workspace:Raycast(origin, shell.Position - origin, params)",
        "params.FilterDescendantsInstances = { shell }",
        "BossMath.isInSpawnCap(",
        "GameConfig.Boss.SpawnCapExclusionFraction",
        "hit.Position + normal * GameConfig.Boss.ArmorSurfaceLift",
        "CFrame.lookAt(anchorPosition, hit.Position + normal)",
    ):
        if snippet not in raycast:
            errors.append(f"armor surface raycast missing {snippet!r}")
    if "isOutsideWeakspotEquator" in raycast:
        errors.append("armor raycast must use its own cap rule instead of the weakspot equator")

    align_start = factory.find("function AssetFactory.alignArmorPlates")
    align_end = factory.find("function AssetFactory.spawnWeakspots", align_start)
    align = factory[align_start:align_end] if align_start >= 0 and align_end >= 0 else ""
    if align.count("plate.CFrame = surface.Frame") != 1:
        errors.append("armor alignment must move the existing logical plate exactly once")
    for forbidden in (".Size =", 'Instance.new("Part")', 'Instance.new("MeshPart")'):
        if forbidden in align:
            errors.append(f"armor alignment must not resize or duplicate hit geometry: {forbidden}")
    for snippet in (
        "child:Destroy()",
        "weldToShell(shell, plate)",
        'plate:SetAttribute("ArmorSurfaceValid", false)',
        'plate:SetAttribute("ArmorActive", false)',
        "plate.CanQuery = false",
        "plate.Transparency = 1",
        'plate:SetAttribute("ArmorSurfaceValid", true)',
        'plate:SetAttribute("ArmorSurfaceNormal", surface.Normal)',
    ):
        if snippet not in align:
            errors.append(f"armor alignment/fail-safe missing {snippet!r}")

    service = (ROOT / "src/server/HatchPoolService.lua").read_text()
    create_start = service.find("local function createBossVisual")
    create_end = service.find("local function buildEntries", create_start)
    create = service[create_start:create_end] if create_start >= 0 and create_end >= 0 else ""
    parent = create.find("model.Parent = getWorld()")
    align_call = create.find("AssetFactory.alignArmorPlates(layerModel)")
    weakspot_call = create.find("AssetFactory.spawnWeakspots(layerModel)")
    visibility_call = create.find("updateWeakspotAnchor()")
    if min(parent, align_call, weakspot_call, visibility_call) < 0 or not (
        parent < align_call < weakspot_call < visibility_call
    ):
        errors.append("armor alignment must follow world parenting and precede weakspots, visibility and targets")

    count_start = service.find("local function setArmorPlateCount")
    count_end = service.find("local function updateWeakspotAnchor", count_start)
    count = service[count_start:count_end] if count_start >= 0 and count_end >= 0 else ""
    if "local active = index <= normalized and surfaceValid" not in count:
        errors.append("failed armor raycasts must remain inactive during later combo updates")

    target_start = service.find("local function getTargetInfo")
    target_end = service.find("function HatchPoolService.getTargetInfo", target_start)
    target = service[target_start:target_end] if target_start >= 0 and target_end >= 0 else ""
    for snippet in (
        'and descendant:GetAttribute("ArmorSurfaceValid") ~= false',
        "Position = descendant.Position",
        "Size = descendant.Size",
        "CFrame = descendant.CFrame",
    ):
        if snippet not in target:
            errors.append(f"server armor targets must follow the aligned logical plate: missing {snippet!r}")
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
    armor_animation_start = factory.find("local function cancelArmorTweens")
    armor_animation_end = factory.find("local function raycastWeakspotSurface", armor_animation_start)
    if armor_animation_start < 0 or armor_animation_end < 0:
        errors.append("armor animation function boundary missing")
    else:
        armor_animation = factory[armor_animation_start:armor_animation_end]
        for forbidden in (".Size =", "CanQuery", "CFrame"):
            if forbidden in armor_animation:
                errors.append(f"armor presentation must not mutate logical hit geometry: {forbidden}")
    errors.extend(check_surface_distribution())
    if factory.count("gui.AlwaysOnTop = false") < 2:
        errors.append("Weakspot and Armor SurfaceGuis must both disable AlwaysOnTop")
    service = (ROOT / "src/server/HatchPoolService.lua").read_text()
    start = service.find("function HatchPoolService.recordArmorBlock")
    end = service.find("local function setWeakspotActive", start)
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
    if "WeakspotMath.recordHit" not in service or "AssetFactory.relocateWeakspot" not in service:
        errors.append("two-hit weakspot relocation must be wired on the server")
    if "ComboMath.getArmorPlateCount(highestCombo, GameConfig.Boss)" not in service:
        errors.append("armor visibility must follow the highest active lobby combo")
    if 'descendant:GetAttribute("ArmorActive") ~= false' not in service:
        errors.append("inactive armor plates must be excluded from server hit targets")
    client = (ROOT / "src/client/ComboHudClient.lua").read_text()
    if "ComboMath.shouldShowHud(" not in client or "updateVisibility(remaining)" not in client:
        errors.append("combo HUD must use the shared active-combo visibility contract")
    math_text = (ROOT / "src/shared/ComboMath.lua").read_text()
    start = math_text.find("function ComboMath.shouldShowHud")
    end = math_text.find("function ComboMath.canBuildCombo", start)
    if start < 0 or end < 0:
        errors.append("combo HUD visibility boundary missing")
    else:
        visibility = math_text[start:end]
        if "ComboMath.normalizeCombo(combo) > 0" not in visibility:
            errors.append("combo panel must be hidden at combo zero")
        if "(finiteNumber(remaining) or 0) > 0" not in visibility:
            errors.append("combo panel must be hidden when its timer expires")
    return errors


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = []
    for relative in REQUIRED:
        errors.extend(check_text(relative))
    errors.extend(check_visual_contracts())
    errors.extend(check_armor_alignment())
    built = False
    if args.place:
        if not args.place.is_file():
            errors.append(f"missing place: {args.place}")
        else:
            place = args.place.read_text(errors="replace")
            for snippet in (
                "WeakspotGui",
                "ArmorGui",
                "ArmorGlowOuter",
                "ArmorPresentationScale",
                "ArmorPulseScale",
                "ArmorHitFlash",
                "playArmorSpawnAnimation",
                "playArmorHitAnimation",
                "ComboSpeedSegment",
                "ComboHudGui",
                "OuterGold",
                "InnerHighlight",
                "TimerTick_",
                "CritBurst",
                "weakspotPositions",
                "ARMOR • BLOCKED",
                '"Boss_WeakspotAnchor_"',
                '"WeakspotVisual_"',
                "relocateWeakspot",
                "getArmorPlateCount",
                "chooseRespawnDirection",
                "getSpawnSurface",
                "isInSpawnCap",
                "SpawnCapExclusionFraction",
                "raycastArmorSurface",
                "alignArmorPlates",
                "ArmorSurfaceLift",
                "ArmorSurfaceValid",
                "RaycastFailed",
            ):
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
            built = not errors
    if errors:
        for error in errors:
            print(f"BOSS_VISUALS_ERROR {error}")
        return 1
    print(
        "BOSS_VISUALS_OK weakspots=5 armor_plates=3-8 respawn_hits=2 combo_zero_hidden=true "
        "distributed=true weakspot_scale=1.45 flat=true weakspot_lift=0.05 trail_threshold=1.2 "
        "audio_threshold=2 combo_bottom=true crit=true blocked=true cap_exclusion=0.1 "
        f"armor_surface_raycast=true built={str(built).lower()}"
    )
    print(
        "ARMOR_PRESENTATION_OK scale=1.45 glow=255,235,110 pop=true pulse=true hit=true "
        "hitbox_size_unchanged=true surface_raycast=true armor_lift=0.05 fail_safe=true "
        f"built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

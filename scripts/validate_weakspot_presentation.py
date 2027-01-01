import argparse
import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

REQUIRED = {
    "src/shared/GameConfig.lua": [
        "WeakspotLifetime = 8",
        "WeakspotEquatorHalfBandFraction = 0.25",
        "WeakspotVisualScale = 1.45",
        "WeakspotNativeRadius = 0.4",
        "WeakspotSurfaceLift = 0.05",
        "WeakspotPopDuration = 0.35",
        "WeakspotHitDuration = 0.18",
        "WeakspotHitScale = 1.35",
        "WeakspotPulseAmplitude = 0.035",
        "WeakspotPulseSpeed = 3",
        "SpawnCapExclusionFraction = 0.1",
    ],
    "src/shared/BossMath.lua": [
        "function BossMath.isOutsideWeakspotEquator",
        "function BossMath.getWeakspotSpawnSurface",
        "return vertical > height * fraction",
    ],
    "src/server/AssetFactory.lua": [
        "local glowColor = Color3.fromRGB(255, 235, 110)",
        "local goldColor = Color3.fromRGB(255, 215, 65)",
        "gui.AlwaysOnTop = false",
        '"WeakspotGlowOuter"',
        '"WeakspotGlowMiddle"',
        '"WeakspotGlowInner"',
        '"WeakspotFill"',
        "goldColor, 0.65)",
        '"WeakspotCoreGlow"',
        "guiStroke(outerRing, glowColor, 6, 0.05)",
        "guiStroke(innerRing, glowColor, 5, 0.05)",
        "local crossThickness = 5 / 128",
        '"WeakspotLifetimeRing"',
        '"WeakspotLifetimeScale"',
        '"WeakspotPulseScale"',
        '"WeakspotHitFlash"',
        "local hit = workspace:Raycast(origin, shell.Position - origin, params)",
        "params.FilterDescendantsInstances = { shell }",
        "BossMath.isOutsideWeakspotEquator",
        "local anchorPosition = hit.Position + normal * GameConfig.Boss.WeakspotSurfaceLift",
        "Frame = CFrame.lookAt(anchorPosition, hit.Position + normal)",
        "local diameter = 0.45 * GameConfig.Boss.WeakspotVisualScale * scale",
        "local baseSize = Vector3.new(diameter, diameter, 0.004 * scale)",
        'model:SetAttribute("RuntimeScale", scale or 3)',
        'tonumber(model:GetAttribute("RuntimeScale")) or model:GetScale()',
        'visual:SetAttribute("WeakspotSurfaceSource", "Raycast")',
        "function AssetFactory.spawnWeakspots",
        "function AssetFactory.playWeakspotSpawnAnimation",
        "TweenInfo.new(GameConfig.Boss.WeakspotPopDuration, Enum.EasingStyle.Back, Enum.EasingDirection.Out)",
        "function AssetFactory.playWeakspotHitAnimation",
        "local TweenLifecycle = require(Shared.TweenLifecycle)",
        "TweenLifecycle.cancelAll(tweens)",
        "trackWeakspotTween(visual, sizeTween, onSizeTweenComplete)",
        "trackArmorTween(plate, scaleTween, onScaleTweenComplete)",
        'if visual:GetAttribute("WeakspotActive") == false then',
        "flash.BackgroundTransparency = 0.05",
        "{ Size = baseSize * GameConfig.Boss.WeakspotHitScale }",
        "function AssetFactory.relocateWeakspot",
    ],
    "src/server/HatchPoolService.lua": [
        "activateWeakspotLayer = function",
        "AssetFactory.spawnWeakspots",
        "WeakspotMath.isExpired(state, now)",
        "hideWeakspotForRespawn(layerIndex, index, now)",
        "WeakspotMath.restartExpiration",
        "AssetFactory.playWeakspotHitAnimation",
        "weakspotTimesRemaining = weakspotTimesRemaining",
        "WeakspotHitAnimating",
        "keeping equator-excluded or invalid position inactive",
    ],
    "src/client/WeakspotVisualClient.lua": [
        "latestTimes = state.weakspotTimesRemaining or {}",
        "WeakspotVisualMath.getLifetimeFraction",
        "WeakspotVisualMath.getPulseScale",
        "workspace.DescendantAdded:Connect(register)",
        "render(os.clock())",
        'Remotes.waitFor("StateChanged")',
    ],
    "src/client/init.client.lua": [
        'InitGuard.runOptional("WeakspotVisualClient", function()',
        "WeakspotVisualClient.init()",
    ],
    "src/shared/WeakspotVisualMath.lua": [
        "function WeakspotVisualMath.getLifetimeFraction",
        "function WeakspotVisualMath.getPulseScale",
    ],
    "src/shared/RemoteSchemas.lua": [
        "weakspotTimesRemaining = optionalWeakspotTimeArray",
        "Items = { Type = \"number\", Min = 0, Max = 8 }",
    ],
    "tests/BossMath.spec.lua": [
        "function tests.weakspotEquatorAllowsOnlyMiddleHalf()",
        "function tests.configuredSpawnDirectionsStayInHeightBands()",
    ],
    "tests/WeakspotMath.spec.lua": [
        "function tests.eightSecondExpirationAndRestartAreDeterministic()",
        "function tests.respawnSkipsOutsideEquatorDirections()",
    ],
    "tests/WeakspotVisualMath.spec.lua": [
        "function tests.lifetimeFractionTracksEightSecondCountdown()",
        "function tests.pulseIsBoundedAndDeterministic()",
    ],
    "tests/RemoteSchemas.spec.lua": [
        "payload.weakspotTimesRemaining = { 8, 7, 6, 5, 4 }",
        "payload.weakspotTimesRemaining = { 8, 7, 6, 5, 9 }",
    ],
    "scripts/standalone-tests.lua": [
        "WeakspotVisualMathSpec.run(WeakspotVisualMath, GameConfig)",
    ],
    "tests/init.server.lua": [
        "WeakspotVisualMathSpec.run(WeakspotVisualMath, GameConfig)",
    ],
    "contracts/remotes_and_schemas.md": [
        "weakspotTimesRemaining = number[5]?",
        "0 und 8 Sekunden",
    ],
    "docs/weakspot_presentation_v1.md": [
        "8 Sekunden",
        "25–75 %",
        "RaycastResult",
        "0,65",
        "255, 235, 110",
        "AlwaysOnTop = false",
    ],
}

FORBIDDEN = {
    "src/server/AssetFactory.lua": [
        "local surfaceLift = 0.02",
        "Vector3.new(0.45, 0.45, thickness)",
        'model:SetAttribute("WeakspotNativeRadius", 0.275)',
    ],
    "src/client/WeakspotVisualClient.lua": [
        "InvokeServer",
        "FireServer",
        "OnServerEvent",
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
        if path.is_file():
            text = path.read_text()
            errors.extend(f"{relative}: forbidden {snippet!r}" for snippet in snippets if snippet in text)
    factory = read("src/server/AssetFactory.lua")
    start = factory.find("local function createWeakspotGui")
    end = factory.find("local function createArmorGui", start)
    if start < 0 or end < 0 or "gui.AlwaysOnTop = true" in factory[start:end]:
        errors.append("Weakspot SurfaceGui must keep AlwaysOnTop = false")
    return errors


def check_geometry() -> list[str]:
    errors = []
    config = read("src/shared/GameConfig.lua")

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
    if len(weakspots) != 12 or len(armor) != 8:
        return [f"expected 12 weakspot and 8 armor directions, found {len(weakspots)}/{len(armor)}"]
    equator_match = re.search(r"WeakspotEquatorHalfBandFraction = ([-0-9.]+)", config)
    equator = float(equator_match.group(1)) if equator_match else 0
    if equator != 0.25:
        errors.append(f"expected equator half-band 0.25, found {equator}")

    def point(direction: tuple[float, float, float], radii: tuple[float, float, float]):
        length = math.sqrt(sum(component * component for component in direction))
        unit = tuple(component / length for component in direction)
        distance = 1 / math.sqrt(sum((unit[index] / radii[index]) ** 2 for index in range(3)))
        return tuple(unit[index] * distance for index in range(3))

    imported = (2.5559523 / 2, 3.2999997 / 2, 2.5559518 / 2)
    geometries = ((imported, "imported"), ((2.5 / 2, 4.1 / 2, 2.5 / 2), "fallback"))
    for radii, label in geometries:
        full_height = 2 * radii[1]
        for index, direction in enumerate(weakspots, 1):
            position = point(direction, radii)
            if abs(position[1]) > full_height * equator + 1e-9:
                errors.append(f"{label} weakspot direction {index} is outside 25–75% height")
        for index, direction in enumerate(armor, 1):
            position = point(direction, radii)
            if abs(position[1]) / radii[1] >= 0.8 - 1e-9:
                errors.append(f"{label} armor direction {index} remains in a 10% cap")

    weakspot_points = [point(direction, imported) for direction in weakspots]
    armor_points = [point(direction, imported) for direction in armor]
    for first in range(5):
        for second in range(first + 1, 5):
            if math.dist(weakspot_points[first], weakspot_points[second]) < 0.8:
                errors.append(f"initial weakspots {first + 1}/{second + 1} overlap")
    for first in range(12):
        for second in range(first + 1, 12):
            if math.dist(weakspot_points[first], weakspot_points[second]) < 0.66:
                errors.append(f"weakspot directions {first + 1}/{second + 1} overlap at 1.45x size")
    for first in range(8):
        for second in range(first + 1, 8):
            if math.dist(armor_points[first], armor_points[second]) < 0.8:
                errors.append(f"armor plates {first + 1}/{second + 1} overlap")
    for weakspot in range(5):
        for armor_index in range(8):
            if math.dist(weakspot_points[weakspot], armor_points[armor_index]) < 0.8:
                errors.append(f"initial weakspot {weakspot + 1} overlaps armor {armor_index + 1}")
    return errors


def check_wiring() -> list[str]:
    errors = []
    service = read("src/server/HatchPoolService.lua")
    start = service.find("local function createBossVisual")
    end = service.find("local function buildEntries", start)
    block = service[start:end] if start >= 0 and end >= 0 else ""
    parent = block.find("model.Parent = getWorld()")
    spawn = block.find("AssetFactory.spawnWeakspots")
    if parent < 0 or spawn < 0 or spawn < parent:
        errors.append("weakspot raycasts must run after the scaled egg is parented to the world")
    schemas = read("src/shared/RemoteSchemas.lua")
    start = schemas.find("local optionalWeakspotTimeArray")
    end = schemas.find("local emptyPayload", start)
    block = schemas[start:end] if start >= 0 and end >= 0 else ""
    for snippet in ("MinItems = 5", "MaxItems = 5", "Min = 0, Max = 8", "Optional = true"):
        if snippet not in block:
            errors.append(f"weakspot time schema missing {snippet!r}")
    return errors


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = check_required()
    if not errors:
        errors.extend(check_geometry())
        errors.extend(check_wiring())
    built = False
    if args.place:
        if not args.place.is_file():
            errors.append(f"missing place: {args.place}")
        else:
            place = args.place.read_text(errors="replace")
            for snippet in (
                "WeakspotVisualClient",
                "WeakspotVisualMath",
                "WeakspotLifetimeRing",
                "WeakspotGlowOuter",
                "WeakspotHitFlash",
                "weakspotTimesRemaining",
                "getWeakspotSpawnSurface",
                "workspace:Raycast(origin, shell.Position - origin, params)",
                "CFrame.lookAt(anchorPosition, hit.Position + normal)",
                "WeakspotEquatorHalfBandFraction",
                "WeakspotLifetime = 8",
            ):
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
            built = not errors
    if errors:
        for error in errors:
            print(f"WEAKSPOT_PRESENTATION_ERROR {error}")
        return 1
    print(
        "WEAKSPOT_PRESENTATION_OK lifetime=8 equator=0.25 raycast=true scale=1.45 "
        "glow=255,235,110 fill=0.65 pop=true hit=true pulse=true "
        f"built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

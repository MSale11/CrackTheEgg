import argparse
import json
import math
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def number_value(raw):
    value = float(raw)
    return int(value) if value.is_integer() else value


def read_config():
    text = (ROOT / "src" / "shared" / "GameConfig.lua").read_text(encoding="utf-8")
    section_match = re.search(r"GalleryIslands = \{\n(.*?)\n    \},", text, re.DOTALL)
    if not section_match:
        raise RuntimeError("Missing GameConfig.World.GalleryIslands")
    section = section_match.group(1)

    def number(key, source=text):
        match = re.search(rf"\b{re.escape(key)} = (-?[0-9.]+)", source)
        if not match:
            raise RuntimeError(f"Missing config value: {key}")
        return number_value(match.group(1))

    angles_match = re.search(r"Angles = \{([^}]+)\}", section)
    boss_section_match = re.search(r"\n  Boss = \{\n(.*?)\n  \},", text, re.DOTALL)
    if not boss_section_match:
        raise RuntimeError("Missing GameConfig.Boss")
    boss_section = boss_section_match.group(1)
    boss_position_match = re.search(
        r"PlatformPosition = \{ X = (-?[0-9.]+), Y = (-?[0-9.]+), Z = (-?[0-9.]+) \}",
        boss_section,
    )
    if not angles_match or not boss_position_match:
        raise RuntimeError("Missing gallery angles or boss platform position")
    return {
        "main_radius": number("MainPlatformRadius"),
        "orbit_radius": number("OrbitRadius", section),
        "platform_radius": number("PlatformRadius", section),
        "top_y": number("PlatformTopY", section),
        "bridge_width": number("BridgeWidth", section),
        "bridge_thickness": number("BridgeThickness", section),
        "bridge_overlap": number("BridgeOverlap", section),
        "angles": [number_value(value.strip()) for value in angles_match.group(1).split(",")],
        "egg_center": number("EggGapCenterAngle", section),
        "egg_half_angle": number("EggGapHalfAngle", section),
        "boss_x": number_value(boss_position_match.group(1)),
        "boss_z": number_value(boss_position_match.group(3)),
        "boss_radius": number("PlatformRadius", boss_section),
    }


def angular_distance(first, second):
    return abs((first - second + 180) % 360 - 180)


def geometry(config):
    start = config["main_radius"] - config["bridge_overlap"]
    end = config["orbit_radius"] - config["platform_radius"] + config["bridge_overlap"]
    if config["orbit_radius"] <= config["platform_radius"]:
        raise RuntimeError("Gallery platform radius must be smaller than its orbit")
    positions = []
    for angle in config["angles"]:
        radians = math.radians(angle)
        positions.append((math.cos(radians) * config["orbit_radius"], math.sin(radians) * config["orbit_radius"]))
    minimum_gap = math.inf
    for index, first in enumerate(positions):
        for second in positions[index + 1 :]:
            minimum_gap = min(minimum_gap, math.dist(first, second) - 2 * config["platform_radius"])
    minimum_boss_clearance = min(
        math.hypot(x - config["boss_x"], z - config["boss_z"])
        - config["platform_radius"]
        - config["boss_radius"]
        for x, z in positions
    )
    island_half_angle = math.degrees(math.asin(config["platform_radius"] / config["orbit_radius"]))
    minimum_island_egg_clearance = min(
        angular_distance(angle, config["egg_center"]) - island_half_angle for angle in config["angles"]
    )
    minimum_bridge_egg_clearance = math.inf
    for angle in config["angles"]:
        radians = math.radians(angle)
        cosine = math.cos(radians)
        sine = math.sin(radians)
        maximum_deviation = 0.0
        for radial_distance in (start, end):
            for tangent_offset in (-config["bridge_width"] / 2, config["bridge_width"] / 2):
                x = cosine * radial_distance - sine * tangent_offset
                z = sine * radial_distance + cosine * tangent_offset
                corner_angle = math.degrees(math.atan2(z, x))
                maximum_deviation = max(maximum_deviation, angular_distance(corner_angle, angle))
        clearance = angular_distance(angle, config["egg_center"]) - maximum_deviation
        minimum_bridge_egg_clearance = min(minimum_bridge_egg_clearance, clearance)
    minimum_egg_clearance = min(minimum_island_egg_clearance, minimum_bridge_egg_clearance)
    return {
        "start": start,
        "end": end,
        "center": (start + end) / 2,
        "length": end - start,
        "positions": positions,
        "minimum_gap": minimum_gap,
        "minimum_boss_clearance": minimum_boss_clearance,
        "minimum_egg_clearance": minimum_egg_clearance,
        "clear_egg_gap": minimum_egg_clearance * 2,
    }


def require(errors, condition, message):
    if not condition:
        errors.append(message)


def close(errors, actual, expected, message, tolerance=0.000001):
    if not math.isclose(actual, expected, rel_tol=0, abs_tol=tolerance):
        errors.append(f"{message}: expected {expected}, got {actual}")


def check_source(config, layout, errors):
    project = json.loads((ROOT / "default.project.json").read_text(encoding="utf-8"))
    world = project["tree"]["Workspace"]["ColossusHatch-World"]
    require(errors, world.get("GalleryIslands", {}).get("$path") == "assets/runtime/GalleryIslands.model.json", "Rojo GalleryIslands path mismatch")
    math_text = (ROOT / "src" / "shared" / "GalleryLayoutMath.lua").read_text(encoding="utf-8")
    for snippet in (
        "function GalleryLayoutMath.getIsland",
        "function GalleryLayoutMath.getBridge",
        "function GalleryLayoutMath.getBridgeFootprint",
        "function GalleryLayoutMath.getAngularDistance",
        "function GalleryLayoutMath.isInEggGap",
    ):
        require(errors, snippet in math_text, f"Missing layout function: {snippet}")

    path = ROOT / "assets" / "runtime" / "GalleryIslands.model.json"
    require(errors, path.is_file(), "GalleryIslands.model.json is missing")
    if not path.is_file():
        return
    model = json.loads(path.read_text(encoding="utf-8"))
    require(errors, model.get("ClassName") == "Folder", "Gallery root is not a Folder")
    islands = model.get("Children", [])
    require(errors, len(islands) == 8, f"Expected 8 islands, got {len(islands)}")
    require(errors, len(config["angles"]) == 8, "Config does not contain eight angles")
    for index, angle in enumerate(config["angles"], 1):
        if index > len(islands):
            break
        suffix = f"{index:02d}"
        island = islands[index - 1]
        require(errors, island.get("Name") == f"GalleryIsland_{suffix}", f"Island name mismatch at {suffix}")
        require(errors, island.get("ClassName") == "Model", f"Island {suffix} is not a Model")
        attributes = island.get("attributes", {})
        require(errors, attributes.get("GalleryIndex", {}).get("Float64") == index, f"GalleryIndex mismatch at {suffix}")
        require(errors, attributes.get("ReservedForGallery", {}).get("Bool") is True, f"ReservedForGallery missing at {suffix}")
        require(errors, attributes.get("StaticWorld", {}).get("Bool") is True, f"StaticWorld missing at {suffix}")
        close(errors, attributes.get("Angle", {}).get("Float64", math.nan), angle, f"Angle mismatch at {suffix}")
        children = island.get("Children", [])
        require(errors, len(children) == 2, f"Island {suffix} must contain exactly platform and bridge")
        if len(children) != 2:
            continue
        platform, bridge = children
        require(errors, platform.get("Name") == f"GalleryPlatform_{suffix}", f"Platform name mismatch at {suffix}")
        require(errors, bridge.get("Name") == f"GalleryBridge_{suffix}", f"Bridge name mismatch at {suffix}")
        require(errors, platform.get("Properties", {}).get("Shape") == "Cylinder", f"Platform shape mismatch at {suffix}")
        require(errors, platform.get("Properties", {}).get("Size") == [2, config["platform_radius"] * 2, config["platform_radius"] * 2], f"Platform size mismatch at {suffix}")
        require(errors, bridge.get("Properties", {}).get("Size") == [config["bridge_width"], config["bridge_thickness"], layout["length"]], f"Bridge size mismatch at {suffix}")
        for name, part in (("platform", platform), ("bridge", bridge)):
            properties = part.get("Properties", {})
            require(errors, properties.get("Anchored") is True, f"{name} {suffix} is not anchored")
            require(errors, properties.get("CanCollide") is True, f"{name} {suffix} is not collidable")
            require(errors, properties.get("CanQuery") is True, f"{name} {suffix} is not queryable")
            require(errors, properties.get("CanTouch") is True, f"{name} {suffix} is not touchable")
        target = attributes.get("Rojo_Target_PrimaryPart")
        require(errors, target == f"GalleryIsland_{suffix}PrimaryPart", f"PrimaryPart target mismatch at {suffix}")
        require(errors, platform.get("attributes", {}).get("Rojo_Id") == target, f"PrimaryPart link mismatch at {suffix}")
        radians = math.radians(angle)
        expected_x = math.cos(radians) * config["orbit_radius"]
        expected_z = math.sin(radians) * config["orbit_radius"]
        platform_frame = platform["Properties"]["CFrame"]
        close(errors, platform_frame[0], expected_x, f"Platform X mismatch at {suffix}", 0.000001)
        close(errors, platform_frame[1], config["top_y"] - 1, f"Platform Y mismatch at {suffix}")
        close(errors, platform_frame[2], expected_z, f"Platform Z mismatch at {suffix}", 0.000001)
        bridge_frame = bridge["Properties"]["CFrame"]
        close(errors, bridge_frame[0], math.cos(radians) * layout["center"], f"Bridge X mismatch at {suffix}", 0.000001)
        close(errors, bridge_frame[1], config["top_y"] - config["bridge_thickness"] / 2, f"Bridge Y mismatch at {suffix}")
        close(errors, bridge_frame[2], math.sin(radians) * layout["center"], f"Bridge Z mismatch at {suffix}", 0.000001)
        rotation = bridge_frame[3:]
        close(errors, rotation[2], math.cos(radians), f"Bridge radial X rotation mismatch at {suffix}")
        close(errors, rotation[5], 0, f"Bridge radial Y rotation mismatch at {suffix}")
        close(errors, rotation[8], math.sin(radians), f"Bridge radial Z rotation mismatch at {suffix}")
        require(errors, not angular_distance(angle, config["egg_center"]) < config["egg_half_angle"], f"Island {suffix} blocks the egg axis")
    require(errors, layout["start"] > 0 and layout["end"] > layout["start"], "Invalid bridge radii")
    require(errors, layout["minimum_gap"] > 0, "Gallery islands overlap")
    require(errors, layout["minimum_boss_clearance"] > 0, "Gallery island overlaps boss platform")
    require(
        errors,
        layout["minimum_egg_clearance"] >= config["egg_half_angle"],
        "Gallery island or bridge footprints block the configured egg sector",
    )


def xml_name(item):
    if item is None:
        return None
    node = item.find("Properties/string[@name='Name']")
    return node.text if node is not None else None


def xml_bool(item, name):
    node = item.find(f"Properties/bool[@name='{name}']")
    return node is not None and node.text == "true"


def xml_vector(item, name):
    node = item.find(f"Properties/Vector3[@name='{name}']")
    if node is None:
        return None
    return tuple(float(node.find(axis).text) for axis in ("X", "Y", "Z"))


def xml_frame(item):
    node = item.find("Properties/CoordinateFrame[@name='CFrame']")
    if node is None:
        return None
    keys = ("X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22")
    return {key: float(node.find(key).text) for key in keys}


def check_built(config, layout, place, errors):
    try:
        root = ET.parse(place).getroot()
    except (ET.ParseError, OSError) as error:
        errors.append(f"Cannot parse built place: {error}")
        return
    folder = next(
        (
            item
            for item in root.iter("Item")
            if item.attrib.get("class") == "Folder" and xml_name(item) == "GalleryIslands"
        ),
        None,
    )
    require(errors, folder is not None, "Built GalleryIslands folder is missing")
    if folder is None:
        return
    parents = {child: parent for parent in root.iter() for child in parent}
    require(errors, xml_name(parents.get(folder)) == "ColossusHatch-World", "GalleryIslands is outside ColossusHatch-World")
    islands = list(folder.findall("Item"))
    require(errors, len(islands) == 8, f"Built folder must contain exactly 8 models, got {len(islands)}")
    require(errors, not folder.findall(".//Item[@class='SpawnLocation']"), "Gallery islands must not add spawn locations")
    require(errors, not folder.findall(".//Item[@class='ProximityPrompt']"), "Gallery islands must not add prompts")
    require(
        errors,
        layout["minimum_egg_clearance"] >= config["egg_half_angle"],
        "Built gallery footprints block the configured egg sector",
    )
    for index, angle in enumerate(config["angles"], 1):
        if index > len(islands):
            break
        suffix = f"{index:02d}"
        island = islands[index - 1]
        require(errors, xml_name(island) == f"GalleryIsland_{suffix}", f"Built island name mismatch at {suffix}")
        require(errors, island.attrib.get("class") == "Model", f"Built island {suffix} is not a Model")
        require(errors, island.find("Properties/BinaryString[@name='AttributesSerialize']") is not None, f"Built attributes missing at {suffix}")
        children = list(island.findall("Item"))
        require(errors, len(children) == 2, f"Built island {suffix} must contain exactly two parts")
        if len(children) != 2:
            continue
        platform, bridge = children
        require(errors, xml_name(platform) == f"GalleryPlatform_{suffix}", f"Built platform name mismatch at {suffix}")
        require(errors, xml_name(bridge) == f"GalleryBridge_{suffix}", f"Built bridge name mismatch at {suffix}")
        primary = island.find("Properties/Ref[@name='PrimaryPart']")
        require(errors, primary is not None and primary.text == platform.attrib.get("referent"), f"Built PrimaryPart mismatch at {suffix}")
        require(errors, xml_vector(platform, "size") == (2, config["platform_radius"] * 2, config["platform_radius"] * 2), f"Built platform size mismatch at {suffix}")
        require(errors, xml_vector(bridge, "size") == (config["bridge_width"], config["bridge_thickness"], layout["length"]), f"Built bridge size mismatch at {suffix}")
        for name, part in (("platform", platform), ("bridge", bridge)):
            require(errors, xml_bool(part, "Anchored"), f"Built {name} {suffix} is not anchored")
            require(errors, xml_bool(part, "CanCollide"), f"Built {name} {suffix} is not collidable")
            require(errors, xml_bool(part, "CanQuery"), f"Built {name} {suffix} is not queryable")
            require(errors, xml_bool(part, "CanTouch"), f"Built {name} {suffix} is not touchable")
        radians = math.radians(angle)
        platform_frame = xml_frame(platform)
        bridge_frame = xml_frame(bridge)
        if platform_frame and bridge_frame:
            close(errors, platform_frame["X"], math.cos(radians) * config["orbit_radius"], f"Built platform X mismatch at {suffix}", 0.0001)
            close(errors, platform_frame["Z"], math.sin(radians) * config["orbit_radius"], f"Built platform Z mismatch at {suffix}", 0.0001)
            close(errors, bridge_frame["X"], math.cos(radians) * layout["center"], f"Built bridge X mismatch at {suffix}", 0.0001)
            close(errors, bridge_frame["Z"], math.sin(radians) * layout["center"], f"Built bridge Z mismatch at {suffix}", 0.0001)
            close(errors, bridge_frame["R02"], math.cos(radians), f"Built bridge R02 mismatch at {suffix}", 0.0001)
            close(errors, bridge_frame["R12"], 0, f"Built bridge R12 mismatch at {suffix}", 0.0001)
            close(errors, bridge_frame["R22"], math.sin(radians), f"Built bridge R22 mismatch at {suffix}", 0.0001)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    config = read_config()
    layout = geometry(config)
    errors = []
    if args.place:
        check_built(config, layout, args.place, errors)
    else:
        check_source(config, layout, errors)
    if errors:
        for error in errors:
            print(f"ERROR: {error}", file=sys.stderr)
        return 1
    print(
        f"GALLERY_ISLANDS_OK islands=8 bridges=8 orbit={config['orbit_radius']} "
        f"platform_radius={config['platform_radius']} bridge_length={layout['length']} "
        f"egg_gap={config['egg_half_angle'] * 2} clear_egg_gap={layout['clear_egg_gap']:.6f} "
        f"min_island_gap={layout['minimum_gap']:.6f} "
        f"min_boss_clearance={layout['minimum_boss_clearance']:.6f} "
        f"built={str(args.place is not None).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

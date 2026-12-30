import json
import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RUNTIME_DIR = ROOT / "assets" / "runtime"
CONFIG_TEXT = (ROOT / "src" / "shared" / "GameConfig.lua").read_text(encoding="utf-8")
BOSS_RADIUS = 90
BOSS_CENTER = (0, 0, -330)


def number_value(raw):
    value = float(raw)
    return int(value) if value.is_integer() else value


def config_number(key, default=None):
    match = re.search(rf"\b{re.escape(key)} = (-?[0-9.]+)", CONFIG_TEXT)
    if not match:
        if default is not None:
            return default
        raise RuntimeError(f"Missing config value: {key}")
    return number_value(match.group(1))


GALLERY_MATCH = re.search(r"GalleryIslands = \{\n(.*?)\n    \},", CONFIG_TEXT, re.DOTALL)
if not GALLERY_MATCH:
    raise RuntimeError("Missing GameConfig.World.GalleryIslands")
GALLERY_SECTION = GALLERY_MATCH.group(1)


def gallery_number(key):
    match = re.search(rf"\b{re.escape(key)} = (-?[0-9.]+)", GALLERY_SECTION)
    if not match:
        raise RuntimeError(f"Missing gallery config value: {key}")
    return number_value(match.group(1))


MAIN_RADIUS = config_number("MainPlatformRadius", 180)
GALLERY_ORBIT_RADIUS = gallery_number("OrbitRadius")
GALLERY_PLATFORM_RADIUS = gallery_number("PlatformRadius")
GALLERY_TOP_Y = gallery_number("PlatformTopY")
GALLERY_BRIDGE_WIDTH = gallery_number("BridgeWidth")
GALLERY_BRIDGE_THICKNESS = gallery_number("BridgeThickness")
GALLERY_BRIDGE_OVERLAP = gallery_number("BridgeOverlap")
GALLERY_EGG_GAP_CENTER = gallery_number("EggGapCenterAngle")
GALLERY_EGG_GAP_HALF_ANGLE = gallery_number("EggGapHalfAngle")
GALLERY_ANGLES_MATCH = re.search(r"Angles = \{([^}]+)\}", GALLERY_SECTION)
if not GALLERY_ANGLES_MATCH:
    raise RuntimeError("Missing gallery angles")
GALLERY_ANGLES = [number_value(value.strip()) for value in GALLERY_ANGLES_MATCH.group(1).split(",")]


def color(red, green, blue):
    return [red / 255, green / 255, blue / 255]


def cframe(position, upright=False):
    rotation = [0, -1, 0, 1, 0, 0, 0, 0, 1] if upright else [1, 0, 0, 0, 1, 0, 0, 0, 1]
    return list(position) + rotation


def part(name, shape, size, position, rgb, collidable, upright=False, class_name="Part", extra=None):
    properties = {
        "Size": list(size),
        "CFrame": cframe(position, upright),
        "Color": color(*rgb),
        "Anchored": True,
        "CanCollide": collidable,
        "CanQuery": collidable,
        "CanTouch": collidable,
    }
    if shape is not None:
        properties["Shape"] = shape
    if extra:
        properties.update(extra)
    return {
        "Name": name,
        "ClassName": class_name,
        "Properties": properties,
        "Children": [],
    }


def radial_cframe(position, angle):
    radians = math.radians(angle)
    cosine = math.cos(radians)
    sine = math.sin(radians)
    rotation = [sine, 0, cosine, 0, 1, 0, -cosine, 0, sine]
    return list(position) + rotation


def angular_distance(first, second):
    return abs((first - second + 180) % 360 - 180)


def set_primary_part(model, base_name):
    target_id = model["Name"] + "PrimaryPart"
    properties = model.get("Properties", {})
    attributes = properties.pop("Attributes", {})
    attributes["Rojo_Target_PrimaryPart"] = target_id
    model["attributes"] = attributes
    base = next(child for child in model["Children"] if child["Name"] == base_name)
    base_properties = base.get("Properties", {})
    base_attributes = base_properties.pop("Attributes", {})
    base_attributes["Rojo_Id"] = target_id
    base["attributes"] = base_attributes


def gallery_islands():
    if len(GALLERY_ANGLES) != 8 or len(set(GALLERY_ANGLES)) != 8:
        raise RuntimeError("Gallery layout requires eight unique angles")
    if (
        GALLERY_BRIDGE_OVERLAP < 0
        or GALLERY_BRIDGE_OVERLAP >= GALLERY_PLATFORM_RADIUS
        or GALLERY_PLATFORM_RADIUS >= GALLERY_ORBIT_RADIUS
        or GALLERY_BRIDGE_WIDTH <= 0
        or GALLERY_BRIDGE_THICKNESS <= 0
    ):
        raise RuntimeError("Invalid gallery platform or bridge dimensions")
    start_radius = MAIN_RADIUS - GALLERY_BRIDGE_OVERLAP
    end_radius = GALLERY_ORBIT_RADIUS - GALLERY_PLATFORM_RADIUS + GALLERY_BRIDGE_OVERLAP
    if start_radius <= 0 or end_radius <= start_radius:
        raise RuntimeError("Invalid gallery bridge radii")
    island_half_angle = math.degrees(math.asin(GALLERY_PLATFORM_RADIUS / GALLERY_ORBIT_RADIUS))
    for index, angle in enumerate(GALLERY_ANGLES):
        island_clearance = angular_distance(angle, GALLERY_EGG_GAP_CENTER) - island_half_angle
        if island_clearance < GALLERY_EGG_GAP_HALF_ANGLE:
            raise RuntimeError(f"Gallery island {index + 1} blocks the egg axis")
        for other_index in range(index):
            other_angle = GALLERY_ANGLES[other_index]
            center_distance = math.sqrt(
                2 * GALLERY_ORBIT_RADIUS * GALLERY_ORBIT_RADIUS * (1 - math.cos(math.radians(angle - other_angle)))
            )
            if center_distance <= GALLERY_PLATFORM_RADIUS * 2:
                raise RuntimeError(f"Gallery islands {other_index + 1} and {index + 1} overlap")
    models = []
    bridge_length = end_radius - start_radius
    center_radius = (start_radius + end_radius) / 2
    for index, angle in enumerate(GALLERY_ANGLES, 1):
        radians = math.radians(angle)
        cosine = math.cos(radians)
        sine = math.sin(radians)
        island_x = cosine * GALLERY_ORBIT_RADIUS
        island_z = sine * GALLERY_ORBIT_RADIUS
        boss_distance = math.hypot(island_x - BOSS_CENTER[0], island_z - BOSS_CENTER[2])
        if boss_distance <= GALLERY_PLATFORM_RADIUS + BOSS_RADIUS:
            raise RuntimeError(f"Gallery island {index} overlaps the boss platform")
        suffix = f"{index:02d}"
        platform = part(
            f"GalleryPlatform_{suffix}",
            "Cylinder",
            (2, GALLERY_PLATFORM_RADIUS * 2, GALLERY_PLATFORM_RADIUS * 2),
            (island_x, GALLERY_TOP_Y - 1, island_z),
            (87, 128, 104),
            True,
            True,
            extra={"Material": "Grass"},
        )
        bridge = part(
            f"GalleryBridge_{suffix}",
            "Block",
            (GALLERY_BRIDGE_WIDTH, GALLERY_BRIDGE_THICKNESS, bridge_length),
            (cosine * center_radius, GALLERY_TOP_Y - GALLERY_BRIDGE_THICKNESS / 2, sine * center_radius),
            (134, 96, 67),
            True,
            extra={"Material": "Metal"},
        )
        bridge["Properties"]["CFrame"] = radial_cframe(
            (cosine * center_radius, GALLERY_TOP_Y - GALLERY_BRIDGE_THICKNESS / 2, sine * center_radius),
            angle,
        )
        model = {
            "Name": f"GalleryIsland_{suffix}",
            "ClassName": "Model",
            "Properties": {
                "Attributes": {
                    "GalleryIndex": {"Float64": index},
                    "ReservedForGallery": {"Bool": True},
                    "StaticWorld": {"Bool": True},
                    "Angle": {"Float64": angle},
                }
            },
            "Children": [platform, bridge],
        }
        set_primary_part(model, f"GalleryPlatform_{suffix}")
        models.append(model)
    return {
        "ClassName": "Folder",
        "Properties": {},
        "Children": models,
    }


def platform_children(radius, center=(0, 0, 0), top_rgb=(57, 191, 167), accent_rgb=(39, 229, 242), material="Grass", include_spawn=False, glow_count=24):
    cx, cy, cz = center
    children = [
        part(
            "PlatformTop",
            "Cylinder",
            (2, radius * 2, radius * 2),
            (cx, cy - 1, cz),
            top_rgb,
            True,
            True,
            extra={"Material": material},
        )
    ]
    if include_spawn:
        children.append(part(
            "StarterSpawn",
            None,
            (6, 1, 6),
            (cx, cy + 0.5, cz),
            (247, 200, 67),
            True,
            class_name="SpawnLocation",
            extra={"Neutral": True, "Enabled": True, "Duration": 0},
        ))
    children.extend([
        part(
            "FloatingRock",
            "Cylinder",
            (10, radius * 1.6, radius * 1.6),
            (cx, cy - 7, cz),
            (59, 66, 98),
            False,
            True,
            extra={"Material": "Rock"},
        ),
        part(
            "RockTip",
            "Cylinder",
            (12, radius * 0.5, radius * 0.5),
            (cx, cy - 17, cz),
            (59, 66, 98),
            False,
            True,
            extra={"Material": "Rock"},
        ),
    ])
    for index in range(glow_count):
        angle = index * math.tau / glow_count
        children.append(part(
            "PlatformGlow",
            "Ball",
            (0.5, 0.5, 0.5),
            (cx + math.cos(angle) * radius * 0.9, cy + 0.15, cz + math.sin(angle) * radius * 0.9),
            accent_rgb,
            False,
            extra={"Material": "Neon"},
        ))
    for index in range(16):
        angle = index * math.tau / 16
        children.append(part(
            "RailPost",
            "Block",
            (0.35, 2.5, 0.35),
            (cx + math.cos(angle) * radius * 0.88, cy + 1.25, cz + math.sin(angle) * radius * 0.88),
            (247, 200, 67),
            False,
            extra={"Material": "Metal"},
        ))
    return children


def write_model(filename, children):
    path = RUNTIME_DIR / filename
    model = {
        "ClassName": "Model",
        "Properties": {},
        "Children": children,
    }
    path.write_text(json.dumps(model, indent=2) + "\n", encoding="utf-8")
    return path


RUNTIME_DIR.mkdir(parents=True, exist_ok=True)
main_path = write_model(
    "StarterPlatform.model.json",
    platform_children(MAIN_RADIUS, include_spawn=True),
)
boss_path = write_model(
    "BossPlatform.model.json",
    platform_children(
        BOSS_RADIUS,
        center=BOSS_CENTER,
        top_rgb=(139, 92, 246),
        accent_rgb=(244, 114, 208),
        material="Metal",
        glow_count=32,
    ),
)

gallery_path = RUNTIME_DIR / "GalleryIslands.model.json"
gallery_path.write_text(json.dumps(gallery_islands(), indent=2) + "\n", encoding="utf-8")

main = json.loads(main_path.read_text(encoding="utf-8"))
boss = json.loads(boss_path.read_text(encoding="utf-8"))
gallery = json.loads(gallery_path.read_text(encoding="utf-8"))
main_top = main["Children"][0]
boss_top = boss["Children"][0]
assert main_top["Properties"]["Size"] == [2, MAIN_RADIUS * 2, MAIN_RADIUS * 2]
assert main_top["Properties"]["CFrame"][:3] == [0, -1, 0]
assert main_top["Properties"]["CanCollide"] is True
assert any(child["ClassName"] == "SpawnLocation" for child in main["Children"])
assert boss_top["Properties"]["Size"] == [2, BOSS_RADIUS * 2, BOSS_RADIUS * 2]
assert boss_top["Properties"]["CFrame"][:3] == [0, -1, -330]
assert boss_top["Properties"]["CanCollide"] is True
assert not any(child["ClassName"] == "SpawnLocation" for child in boss["Children"])
assert gallery["ClassName"] == "Folder"
assert len(gallery["Children"]) == 8
bridge_length = GALLERY_ORBIT_RADIUS - GALLERY_PLATFORM_RADIUS + GALLERY_BRIDGE_OVERLAP - (MAIN_RADIUS - GALLERY_BRIDGE_OVERLAP)
for index, (model, angle) in enumerate(zip(gallery["Children"], GALLERY_ANGLES), 1):
    suffix = f"{index:02d}"
    assert model["Name"] == f"GalleryIsland_{suffix}"
    assert model["ClassName"] == "Model"
    assert len(model["Children"]) == 2
    platform, bridge = model["Children"]
    assert platform["Name"] == f"GalleryPlatform_{suffix}"
    assert platform["Properties"]["Size"] == [2, GALLERY_PLATFORM_RADIUS * 2, GALLERY_PLATFORM_RADIUS * 2]
    assert platform["Properties"]["CanCollide"] is True
    assert bridge["Name"] == f"GalleryBridge_{suffix}"
    assert bridge["Properties"]["Size"] == [GALLERY_BRIDGE_WIDTH, GALLERY_BRIDGE_THICKNESS, bridge_length]
    assert bridge["Properties"]["CanCollide"] is True
    assert model["attributes"]["GalleryIndex"]["Float64"] == index
    assert model["attributes"]["ReservedForGallery"]["Bool"] is True
    assert model["attributes"]["StaticWorld"]["Bool"] is True
    assert model["attributes"]["Angle"]["Float64"] == angle
    assert platform["attributes"]["Rojo_Id"] == model["attributes"]["Rojo_Target_PrimaryPart"]
    rotation = bridge["Properties"]["CFrame"][3:]
    radians = math.radians(angle)
    assert math.isclose(rotation[2], math.cos(radians), abs_tol=1e-9)
    assert math.isclose(rotation[5], 0, abs_tol=1e-9)
    assert math.isclose(rotation[8], math.sin(radians), abs_tol=1e-9)
print(f"RUNTIME_PLATFORMS_OK {main_path} {boss_path}")
print(
    f"GALLERY_ISLANDS_GENERATED_OK islands=8 bridges=8 orbit={GALLERY_ORBIT_RADIUS} "
    f"platform_radius={GALLERY_PLATFORM_RADIUS} bridge_length={bridge_length} "
    f"egg_gap={GALLERY_EGG_GAP_HALF_ANGLE * 2}"
)

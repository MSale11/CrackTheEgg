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

TERRACE_MATCH = re.search(r"MainTerrace = \{\n(.*?)\n    \},", CONFIG_TEXT, re.DOTALL)
STATION_MATCH = re.search(r"\n  Station = \{\n(.*?)\n  \},", CONFIG_TEXT, re.DOTALL)
if not TERRACE_MATCH or not STATION_MATCH:
    raise RuntimeError("Missing MainTerrace or Station config")
TERRACE_SECTION = TERRACE_MATCH.group(1)
STATION_SECTION = STATION_MATCH.group(1)


def section_number(section, key):
    match = re.search(rf"\b{re.escape(key)} = (-?[0-9.]+)", section)
    if not match:
        raise RuntimeError(f"Missing config value: {key}")
    return number_value(match.group(1))


def section_numbers(section, key):
    match = re.search(rf"\b{re.escape(key)} = \{{([^}}]+)\}}", section)
    if not match:
        raise RuntimeError(f"Missing config list: {key}")
    return [number_value(value.strip()) for value in match.group(1).split(",")]


def station_front(section, distance=22):
    match = re.search(rf"\n  {re.escape(section)} = \{{\n(.*?)\n  \}},", CONFIG_TEXT, re.DOTALL)
    if not match:
        raise RuntimeError(f"Missing station config: {section}")
    body = match.group(1)
    position = re.search(r"Position = \{ X = (-?[0-9.]+), Y = (-?[0-9.]+), Z = (-?[0-9.]+) \}", body)
    rotation = re.search(r"\bRotationY = (-?[0-9.]+)", body)
    if not position or not rotation:
        raise RuntimeError(f"Missing station position or rotation: {section}")
    x, _, z = (float(value) for value in position.groups())
    radians = math.radians(float(rotation.group(1)))
    return (x - math.sin(radians) * distance, z - math.cos(radians) * distance)


TERRACE_CENTER_X = section_number(TERRACE_SECTION, "CenterX")
TERRACE_CENTER_Z = section_number(TERRACE_SECTION, "CenterZ")
TERRACE_WIDTH = section_number(TERRACE_SECTION, "Width")
TERRACE_DEPTH = section_number(TERRACE_SECTION, "Depth")
TERRACE_FRONT_Z = TERRACE_CENTER_Z + TERRACE_DEPTH / 2
TERRACE_BACK_Z = TERRACE_CENTER_Z - TERRACE_DEPTH / 2
TERRACE_TOP_Y = section_number(TERRACE_SECTION, "TopY")
CENTER_STAIR_WIDTH = section_number(TERRACE_SECTION, "CenterStairWidth")
CENTER_STAIR_RUN = section_number(TERRACE_SECTION, "CenterStairRun")
CENTER_STAIR_STEPS = int(section_number(TERRACE_SECTION, "CenterStairSteps"))
SIDE_STAIR_OFFSET_X = section_number(TERRACE_SECTION, "SideStairOffsetX")
SIDE_STAIR_WIDTH = section_number(TERRACE_SECTION, "SideStairWidth")
SIDE_STAIR_RUN = section_number(TERRACE_SECTION, "SideStairRun")
SIDE_STAIR_STEPS = int(section_number(TERRACE_SECTION, "SideStairSteps"))
FOUNTAIN_X = section_number(TERRACE_SECTION, "FountainX")
FOUNTAIN_Z = section_number(TERRACE_SECTION, "FountainZ")
FOUNTAIN_RADIUS = section_number(TERRACE_SECTION, "FountainRadius")
FOUNTAIN_PLAZA_RADIUS = section_number(TERRACE_SECTION, "FountainPlazaRadius")
BRANCH_PATH_WIDTH = section_number(TERRACE_SECTION, "BranchPathWidth")
CROSS_PATH_WIDTH = section_number(TERRACE_SECTION, "CrossPathWidth")
SPAWN_X = section_number(TERRACE_SECTION, "SpawnX")
SPAWN_Y = section_number(TERRACE_SECTION, "SpawnY")
SPAWN_Z = section_number(TERRACE_SECTION, "SpawnZ")
SPAWN_SIZE = section_number(TERRACE_SECTION, "SpawnSize")
PLAYER_COLUMNS = section_numbers(STATION_SECTION, "ColumnPositions")
PLAYER_ROWS = section_numbers(STATION_SECTION, "RowOffsets")
PLAYER_Y = section_number(STATION_SECTION, "PlatformY")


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


def text_surface(name, text, face="Top"):
    return {
        "Name": name,
        "ClassName": "SurfaceGui",
        "Properties": {"Face": face, "LightInfluence": 0},
        "Children": [
            {
                "Name": "TextLabel",
                "ClassName": "TextLabel",
                "Properties": {
                    "BackgroundTransparency": 1,
                    "Font": "GothamBold",
                    "Text": text,
                    "TextColor3": color(255, 255, 255),
                    "TextScaled": True,
                    "TextStrokeColor3": color(23, 35, 60),
                    "TextStrokeTransparency": 0.15,
                    "Position": {"UDim2": [[0.2, 0], [0.05, 0]]},
                    "Size": {"UDim2": [[0.6, 0], [0.35, 0]]},
                },
                "Children": [],
            }
        ],
    }


def path_between(name, start, finish, width=8, y=0.04):
    delta_x = finish[0] - start[0]
    delta_z = finish[1] - start[1]
    length = math.hypot(delta_x, delta_z)
    angle = math.degrees(math.atan2(delta_z, delta_x))
    position = ((start[0] + finish[0]) / 2, y, (start[1] + finish[1]) / 2)
    item = part(name, "Block", (width, 0.08, length), position, (174, 172, 164), False, extra={"Material": "Concrete"})
    item["Properties"]["CFrame"] = radial_cframe(position, angle)
    return item


def staircase(prefix):
    is_center = prefix == "CenterStairs"
    run = CENTER_STAIR_RUN if is_center else SIDE_STAIR_RUN
    width = CENTER_STAIR_WIDTH if is_center else SIDE_STAIR_WIDTH
    steps = CENTER_STAIR_STEPS if is_center else SIDE_STAIR_STEPS
    center_x = TERRACE_CENTER_X if is_center else TERRACE_CENTER_X + (SIDE_STAIR_OFFSET_X if prefix == "RightStairs" else -SIDE_STAIR_OFFSET_X)
    step_depth = run / steps
    children = []
    for index in range(1, steps + 1):
        height = TERRACE_TOP_Y * index / steps
        position = (
            center_x,
            height / 2,
            TERRACE_FRONT_Z + run - (index - 0.5) * step_depth,
        )
        children.append(
            part(
                f"{prefix}_Step_{index:02d}",
                "Block",
                (width, height, step_depth + 0.05),
                position,
                (145, 145, 150),
                True,
                extra={"Material": "Concrete"},
            )
        )
    return children


def terrace_rail(center_x, center_z, length, axis):
    horizontal = axis == "X"
    rim_size = (length, 1, 1.2) if horizontal else (1.2, 1, length)
    rail_size = (length, 0.25, 0.25) if horizontal else (0.25, 0.25, length)
    children = [
        part(
            "TerraceStoneRim",
            "Block",
            rim_size,
            (center_x, TERRACE_TOP_Y + 0.5, center_z),
            (128, 130, 138),
            True,
            extra={"Material": "Rock"},
        ),
        part(
            "TerraceRail",
            "Block",
            rail_size,
            (center_x, TERRACE_TOP_Y + 2.2, center_z),
            (180, 180, 186),
            False,
            extra={"Material": "Concrete"},
        ),
    ]
    post_count = max(2, math.ceil(length / 20) + 1)
    for index in range(post_count):
        offset = -length / 2 + length * index / (post_count - 1)
        children.append(
            part(
                "TerraceRailPost",
                "Block",
                (0.35, 2.4, 0.35),
                (
                    center_x + (offset if horizontal else 0),
                    TERRACE_TOP_Y + 1.2,
                    center_z + (0 if horizontal else offset),
                ),
                (180, 180, 186),
                False,
                extra={"Material": "Concrete"},
            )
        )
    return children


def main_layout_children():
    half_width = TERRACE_WIDTH / 2
    children = [
        part(
            "PlayerTerraceBase",
            "Block",
            (TERRACE_WIDTH, TERRACE_TOP_Y - 0.2, TERRACE_DEPTH),
            (TERRACE_CENTER_X, (TERRACE_TOP_Y - 0.2) / 2, TERRACE_CENTER_Z),
            (105, 108, 116),
            True,
            extra={"Material": "Rock"},
        ),
        part(
            "PlayerTerraceTop",
            "Block",
            (TERRACE_WIDTH, 0.2, TERRACE_DEPTH),
            (TERRACE_CENTER_X, TERRACE_TOP_Y - 0.1, TERRACE_CENTER_Z),
            (154, 154, 160),
            True,
            extra={"Material": "Concrete"},
        ),
    ]
    tile_width = TERRACE_WIDTH / 10
    tile_depth = TERRACE_DEPTH / 5
    for row in range(5):
        for column in range(10):
            children.append(
                part(
                    f"TerraceTile_{row + 1}_{column + 1}",
                    "Block",
                    (tile_width - 0.18, 0.05, tile_depth - 0.18),
                    (
                        TERRACE_CENTER_X - half_width + (column + 0.5) * tile_width,
                        TERRACE_TOP_Y + 0.025,
                        TERRACE_BACK_Z + (row + 0.5) * tile_depth,
                    ),
                    (154, 154, 160) if (row + column) % 2 == 0 else (146, 148, 156),
                    False,
                    extra={"Material": "Concrete"},
                )
            )
    children.extend(terrace_rail(TERRACE_CENTER_X, TERRACE_BACK_Z, TERRACE_WIDTH, "X"))
    for side in (-1, 1):
        children.extend(terrace_rail(TERRACE_CENTER_X + side * half_width, TERRACE_CENTER_Z, TERRACE_DEPTH, "Z"))
    front_segments = (
        (
            TERRACE_CENTER_X - half_width,
            TERRACE_CENTER_X - SIDE_STAIR_OFFSET_X - SIDE_STAIR_WIDTH / 2,
        ),
        (
            TERRACE_CENTER_X - SIDE_STAIR_OFFSET_X + SIDE_STAIR_WIDTH / 2,
            TERRACE_CENTER_X - CENTER_STAIR_WIDTH / 2,
        ),
        (
            TERRACE_CENTER_X + CENTER_STAIR_WIDTH / 2,
            TERRACE_CENTER_X + SIDE_STAIR_OFFSET_X - SIDE_STAIR_WIDTH / 2,
        ),
        (
            TERRACE_CENTER_X + SIDE_STAIR_OFFSET_X + SIDE_STAIR_WIDTH / 2,
            TERRACE_CENTER_X + half_width,
        ),
    )
    for start, finish in front_segments:
        children.extend(terrace_rail((start + finish) / 2, TERRACE_FRONT_Z, finish - start, "X"))
    rail_post_positions = set()
    unique_children = []
    for child in children:
        if child["Name"] == "TerraceRailPost":
            position = tuple(child["Properties"]["CFrame"][:3])
            if position in rail_post_positions:
                continue
            rail_post_positions.add(position)
        unique_children.append(child)
    children = unique_children
    player_index = 0
    for z in PLAYER_ROWS:
        for x in PLAYER_COLUMNS:
            player_index += 1
            pad = part(
                f"PlayerPad_{player_index:02d}",
                "Cylinder",
                (0.18, 56, 56),
                (x, PLAYER_Y + 0.09, z),
                (105, 110, 125),
                False,
                True,
                extra={"Material": "Metal"},
            )
            pad["Children"].append(text_surface(f"PlayerPadLabel_{player_index:02d}", f"P{player_index}"))
            children.append(pad)
            for light_index in range(12):
                angle = light_index * math.tau / 12
                children.append(
                    part(
                        f"PlayerPadLight_{player_index:02d}",
                        "Ball",
                        (0.55, 0.55, 0.55),
                        (x + math.cos(angle) * 25.5, PLAYER_Y + 0.35, z + math.sin(angle) * 25.5),
                        (95, 225, 255) if light_index % 2 == 0 else (255, 215, 95),
                        False,
                        extra={"Material": "Neon"},
                    )
                )
    children.extend(staircase("CenterStairs"))
    children.extend(staircase("RightStairs"))
    children.extend(staircase("LeftStairs"))
    children.extend([
        part(
            "FountainBase",
            "Cylinder",
            (0.6, FOUNTAIN_RADIUS * 2, FOUNTAIN_RADIUS * 2),
            (FOUNTAIN_X, 0.3, FOUNTAIN_Z),
            (130, 132, 138),
            True,
            True,
            extra={"Material": "Rock"},
        ),
        part(
            "FountainBasin",
            "Cylinder",
            (1, FOUNTAIN_RADIUS * 1.8, FOUNTAIN_RADIUS * 1.8),
            (FOUNTAIN_X, 0.9, FOUNTAIN_Z),
            (170, 170, 175),
            True,
            True,
            extra={"Material": "Concrete"},
        ),
        part(
            "FountainWater",
            "Cylinder",
            (0.15, FOUNTAIN_RADIUS * 1.5, FOUNTAIN_RADIUS * 1.5),
            (FOUNTAIN_X, 1.45, FOUNTAIN_Z),
            (55, 205, 255),
            False,
            True,
            extra={"Material": "Neon", "Transparency": 0.25},
        ),
        part(
            "FountainPedestal",
            "Cylinder",
            (2.4, 2.4, 2.4),
            (FOUNTAIN_X, 2.2, FOUNTAIN_Z),
            (155, 157, 165),
            True,
            True,
            extra={"Material": "Concrete"},
        ),
        part(
            "FountainCrown",
            "Ball",
            (2, 2, 2),
            (FOUNTAIN_X, 3.8, FOUNTAIN_Z),
            (95, 225, 255),
            False,
            extra={"Material": "Neon", "Transparency": 0.15},
        ),
    ])
    for index in range(8):
        angle = index * math.tau / 8
        children.append(
            part(
                "FountainJet",
                "Ball",
                (0.55, 0.55, 0.55),
                (FOUNTAIN_X + math.cos(angle) * 4, 2.4 + (index % 3) * 0.45, FOUNTAIN_Z + math.sin(angle) * 4),
                (125, 235, 255),
                False,
                extra={"Material": "Neon", "Transparency": 0.2},
            )
        )
    center_path_start = (TERRACE_CENTER_X, TERRACE_FRONT_Z + CENTER_STAIR_RUN)
    cross_back_z = TERRACE_FRONT_Z + SIDE_STAIR_RUN + 10
    cross_front_z = FOUNTAIN_Z
    marketplace_front = station_front("Marketplace")
    leaderboard_front = station_front("Leaderboards")
    path_specs = (
        ("Path_CenterStairs", center_path_start, (FOUNTAIN_X, FOUNTAIN_Z), CENTER_STAIR_WIDTH),
        (
            "Path_CrossBack",
            (TERRACE_CENTER_X - SIDE_STAIR_OFFSET_X, cross_back_z),
            (TERRACE_CENTER_X + SIDE_STAIR_OFFSET_X, cross_back_z),
            CROSS_PATH_WIDTH,
        ),
        (
            "Path_CrossFront",
            (marketplace_front[0], cross_front_z),
            (leaderboard_front[0], cross_front_z),
            CROSS_PATH_WIDTH,
        ),
        (
            "Path_Marketplace",
            (marketplace_front[0], cross_front_z),
            marketplace_front,
            BRANCH_PATH_WIDTH,
        ),
        (
            "Path_Leaderboard",
            (leaderboard_front[0], cross_front_z),
            leaderboard_front,
            BRANCH_PATH_WIDTH,
        ),
        (
            "Path_Index",
            (FOUNTAIN_X - FOUNTAIN_RADIUS, FOUNTAIN_Z + FOUNTAIN_RADIUS),
            station_front("PetIndexStation"),
            BRANCH_PATH_WIDTH,
        ),
        (
            "Path_Recycle",
            (FOUNTAIN_X + FOUNTAIN_RADIUS, FOUNTAIN_Z + FOUNTAIN_RADIUS),
            station_front("RecycleStation"),
            BRANCH_PATH_WIDTH,
        ),
        (
            "Path_Fusion",
            (TERRACE_CENTER_X - SIDE_STAIR_OFFSET_X, cross_back_z),
            station_front("FusionStation"),
            SIDE_STAIR_WIDTH,
        ),
        (
            "Path_Rebirth",
            (TERRACE_CENTER_X + SIDE_STAIR_OFFSET_X, cross_back_z),
            station_front("RebirthStation"),
            SIDE_STAIR_WIDTH,
        ),
    )
    children.append(
        part(
            "FountainPlaza",
            "Cylinder",
            (0.04, FOUNTAIN_PLAZA_RADIUS * 2, FOUNTAIN_PLAZA_RADIUS * 2),
            (FOUNTAIN_X, 0.02, FOUNTAIN_Z),
            (174, 172, 164),
            False,
            True,
            extra={"Material": "Concrete"},
        )
    )
    for index, (name, start, finish, width) in enumerate(path_specs):
        children.append(path_between(name, start, finish, width, round(0.06 + index * 0.01, 2)))
    for index in range(24):
        angle = index * 15
        if any(abs((angle - gallery_angle + 180) % 360 - 180) < 6 for gallery_angle in GALLERY_ANGLES):
            continue
        if abs((angle - GALLERY_EGG_GAP_CENTER + 180) % 360 - 180) < GALLERY_EGG_GAP_HALF_ANGLE:
            continue
        radians = math.radians(angle)
        radius = MAIN_RADIUS - 3
        children.append(
            part(
                "MainEdgeStone",
                "Block",
                (2.5, 2.2, 2.5),
                (math.cos(radians) * radius, 1.1, math.sin(radians) * radius),
                (135, 137, 143),
                False,
                extra={"Material": "Rock"},
            )
        )
    return children


def angular_distance(first, second):
    return abs((first - second + 180) % 360 - 180)


def set_primary_part(model, base_name):
    target_id = model["Name"] + "PrimaryPart"
    properties = model.get("Properties", {})
    attributes = properties.pop("Attributes", model.get("attributes", {}))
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
            (SPAWN_SIZE, 1, SPAWN_SIZE),
            (SPAWN_X, SPAWN_Y, SPAWN_Z),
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
    if include_spawn:
        children.extend(main_layout_children())
        return children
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


def write_model(filename, children, attributes=None, primary_part=None):
    path = RUNTIME_DIR / filename
    model = {
        "Name": filename.removesuffix(".model.json"),
        "ClassName": "Model",
        "Properties": {},
        "Children": children,
    }
    if attributes:
        model["attributes"] = attributes
    if primary_part:
        set_primary_part(model, primary_part)
    model.pop("Name", None)
    path.write_text(json.dumps(model, indent=2) + "\n", encoding="utf-8")
    return path


RUNTIME_DIR.mkdir(parents=True, exist_ok=True)
main_path = write_model(
    "StarterPlatform.model.json",
    platform_children(MAIN_RADIUS, include_spawn=True),
    {
        "WorldPositioned": {"Bool": True},
        "LayoutVersion": {"Float64": 6},
        "TerraceTopY": {"Float64": TERRACE_TOP_Y},
        "TerraceWidth": {"Float64": TERRACE_WIDTH},
        "TerraceDepth": {"Float64": TERRACE_DEPTH},
        "FountainZ": {"Float64": FOUNTAIN_Z},
        "FountainPlazaRadius": {"Float64": FOUNTAIN_PLAZA_RADIUS},
        "BranchPathWidth": {"Float64": BRANCH_PATH_WIDTH},
        "CrossPathWidth": {"Float64": CROSS_PATH_WIDTH},
    },
    primary_part="PlatformTop",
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
spawn = next(child for child in main["Children"] if child["ClassName"] == "SpawnLocation")
assert spawn["Properties"]["CFrame"][:3] == [SPAWN_X, SPAWN_Y, SPAWN_Z]
main_names = [child["Name"] for child in main["Children"]]
assert len([name for name in main_names if name.startswith("PlayerPad_")]) == 8
for prefix in ("CenterStairs", "RightStairs", "LeftStairs"):
    assert len([name for name in main_names if name.startswith(prefix + "_Step_")]) == 6
assert "PlayerTerraceTop" in main_names
assert "FountainWater" in main_names
terrace_top = next(child for child in main["Children"] if child["Name"] == "PlayerTerraceTop")
assert terrace_top["Properties"]["Shape"] == "Block"
assert terrace_top["Properties"]["Size"] == [TERRACE_WIDTH, 0.2, TERRACE_DEPTH]
for x in (TERRACE_CENTER_X - TERRACE_WIDTH / 2, TERRACE_CENTER_X + TERRACE_WIDTH / 2):
    for z in (TERRACE_BACK_Z, TERRACE_FRONT_Z):
        assert math.hypot(x, z) <= MAIN_RADIUS
assert len([name for name in main_names if name.startswith("TerraceTile_")]) == 50
assert len([name for name in main_names if name.startswith("Path_")]) == 9
plaza = next(child for child in main["Children"] if child["Name"] == "FountainPlaza")
assert plaza["Properties"]["Size"] == [0.04, FOUNTAIN_PLAZA_RADIUS * 2, FOUNTAIN_PLAZA_RADIUS * 2]
assert plaza["Properties"]["CFrame"][:3] == [FOUNTAIN_X, 0.02, FOUNTAIN_Z]
paths = [child for child in main["Children"] if child["Name"].startswith("Path_")]
assert len({child["Properties"]["CFrame"][1] for child in paths}) == len(paths)
assert next(child for child in paths if child["Name"] == "Path_CenterStairs")["Properties"]["Size"][0] == CENTER_STAIR_WIDTH
rail_posts = [child for child in main["Children"] if child["Name"] == "TerraceRailPost"]
assert len(rail_posts) == 43
assert len({tuple(child["Properties"]["CFrame"][:3]) for child in rail_posts}) == len(rail_posts)
for index in range(1, 9):
    pad = next(child for child in main["Children"] if child["Name"] == f"PlayerPad_{index:02d}")
    assert pad["Properties"]["Size"] == [0.18, 56, 56]
assert main["attributes"]["WorldPositioned"] == {"Bool": True}
assert main["attributes"]["Rojo_Target_PrimaryPart"] == "StarterPlatformPrimaryPart"
assert main_top["attributes"]["Rojo_Id"] == "StarterPlatformPrimaryPart"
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
    f"MAIN_LAYOUT_OK terrace={TERRACE_WIDTH}x{TERRACE_DEPTH} terrace_top={TERRACE_TOP_Y} "
    f"player_pads=8 pad_diameter=56 staircases=3 paths=9 plaza={FOUNTAIN_PLAZA_RADIUS} fountain_z={FOUNTAIN_Z} layout_version=6"
)
print(
    f"GALLERY_ISLANDS_GENERATED_OK islands=8 bridges=8 orbit={GALLERY_ORBIT_RADIUS} "
    f"platform_radius={GALLERY_PLATFORM_RADIUS} bridge_length={bridge_length} "
    f"egg_gap={GALLERY_EGG_GAP_HALF_ANGLE * 2}"
)

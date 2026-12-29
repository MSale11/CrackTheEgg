import json
import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RUNTIME_DIR = ROOT / "assets" / "runtime"
CONFIG_TEXT = (ROOT / "src" / "shared" / "GameConfig.lua").read_text(encoding="utf-8")


def config_number(name):
    match = re.search(rf"\b{re.escape(name)} = (-?[0-9.]+)", CONFIG_TEXT)
    if not match:
        raise RuntimeError(f"Missing config value: {name}")
    value = float(match.group(1))
    return int(value) if value.is_integer() else value


MAX_PLAYERS = int(config_number("MaxPlayers"))
MAIN_RADIUS = config_number("MainPlatformRadius")
PLAYER_RADIUS = config_number("PlayerPlatformRadius")
RING_RADIUS = config_number("RingRadius")
BRIDGE_WIDTH = config_number("BridgeWidth")
BRIDGE_OVERLAP = config_number("BridgeOverlap")
BOSS_RADIUS = config_number("PlatformRadius")
ANGLE_TEXT = re.search(r"\bAngles = \{([^}]+)\}", CONFIG_TEXT)
if not ANGLE_TEXT:
    raise RuntimeError("Missing player platform angles")
ANGLES = [float(value.strip()) for value in ANGLE_TEXT.group(1).split(",")]
BOSS_MATCH = re.search(r"PlatformPosition = \{ X = (-?[0-9.]+), Y = (-?[0-9.]+), Z = (-?[0-9.]+) \}", CONFIG_TEXT)
if not BOSS_MATCH or len(ANGLES) != MAX_PLAYERS:
    raise RuntimeError("Invalid player platform config")
BOSS_CENTER = tuple(int(float(value)) if float(value).is_integer() else float(value) for value in BOSS_MATCH.groups())


def color(red, green, blue):
    return [red / 255, green / 255, blue / 255]


def cframe(position, upright=False, rotation=None):
    if rotation is not None:
        return list(position) + list(rotation)
    rotation = [0, -1, 0, 1, 0, 0, 0, 0, 1] if upright else [1, 0, 0, 0, 1, 0, 0, 0, 1]
    return list(position) + rotation


def part(name, shape, size, position, rgb, collidable, upright=False, class_name="Part", extra=None, rotation=None):
    properties = {
        "Size": list(size),
        "CFrame": cframe(position, upright, rotation),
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
    model = children if isinstance(children, dict) else {
        "ClassName": "Model",
        "Properties": {},
        "Children": children,
    }
    path.write_text(json.dumps(model, indent=2) + "\n", encoding="utf-8")
    return path


def clean(value):
    return 0.0 if abs(value) < 0.000000000001 else value


def radial_rotation(x, z):
    return [clean(-z), 0.0, clean(-x), 0.0, 1.0, 0.0, clean(x), 0.0, clean(-z)]


def player_platforms():
    children = []
    for index, angle in enumerate(ANGLES):
        radians = math.radians(angle)
        radial_x = math.cos(radians)
        radial_z = math.sin(radians)
        origin = (clean(RING_RADIUS * radial_x), 0.0, clean(RING_RADIUS * radial_z))
        forward_x = BOSS_CENTER[0] - origin[0]
        forward_z = BOSS_CENTER[2] - origin[2]
        forward_length = math.sqrt(forward_x * forward_x + forward_z * forward_z)
        forward_x /= forward_length
        forward_z /= forward_length
        children_for_platform = platform_children(
            PLAYER_RADIUS,
            center=origin,
            glow_count=24,
        )
        forward_position = (
            clean(origin[0] + forward_x * PLAYER_RADIUS * 0.65),
            0.25,
            clean(origin[2] + forward_z * PLAYER_RADIUS * 0.65),
        )
        children_for_platform.append(part(
            "PlatformForward",
            "Block",
            (1, 0.25, 6),
            forward_position,
            (39, 229, 242),
            False,
            extra={"Material": "Neon"},
            rotation=radial_rotation(forward_x, forward_z),
        ))
        name = f"PlayerPlatform_{index + 1}"
        target_id = f"{name}PrimaryPart"
        children_for_platform[0]["attributes"] = {"Rojo_Id": target_id}
        children.append({
            "Name": name,
            "ClassName": "Model",
            "Properties": {},
            "Children": children_for_platform,
            "attributes": {
                "PlayerIndex": {"Float64": index},
                "PlatformRadius": {"Float64": PLAYER_RADIUS},
                "ForwardX": {"Float64": clean(forward_x)},
                "ForwardZ": {"Float64": clean(forward_z)},
                "StaticWorld": {"Bool": True},
                "Rojo_Target_PrimaryPart": target_id,
            },
        })
        bridge_start = MAIN_RADIUS - BRIDGE_OVERLAP
        bridge_end = RING_RADIUS - PLAYER_RADIUS + BRIDGE_OVERLAP
        bridge_length = bridge_end - bridge_start
        bridge_center = (bridge_start + bridge_end) / 2
        children.append(part(
            f"Bridge_{index + 1}",
            "Block",
            (BRIDGE_WIDTH, 0.5, bridge_length),
            (clean(radial_x * bridge_center), -0.25, clean(radial_z * bridge_center)),
            (247, 200, 67),
            True,
            extra={"Material": "Metal"},
            rotation=radial_rotation(radial_x, radial_z),
        ))
    return {
        "ClassName": "Model",
        "Properties": {"Attributes": {"StaticWorld": {"Bool": True}}},
        "Children": children,
    }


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

player_path = write_model("PlayerPlatforms.model.json", player_platforms())

main = json.loads(main_path.read_text(encoding="utf-8"))
boss = json.loads(boss_path.read_text(encoding="utf-8"))
players = json.loads(player_path.read_text(encoding="utf-8"))
main_top = main["Children"][0]
boss_top = boss["Children"][0]
assert main_top["Properties"]["Size"] == [2, MAIN_RADIUS * 2, MAIN_RADIUS * 2]
assert main_top["Properties"]["CFrame"][:3] == [0, -1, 0]
assert main_top["Properties"]["CanCollide"] is True
assert any(child["ClassName"] == "SpawnLocation" for child in main["Children"])
assert boss_top["Properties"]["Size"] == [2, BOSS_RADIUS * 2, BOSS_RADIUS * 2]
assert boss_top["Properties"]["CFrame"][:3] == [BOSS_CENTER[0], BOSS_CENTER[1] - 1, BOSS_CENTER[2]]
assert boss_top["Properties"]["CanCollide"] is True
assert not any(child["ClassName"] == "SpawnLocation" for child in boss["Children"])
platform_models = [child for child in players["Children"] if child["Name"].startswith("PlayerPlatform_")]
bridges = [child for child in players["Children"] if child["Name"].startswith("Bridge_")]
assert len(platform_models) == MAX_PLAYERS
assert len(bridges) == MAX_PLAYERS
for platform in platform_models:
    assert platform["Children"][0]["Properties"]["Size"] == [2, PLAYER_RADIUS * 2, PLAYER_RADIUS * 2]
    assert platform["attributes"]["Rojo_Target_PrimaryPart"]
    assert any(child["Name"] == "PlatformForward" for child in platform["Children"])
for bridge in bridges:
    assert bridge["Properties"]["Size"] == [BRIDGE_WIDTH, 0.5, RING_RADIUS - PLAYER_RADIUS - MAIN_RADIUS + 2 * BRIDGE_OVERLAP]
    assert bridge["Properties"]["CanCollide"] is True
print(f"RUNTIME_PLATFORMS_OK {main_path} {boss_path} {player_path} player_platforms={len(platform_models)} bridges={len(bridges)}")

import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RUNTIME_DIR = ROOT / "assets" / "runtime"
MAIN_RADIUS = 180
BOSS_RADIUS = 90
BOSS_CENTER = (0, 0, -330)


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

main = json.loads(main_path.read_text(encoding="utf-8"))
boss = json.loads(boss_path.read_text(encoding="utf-8"))
main_top = main["Children"][0]
boss_top = boss["Children"][0]
assert main_top["Properties"]["Size"] == [2, 360, 360]
assert main_top["Properties"]["CFrame"][:3] == [0, -1, 0]
assert main_top["Properties"]["CanCollide"] is True
assert any(child["ClassName"] == "SpawnLocation" for child in main["Children"])
assert boss_top["Properties"]["Size"] == [2, 180, 180]
assert boss_top["Properties"]["CFrame"][:3] == [0, -1, -330]
assert boss_top["Properties"]["CanCollide"] is True
assert not any(child["ClassName"] == "SpawnLocation" for child in boss["Children"])
print(f"RUNTIME_PLATFORMS_OK {main_path} {boss_path}")

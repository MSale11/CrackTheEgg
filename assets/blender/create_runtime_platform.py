import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "assets" / "runtime" / "StarterPlatform.model.json"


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


children = [
    part(
        "PlatformTop",
        "Cylinder",
        (2, 200, 200),
        (0, -1, 0),
        (57, 191, 167),
        True,
        True,
        extra={"Material": "Grass"},
    ),
    part(
        "StarterSpawn",
        None,
        (6, 1, 6),
        (0, 0.5, 0),
        (247, 200, 67),
        True,
        class_name="SpawnLocation",
        extra={"Neutral": True, "Enabled": True, "Duration": 0},
    ),
    part(
        "FloatingRock",
        "Cylinder",
        (10, 160, 160),
        (0, -7, 0),
        (59, 66, 98),
        False,
        True,
        extra={"Material": "Rock"},
    ),
    part(
        "RockTip",
        "Cylinder",
        (12, 100, 100),
        (0, -17, 0),
        (59, 66, 98),
        False,
        True,
        extra={"Material": "Rock"},
    ),
]

for index in range(24):
    angle = index * math.tau / 24
    children.append(part(
        "PlatformGlow",
        "Ball",
        (0.5, 0.5, 0.5),
        (math.cos(angle) * 90, 0.15, math.sin(angle) * 90),
        (39, 229, 242),
        False,
        extra={"Material": "Neon"},
    ))

for index in range(16):
    angle = index * math.tau / 16
    children.append(part(
        "RailPost",
        "Block",
        (0.35, 2.5, 0.35),
        (math.cos(angle) * 88, 1.25, math.sin(angle) * 88),
        (247, 200, 67),
        False,
        extra={"Material": "Metal"},
    ))

model = {
    "ClassName": "Model",
    "Properties": {},
    "Children": children,
}

OUTPUT.parent.mkdir(parents=True, exist_ok=True)
OUTPUT.write_text(json.dumps(model, indent=2) + "\n", encoding="utf-8")
loaded = json.loads(OUTPUT.read_text(encoding="utf-8"))
assert loaded["ClassName"] == "Model"
top = loaded["Children"][0]
assert top["Name"] == "PlatformTop"
assert top["Properties"]["Shape"] == "Cylinder"
assert top["Properties"]["Size"] == [2, 200, 200]
assert top["Properties"]["CanCollide"] is True
assert top["Properties"]["CFrame"][:3] == [0, -1, 0]
spawn = loaded["Children"][1]
assert spawn["ClassName"] == "SpawnLocation"
assert spawn["Properties"]["Neutral"] is True
assert spawn["Properties"]["Duration"] == 0
print(f"RUNTIME_PLATFORM_OK {OUTPUT}")

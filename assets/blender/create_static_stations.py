import json
import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RUNTIME_DIR = ROOT / "assets" / "runtime"

COLORS = {
    "Navy": (23, 35, 60),
    "Blue": (51, 74, 120),
    "Cyan": (39, 229, 242),
    "Gold": (247, 200, 67),
    "Orange": (255, 107, 53),
    "White": (255, 255, 255),
    "Purple": (139, 92, 246),
    "Magenta": (244, 114, 208),
}

IDENTITY = ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))
UPRIGHT = ((0.0, -1.0, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0))


def rgb(name):
    return [component / 255 for component in COLORS[name]]


def multiply(a, b):
    return tuple(tuple(sum(a[row][k] * b[k][column] for k in range(3)) for column in range(3)) for row in range(3))


def look_rotation(origin, target=(0, 0, 0)):
    forward = tuple(target[index] - origin[index] for index in range(3))
    length = math.sqrt(sum(component * component for component in forward))
    forward = tuple(component / length for component in forward)
    z_axis = tuple(-component for component in forward)
    x_axis = (z_axis[2], 0.0, -z_axis[0])
    x_length = math.sqrt(sum(component * component for component in x_axis))
    x_axis = tuple(component / x_length for component in x_axis)
    y_axis = (
        z_axis[1] * x_axis[2] - z_axis[2] * x_axis[1],
        z_axis[2] * x_axis[0] - z_axis[0] * x_axis[2],
        z_axis[0] * x_axis[1] - z_axis[1] * x_axis[0],
    )
    return tuple(tuple((x_axis[row], y_axis[row], z_axis[row])[column] for column in range(3)) for row in range(3))


def config_section(section):
    text = (ROOT / "src" / "shared" / "GameConfig.lua").read_text(encoding="utf-8")
    match = re.search(rf"\b{re.escape(section)} = \{{\n(.*?)\n[ \t]*\}},", text, re.DOTALL)
    if not match:
        raise RuntimeError(f"Missing config section: {section}")
    return match.group(1)


def config_number(section, key, default=None):
    match = re.search(rf"\b{re.escape(key)} = (-?[0-9.]+)", config_section(section))
    if not match:
        if default is not None:
            return default
        raise RuntimeError(f"Missing config value: {section}.{key}")
    value = float(match.group(1))
    return int(value) if value.is_integer() else value


def config_position(section):
    match = re.search(
        r"Position = \{ X = (-?[0-9.]+), Y = (-?[0-9.]+), Z = (-?[0-9.]+) \}",
        config_section(section),
    )
    if not match:
        raise RuntimeError(f"Missing position for {section}")
    return tuple(float(value) for value in match.groups())


def scale_model(model, scale):
    def visit(item):
        properties = item.get("Properties", {})
        size = properties.get("Size")
        if isinstance(size, list) and all(isinstance(component, (int, float)) for component in size):
            properties["Size"] = [component * scale for component in size]
        if "StaticLocalPosition" in properties:
            properties["StaticLocalPosition"] = [component * scale for component in properties["StaticLocalPosition"]]
        for child in item.get("Children", []):
            visit(child)
    visit(model)


def pet_ids():
    text = (ROOT / "src" / "shared" / "EggTiers.lua").read_text(encoding="utf-8")
    match = re.search(r"\bPets = \{\n(.*?)\n[ \t]*\},\n\n[ \t]*Rarities = \{", text, re.DOTALL)
    if not match:
        raise RuntimeError("Missing pet catalog")
    ids = re.findall(r"^(?:\t\t| {4})([A-Za-z][A-Za-z0-9_]*) = \{", match.group(1), re.MULTILINE)
    if len(ids) != 53 or len(set(ids)) != 53:
        raise RuntimeError(f"Expected 53 unique pets, got {len(ids)}")
    return sorted(ids)


def attributes(**values):
    result = {}
    for key, value in values.items():
        if isinstance(value, bool):
            result[key] = {"Bool": value}
        elif isinstance(value, (int, float)):
            result[key] = {"Float64": value}
        else:
            result[key] = {"String": value}
    return result


def instance(name, class_name, properties=None, children=None, attrs=None):
    result = {
        "Name": name,
        "ClassName": class_name,
        "Properties": properties or {},
        "Children": children or [],
    }
    if attrs:
        result["Properties"]["Attributes"] = attributes(**attrs)
    return result


def part(name, size, local_position, color, material="Metal", transparency=0, collidable=False, shape="Block", local_rotation=IDENTITY, anchor=False, extra_attrs=None):
    attrs = {
        "BaseTransparency": transparency,
        "BaseCanQuery": not anchor,
    }
    if extra_attrs:
        attrs.update(extra_attrs)
    return instance(
        name,
        "Part",
        {
            "Size": list(size),
            "CFrame": [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1],
            "Color": rgb(color),
            "Material": material,
            "Transparency": transparency,
            "Anchored": True,
            "CanCollide": collidable,
            "CanQuery": not anchor,
            "CanTouch": not anchor,
            "Shape": shape,
            "StaticLocalPosition": list(local_position),
            "StaticLocalRotation": [local_rotation[row][column] for row in range(3) for column in range(3)],
        },
        attrs=attrs,
    )


def block(name, size, position, color, material="Metal", transparency=0, collidable=False):
    return part(name, size, position, color, material, transparency, collidable)


def cylinder(name, size, position, color, material="Metal", transparency=0, collidable=False, upright=False):
    return part(name, size, position, color, material, transparency, collidable, "Cylinder", UPRIGHT if upright else IDENTITY)


def ball(name, size, position, color, material="Neon", transparency=0):
    return part(name, size, position, color, material, transparency, False, "Ball")


def anchor(name, position):
    return part(name, (0.25, 0.25, 0.25), position, "White", "SmoothPlastic", 1, False, "Block", IDENTITY, True)


def ring(children, radius, y, count, size, color):
    for index in range(count):
        angle = index * math.tau / count
        children.append(block("EnergyNode", (size, size, size), (math.cos(angle) * radius, y, math.sin(angle) * radius), color, "Neon"))


def text_label(name, text, color="White", position=None, size=None, scaled=True, wrapped=False, bold=True, align_x="Center", align_y="Center", text_size=None, stroke_transparency=0.2):
    properties = {
        "BackgroundTransparency": 1,
        "Font": "GothamBold" if bold else "Gotham",
        "Text": text,
        "TextColor3": rgb(color),
        "TextScaled": scaled,
        "TextWrapped": wrapped,
        "TextXAlignment": align_x,
        "TextYAlignment": align_y,
        "TextStrokeColor3": rgb("Navy"),
        "TextStrokeTransparency": stroke_transparency,
    }
    if text_size is not None:
        properties["TextSize"] = text_size
    if position is not None:
        properties["Position"] = {"UDim2": [[position[0], position[1]], [position[2], position[3]]]}
    if size is not None:
        properties["Size"] = {"UDim2": [[size[0], size[1]], [size[2], size[3]]]}
    return instance(name, "TextLabel", properties)


def surface_gui(name, labels, canvas_size=None):
    properties = {"Face": "Front"}
    if canvas_size is not None:
        properties["CanvasSize"] = list(canvas_size)
    return instance(name, "SurfaceGui", properties, labels)


def prompt(name, action, object_text, distance, gamepad=False, clickable=False):
    properties = {
        "ActionText": action,
        "ObjectText": object_text,
        "KeyboardKeyCode": "E",
        "HoldDuration": 0,
        "MaxActivationDistance": distance,
        "RequiresLineOfSight": False,
        "Enabled": True,
    }
    if gamepad:
        properties["GamepadKeyCode"] = "ButtonX"
    if clickable:
        properties["ClickablePrompt"] = True
    return instance(name, "ProximityPrompt", properties)


def finalize(model, position, base_local_y, rotate=False):
    rotation = look_rotation(position, (0, position[1], 0)) if rotate else IDENTITY
    pivot = (position[0], position[1], position[2])
    local_pivot = (0, base_local_y, 0)

    def visit(item):
        properties = item.get("Properties", {})
        if "StaticLocalPosition" in properties:
            local_position = properties.pop("StaticLocalPosition")
            local_rotation_flat = properties.pop("StaticLocalRotation")
            local_rotation = tuple(tuple(local_rotation_flat[row * 3 + column] for column in range(3)) for row in range(3))
            relative_position = tuple(local_position[index] - local_pivot[index] for index in range(3))
            rotated_position = tuple(sum(rotation[row][k] * relative_position[k] for k in range(3)) for row in range(3))
            world_position = tuple(pivot[index] + rotated_position[index] for index in range(3))
            world_rotation = multiply(rotation, local_rotation)
            properties["CFrame"] = list(world_position) + [world_rotation[row][column] for row in range(3) for column in range(3)]
        for child in item.get("Children", []):
            visit(child)

    visit(model)
    return model


def write_model(filename, model):
    path = RUNTIME_DIR / filename
    model = dict(model)
    model.pop("Name", None)
    path.write_text(json.dumps(model, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return path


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


def marketplace():
    children = [
        block("MarketplaceBase", (10, 0.5, 7), (0, 0.25, 0), "Navy", collidable=True),
        block("MarketplaceCounter", (8, 1.4, 1.8), (0, 1.2, -2.2), "Purple", collidable=True),
        block("MarketplaceCounterTop", (8.6, 0.25, 2.2), (0, 2.025, -2.2), "Gold", collidable=True),
    ]
    for side in (-1, 1):
        children.append(block("MarketplacePost", (0.35, 5.5, 0.35), (side * 4.5, 3, 2.4), "Blue", collidable=True))
    children.extend([
        block("MarketplaceRoof", (10, 0.45, 7), (0, 5.75, 0), "Purple"),
        block("MarketplaceSign", (7, 1.2, 0.3), (0, 4.6, -2.8), "Navy"),
        block("MarketplaceSignGlow", (6.4, 0.18, 0.12), (0, 4.6, -3), "Cyan", "Neon"),
        anchor("MarketplaceAnchor", (0, 2.5, -3.2)),
    ])
    sign = next(child for child in children if child["Name"] == "MarketplaceSign")
    sign["Children"].append(surface_gui("MarketplaceSignText", [text_label("TextLabel", "MARKETPLACE", "Gold", size=(1, 0, 1, 0))]))
    for index in range(-2, 3):
        children.append(block("MarketplaceCoin", (0.55, 0.55, 0.18), (index * 1.1, 3.55, -2.95), "Gold", "Neon"))
    counter = next(child for child in children if child["Name"] == "MarketplaceCounter")
    counter["Children"].append(prompt("MarketplacePrompt", "Open Marketplace", "Cannon Upgrades", config_number("Marketplace", "PromptDistance", 8)))
    model = instance("Marketplace", "Model", children=children, attrs={"StationType": "Marketplace", "StaticWorld": True})
    position = config_position("Marketplace")
    scale = config_number("Marketplace", "VisualScale", 1)
    model["Properties"]["Attributes"]["VisualScale"] = {"Float64": scale}
    set_primary_part(model, "MarketplaceBase")
    scale_model(model, scale)
    return finalize(model, (position[0], position[1] + 0.25 * scale, position[2]), 0.25 * scale)


def fusion():
    children = [
        block("FusionStationBase", (30, 0.6, 24), (0, 0.3, 0), "Navy", collidable=True),
    ]
    ring(children, 13, 0.68, 32, 0.18, "Purple")
    for index in range(1, 4):
        x = (index - 2) * 8
        children.extend([
            cylinder(f"FusionInput_{index}", (0.55, 3.4, 3.4), (x, 0.875, -2), "Purple", collidable=False, upright=True),
            block(f"FusionInputGlow_{index}", (2.5, 0.12, 2.5), (x, 1.18, -2), "Cyan", "Neon", 0.2),
            anchor(f"FusionInputAnchor_{index}", (x, 1.5, -2)),
        ])
    children.extend([
        block("FusionResultBeam", (1.2, 1.2, 1.2), (0, 1.2, 5), "Purple", "Neon", 0.65),
        cylinder("FusionResult", (0.8, 4.6, 4.6), (0, 2.2, 5), "Gold", collidable=False, upright=True),
        block("FusionResultGlow", (3.4, 0.16, 3.4), (0, 2.64, 5), "Magenta", "Neon", 0.15),
        anchor("FusionResultAnchor", (0, 3, 5)),
        block("FusionConsole", (6, 2.2, 1.6), (0, 1.7, -9), "Blue", collidable=True),
        block("FusionConsoleScreen", (5.2, 1.2, 0.18), (0, 2, -9.85), "Cyan", "Neon"),
        anchor("FusionStationAnchor", (0, 1.5, -11)),
    ])
    for side in (-1, 1):
        children.append(block("FusionSignPost", (0.3, 4.2, 0.3), (side * 5, 2.9, -9), "Gold"))
    sign = block("FusionSign", (11, 1.8, 0.35), (0, 4.6, -9), "Navy")
    sign["Children"].append(surface_gui("FusionSignText", [text_label("TextLabel", "FUSION LAB\nBASE → GOLD → DIAMOND → RAINBOW\nTRAITS & RARITY", "Gold", size=(1, 0, 1, 0), wrapped=True)]))
    children.append(sign)
    console = next(child for child in children if child["Name"] == "FusionConsole")
    console["Children"].append(prompt("FusionPrompt", "Open Fusion Lab", "Fuse 3 Pets", 8, True, True))
    model = instance("FusionStation", "Model", children=children, attrs={"StationType": "Fusion", "StaticWorld": True})
    position = config_position("FusionStation")
    set_primary_part(model, "FusionStationBase")
    return finalize(model, (position[0], position[1] + 0.3, position[2]), 0.3, True)


def recycle():
    children = [
        block("RecycleStationBase", (14, 0.6, 10), (0, 0.3, 0), "Navy", collidable=True),
        block("RecycleConsole", (7, 2.2, 1.8), (0, 1.7, -3.5), "Blue", collidable=True),
        block("RecycleConsoleScreen", (6.1, 1.25, 0.18), (0, 2, -4.45), "Cyan", "Neon"),
        cylinder("RecycleCore", (2.4, 2.4, 2.4), (0, 2.1, 1.5), "Purple", "Neon", 0.2, False, True),
        anchor("RecycleStationAnchor", (0, 1.5, -5)),
    ]
    sign = block("RecycleSign", (10, 1.8, 0.35), (0, 4.6, -3.5), "Navy")
    sign["Children"].append(surface_gui("RecycleSignText", [text_label("TextLabel", "RECYCLE\nPETS → RARITY-SHARDS", "Gold", size=(1, 0, 1, 0), wrapped=True)]))
    children.append(sign)
    console = next(child for child in children if child["Name"] == "RecycleConsole")
    console["Children"].append(prompt("RecyclePrompt", "Open Recycling", "Convert Pets into Rarity Shards", config_number("RecycleStation", "PromptDistance", 8), True, True))
    model = instance("RecycleStation", "Model", children=children, attrs={"StationType": "Recycle", "StaticWorld": True})
    position = config_position("RecycleStation")
    set_primary_part(model, "RecycleStationBase")
    return finalize(model, (position[0], position[1] + 0.3, position[2]), 0.3, True)


def rebirth():
    children = [
        block("RebirthStationBase", (18, 0.6, 16), (0, 0.3, 0), "Navy", collidable=True),
    ]
    ring(children, 6.5, 0.72, 24, 0.22, "Gold")
    children.extend([
        cylinder("RebirthCore", (3.2, 3.2, 3.2), (0, 2.25, 1.5), "Purple", "Neon", 0.2),
        ball("RebirthCoreGlow", (1.5, 1.5, 1.5), (0, 4.35, 1.5), "Gold", "Neon", 0.1),
        block("RebirthConsole", (7, 2.2, 1.8), (0, 1.7, -5.5), "Blue", collidable=True),
        block("RebirthConsoleScreen", (6.1, 1.25, 0.18), (0, 2, -6.45), "Gold", "Neon"),
        anchor("RebirthStationAnchor", (0, 1.5, -7)),
    ])
    for side in (-1, 1):
        children.append(block("RebirthSignPost", (0.3, 4.5, 0.3), (side * 5.5, 3.05, -5.5), "Gold"))
    sign = block("RebirthSign", (12, 2, 0.35), (0, 5.1, -5.5), "Navy")
    sign["Children"].append(surface_gui("RebirthSignText", [text_label("TextLabel", "REBIRTH\nRESET FOR A PERMANENT BONUS", "Gold", size=(1, 0, 1, 0), wrapped=True)]))
    children.append(sign)
    console = next(child for child in children if child["Name"] == "RebirthConsole")
    console["Children"].append(prompt("RebirthPrompt", "Open Rebirth", "Reset for a permanent Bonus", 8, True, True))
    model = instance("RebirthStation", "Model", children=children, attrs={"StationType": "Rebirth", "StaticWorld": True})
    position = config_position("RebirthStation")
    set_primary_part(model, "RebirthStationBase")
    return finalize(model, (position[0], position[1] + 0.3, position[2]), 0.3, True)


def index_wall():
    ids = pet_ids()
    children = [
        block("IndexWallBase", (36, 0.6, 8), (0, 0.3, 0), "Navy", collidable=True),
    ]
    for side in (-1, 1):
        children.append(block("IndexWallPost", (0.6, 12, 0.6), (side * 16, 6, 1), "Gold"))
    children.extend([
        block("IndexWallPanel", (34, 10, 0.8), (0, 6.5, 1.5), "Navy"),
        block("IndexWallConsole", (8, 2.2, 2), (0, 1.4, -5.5), "Blue", collidable=True),
        block("IndexWallConsoleScreen", (7, 1.2, 0.18), (0, 1.7, -6.55), "Gold", "Neon"),
        anchor("IndexWallAnchor", (0, 1.5, -7)),
    ])
    sign = block("IndexWallSign", (32, 8.5, 0.12), (0, 6.5, 1.02), "Blue", "Neon", 0.25)
    sign["Children"].append(surface_gui("IndexWallSignText", [
        text_label("IndexWallTitle", "PET INDEX · HATCH COLLECTION", "Gold", (0, 0, 0, 0), (1, 0, 0.2, 0), scaled=False, text_size=48, stroke_transparency=0.15),
        text_label("IndexWallProgress", "Collection 0 / 0 · Rebirth 0 / 0", "Cyan", (0, 0, 0.82, 0), (1, 0, 0.16, 0), scaled=False, text_size=36, stroke_transparency=0.15),
    ], canvas_size=(1024, 256)))
    children.append(sign)
    column_count = min(len(ids), 18)
    row_count = math.ceil(len(ids) / column_count)
    compact = len(ids) > 18
    socket_size = 1.5 if compact else 2.3
    spacing_x = 1.8 if compact else 2.8
    for index, pet_id in enumerate(ids, 1):
        row = (index - 1) // column_count
        column = (index - 1) % column_count
        items_in_row = min(column_count, len(ids) - row * column_count)
        x = (column - (items_in_row - 1) / 2) * spacing_x
        y = 6.1 + (row - (row_count - 1) / 2) * 1.9
        children.append(block(f"IndexPetSocket_{index:02d}", (socket_size, socket_size, 0.25), (x, y, 0.75), "Purple", "Neon", 0.35))
        children[-1]["Properties"]["Attributes"]["PetId"] = {"String": pet_id}
        children.append(anchor(f"IndexPetAnchor_{index:02d}", (x, y, 0.45)))
    console = next(child for child in children if child["Name"] == "IndexWallConsole")
    console["Children"].append(prompt("PetIndexPrompt", "Open Pet Index", "Collection and Milestones", 8, True, True))
    model = instance("IndexWall", "Model", children=children, attrs={"StationType": "PetIndex", "StaticWorld": True})
    position = config_position("PetIndexStation")
    set_primary_part(model, "IndexWallBase")
    return finalize(model, (position[0], position[1] + 0.3, position[2]), 0.3, True)


def leaderboard_panel(name, title, x, accent):
    panel = block(name, (19, 18, 0.8), (x, 9.6, 1.5), "Navy")
    sign = block(name + "Text", (18.2, 17.2, 0.12), (x, 9.6, 1.02), accent, "Neon", 0.1)
    surface = surface_gui(name + "Surface", [
        text_label(name + "Title", title, "White", (0, 0, 0.02, 0), (1, 0, 0.12, 0), stroke_transparency=0),
        text_label(name + "List", "No entries yet", "White", (0.03, 0, 0.16, 0), (0.94, 0, 0.8, 0), wrapped=False, align_x="Left", align_y="Top", stroke_transparency=0),
    ], canvas_size=(512, 512))
    surface["Properties"].update({
        "SizingMode": "FixedSize",
        "LightInfluence": 0,
        "ZOffset": 1,
        "AlwaysOnTop": False,
    })
    for label in surface["Children"]:
        label["Properties"]["ZIndex"] = 2
    sign["Children"].append(surface)
    return [panel, sign]


def leaderboard():
    children = [
        block("LeaderboardBase", (60, 0.6, 8), (0, 0.3, 0), "Navy", collidable=True),
        block("LeaderboardRoof", (60, 0.6, 2), (0, 19.2, 1), "Purple"),
        anchor("LeaderboardAnchor", (0, 1.5, -4)),
    ]
    for side in (-1, 1):
        children.append(block("LeaderboardPost", (0.6, 19.5, 0.6), (side * 28, 9.75, 1), "Gold"))
    children.extend(leaderboard_panel("DamageBoard", "TOP BOSS DAMAGE · SESSION", -20, "Orange"))
    children.extend(leaderboard_panel("HatchBoard", "TOTAL HATCHES", 0, "Cyan"))
    children.extend(leaderboard_panel("TierBoard", "HIGHEST EGG TIER", 20, "Purple"))
    model = instance("Leaderboard", "Model", children=children, attrs={"StationType": "Leaderboard", "StaticWorld": True})
    position = config_position("Leaderboards")
    set_primary_part(model, "LeaderboardBase")
    return finalize(model, (position[0], position[1] + 0.3, position[2]), 0.3, True)


RUNTIME_DIR.mkdir(parents=True, exist_ok=True)
models = {
    "Marketplace.model.json": marketplace(),
    "FusionStation.model.json": fusion(),
    "RecycleStation.model.json": recycle(),
    "RebirthStation.model.json": rebirth(),
    "IndexWall.model.json": index_wall(),
    "Leaderboard.model.json": leaderboard(),
}
for filename, model in models.items():
    write_model(filename, model)

index = models["IndexWall.model.json"]
sockets = [child for child in index["Children"] if child["Name"].startswith("IndexPetSocket_")]
anchors = [child for child in index["Children"] if child["Name"].startswith("IndexPetAnchor_")]
assert len(sockets) == 53 and len(anchors) == 53
assert len({child["Properties"]["Attributes"]["PetId"]["String"] for child in sockets}) == 53
for model in models.values():
    assert model["attributes"]["StaticWorld"] == {"Bool": True}
    assert all("StaticLocalPosition" not in child.get("Properties", {}) for child in model["Children"])
print("STATIC_STATIONS_OK models=6 index_sockets=53 index_anchors=53")

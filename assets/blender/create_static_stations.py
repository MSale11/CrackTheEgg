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
    "Stone": (128, 130, 138),
    "StoneLight": (180, 182, 190),
    "StoneDark": (75, 78, 88),
    "Wood": (156, 102, 55),
    "WoodDark": (91, 57, 35),
    "WoodLight": (205, 155, 95),
    "Cream": (255, 244, 214),
    "Water": (55, 205, 255),
    "Green": (80, 235, 130),
    "Red": (235, 75, 75),
    "Yellow": (255, 215, 75),
    "Silver": (195, 205, 215),
    "Bronze": (205, 125, 65),
}

IDENTITY = ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))
UPRIGHT = ((0.0, -1.0, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0))


def rgb(name):
    return [component / 255 for component in COLORS[name]]


def multiply(a, b):
    return tuple(tuple(sum(a[row][k] * b[k][column] for k in range(3)) for column in range(3)) for row in range(3))


def rotation_y(angle):
    radians = math.radians(angle)
    cosine = math.cos(radians)
    sine = math.sin(radians)
    return ((cosine, 0.0, sine), (0.0, 1.0, 0.0), (-sine, 0.0, cosine))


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


def block(name, size, position, color, material="Metal", transparency=0, collidable=False, local_rotation=IDENTITY):
    return part(name, size, position, color, material, transparency, collidable, "Block", local_rotation)


def cylinder(name, size, position, color, material="Metal", transparency=0, collidable=False, upright=False):
    return part(name, size, position, color, material, transparency, collidable, "Cylinder", UPRIGHT if upright else IDENTITY)


def ball(name, size, position, color, material="Neon", transparency=0):
    return part(name, size, position, color, material, transparency, False, "Ball")


def anchor(name, position):
    return part(name, (0.25, 0.25, 0.25), position, "White", "SmoothPlastic", 1, False, "Block", IDENTITY, True)


def ring(children, radius, y, count, size, color, center_x=0, center_z=0):
    for index in range(count):
        angle = index * math.tau / count
        children.append(block("EnergyNode", (size, size, size), (center_x + math.cos(angle) * radius, y, center_z + math.sin(angle) * radius), color, "Neon"))


def text_label(name, text, color="White", position=None, size=None, scaled=True, wrapped=False, bold=True, align_x="Center", align_y="Center", text_size=None, stroke_transparency=0.2, clips_descendants=False):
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
    if clips_descendants:
        properties["ClipsDescendants"] = True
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
    if isinstance(rotate, bool):
        rotation = look_rotation(position, (0, position[1], 0)) if rotate else IDENTITY
    else:
        rotation = rotate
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


def z_rotation(angle):
    radians = math.radians(angle)
    cosine = math.cos(radians)
    sine = math.sin(radians)
    return ((cosine, -sine, 0.0), (sine, cosine, 0.0), (0.0, 0.0, 1.0))


def platform(prefix, width, depth, height=1.2, color_name="Stone"):
    base_height = height - 0.2
    children = [
        block(prefix + "Base", (width, base_height, depth), (0, base_height / 2, 0), color_name, "Rock", collidable=True),
        block(prefix + "Top", (width, 0.2, depth), (0, height - 0.1, 0), "StoneLight", "Concrete", collidable=True),
    ]
    for index in range(1, 5):
        step_height = height * index / 4
        z = -depth / 2 - 6 + (index - 0.5) * 1.5
        children.append(
            block(
                f"{prefix}_Step_{index}",
                (min(width - 4, 12), step_height, 1.55),
                (0, step_height / 2, z),
                "Stone",
                "Concrete",
                collidable=True,
            )
        )
    return children, base_height / 2


def railings(prefix, width, depth, height):
    children = []
    for side in (-1, 1):
        x = side * (width / 2 - 0.5)
        for index in range(5):
            z = -depth / 2 + 2 + index * (depth - 4) / 4
            children.append(block(f"{prefix}_RailPost", (0.45, 2.4, 0.45), (x, height + 1.2, z), "StoneLight", "Concrete"))
        children.append(block(f"{prefix}_Rail", (0.25, 0.25, depth - 2), (x, height + 2.2, 0), "StoneLight", "Concrete"))
    for index in range(7):
        x = -width / 2 + 2 + index * (width - 4) / 6
        children.append(
            block(f"{prefix}_BackRailPost", (0.45, 2.4, 0.45), (x, height + 1.2, depth / 2 - 0.5), "StoneLight", "Concrete")
        )
    children.append(block(f"{prefix}_BackRail", (width - 2, 0.25, 0.25), (0, height + 2.2, depth / 2 - 0.5), "StoneLight", "Concrete"))
    return children


def crystal(name, position, scale=1, color_name="Cyan"):
    return [
        ball(name, (1.4 * scale, 3.8 * scale, 1.4 * scale), position, color_name, "Neon", 0.15),
        ball(name + "Core", (0.55 * scale, 2.2 * scale, 0.55 * scale), position, "White", "Neon", 0.35),
    ]


def lamp(name, position):
    x, y, z = position
    return [
        block(name + "Post", (0.28, 4, 0.28), (x, y + 2, z), "StoneDark", "Metal"),
        block(name + "Light", (0.85, 1, 0.85), (x, y + 4.2, z), "Gold", "Neon", 0.1),
        block(name + "Cap", (1.1, 0.25, 1.1), (x, y + 4.85, z), "StoneDark", "Metal"),
    ]


def beam(name, start, finish, width, color_name, material="Neon", transparency=0):
    length = math.sqrt(sum((finish[index] - start[index]) ** 2 for index in range(3)))
    midpoint = tuple((start[index] + finish[index]) / 2 for index in range(3))
    return part(
        name,
        (width, width, length),
        midpoint,
        color_name,
        material,
        transparency,
        False,
        "Block",
        look_rotation(start, finish),
    )


def interaction_pad(prefix, depth, color_name):
    z = -depth / 2 - 9
    children = [cylinder(prefix + "Pad", (0.12, 5, 5), (0, 0.08, z), color_name, "Neon", 0.25, False, True)]
    for index in range(12):
        angle = index * math.tau / 12
        children.append(
            block(
                prefix + "PadNode",
                (0.35, 0.18, 0.35),
                (math.cos(angle) * 2.25, 0.18, z + math.sin(angle) * 2.25),
                color_name,
                "Neon",
            )
        )
    return children


def sign_block(name, text, position, size, color_name="Gold"):
    sign = block(name, size, position, "Navy", "Metal")
    sign["Children"].append(surface_gui(name + "Text", [text_label("TextLabel", text, color_name, size=(1, 0, 1, 0), wrapped=True)]))
    return sign


def finish_station(model, section, base_name, base_y, scale=1):
    position = config_position(section)
    set_primary_part(model, base_name)
    if scale != 1:
        scale_model(model, scale)
    return finalize(
        model,
        (position[0], position[1] + base_y * scale, position[2]),
        base_y * scale,
        rotation_y(config_number(section, "RotationY", 0)),
    )


def attach_prompt(children, target_name, prompt_instance):
    target = next(child for child in children if child["Name"] == target_name)
    target["Children"].append(prompt_instance)


def marketplace():
    children, base_y = platform("Marketplace", 52, 30, 0.6, "WoodDark")
    stalls = ((-17, "Left", "Yellow"), (0, "Center", "Red"), (17, "Right", "Orange"))
    for x, suffix, accent in stalls:
        prefix = "Marketplace" + suffix
        counter_name = "MarketplaceCounter" if suffix == "Center" else f"MarketplaceSideCounter_{suffix}"
        counter = block(counter_name, (13, 1.8, 3), (x, 1.5, 1), "Wood", "Wood", collidable=True)
        counter["Properties"]["Attributes"] = attributes(Functional=suffix == "Center", Decorative=suffix != "Center")
        children.append(counter)
        children.append(block(prefix + "CounterTop", (13.8, 0.25, 3.6), (x, 2.5, 1), "WoodLight", "Wood", collidable=True))
        for side in (-1, 1):
            for z in (-3, 5):
                children.append(block(prefix + "Post", (0.45, 5.4, 0.45), (x + side * 6, 3.3, z), "WoodDark", "Wood", collidable=True))
        for strip in range(7):
            children.append(
                block(
                    prefix + "Awning",
                    (2, 0.3, 12),
                    (x - 6 + strip * 2, 6.2, 1),
                    accent if strip % 2 == 0 else "White",
                    "Fabric",
                )
            )
        for index in range(3):
            children.append(ball(prefix + "Produce", (0.8, 0.8, 0.8), (x - 3 + index * 3, 3, 0.5), accent, "SmoothPlastic"))
    children.append(sign_block("MarketplaceSign", "MARKETPLACE", (0, 8.2, 4), (18, 2.5, 0.5), "Gold"))
    children.extend(lamp("MarketplaceLampLeft", (-23, 0.6, -8)))
    children.extend(lamp("MarketplaceLampRight", (23, 0.6, -8)))
    for side in (-1, 1):
        children.append(block("MarketplaceCrate", (3, 3, 3), (side * 22, 2.1, 7), "WoodLight", "Wood", collidable=True))
        children.append(cylinder("MarketplaceBarrel", (3, 2.4, 2.4), (side * 22, 1.8, -2), "Wood", "Wood", collidable=True, upright=True))
    children.append(anchor("MarketplaceAnchor", (0, 2.5, -8)))
    children.extend(interaction_pad("Marketplace", 30, "Gold"))
    attach_prompt(
        children,
        "MarketplaceCounter",
        prompt("MarketplacePrompt", "Open Marketplace", "Cannon Upgrades", config_number("Marketplace", "PromptDistance", 16), True, True),
    )
    model = instance(
        "Marketplace",
        "Model",
        children=children,
        attrs={"StationType": "Marketplace", "StaticWorld": True, "WorldPositioned": True, "FunctionalStands": 1, "DecorativeStands": 2},
    )
    scale = config_number("Marketplace", "VisualScale", 1)
    model["Properties"]["Attributes"]["VisualScale"] = {"Float64": scale}
    return finish_station(model, "Marketplace", "MarketplaceBase", base_y, scale)


def fusion():
    children, base_y = platform("FusionStation", 34, 30, 1.2)
    children.extend(railings("Fusion", 34, 30, 1.2))
    children.append(cylinder("FusionCauldron", (2.2, 10, 10), (0, 2.3, 2), "StoneDark", "Metal", collidable=True, upright=True))
    children.append(ball("FusionCauldronCore", (7, 2, 7), (0, 3.55, 2), "Purple", "Neon", 0.2))
    ring(children, 5, 3.55, 16, 0.45, "Gold", center_z=2)
    pylons = ((-10, -5), (10, -5), (0, 9))
    for index, (x, z) in enumerate(pylons, 1):
        children.append(cylinder(f"FusionInputBase_{index}", (1.2, 3.6, 3.6), (x, 1.8, z), "StoneDark", "Metal", collidable=True, upright=True))
        children.append(cylinder(f"FusionInput_{index}", (4.8, 1.8, 1.8), (x, 4.8, z), "Cyan", "Neon", 0.35, False, True))
        children.append(block(f"FusionInputCap_{index}", (2.4, 0.6, 2.4), (x, 7.4, z), "Stone", "Metal"))
        children.extend(crystal(f"FusionInputCrystal_{index}", (x, 9.2, z), 0.85, "Cyan" if index != 2 else "Purple"))
        children.append(anchor(f"FusionInputAnchor_{index}", (x, 2.2, z)))
        children.append(beam(f"FusionPipe_{index}", (x, 2.8, z), (0, 2.8, 2), 0.55, "Purple" if index != 2 else "Cyan"))
    children.extend([
        block("FusionResultBeam", (1.2, 2.4, 1.2), (0, 4.6, 2), "Purple", "Neon", 0.55),
        ball("FusionResult", (3.2, 4.2, 3.2), (0, 6.4, 2), "Magenta", "Neon", 0.15),
        cylinder("FusionResultGlow", (0.25, 5.5, 5.5), (0, 3.8, 2), "Cyan", "Neon", 0.2, False, True),
        anchor("FusionResultAnchor", (0, 6.4, 2)),
        block("FusionConsole", (7, 2.2, 2), (0, 2.3, -11), "StoneDark", "Metal", collidable=True),
        block("FusionConsoleScreen", (6.2, 1.2, 0.18), (0, 2.5, -12.05), "Cyan", "Neon"),
        anchor("FusionStationAnchor", (0, 2.2, -13)),
    ])
    children.append(
        sign_block(
            "FusionSign",
            "FUSION LAB\nBASE → GOLD → DIAMOND → RAINBOW\nTRAITS & RARITY",
            (0, 6.8, -11),
            (18, 3.4, 0.45),
            "Magenta",
        )
    )
    for side in (-1, 1):
        children.extend(crystal(f"FusionCrystal_{side}", (side * 14, 3.2, 9), 1.1, "Purple" if side < 0 else "Cyan"))
        children.extend(lamp(f"FusionLamp_{side}", (side * 14, 1.2, -8)))
    children.extend(interaction_pad("Fusion", 30, "Purple"))
    attach_prompt(children, "FusionConsole", prompt("FusionPrompt", "Open Fusion Lab", "Fuse 3 Pets", 8, True, True))
    model = instance("FusionStation", "Model", children=children, attrs={"StationType": "Fusion", "StaticWorld": True, "WorldPositioned": True, "InputPylons": 3})
    return finish_station(model, "FusionStation", "FusionStationBase", base_y)


def recycle():
    children, base_y = platform("RecycleStation", 36, 30, 0.8, "StoneDark")
    children.extend([
        block("RecycleMachineBody", (16, 7, 12), (0, 4.3, 2), "Stone", "Metal", collidable=True),
        block("RecycleMachineTop", (17, 0.6, 13), (0, 8.1, 2), "Gold", "Metal"),
        block("RecycleHopperBase", (8, 1, 8), (0, 8.8, 2), "StoneDark", "Metal", collidable=True),
        cylinder("RecycleChimney", (6, 1.5, 1.5), (5, 11, 3), "StoneDark", "Metal", collidable=True, upright=True),
        cylinder("RecycleChimneyRim", (0.5, 2, 2), (5, 14.1, 3), "Gold", "Metal", upright=True),
        block("RecycleConsole", (7, 2.2, 2), (9, 1.9, -10), "StoneDark", "Metal", collidable=True),
        block("RecycleConsoleScreen", (6.1, 1.25, 0.18), (9, 2.1, -11.05), "Green", "Neon"),
        ball("RecycleCore", (4, 4, 4), (0, 4.5, -4.5), "Green", "Neon", 0.2),
        anchor("RecycleStationAnchor", (9, 2, -12)),
    ])
    for side in (-1, 1):
        children.append(block("RecycleHopperWall", (0.6, 4, 8), (side * 4, 10.5, 2), "Stone", "Metal", local_rotation=z_rotation(side * 18)))
        children.append(block("RecycleHopperWall", (8, 4, 0.6), (0, 10.5, 2 + side * 4), "Stone", "Metal", local_rotation=z_rotation(-side * 18)))
    for gear_index, (x, y, radius) in enumerate(((-4, 4.5, 2.4), (1, 5.5, 1.8), (4, 3.5, 1.4)), 1):
        children.append(ball(f"RecycleGear_{gear_index}", (radius * 2, radius * 2, 0.8), (x, y, -4.3), "Gold", "Metal"))
        for tooth in range(8):
            angle = tooth * math.tau / 8
            children.append(
                block(
                    f"RecycleGearTooth_{gear_index}",
                    (0.65, 0.65, 0.7),
                    (x + math.cos(angle) * radius, y + math.sin(angle) * radius, -4.3),
                    "Gold",
                    "Metal",
                )
            )
    children.append(block("RecycleConveyor", (12, 0.8, 4), (12, 1.4, 1), "StoneDark", "Metal", collidable=True))
    for index in range(6):
        children.append(cylinder("RecycleConveyorRoller", (1.2, 0.8, 4.2), (7 + index * 2, 1.8, 1), "Silver", "Metal", upright=True))
        children.append(block("RecycleScrap", (0.8, 0.8, 0.8), (7 + index * 2, 2.5, 1), ("Red", "Cyan", "Gold", "Green", "Purple", "Orange")[index], "SmoothPlastic"))
    children.append(block("RecycleBin", (8, 4, 6), (-10, 2.8, -7), "WoodDark", "Metal", collidable=True))
    for index in range(8):
        children.append(ball("RecycleBinScrap", (1, 1, 1), (-12 + (index % 4) * 1.4, 5 + (index // 4), -8 + (index % 2)), ("Cyan", "Gold", "Green", "Purple")[index % 4], "SmoothPlastic"))
    children.append(beam("RecycleGreenPipe", (-8, 4, 2), (-8, 4, -6), 0.8, "Green"))
    children.append(beam("RecycleGreenPipe", (-8, 4, -6), (-3, 4, -6), 0.8, "Green"))
    children.append(sign_block("RecycleSign", "RECYCLER\nPETS → RARITY-SHARDS", (0, 7, -5), (13, 2.4, 0.45), "Green"))
    for side in (-1, 1):
        for index in range(4):
            children.append(block("RecycleHazard", (2, 0.25, 0.6), (side * 15, 1, -10 + index * 5), "Gold" if index % 2 == 0 else "Navy", "Metal"))
    children.extend(interaction_pad("Recycle", 30, "Green"))
    attach_prompt(
        children,
        "RecycleConsole",
        prompt("RecyclePrompt", "Open Recycling", "Convert Pets into Rarity Shards", config_number("RecycleStation", "PromptDistance", 8), True, True),
    )
    model = instance("RecycleStation", "Model", children=children, attrs={"StationType": "Recycle", "StaticWorld": True, "WorldPositioned": True})
    return finish_station(model, "RecycleStation", "RecycleStationBase", base_y)


def rebirth():
    children, base_y = platform("RebirthStation", 34, 32, 1.2)
    children.append(cylinder("RebirthCircularTop", (0.25, 30, 30), (0, 1.3, 1), "StoneLight", "Concrete", collidable=True, upright=True))
    for side in (-1, 1):
        children.append(block("RebirthPortalPillar", (3, 9, 3), (side * 6, 5.7, 3), "Stone", "Rock", collidable=True))
        children.append(block("RebirthPillarGlow", (3.2, 0.35, 3.2), (side * 6, 6.5, 3), "Cyan", "Neon"))
        for wing in range(5):
            children.append(
                block(
                    "RebirthWing",
                    (2.2, 5.5 - wing * 0.55, 1.2),
                    (side * (8.5 + wing * 1.5), 5.5 + wing * 0.8, 3),
                    "StoneLight",
                    "Rock",
                    local_rotation=z_rotation(side * (-25 - wing * 8)),
                )
            )
        children.extend(crystal(f"RebirthCrystal_{side}", (side * 12, 3.2, -5), 1.1, "Cyan"))
    for index in range(9):
        angle = math.pi * index / 8
        x = math.cos(angle) * 6
        y = 9.2 + math.sin(angle) * 6
        children.append(block("RebirthArch", (2.6, 2.6, 3), (x, y, 3), "StoneLight", "Rock", local_rotation=z_rotation(math.degrees(angle) - 90)))
        if index % 2 == 0:
            children.append(block("RebirthArchRune", (0.8, 0.8, 0.2), (x, y, 1.45), "Cyan", "Neon"))
    children.extend([
        ball("RebirthCore", (10, 12, 2), (0, 9.2, 3), "Purple", "Neon", 0.25),
        ball("RebirthCoreGlow", (7, 9, 1.2), (0, 9.2, 2.2), "Cyan", "Neon", 0.2),
        cylinder("RebirthPortalBase", (0.3, 10, 10), (0, 1.5, 3), "Cyan", "Neon", 0.25, False, True),
        block("RebirthConsole", (7, 2.2, 2), (0, 2.3, -11), "StoneDark", "Metal", collidable=True),
        block("RebirthConsoleScreen", (6.1, 1.25, 0.18), (0, 2.5, -12.05), "Cyan", "Neon"),
        anchor("RebirthStationAnchor", (0, 2.2, -13)),
    ])
    children.append(
        sign_block(
            "RebirthSign",
            "REBIRTH\nRESET FOR A PERMANENT BONUS",
            (0, 4.8, -12),
            (16, 3, 0.45),
            "Cyan",
        )
    )
    children.extend(interaction_pad("Rebirth", 32, "Cyan"))
    attach_prompt(children, "RebirthConsole", prompt("RebirthPrompt", "Open Rebirth", "Reset for a permanent Bonus", 8, True, True))
    model = instance("RebirthStation", "Model", children=children, attrs={"StationType": "Rebirth", "StaticWorld": True, "WorldPositioned": True})
    return finish_station(model, "RebirthStation", "RebirthStationBase", base_y)


def index_wall():
    children, base_y = platform("IndexWall", 32, 30, 1.2)
    children.extend(railings("Index", 32, 30, 1.2))
    children.extend([
        block("IndexBookPedestal", (11, 4, 9), (0, 3.2, 2), "WoodDark", "Wood", collidable=True),
        block("IndexBookPedestalTrim", (12, 0.5, 10), (0, 5.2, 2), "Gold", "Metal"),
        block("IndexBookCoverLeft", (7.4, 0.45, 11), (-3.6, 5.8, 2), "WoodDark", "Wood", local_rotation=z_rotation(-10)),
        block("IndexBookCoverRight", (7.4, 0.45, 11), (3.6, 5.8, 2), "WoodDark", "Wood", local_rotation=z_rotation(10)),
        block("IndexBookPage_Left", (7, 0.55, 10.4), (-3.5, 6.2, 2), "Cream", "SmoothPlastic", local_rotation=z_rotation(-10)),
        block("IndexBookPage_Right", (7, 0.55, 10.4), (3.5, 6.2, 2), "Cream", "SmoothPlastic", local_rotation=z_rotation(10)),
        block("IndexBookSpine", (0.8, 0.8, 11), (0, 6.1, 2), "Gold", "Metal"),
        block("IndexWallConsole", (7, 2.2, 2), (0, 2.3, -10), "StoneDark", "Metal", collidable=True),
        block("IndexWallConsoleScreen", (6.1, 1.25, 0.18), (0, 2.5, -11.05), "Cyan", "Neon"),
        anchor("IndexWallAnchor", (0, 2.2, -12)),
    ])
    for side in (-1, 1):
        for line in range(5):
            children.append(
                block(
                    "IndexBookLine",
                    (4.8, 0.05, 0.12),
                    (side * 3.5, 6.55, -1.5 + line * 1.5),
                    "WoodLight",
                    "SmoothPlastic",
                    local_rotation=z_rotation(side * 10),
                )
            )
        children.extend(crystal(f"IndexCrystal_{side}", (side * 12, 3, 8), 0.9, "Cyan"))
        children.extend(lamp(f"IndexLamp_{side}", (side * 12, 1.2, -6)))
    hologram = block("IndexHologram", (12, 7, 0.25), (0, 11.5, 3), "Cyan", "Neon", 0.55)
    hologram["Children"].append(surface_gui("IndexHologramText", [text_label("TextLabel", "PET INDEX\nOPEN THE BOOK", "White", size=(1, 0, 1, 0), wrapped=True)]))
    children.append(hologram)
    children.append(sign_block("IndexWallSign", "INDEX", (0, 3.8, -12), (11, 2, 0.4), "Cyan"))
    children.extend(interaction_pad("Index", 30, "Cyan"))
    attach_prompt(children, "IndexWallConsole", prompt("PetIndexPrompt", "Open Pet Index", "Collection and Milestones", 8, True, True))
    model = instance("IndexWall", "Model", children=children, attrs={"StationType": "PetIndex", "StaticWorld": True, "WorldPositioned": True, "PhysicalPetGallery": False})
    return finish_station(model, "PetIndexStation", "IndexWallBase", base_y)


def leaderboard_panel(name, title, x, accent):
    panel = block(name, (15, 16, 0.8), (x, 9.5, 2), "Navy", "Metal")
    sign = block(name + "Text", (14.2, 15.2, 0.12), (x, 9.5, 1.52), accent, "Neon", 0.1)
    surface = surface_gui(name + "Surface", [
        text_label(name + "Title", title, "White", (0, 0, 0.02, 0), (1, 0, 0.12, 0), scaled=False, text_size=30, stroke_transparency=0),
        text_label(name + "List", "No entries yet", "White", (0.03, 0, 0.16, 0), (0.94, 0, 0.8, 0), scaled=False, wrapped=False, align_x="Left", align_y="Top", text_size=28, stroke_transparency=0, clips_descendants=True),
    ], canvas_size=(512, 512))
    surface["Properties"].update({"SizingMode": "FixedSize", "LightInfluence": 0, "ZOffset": 1, "AlwaysOnTop": False})
    for label in surface["Children"]:
        label["Properties"]["ZIndex"] = 2
    sign["Children"].append(surface)
    return [panel, sign]


def leaderboard():
    children, base_y = platform("Leaderboard", 54, 26, 1.2)
    children.extend(railings("Leaderboard", 54, 26, 1.2))
    for side in (-1, 1):
        children.append(block("LeaderboardPost", (1, 18, 1), (side * 25, 10.2, 2), "StoneLight", "Concrete", collidable=True))
        children.append(block("LeaderboardPostTrim", (1.4, 0.5, 1.4), (side * 25, 19.2, 2), "Gold", "Metal"))
    children.extend(leaderboard_panel("DamageBoard", "TOP BOSS DAMAGE · SESSION", -17, "Orange"))
    children.extend(leaderboard_panel("HatchBoard", "TOTAL HATCHES", 0, "Cyan"))
    children.extend(leaderboard_panel("TierBoard", "HIGHEST EGG TIER", 17, "Purple"))
    children.append(block("LeaderboardRoof", (54, 0.8, 3), (0, 19, 2), "StoneLight", "Concrete"))
    children.append(sign_block("LeaderboardSign", "LEADERBOARD", (0, 20.5, 2), (22, 2.4, 0.6), "Gold"))
    for index in range(5):
        children.append(block("LeaderboardCrown", (1.2, 1.8 + (index % 2) * 0.8, 1), (-3 + index * 1.5, 22.3, 2), "Gold", "Metal", local_rotation=z_rotation(-15 + index * 7.5)))
    podium = (("Gold", 0, 2.2, "1st"), ("Silver", -5, 1.5, "2nd"), ("Bronze", 5, 1.1, "3rd"))
    for color_name, x, height, label in podium:
        children.append(block("LeaderboardPodium", (4, height, 4), (x, 1.2 + height / 2, -17), color_name, "Metal", collidable=True))
        children.append(sign_block("LeaderboardPodiumLabel", label, (x, 1.4 + height, -19.1), (3.4, 0.8, 0.25), "White"))
    children.append(anchor("LeaderboardAnchor", (0, 1.5, -10)))
    model = instance("Leaderboard", "Model", children=children, attrs={"StationType": "Leaderboard", "StaticWorld": True, "WorldPositioned": True, "MaxEntries": 8})
    return finish_station(model, "Leaderboards", "LeaderboardBase", base_y)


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


def walk(item):
    yield item
    for child in item.get("Children", []):
        yield from walk(child)


fusion_nodes = list(walk(models["FusionStation.model.json"]))
assert len([item for item in fusion_nodes if item.get("Name") in {"FusionInput_1", "FusionInput_2", "FusionInput_3"}]) == 3
assert len([item for item in fusion_nodes if item.get("Name", "").startswith("FusionInputAnchor_")]) == 3
market_nodes = list(walk(models["Marketplace.model.json"]))
assert len([item for item in market_nodes if item.get("Name") == "MarketplaceCounter" or item.get("Name", "").startswith("MarketplaceSideCounter_")]) == 3
assert len([item for item in market_nodes if item.get("ClassName") == "ProximityPrompt"]) == 1
index_nodes = list(walk(models["IndexWall.model.json"]))
assert len([item for item in index_nodes if item.get("Name") in {"IndexBookPage_Left", "IndexBookPage_Right"}]) == 2
assert not any(item.get("Name", "").startswith(("IndexPetSocket_", "IndexPetAnchor_")) or item.get("Name") == "IndexWallProgress" for item in index_nodes)
primary_bases = {
    "Marketplace": "MarketplaceBase",
    "FusionStation": "FusionStationBase",
    "RecycleStation": "RecycleStationBase",
    "RebirthStation": "RebirthStationBase",
    "IndexWall": "IndexWallBase",
    "Leaderboard": "LeaderboardBase",
}
for model in models.values():
    name = model["Name"]
    assert model["attributes"]["StaticWorld"] == {"Bool": True}
    assert model["attributes"]["WorldPositioned"] == {"Bool": True}
    target = f"{name}PrimaryPart"
    assert model["attributes"]["Rojo_Target_PrimaryPart"] == target
    base = next(child for child in model["Children"] if child["Name"] == primary_bases[name])
    assert base["attributes"]["Rojo_Id"] == target
    assert all("StaticLocalPosition" not in item.get("Properties", {}) for item in walk(model))
print("STATIC_STATIONS_OK models=6 fusion_inputs=3 marketplace_stalls=3 functional_stands=1 index_book=true physical_pet_gallery=false")

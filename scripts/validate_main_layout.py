import argparse
import base64
import json
import math
import re
import sys
import xml.etree.ElementTree as ET
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STATIONS = {
    "Marketplace": ("Marketplace.model.json", "MarketplaceBase", (-65, 0.2, 65)),
    "FusionStation": ("FusionStation.model.json", "FusionStationBase", (-130, 0.5, 60)),
    "RecycleStation": ("RecycleStation.model.json", "RecycleStationBase", (50, 0.3, 136)),
    "RebirthStation": ("RebirthStation.model.json", "RebirthStationBase", (130, 0.5, 60)),
    "IndexWall": ("IndexWall.model.json", "IndexWallBase", (-50, 0.5, 136)),
    "Leaderboard": ("Leaderboard.model.json", "LeaderboardBase", (55, 0.5, 65)),
}
ROTATIONS = {
    "Marketplace": 180,
    "FusionStation": -90,
    "RecycleStation": 0,
    "RebirthStation": 90,
    "IndexWall": 0,
    "Leaderboard": 180,
}
MODEL_NAMES = ("StarterPlatform", *STATIONS)
PAD_POSITIONS = (
    (-100, 6.09, -87),
    (-33.333333, 6.09, -87),
    (33.333333, 6.09, -87),
    (100, 6.09, -87),
    (-100, 6.09, -12),
    (-33.333333, 6.09, -12),
    (33.333333, 6.09, -12),
    (100, 6.09, -12),
)
PATHS = {
    "Path_CenterStairs": ((0, 0.06, 71), (24, 0.08, 78)),
    "Path_CrossBack": ((0, 0.07, 48), (26, 0.08, 210)),
    "Path_CrossFront": ((-5, 0.08, 110), (26, 0.08, 120)),
    "Path_Marketplace": ((-65, 0.09, 98.5), (18, 0.08, 23)),
    "Path_Leaderboard": ((55, 0.10, 98.5), (18, 0.08, 23)),
    "Path_Fusion": ((-106.5, 0.11, 54), (16, 0.08, math.sqrt(153))),
    "Path_Rebirth": ((106.5, 0.12, 54), (16, 0.08, math.sqrt(153))),
}


def require(errors, condition, message):
    if not condition:
        errors.append(message)


def close(errors, actual, expected, message, tolerance=0.0001):
    if actual is None or not math.isclose(actual, expected, rel_tol=0, abs_tol=tolerance):
        errors.append(f"{message}: expected {expected}, got {actual}")


def close_vector(errors, actual, expected, message, tolerance=0.0001):
    require(errors, actual is not None and len(actual) >= len(expected), f"{message}: missing vector")
    if actual is None or len(actual) < len(expected):
        return
    for index, value in enumerate(expected):
        close(errors, actual[index], value, f"{message}[{index}]", tolerance)


def close_rotation(errors, actual, degrees, message, tolerance=0.0001):
    require(errors, actual is not None and len(actual) >= 9, f"{message}: missing rotation")
    if actual is None or len(actual) < 9:
        return
    radians = math.radians(degrees)
    cosine = math.cos(radians)
    sine = math.sin(radians)
    expected = (cosine, 0, sine, 0, 1, 0, -sine, 0, cosine)
    for index, value in enumerate(expected):
        close(errors, actual[index], value, f"{message}[{index}]", tolerance)


def walk_json(item):
    yield item
    for child in item.get("Children", []):
        yield from walk_json(child)


def json_inventory(model):
    nodes = list(walk_json(model))
    names = Counter(item.get("Name") for item in nodes if item.get("Name"))
    classes = Counter(item.get("ClassName") for item in nodes)
    return nodes, names, classes


def json_attributes(item):
    attributes = dict(item.get("attributes", {}))
    attributes.update(item.get("Properties", {}).get("Attributes", {}))
    return attributes


def attribute_value(attributes, name):
    value = attributes.get(name)
    if isinstance(value, dict) and len(value) == 1:
        return next(iter(value.values()))
    return value


def check_features(label, names, classes, errors):
    prefix = f"{label} features"
    if label == "StarterPlatform":
        for index in range(1, 9):
            suffix = f"{index:02d}"
            require(errors, names[f"PlayerPad_{suffix}"] == 1, f"{prefix}: missing PlayerPad_{suffix}")
            require(errors, names[f"PlayerPadLabel_{suffix}"] == 1, f"{prefix}: missing PlayerPadLabel_{suffix}")
        for staircase in ("CenterStairs", "RightStairs", "LeftStairs"):
            count = sum(count for name, count in names.items() if name.startswith(staircase + "_Step_"))
            require(errors, count == 6, f"{prefix}: {staircase} expected 6 steps, got {count}")
        for name in ("PlayerTerraceBase", "PlayerTerraceTop", "FountainBase", "FountainWater", "StarterSpawn"):
            require(errors, names[name] == 1, f"{prefix}: missing {name}")
        require(errors, names["FountainJet"] == 8, f"{prefix}: expected 8 fountain jets")
        require(errors, classes["SpawnLocation"] == 1, f"{prefix}: expected one SpawnLocation")
        require(errors, sum(count for name, count in names.items() if name.startswith("TerraceTile_")) == 50, f"{prefix}: expected 50 terrace tiles")
        require(errors, names["TerraceStoneRim"] == 7, f"{prefix}: expected seven rectangular rim segments")
        require(errors, names["TerraceRail"] == 7, f"{prefix}: expected seven rectangular rail segments")
        require(errors, names["TerraceRailPost"] == 43, f"{prefix}: expected 43 unique rectangular rail posts")
        require(errors, names["FountainPlaza"] == 1, f"{prefix}: missing FountainPlaza")
        for path in PATHS:
            require(errors, names[path] == 1, f"{prefix}: missing {path}")
        path_count = sum(count for name, count in names.items() if name.startswith("Path_"))
        require(errors, path_count == 7, f"{prefix}: expected 7 paths, got {path_count}")
        for path in ("Path_Index", "Path_Recycle"):
            require(errors, names[path] == 0, f"{prefix}: removed diagonal {path} remains")
    elif label == "Marketplace":
        for name in ("MarketplaceCounter", "MarketplaceSideCounter_Left", "MarketplaceSideCounter_Right"):
            require(errors, names[name] == 1, f"{prefix}: missing {name}")
        require(errors, classes["ProximityPrompt"] == 1, f"{prefix}: expected exactly one prompt")
    elif label == "FusionStation":
        for index in range(1, 4):
            require(errors, names[f"FusionInput_{index}"] == 1, f"{prefix}: missing FusionInput_{index}")
            require(errors, names[f"FusionInputAnchor_{index}"] == 1, f"{prefix}: missing FusionInputAnchor_{index}")
        require(errors, sum(count for name, count in names.items() if name.startswith("FusionInput_")) == 3, f"{prefix}: expected three inputs")
        for name in ("FusionCauldron", "FusionResult", "FusionResultAnchor"):
            require(errors, names[name] == 1, f"{prefix}: missing {name}")
        require(errors, classes["ProximityPrompt"] == 1, f"{prefix}: expected exactly one prompt")
    elif label == "RecycleStation":
        for name in (
            "RecycleMachineBody",
            "RecycleHopperBase",
            "RecycleConveyor",
            "RecycleCore",
            "RecycleBin",
            "RecycleGear_1",
            "RecycleGear_2",
            "RecycleGear_3",
        ):
            require(errors, names[name] == 1, f"{prefix}: missing {name}")
        require(errors, classes["ProximityPrompt"] == 1, f"{prefix}: expected exactly one prompt")
    elif label == "RebirthStation":
        for name in ("RebirthCore", "RebirthCoreGlow", "RebirthPortalBase"):
            require(errors, names[name] == 1, f"{prefix}: missing {name}")
        require(errors, names["RebirthArch"] >= 2, f"{prefix}: missing portal arch")
        require(errors, names["RebirthWing"] >= 2, f"{prefix}: missing portal wings")
        require(errors, classes["ProximityPrompt"] == 1, f"{prefix}: expected exactly one prompt")
    elif label == "IndexWall":
        for name in ("IndexBookPage_Left", "IndexBookPage_Right", "IndexBookSpine", "IndexHologram"):
            require(errors, names[name] == 1, f"{prefix}: missing {name}")
        require(errors, classes["ProximityPrompt"] == 1, f"{prefix}: expected exactly one prompt")
        forbidden = [name for name in names if name.startswith(("IndexPetSocket_", "IndexPetAnchor_")) or name == "IndexWallProgress"]
        require(errors, not forbidden, f"{prefix}: physical pet gallery remains: {forbidden}")
    elif label == "Leaderboard":
        for board in ("DamageBoard", "HatchBoard", "TierBoard"):
            require(errors, names[board] == 1, f"{prefix}: missing {board}")
            require(errors, names[board + "List"] == 1, f"{prefix}: missing {board}List")
        require(errors, names["LeaderboardPodium"] == 3, f"{prefix}: expected three podium blocks")
        require(errors, names["LeaderboardCrown"] == 5, f"{prefix}: expected five crown blocks")
        require(errors, names["LeaderboardSign"] == 1, f"{prefix}: missing LeaderboardSign")
        require(errors, classes["ProximityPrompt"] == 0, f"{prefix}: leaderboard must remain passive")


def check_source(errors):
    project = json.loads((ROOT / "default.project.json").read_text(encoding="utf-8"))
    world = project["tree"]["Workspace"]["ColossusHatch-World"]
    asset_packs = project["tree"]["ReplicatedStorage"]["AssetPacks"]
    require(errors, "StationTemplates" not in asset_packs, "StationTemplates duplicates Rojo_Id values and breaks PrimaryPart refs")
    for label in MODEL_NAMES:
        filename = "StarterPlatform.model.json" if label == "StarterPlatform" else STATIONS[label][0]
        require(errors, world.get(label, {}).get("$path") == f"assets/runtime/{filename}", f"Rojo path mismatch for {label}")

    config = (ROOT / "src/shared/GameConfig.lua").read_text(encoding="utf-8")
    for snippet in (
        "MainPlatformRadius = 180",
        "CenterZ = -49",
        "Width = 266",
        "Depth = 134",
        "LayoutVersion = 7",
        "TopY = 6",
        "SideStairOffsetX = 105",
        "FountainZ = 110",
        "FountainPlazaRadius = 26",
        "BranchPathWidth = 18",
        "CrossPathWidth = 26",
        "SpawnZ = 10",
        "ColumnPositions = { -100, -33.333333, 33.333333, 100 }",
        "RowOffsets = { -87, -12 }",
        "Position = { X = -65, Y = 0, Z = 65 }",
        "Position = { X = -130, Y = 0, Z = 60 }",
        "Position = { X = 50, Y = 0, Z = 136 }",
        "Position = { X = 130, Y = 0, Z = 60 }",
        "Position = { X = -50, Y = 0, Z = 136 }",
        "Position = { X = 55, Y = 0, Z = 65 }",
    ):
        require(errors, snippet in config, f"GameConfig.lua: missing {snippet!r}")
    require(errors, "Recycle = 135" not in config, "GameConfig.lua: old recycle ring angle remains")
    for section, rotation in (
        ("Leaderboards", 180),
        ("FusionStation", -90),
        ("Marketplace", 180),
        ("RecycleStation", 0),
        ("RebirthStation", 90),
        ("PetIndexStation", 0),
    ):
        match = re.search(rf"\n  {section} = \{{\n(.*?)\n  \}},", config, re.DOTALL)
        require(errors, match is not None, f"GameConfig.lua: missing {section} section")
        if match:
            require(errors, f"RotationY = {rotation}" in match.group(1), f"GameConfig.lua: {section} RotationY must be {rotation}")

    team_service = (ROOT / "src/server/TeamService.lua").read_text(encoding="utf-8")
    for snippet in (
        "local function movePrimaryPartToRotation(model, position, rotationY)",
        "model:PivotTo(CFrame.new(position) * CFrame.Angles(0, math.rad(rotationY or 0), 0))",
        "movePrimaryPartToRotation(fusionStation, basePosition, GameConfig.FusionStation.RotationY)",
        "movePrimaryPartToRotation(recycleStation, basePosition, GameConfig.RecycleStation.RotationY)",
        "movePrimaryPartToRotation(rebirthStation, basePosition, GameConfig.RebirthStation.RotationY)",
        "movePrimaryPartToRotation(indexWall, basePosition, GameConfig.PetIndexStation.RotationY)",
        "movePrimaryPartToRotation(leaderboard, basePosition, GameConfig.Leaderboards.RotationY)",
    ):
        require(errors, snippet in team_service, f"TeamService.lua: missing configured fallback rotation: {snippet}")

    models = {}
    for label in MODEL_NAMES:
        filename = "StarterPlatform.model.json" if label == "StarterPlatform" else STATIONS[label][0]
        path = ROOT / "assets/runtime" / filename
        require(errors, path.is_file(), f"missing assets/runtime/{filename}")
        if not path.is_file():
            continue
        model = json.loads(path.read_text(encoding="utf-8"))
        models[label] = model
        nodes, names, classes = json_inventory(model)
        check_features(label, names, classes, errors)
        attributes = json_attributes(model)
        require(errors, attribute_value(attributes, "WorldPositioned") is True, f"{label}: WorldPositioned missing")
        if label != "StarterPlatform":
            require(errors, attribute_value(attributes, "StaticWorld") is True, f"{label}: StaticWorld missing")
            require(errors, attribute_value(attributes, "StationType") is not None, f"{label}: StationType missing")
        target = f"{label}PrimaryPart"
        require(errors, attribute_value(attributes, "Rojo_Target_PrimaryPart") == target, f"{label}: PrimaryPart target mismatch")
        base_name = "PlatformTop" if label == "StarterPlatform" else STATIONS[label][1]
        base = next((item for item in nodes if item.get("Name") == base_name), None)
        require(errors, base is not None, f"{label}: missing primary base {base_name}")
        if base is not None:
            require(errors, attribute_value(json_attributes(base), "Rojo_Id") == target, f"{label}: PrimaryPart ID mismatch")

    marketplace = models.get("Marketplace")
    if marketplace:
        attributes = json_attributes(marketplace)
        require(errors, attribute_value(attributes, "FunctionalStands") == 1, "Marketplace: FunctionalStands must be 1")
        require(errors, attribute_value(attributes, "DecorativeStands") == 2, "Marketplace: DecorativeStands must be 2")
        nodes, _, _ = json_inventory(marketplace)
        for name, functional in (("MarketplaceCounter", True), ("MarketplaceSideCounter_Left", False), ("MarketplaceSideCounter_Right", False)):
            counter = next(item for item in nodes if item.get("Name") == name)
            counter_attributes = json_attributes(counter)
            require(errors, attribute_value(counter_attributes, "Functional") is functional, f"Marketplace: {name} Functional mismatch")
            require(errors, attribute_value(counter_attributes, "Decorative") is (not functional), f"Marketplace: {name} Decorative mismatch")
    fusion = models.get("FusionStation")
    if fusion:
        require(errors, attribute_value(json_attributes(fusion), "InputPylons") == 3, "FusionStation: InputPylons must be 3")
    index = models.get("IndexWall")
    if index:
        require(errors, attribute_value(json_attributes(index), "PhysicalPetGallery") is False, "IndexWall: PhysicalPetGallery must be false")
        raw = json.dumps(index, ensure_ascii=False)
        require(errors, "Collection 0 / 0" not in raw and "Rebirth 0 / 0" not in raw, "IndexWall: old world progress text remains")
    leaderboard = models.get("Leaderboard")
    if leaderboard:
        require(errors, attribute_value(json_attributes(leaderboard), "MaxEntries") == 8, "Leaderboard: MaxEntries must be 8")

    for label, (_, base_name, expected) in STATIONS.items():
        model = models.get(label)
        if not model:
            continue
        base = next(item for item in walk_json(model) if item.get("Name") == base_name)
        frame = base.get("Properties", {}).get("CFrame")
        close_vector(errors, frame, expected, f"{label} base position")
        close_rotation(errors, frame[3:] if frame else None, ROTATIONS[label], f"{label} base rotation")

    starter = models.get("StarterPlatform")
    if starter:
        starter_attributes = json_attributes(starter)
        require(errors, attribute_value(starter_attributes, "LayoutVersion") == 7, "StarterPlatform: LayoutVersion must be 7")
        require(errors, attribute_value(starter_attributes, "TerraceWidth") == 266, "StarterPlatform: TerraceWidth mismatch")
        require(errors, attribute_value(starter_attributes, "TerraceDepth") == 134, "StarterPlatform: TerraceDepth mismatch")
        require(errors, attribute_value(starter_attributes, "FountainZ") == 110, "StarterPlatform: FountainZ mismatch")
        require(errors, attribute_value(starter_attributes, "FountainPlazaRadius") == 26, "StarterPlatform: FountainPlazaRadius mismatch")
        require(errors, attribute_value(starter_attributes, "BranchPathWidth") == 18, "StarterPlatform: BranchPathWidth mismatch")
        require(errors, attribute_value(starter_attributes, "CrossPathWidth") == 26, "StarterPlatform: CrossPathWidth mismatch")
        nodes, _, _ = json_inventory(starter)
        by_name = {}
        for item in nodes:
            by_name.setdefault(item.get("Name"), []).append(item)
        top = by_name["PlayerTerraceTop"][0]
        require(errors, top["Properties"].get("Shape") == "Block", "Terrace top must be rectangular")
        close_vector(errors, top["Properties"]["CFrame"], (0, 5.9, -49), "Terrace top position")
        close_vector(errors, top["Properties"]["Size"], (266, 0.2, 134), "Terrace top size")
        base = by_name["PlayerTerraceBase"][0]
        require(errors, base["Properties"].get("Shape") == "Block", "Terrace base must be rectangular")
        close_vector(errors, base["Properties"]["CFrame"], (0, 2.9, -49), "Terrace base position")
        close_vector(errors, base["Properties"]["Size"], (266, 5.8, 134), "Terrace base size")
        rail_post_positions = [tuple(item["Properties"]["CFrame"][:3]) for item in by_name["TerraceRailPost"]]
        require(errors, len(set(rail_post_positions)) == len(rail_post_positions), "StarterPlatform: duplicate terrace rail posts")
        fountain = by_name["FountainBase"][0]
        close_vector(errors, fountain["Properties"]["CFrame"], (0, 0.3, 110), "Fountain position")
        plaza = by_name["FountainPlaza"][0]
        close_vector(errors, plaza["Properties"]["CFrame"], (0, 0.02, 110), "Fountain plaza position")
        close_vector(errors, plaza["Properties"]["Size"], (0.04, 52, 52), "Fountain plaza size")
        for name, (position, size) in PATHS.items():
            path = by_name[name][0]
            close_vector(errors, path["Properties"]["CFrame"], position, f"{name} position")
            close_vector(errors, path["Properties"]["Size"], size, f"{name} size")
        platform = by_name["PlatformTop"][0]
        close_vector(errors, platform["Properties"]["Size"], (2, 360, 360), "Main platform size")
        spawn = by_name["StarterSpawn"][0]
        close_vector(errors, spawn["Properties"]["CFrame"], (0, 6.5, 10), "StarterSpawn position")
        close_vector(errors, spawn["Properties"]["Size"], (6, 1, 6), "StarterSpawn size")
        for index, expected in enumerate(PAD_POSITIONS, 1):
            suffix = f"{index:02d}"
            pad = by_name[f"PlayerPad_{suffix}"][0]
            close_vector(errors, pad["Properties"]["CFrame"], expected, f"PlayerPad_{suffix} position")
            close_vector(errors, pad["Properties"]["Size"], (0.18, 56, 56), f"PlayerPad_{suffix} size")
            label = next(item for item in walk_json(by_name[f"PlayerPadLabel_{suffix}"][0]) if item.get("ClassName") == "TextLabel")
            require(errors, label.get("Properties", {}).get("Text") == f"P{index}", f"PlayerPadLabel_{suffix}: wrong label")


def xml_name(item):
    if item is None:
        return None
    node = item.find("./Properties/string[@name='Name']")
    return node.text if node is not None else None


def xml_inventory(model):
    nodes = list(model.iter("Item"))
    names = Counter(xml_name(item) for item in nodes if xml_name(item))
    classes = Counter(item.attrib.get("class") for item in nodes)
    return nodes, names, classes


def xml_frame(item):
    node = item.find("./Properties/CoordinateFrame[@name='CFrame']")
    if node is None:
        return None
    return tuple(float(node.findtext(axis)) for axis in ("X", "Y", "Z"))


def xml_rotation(item):
    node = item.find("./Properties/CoordinateFrame[@name='CFrame']")
    if node is None:
        return None
    axes = ("R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22")
    return tuple(float(node.findtext(axis)) for axis in axes)


def xml_vector(item, name):
    node = item.find(f"./Properties/Vector3[@name='{name}']")
    if node is None:
        return None
    return tuple(float(node.findtext(axis)) for axis in ("X", "Y", "Z"))


def xml_attribute_bytes(item):
    node = item.find("./Properties/BinaryString[@name='AttributesSerialize']")
    if node is None or not node.text:
        return b""
    try:
        return base64.b64decode(node.text)
    except ValueError:
        return b""


def check_built(errors, place):
    if not place.is_file():
        errors.append(f"missing place: {place}")
        return
    try:
        root = ET.parse(place).getroot()
    except (ET.ParseError, OSError) as error:
        errors.append(f"cannot parse built place: {error}")
        return
    parents = {child: parent for parent in root.iter() for child in parent}
    world = next((item for item in root.iter("Item") if xml_name(item) == "ColossusHatch-World"), None)
    require(errors, world is not None, "built place: missing ColossusHatch-World")
    if world is None:
        return
    require(errors, xml_name(parents.get(world)) == "Workspace", "built place: world folder is outside Workspace")
    require(errors, not any(xml_name(item) == "StationTemplates" for item in root.iter("Item")), "built place: duplicate StationTemplates remain")
    direct = {}
    for item in world.findall("./Item"):
        direct.setdefault(xml_name(item), []).append(item)

    for label in MODEL_NAMES:
        matches = direct.get(label, [])
        require(errors, len(matches) == 1, f"built {label}: expected one world model, got {len(matches)}")
        if len(matches) != 1:
            continue
        model = matches[0]
        nodes, names, classes = xml_inventory(model)
        check_features(label, names, classes, errors)
        base_name = "PlatformTop" if label == "StarterPlatform" else STATIONS[label][1]
        base = next((item for item in nodes if xml_name(item) == base_name), None)
        primary = model.find("./Properties/Ref[@name='PrimaryPart']")
        require(errors, base is not None, f"built {label}: missing {base_name}")
        require(errors, primary is not None and base is not None and primary.text == base.attrib.get("referent"), f"built {label}: PrimaryPart ref mismatch")
        attributes = xml_attribute_bytes(model)
        for attribute in (b"WorldPositioned", b"Rojo_Target_PrimaryPart"):
            require(errors, attribute in attributes, f"built {label}: serialized attribute {attribute.decode()} missing")
        if label != "StarterPlatform":
            expected = STATIONS[label][2]
            close_vector(errors, xml_frame(base), expected, f"built {label} base position")
            close_rotation(errors, xml_rotation(base), ROTATIONS[label], f"built {label} base rotation")
            for attribute in (b"StaticWorld", b"StationType"):
                require(errors, attribute in attributes, f"built {label}: serialized attribute {attribute.decode()} missing")
        if label == "StarterPlatform":
            for attribute in (
                b"LayoutVersion",
                b"TerraceWidth",
                b"TerraceDepth",
                b"FountainZ",
                b"FountainPlazaRadius",
                b"BranchPathWidth",
                b"CrossPathWidth",
            ):
                require(errors, attribute in attributes, f"built StarterPlatform: serialized attribute {attribute.decode()} missing")
        elif label == "IndexWall":
            texts = [node.text or "" for node in model.findall(".//Properties/string[@name='Text']")]
            require(errors, not any("Collection 0 / 0" in text or "Rebirth 0 / 0" in text for text in texts), "built IndexWall: old world progress text remains")
            require(errors, b"PhysicalPetGallery" in attributes, "built IndexWall: PhysicalPetGallery attribute missing")
        elif label == "Marketplace":
            require(errors, b"FunctionalStands" in attributes and b"DecorativeStands" in attributes, "built Marketplace: stand attributes missing")
        elif label == "FusionStation":
            require(errors, b"InputPylons" in attributes, "built FusionStation: InputPylons attribute missing")
        elif label == "Leaderboard":
            require(errors, b"MaxEntries" in attributes, "built Leaderboard: MaxEntries attribute missing")

    starter_matches = direct.get("StarterPlatform", [])
    if len(starter_matches) == 1:
        nodes, _, _ = xml_inventory(starter_matches[0])
        by_name = {}
        for item in nodes:
            by_name.setdefault(xml_name(item), []).append(item)
        for index, expected in enumerate(PAD_POSITIONS, 1):
            pad = by_name[f"PlayerPad_{index:02d}"][0]
            close_vector(errors, xml_frame(pad), expected, f"built PlayerPad_{index:02d} position")
            close_vector(errors, xml_vector(pad, "size"), (0.18, 56, 56), f"built PlayerPad_{index:02d} size")
        for name in ("PlayerTerraceTop", "PlayerTerraceBase"):
            shape = by_name[name][0].find("./Properties/token[@name='shape']")
            require(errors, shape is not None and shape.text == "1", f"built {name}: shape must be Block")
        close_vector(errors, xml_frame(by_name["PlayerTerraceTop"][0]), (0, 5.9, -49), "built terrace top position")
        close_vector(errors, xml_vector(by_name["PlayerTerraceTop"][0], "size"), (266, 0.2, 134), "built terrace top size")
        close_vector(errors, xml_frame(by_name["PlayerTerraceBase"][0]), (0, 2.9, -49), "built terrace base position")
        close_vector(errors, xml_vector(by_name["PlayerTerraceBase"][0], "size"), (266, 5.8, 134), "built terrace base size")
        rail_post_positions = [xml_frame(item) for item in by_name["TerraceRailPost"]]
        require(errors, len(set(rail_post_positions)) == len(rail_post_positions), "built StarterPlatform: duplicate terrace rail posts")
        close_vector(errors, xml_frame(by_name["FountainBase"][0]), (0, 0.3, 110), "built Fountain position")
        close_vector(errors, xml_frame(by_name["FountainPlaza"][0]), (0, 0.02, 110), "built FountainPlaza position")
        close_vector(errors, xml_vector(by_name["FountainPlaza"][0], "size"), (0.04, 52, 52), "built FountainPlaza size")
        for name, (position, size) in PATHS.items():
            path = by_name[name][0]
            close_vector(errors, xml_frame(path), position, f"built {name} position")
            close_vector(errors, xml_vector(path, "size"), size, f"built {name} size")
        close_vector(errors, xml_frame(by_name["StarterSpawn"][0]), (0, 6.5, 10), "built StarterSpawn position")
    prompts = sum(len(model.findall(".//Item[@class='ProximityPrompt']")) for models in direct.values() for model in models)
    require(errors, prompts == 5, f"built place: expected five station prompts, got {prompts}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = []
    if args.place:
        check_built(errors, args.place)
    else:
        check_source(errors)
    if errors:
        for error in errors:
            print(f"MAIN_LAYOUT_ERROR {error}")
        return 1
    print(
        "MAIN_LAYOUT_OK terrace=266x134 rectangular=true pads=8 pad_diameter=56 rail_posts=43 unique_posts=true steps=18 paths=7 plaza=26 cross=26 stations=6 fusion_inputs=3 "
        f"market_stands=3 functional_stands=1 index_book=true primary_parts=7 layout_version=7 rotations=verified built={str(args.place is not None).lower()}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())

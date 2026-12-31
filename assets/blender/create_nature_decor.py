import base64
import copy
import hashlib
import json
import math
import re
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONFIG_PATH = ROOT / "src" / "shared" / "NatureDecorConfig.lua"
TEMPLATE_PATH = ROOT / "assets" / "runtime" / "NatureTemplates.rbxmx"
OUTPUT_PATH = ROOT / "assets" / "runtime" / "NatureDecor.rbxmx"
MANIFEST_PATH = ROOT / "assets" / "runtime" / "NatureDecor.manifest.json"
BASE_PART_CLASSES = {"Part", "MeshPart", "UnionOperation", "SpawnLocation", "Seat", "VehicleSeat", "WedgePart", "CornerWedgePart"}
STRIP_PROPERTIES = {
    "AttributesSerialize",
    "Tags",
    "ModelMeshCFrame",
    "ModelMeshData",
    "ModelMeshSize",
    "ModelStreamingMode",
    "SlimHash",
    "SlimNormalizationData",
    "WorldPivotData",
    "NeedsPivotMigration",
}
ENTRY_PATTERN = re.compile(
    r'\{\s*Id = "([^"]+)"\s*,\s*Category = "([^"]+)"\s*,\s*Template = "([^"]+)"\s*,\s*'
    r'X = (-?[0-9.]+)\s*,\s*Z = (-?[0-9.]+)\s*,\s*Scale = (-?[0-9.]+)\s*,\s*RotationY = (-?[0-9.]+)\s*,\s*'
    r'Width = (-?[0-9.]+)\s*,\s*Height = (-?[0-9.]+)\s*,\s*Depth = (-?[0-9.]+)\s*,?\s*\}',
    re.DOTALL,
)
SCALAR_PATTERN = re.compile(r"^[ \t]*(SourceAssetId|PlatformTopY|RailClearanceRadius|MinimumWorldClearance|MinimumNatureClearance) = (-?[0-9.]+),\s*$", re.MULTILINE)
CFRAME_KEYS = ("X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22")


def number(value):
    return float(value)


def format_number(value):
    if abs(value) < 0.000000001:
        value = 0.0
    return f"{value:.9f}".rstrip("0").rstrip(".")


def properties(item):
    return item.find("Properties")


def property_element(item, name):
    container = properties(item)
    if container is None:
        return None
    return next((child for child in container if child.get("name") == name), None)

def property_value(item, name):
    element = property_element(item, name)
    return element.text if element is not None else None


def set_property(item, name, tag, value):
    container = properties(item)
    if container is None:
        container = ET.SubElement(item, "Properties")
    element = property_element(item, name)
    if element is None:
        element = ET.SubElement(container, tag, {"name": name})
    element.text = value


def remove_properties(item):
    container = properties(item)
    if container is None:
        return
    for child in list(container):
        if child.get("name") in STRIP_PROPERTIES:
            container.remove(child)


def decode_shared_string(element):
    return base64.b64decode("".join((element.text or "").split()))


def shared_string_definitions(root):
    container = root.find("SharedStrings")
    if container is None:
        return {}
    return {element.get("md5"): element for element in container.findall("SharedString")}


def validate_shared_strings(root):
    definitions = shared_string_definitions(root)
    references = 0
    for element in root.iter():
        if element.get("name") is None or element.tag not in {"SharedString", "NetAssetRef"}:
            continue
        reference = (element.text or "").strip()
        definition = definitions.get(reference)
        if definition is None:
            raise RuntimeError(f"Unresolved SharedString {reference} in {element.get('name')}")
        if element.tag == "NetAssetRef" and not decode_shared_string(definition):
            raise RuntimeError(f"Empty NetAssetRef in {element.get('name')}")
        references += 1
    return len(definitions), references


def sanitize_empty_net_asset_refs(path):
    text = path.read_bytes().decode("utf-8")
    root = ET.fromstring(text)
    empty_hashes = {
        md5
        for md5, element in shared_string_definitions(root).items()
        if not decode_shared_string(element)
    }
    pattern = re.compile(r"^[ \t]*<NetAssetRef\b[^>]*>([^<]+)</NetAssetRef>[ \t]*(?:\r?\n|$)", re.MULTILINE)
    removed = 0

    def replace(match):
        nonlocal removed
        if match.group(1).strip() in empty_hashes:
            removed += 1
            return ""
        return match.group(0)

    sanitized = pattern.sub(replace, text)
    if sanitized != text:
        path.write_bytes(sanitized.encode("utf-8"))
    return removed


def copy_referenced_shared_strings(template_root, output_root, output_item):
    definitions = shared_string_definitions(template_root)
    used = {
        (element.text or "").strip()
        for element in output_item.iter()
        if element.get("name") is not None and element.tag in {"SharedString", "NetAssetRef"}
    }
    missing = used - set(definitions)
    if missing:
        raise RuntimeError(f"Missing SharedString definitions: {sorted(missing)}")
    if used:
        container = ET.SubElement(output_root, "SharedStrings")
        source_container = template_root.find("SharedStrings")
        for element in source_container.findall("SharedString"):
            if element.get("md5") in used:
                container.append(copy.deepcopy(element))
    return len(used)


def read_vector(element):
    return tuple(float(element.find(key).text) for key in ("X", "Y", "Z"))


def write_vector(element, vector):
    for key, value in zip(("X", "Y", "Z"), vector):
        element.find(key).text = format_number(value)


def read_cframe(element):
    values = {key: float(element.find(key).text) for key in CFRAME_KEYS}
    position = tuple(values[key] for key in ("X", "Y", "Z"))
    rotation = tuple(tuple(values[f"R{row}{column}"] for column in range(3)) for row in range(3))
    return position, rotation


def write_cframe(element, position, rotation):
    values = list(position) + [rotation[row][column] for row in range(3) for column in range(3)]
    for key, value in zip(CFRAME_KEYS, values):
        element.find(key).text = format_number(value)


def size_element(item):
    for name in ("Size", "size"):
        element = property_element(item, name)
        if element is not None and element.tag == "Vector3":
            return element
    return None


def cframe_element(item, name="CFrame"):
    element = property_element(item, name)
    if element is not None and element.tag == "CoordinateFrame":
        return element
    return None


def transform_point(position, rotation, vector):
    return tuple(
        position[row] + sum(rotation[row][column] * vector[column] for column in range(3))
        for row in range(3)
    )


def multiply_matrices(first, second):
    return tuple(
        tuple(sum(first[row][index] * second[index][column] for index in range(3)) for column in range(3))
        for row in range(3)
    )


def rotation_y(degrees):
    radians = math.radians(degrees)
    cosine = math.cos(radians)
    sine = math.sin(radians)
    return ((cosine, 0.0, sine), (0.0, 1.0, 0.0), (-sine, 0.0, cosine))


def model_parts(model):
    return [item for item in model.iter("Item") if item.get("class") in BASE_PART_CLASSES]


def measure_model(model):
    minimum = [math.inf, math.inf, math.inf]
    maximum = [-math.inf, -math.inf, -math.inf]
    count = 0
    for item in model_parts(model):
        cframe = cframe_element(item)
        size = size_element(item)
        if cframe is None or size is None:
            continue
        position, rotation = read_cframe(cframe)
        dimensions = read_vector(size)
        for x in (-0.5, 0.5):
            for y in (-0.5, 0.5):
                for z in (-0.5, 0.5):
                    local = (x * dimensions[0], y * dimensions[1], z * dimensions[2])
                    world = transform_point(position, rotation, local)
                    for axis in range(3):
                        minimum[axis] = min(minimum[axis], world[axis])
                        maximum[axis] = max(maximum[axis], world[axis])
        count += 1
    if not count:
        raise RuntimeError(f"Model {property_value(model, 'Name')} has no measurable base parts")
    return {
        "min": tuple(minimum),
        "max": tuple(maximum),
        "size": tuple(maximum[index] - minimum[index] for index in range(3)),
        "count": count,
    }


def conservative_bounds(source_bounds, base, target, scale, rotation):
    minimum = [math.inf, math.inf, math.inf]
    maximum = [-math.inf, -math.inf, -math.inf]
    for x in (source_bounds["min"][0], source_bounds["max"][0]):
        for y in (source_bounds["min"][1], source_bounds["max"][1]):
            for z in (source_bounds["min"][2], source_bounds["max"][2]):
                source = (x, y, z)
                relative = tuple((source[index] - base[index]) * scale for index in range(3))
                rotated = transform_point((0.0, 0.0, 0.0), rotation, relative)
                world = tuple(target[index] + rotated[index] for index in range(3))
                for axis in range(3):
                    minimum[axis] = min(minimum[axis], world[axis])
                    maximum[axis] = max(maximum[axis], world[axis])
    return {"min": tuple(minimum), "max": tuple(maximum)}


def load_config():
    text = CONFIG_PATH.read_text(encoding="utf-8")
    scalars = {key: number(value) for key, value in SCALAR_PATTERN.findall(text)}
    placements = []
    for match in ENTRY_PATTERN.finditer(text):
        values = match.groups()
        placements.append({
            "Id": values[0],
            "Category": values[1],
            "Template": values[2],
            "X": number(values[3]),
            "Z": number(values[4]),
            "Scale": number(values[5]),
            "RotationY": number(values[6]),
            "Width": number(values[7]),
            "Height": number(values[8]),
            "Depth": number(values[9]),
        })
    if len(placements) != 25 or len({placement["Id"] for placement in placements}) != 25:
        raise RuntimeError(f"Expected 25 unique placements, got {len(placements)}")
    return scalars, placements


def load_templates():
    tree = ET.parse(TEMPLATE_PATH)
    root_item = tree.getroot().find("Item")
    if root_item is None or property_value(root_item, "Name") != "NatureTemplates":
        raise RuntimeError("NatureTemplates root is missing")
    templates = {}
    for item in root_item.findall("Item"):
        name = property_value(item, "Name")
        if item.get("class") != "Model" or not name:
            raise RuntimeError("Unexpected NatureTemplates child")
        if name in templates:
            raise RuntimeError(f"Duplicate template {name}")
        templates[name] = item
    return tree, root_item, templates


def remap_referents(clone, next_referent):
    mapping = {}
    new_ids = {}
    for item in clone.iter("Item"):
        old = item.get("referent")
        new = str(next_referent)
        next_referent += 1
        mapping[old] = new
        new_ids[id(item)] = new
        item.set("referent", new)
    for reference in clone.iter("Ref"):
        value = (reference.text or "").strip()
        if not value or value == "null":
            reference.text = "null"
            continue
        if value not in mapping:
            raise RuntimeError(f"Unresolved referent {value} in {property_value(clone, 'Name')}")
        reference.text = mapping[value]
    return next_referent, new_ids


def place_model(template, placement, platform_y, next_referent):
    source_bounds = measure_model(template)
    expected = (placement["Width"], placement["Height"], placement["Depth"])
    for actual, configured in zip(source_bounds["size"], expected):
        if abs(actual - configured) > 0.002:
            raise RuntimeError(f"Bounds mismatch for {placement['Template']}: {source_bounds['size']} vs {expected}")
    clone = copy.deepcopy(template)
    next_referent, new_ids = remap_referents(clone, next_referent)
    set_property(clone, "Name", "string", placement["Id"])
    base = (
        (source_bounds["min"][0] + source_bounds["max"][0]) / 2,
        source_bounds["min"][1],
        (source_bounds["min"][2] + source_bounds["max"][2]) / 2,
    )
    target = (placement["X"], platform_y, placement["Z"])
    scale = placement["Scale"]
    rotation = rotation_y(placement["RotationY"])
    primary = None
    for item in clone.iter("Item"):
        remove_properties(item)
        cframe = cframe_element(item)
        size = size_element(item)
        if item.get("class") in BASE_PART_CLASSES and cframe is not None and size is not None:
            position, original_rotation = read_cframe(cframe)
            relative = tuple((position[index] - base[index]) * scale for index in range(3))
            rotated = transform_point((0.0, 0.0, 0.0), rotation, relative)
            new_position = tuple(target[index] + rotated[index] for index in range(3))
            write_cframe(cframe, new_position, multiply_matrices(rotation, original_rotation))
            dimensions = read_vector(size)
            write_vector(size, tuple(component * scale for component in dimensions))
            set_property(item, "Anchored", "bool", "true")
            set_property(item, "CanQuery", "bool", "false")
            set_property(item, "CanTouch", "bool", "false")
            collidable = placement["Category"] == "Trees" and property_value(item, "Name") == "Collider"
            set_property(item, "CanCollide", "bool", "true" if collidable else "false")
            if primary is None or collidable:
                primary = item
        for vector_name in ("InitialSize",):
            vector = property_element(item, vector_name)
            if vector is not None and vector.tag == "Vector3":
                write_vector(vector, tuple(component * scale for component in read_vector(vector)))
        pivot = cframe_element(item, "PivotOffset")
        if pivot is not None:
            position, pivot_rotation = read_cframe(pivot)
            write_cframe(pivot, tuple(component * scale for component in position), pivot_rotation)
    if primary is None:
        raise RuntimeError(f"No PrimaryPart candidate for {placement['Id']}")
    set_property(clone, "PrimaryPart", "Ref", new_ids[id(primary)])
    placed_bounds = measure_model(clone)
    expected_bounds = conservative_bounds(source_bounds, base, target, scale, rotation)
    for axis in range(3):
        if placed_bounds["min"][axis] < expected_bounds["min"][axis] - 0.0001 or placed_bounds["max"][axis] > expected_bounds["max"][axis] + 0.0001:
            raise RuntimeError(f"Geometry escapes conservative footprint for {placement['Id']}")
    for axis in (0, 2):
        center = (expected_bounds["min"][axis] + expected_bounds["max"][axis]) / 2
        if abs(center - target[axis]) > 0.0001:
            raise RuntimeError(f"Conservative center mismatch for {placement['Id']}")
    if abs(placed_bounds["min"][1] - platform_y) > 0.0001:
        raise RuntimeError(f"Placement base mismatch for {placement['Id']}: {placed_bounds['min'][1]}")
    manifest = {
        **placement,
        "SourceBounds": {
            "Min": source_bounds["min"],
            "Max": source_bounds["max"],
            "Size": source_bounds["size"],
            "BasePartCount": source_bounds["count"],
        },
        "PlacedBounds": {
            "Min": placed_bounds["min"],
            "Max": placed_bounds["max"],
            "Size": placed_bounds["size"],
            "BasePartCount": placed_bounds["count"],
        },
        "ConservativeBounds": {
            "Min": expected_bounds["min"],
            "Max": expected_bounds["max"],
            "Size": tuple(expected_bounds["max"][index] - expected_bounds["min"][index] for index in range(3)),
        },
        "PrimaryPart": property_value(primary, "Name"),
        "PrimaryPartReferent": new_ids[id(primary)],
    }
    return clone, manifest, next_referent


def validate_output(root_item, placements):
    models = root_item.findall("Item")
    if len(models) != len(placements):
        raise RuntimeError("Output model count mismatch")
    referents = [item.get("referent") for item in root_item.iter("Item")]
    if len(referents) != len(set(referents)):
        raise RuntimeError("Duplicate output referent")
    forbidden = {"Script", "LocalScript", "ModuleScript"}
    if any(item.get("class") in forbidden for item in root_item.iter("Item")):
        raise RuntimeError("Script found in nature output")
    colliders = 0
    base_parts = 0
    for item in root_item.iter("Item"):
        if item.get("class") not in BASE_PART_CLASSES:
            continue
        base_parts += 1
        if property_value(item, "CanQuery") != "false" or property_value(item, "CanTouch") != "false":
            raise RuntimeError(f"Queryable nature part {property_value(item, 'Name')}")
        if property_value(item, "CanCollide") == "true":
            colliders += 1
            if property_value(item, "Name") != "Collider":
                raise RuntimeError("Unexpected collidable nature part")
    expected_colliders = sum(1 for placement in placements if placement["Category"] == "Trees")
    if colliders != expected_colliders:
        raise RuntimeError(f"Expected {expected_colliders} tree colliders, got {colliders}")
    return base_parts, colliders


def main():
    sanitize_empty_net_asset_refs(TEMPLATE_PATH)
    scalars, placements = load_config()
    template_tree, template_root, templates = load_templates()
    validate_shared_strings(template_tree.getroot())
    output_root = ET.Element("roblox", {"version": "4"})
    output_item = ET.SubElement(output_root, "Item", {"class": "Folder", "referent": "0"})
    ET.SubElement(ET.SubElement(output_item, "Properties"), "string", {"name": "Name"}).text = "NatureDecor"
    next_referent = 1
    manifest_entries = []
    for placement in placements:
        template = templates.get(placement["Template"])
        if template is None:
            raise RuntimeError(f"Missing template {placement['Template']}")
        clone, manifest, next_referent = place_model(
            template,
            placement,
            scalars.get("PlatformTopY", 0.0),
            next_referent,
        )
        output_item.append(clone)
        manifest_entries.append(manifest)
    base_parts, colliders = validate_output(output_item, placements)
    shared_string_count = copy_referenced_shared_strings(template_tree.getroot(), output_root, output_item)
    validate_shared_strings(output_root)
    output_tree = ET.ElementTree(output_root)
    ET.indent(output_tree, space="  ")
    output_tree.write(OUTPUT_PATH, encoding="utf-8", xml_declaration=False)
    manifest = {
        "SourceAssetId": int(scalars["SourceAssetId"]),
        "SourceFile": "assets/studio-import/NatureStarter.rbxm",
        "SourceSha256": hashlib.sha256((ROOT / "assets" / "studio-import" / "NatureStarter.rbxm").read_bytes()).hexdigest(),
        "TemplateFile": "assets/runtime/NatureTemplates.rbxmx",
        "TemplateSha256": hashlib.sha256(TEMPLATE_PATH.read_bytes()).hexdigest(),
        "TemplateCount": len(templates),
        "PlacementCount": len(placements),
        "BasePartCount": base_parts,
        "TreeColliderCount": colliders,
        "RailClearanceRadius": scalars["RailClearanceRadius"],
        "Placements": manifest_entries,
    }
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"NATURE_DECOR_OK templates={len(templates)} placements={len(placements)} base_parts={base_parts} tree_colliders={colliders} shared_strings={shared_string_count} empty_net_asset_refs=0")


if __name__ == "__main__":
    main()

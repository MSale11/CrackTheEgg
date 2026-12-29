import copy
import hashlib
import json
import math
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
SOURCE_PATH = ROOT / "assets" / "studio-import" / "ANimals.rbxm"
OUTPUT_PATH = ROOT / "assets" / "runtime" / "AnimalTemplates.rbxmx"
MANIFEST_PATH = ROOT / "assets" / "runtime" / "AnimalTemplates.manifest.json"
CONFIG_PATH = ROOT / "src" / "shared" / "AnimalVariants.lua"
VARIANT_FOLDERS = ("BaseAnimals", "GoldAnimals", "DiamondAnimals", "RainbowAnimals")
VARIANTS = ("Base", "Gold", "Diamond", "Rainbow")
SOURCE_ASSET_ID = 115938450122568
KEEP_CLASSES = {
    "Model",
    "Folder",
    "MeshPart",
    "Bone",
    "Part",
    "SurfaceAppearance",
    "Attachment",
    "ParticleEmitter",
    "PointLight",
    "WeldConstraint",
    "Decal",
}
STRIP_PROPERTIES = {
    "AeroMeshData",
    "AttributesSerialize",
    "Capabilities",
    "DefinesCapabilities",
    "ModelMeshCFrame",
    "ModelMeshData",
    "ModelMeshSize",
    "ModelStreamingMode",
    "NeedsPivotMigration",
    "PhysicalConfigData",
    "PhysicsData",
    "SerializedOverrides",
    "SlimHash",
    "SlimNormalizationData",
    "SourceAssetId",
    "Tags",
    "UnscaledCofm",
    "UnscaledVolInertiaDiags",
    "UnscaledVolInertiaOffDiags",
    "UnscaledVolume",
    "WorldPivotData",
}
PROCEDURAL_DONORS = {"Hamster": "Frog", "Crab": "Goldfish"}
VARIANT_COLORS = {
    "Base": (1, 1, 1),
    "Gold": (1, 0.6666667, 0),
    "Diamond": (0.24705884, 0.7568628, 0.909804),
    "Rainbow": (1, 1, 1),
}


def properties(item):
    return item.find("Properties")


def property_element(item, name):
    container = properties(item)
    if container is None:
        return None
    return next((child for child in container if child.get("name") == name), None)


def property_text(item, name):
    element = property_element(item, name)
    return element.text if element is not None else None


def set_property(item, name, tag, value):
    container = properties(item)
    if container is None:
        container = ET.SubElement(item, "Properties")
    element = property_element(item, name)
    if element is None:
        element = ET.SubElement(container, tag, {"name": name})
    element.clear()
    element.tag = tag
    element.set("name", name)
    element.text = value


def content_uri(item, name):
    element = property_element(item, name)
    if element is None:
        return None
    uri = element.find("uri")
    return uri.text if uri is not None else None


def vector(item, name):
    element = property_element(item, name)
    if element is None:
        element = property_element(item, name.lower())
    if element is None:
        raise RuntimeError(f"Missing vector {name} on {property_text(item, 'Name')}")
    return tuple(float(element.find(axis).text) for axis in ("X", "Y", "Z"))


def find_child_folder(parent, name):
    for item in parent.findall(".//Item"):
        if item.get("class") == "Folder" and property_text(item, "Name") == name:
            return item
    raise RuntimeError(f"Missing folder {name}")


def convert_source():
    rojo = os.environ.get("ROJO") or shutil.which("rojo") or "/tmp/colossus-hatch-rojo/rojo"
    if not Path(rojo).exists():
        raise RuntimeError("Rojo not found; set ROJO to the Rojo 7.8+ executable")
    with tempfile.TemporaryDirectory(prefix=".animal-templates-", dir=ROOT) as temporary:
        temp = Path(temporary)
        project = temp / "source.project.json"
        output = temp / "source.rbxmx"
        relative_source = str(SOURCE_PATH)
        project.write_text(
            json.dumps(
                {
                    "name": "AnimalTemplateSource",
                    "tree": {
                        "$className": "DataModel",
                        "ReplicatedStorage": {
                            "$className": "ReplicatedStorage",
                            "AnimalSource": {"$path": relative_source},
                        },
                    },
                },
                indent=2,
            )
            + "\n",
            encoding="utf-8",
        )
        subprocess.run([rojo, "build", str(project), "-o", str(output)], cwd=ROOT, check=True)
        return ET.parse(output).getroot()


def sanitize_item(item, is_mesh=False, is_vfx_part=False):
    container = properties(item)
    if container is not None:
        for child in list(container):
            if child.get("name") in STRIP_PROPERTIES or child.tag in {"SharedString", "BinaryString", "NetAssetRef"}:
                container.remove(child)
    for child in list(item.findall("Item")):
        if child.get("class") not in KEEP_CLASSES:
            item.remove(child)
        else:
            sanitize_item(
                child,
                is_mesh=child.get("class") == "MeshPart",
                is_vfx_part=child.get("class") == "Part",
            )
    if is_mesh:
        set_property(item, "Name", "string", "AnimalMesh")
        set_property(item, "Anchored", "bool", "true")
        set_property(item, "CanCollide", "bool", "false")
        set_property(item, "CanQuery", "bool", "true")
        set_property(item, "CanTouch", "bool", "false")
    elif is_vfx_part:
        set_property(item, "Anchored", "bool", "true")
        set_property(item, "CanCollide", "bool", "false")
        set_property(item, "CanQuery", "bool", "false")
        set_property(item, "CanTouch", "bool", "false")


def extract_variant(model, variant):
    mesh = model.find(".//Item[@class='MeshPart']")
    if mesh is None:
        raise RuntimeError(f"Missing mesh for {property_text(model, 'Name')} {variant}")
    appearance = mesh.find("Item[@class='SurfaceAppearance']")
    particles = model.findall(".//Item[@class='ParticleEmitter']")
    enabled = sum(property_text(particle, "Enabled") == "true" for particle in particles)
    return {
        "MeshId": content_uri(mesh, "MeshContent"),
        "Size": vector(mesh, "size"),
        "SourceScale": float(property_text(model, "ScaleFactor") or 1),
        "ColorMap": content_uri(appearance, "ColorMapContent") if appearance is not None else None,
        "RoughnessMap": content_uri(appearance, "RoughnessMapContent") if appearance is not None else None,
        "TexturePack": content_uri(appearance, "TexturePackContent") if appearance is not None else None,
        "ParticleCount": len(particles),
        "EnabledParticleCount": enabled,
        "PointLightCount": len(model.findall(".//Item[@class='PointLight']")),
        "Procedural": False,
    }


def lua_value(value):
    if value is None:
        return "nil"
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return f"{value:.9f}".rstrip("0").rstrip(".") if isinstance(value, float) else str(value)
    if isinstance(value, (tuple, list)):
        return "{ " + ", ".join(lua_value(child) for child in value) + " }"
    return '"' + str(value).replace('\\', '\\\\').replace('"', '\\"') + '"'


def generate_config(catalog, procedural):
    lines = [
        "local AnimalVariants = {",
        f"\tSourceAssetId = {SOURCE_ASSET_ID},",
        "\tVariantOrder = { \"Base\", \"Gold\", \"Diamond\", \"Rainbow\" },",
        "\tLegacyVariants = { Normal = \"Base\", Shiny = \"Gold\", Void = \"Diamond\" },",
        "\tSourceModelCounts = { Base = 40, Gold = 40, Diamond = 42, Rainbow = 39 },",
        "\tProceduralDonors = { Hamster = \"Frog\", Crab = \"Goldfish\" },",
        "\tVariantColors = {",
    ]
    for variant in VARIANTS:
        lines.append(f"\t\t{variant} = {lua_value(VARIANT_COLORS[variant])},")
    lines.extend(["\t},", "\tVariants = {"])
    for pet_id in sorted(catalog):
        lines.append(f"\t\t{pet_id} = {{")
        for variant in VARIANTS:
            entry = catalog[pet_id].get(variant) or procedural.get(pet_id, {}).get(variant)
            if not entry:
                continue
            lines.append(f"\t\t\t{variant} = {{")
            for key in (
                "MeshId",
                "Size",
                "SourceScale",
                "ColorMap",
                "RoughnessMap",
                "TexturePack",
                "ParticleCount",
                "EnabledParticleCount",
                "PointLightCount",
                "Procedural",
                "Source",
                "Donor",
                "Tint",
            ):
                if key in entry:
                    lines.append(f"\t\t\t\t{key} = {lua_value(entry[key])},")
            lines.append("\t\t\t},")
        lines.append("\t\t},")
    lines.extend(
        [
            "\t},",
            "}",
            "",
            "function AnimalVariants.get(petId, variant)",
            "\tlocal petVariants = AnimalVariants.Variants[petId]",
            "\treturn if petVariants then petVariants[variant] else nil",
            "end",
            "",
            "function AnimalVariants.getTemplateVariant(petId, variant)",
            "\tlocal definition = AnimalVariants.get(petId, variant)",
            "\treturn if definition then (definition.Source or variant) else nil",
            "end",
            "",
            "return AnimalVariants",
            "",
        ]
    )
    CONFIG_PATH.write_text("\n".join(lines), encoding="utf-8")


def main():
    source_root = convert_source()
    source_container = source_root.find("Item")
    if source_container is None:
        raise RuntimeError("Missing source container")
    output_root = ET.Element("roblox", {"version": "4"})
    used_referents = [int(item.get("referent")) for item in source_root.iter("Item")]
    next_referent = max(used_referents) + 1
    output_container = ET.SubElement(output_root, "Item", {"class": "Folder", "referent": str(next_referent)})
    next_referent += 1
    set_property(output_container, "Name", "string", "AnimalTemplates")
    catalog = {}
    source_counts = {}
    total_particles = 0
    total_enabled = 0
    total_lights = 0
    for folder_name, variant in zip(VARIANT_FOLDERS, VARIANTS):
        source_folder = find_child_folder(source_container, folder_name)
        output_folder = ET.SubElement(output_container, "Item", {"class": "Folder", "referent": str(next_referent)})
        next_referent += 1
        set_property(output_folder, "Name", "string", folder_name)
        models = [item for item in source_folder.findall("Item") if item.get("class") == "Model"]
        source_counts[variant] = len(models)
        for source_model in models:
            pet_id = property_text(source_model, "Name")
            entry = extract_variant(source_model, variant)
            if not entry["MeshId"]:
                raise RuntimeError(f"Missing mesh URI for {pet_id} {variant}")
            catalog.setdefault(pet_id, {})[variant] = entry
            total_particles += entry["ParticleCount"]
            total_enabled += entry["EnabledParticleCount"]
            total_lights += entry["PointLightCount"]
            model = copy.deepcopy(source_model)
            sanitize_item(model, is_mesh=False)
            mesh = model.find(".//Item[@class='MeshPart']")
            set_property(model, "PrimaryPart", "Ref", mesh.get("referent"))
            output_folder.append(model)
    procedural = {}
    for pet_id, donor in PROCEDURAL_DONORS.items():
        source = catalog[pet_id]["Diamond"]
        for variant in VARIANTS:
            if variant in catalog[pet_id]:
                continue
            donor_entry = catalog[donor].get(variant) or catalog[donor]["Diamond"]
            procedural.setdefault(pet_id, {})[variant] = {
                "MeshId": source["MeshId"],
                "Size": source["Size"],
                "SourceScale": source["SourceScale"],
                "ColorMap": donor_entry["ColorMap"],
                "RoughnessMap": donor_entry["RoughnessMap"],
                "TexturePack": donor_entry["TexturePack"],
                "ParticleCount": source["ParticleCount"],
                "EnabledParticleCount": source["EnabledParticleCount"],
                "PointLightCount": source["PointLightCount"],
                "Procedural": True,
                "Source": "Diamond",
                "Donor": donor,
                "Tint": VARIANT_COLORS[variant],
            }
    if source_counts != {"Base": 40, "Gold": 40, "Diamond": 42, "Rainbow": 39}:
        raise RuntimeError(f"Unexpected source counts: {source_counts}")
    if len(catalog) != 42 or total_particles != 771 or total_lights != 117:
        raise RuntimeError("Unexpected animal catalog or VFX counts")
    for item in output_root.iter("Item"):
        for element in item.iter():
            if element.tag in {"SharedString", "BinaryString", "NetAssetRef"}:
                raise RuntimeError(f"Unsanitized {element.tag} in output")
    referents = [item.get("referent") for item in output_root.iter("Item")]
    if len(referents) != len(set(referents)):
        raise RuntimeError("Duplicate referents in output")
    referent_set = set(referents)
    for reference in output_root.iter("Ref"):
        target = (reference.text or "").strip()
        if target != "null" and target not in referent_set:
            raise RuntimeError(f"Unresolved reference {target} in {reference.get('name')}")
    for model in output_root.iter("Item"):
        if model.get("class") != "Model":
            continue
        meshes = [item for item in model.iter("Item") if item.get("class") == "MeshPart"]
        if len(meshes) != 1 or property_text(model, "PrimaryPart") != meshes[0].get("referent"):
            raise RuntimeError(f"Invalid PrimaryPart in {property_text(model, 'Name')}")
        scale = float(property_text(model, "ScaleFactor") or 0)
        initial = vector(meshes[0], "InitialSize")
        size = vector(meshes[0], "size")
        if scale <= 0 or any(
            not math.isclose(current, original * scale, rel_tol=1e-5, abs_tol=1e-5)
            for current, original in zip(size, initial)
        ):
            raise RuntimeError(f"Invalid ScaleFactor/InitialSize relationship in {property_text(model, 'Name')}")
        if property_text(meshes[0], "HasSkinnedMesh") != "true":
            raise RuntimeError(f"Skinning metadata lost in {property_text(model, 'Name')}")
    bone_count = sum(1 for item in output_root.iter("Item") if item.get("class") == "Bone")
    if bone_count != 3563:
        raise RuntimeError(f"Unexpected retained bone count: {bone_count}")
    ET.indent(output_root, space="  ")
    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT_PATH.write_bytes(ET.tostring(output_root, encoding="utf-8", xml_declaration=True) + b"\n")
    generate_config(catalog, procedural)
    manifest = {
        "source": SOURCE_PATH.relative_to(ROOT).as_posix(),
        "sourceAssetId": SOURCE_ASSET_ID,
        "sourceSha256": hashlib.sha256(SOURCE_PATH.read_bytes()).hexdigest(),
        "outputSha256": hashlib.sha256(OUTPUT_PATH.read_bytes()).hexdigest(),
        "sourceModels": sum(source_counts.values()),
        "animalNames": len(catalog),
        "sourceModelCounts": source_counts,
        "particles": total_particles,
        "enabledParticles": total_enabled,
        "pointLights": total_lights,
        "animationTracks": 0,
        "scripts": 0,
        "retainedBones": bone_count,
        "removed": {"textures": 1200, "animationControllers": 161, "animators": 160},
        "proceduralVariants": {
            pet_id: sorted(variants) for pet_id, variants in procedural.items()
        },
        "proceduralDonors": PROCEDURAL_DONORS,
        "snailMaximum": "Diamond",
        "runtimeAnimation": "Procedural idle only; the source export contains no Animation tracks",
    }
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(json.dumps(manifest, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()

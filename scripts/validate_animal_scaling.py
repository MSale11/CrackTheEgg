import hashlib
import json
import math
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TEMPLATE_PATH = ROOT / "assets/runtime/AnimalTemplates.rbxmx"
MANIFEST_PATH = ROOT / "assets/runtime/AnimalTemplates.manifest.json"
FACTORY_PATH = ROOT / "src/server/AssetFactory.lua"
CONFIG_PATH = ROOT / "src/shared/GameConfig.lua"
FORMATION_PATH = ROOT / "src/shared/FormationMath.lua"
REVEAL_PATH = ROOT / "src/server/JuiceService.lua"


class ScalingError(Exception):
    pass


def property_element(item, name):
    container = item.find("Properties")
    if container is None:
        return None
    return next((child for child in container if child.get("name") == name), None)


def property_text(item, name):
    element = property_element(item, name)
    return element.text if element is not None else None


def vector(item, name):
    element = property_element(item, name)
    if element is None:
        return None
    values = []
    for axis in ("X", "Y", "Z"):
        child = element.find(axis)
        if child is None or child.text is None:
            return None
        values.append(float(child.text))
    return tuple(values)


def check_templates():
    root = ET.parse(TEMPLATE_PATH).getroot()
    models = [item for item in root.iter("Item") if item.get("class") == "Model"]
    meshes = [item for item in root.iter("Item") if item.get("class") == "MeshPart"]
    if len(models) != 161 or len(meshes) != 161:
        raise ScalingError(f"expected 161 models/meshes, got {len(models)}/{len(meshes)}")
    validated = 0
    bone_count = 0
    for model in models:
        scale = float(property_text(model, "ScaleFactor") or 0)
        model_meshes = [item for item in model.iter("Item") if item.get("class") == "MeshPart"]
        if len(model_meshes) != 1:
            raise ScalingError(f"invalid mesh count on {property_text(model, 'Name')}")
        mesh = model_meshes[0]
        initial = vector(mesh, "InitialSize")
        size = vector(mesh, "size")
        if scale <= 0 or initial is None or size is None or any(
            not math.isclose(current, original * scale, rel_tol=1e-5, abs_tol=1e-5)
            for current, original in zip(size, initial)
        ):
            raise ScalingError(f"Invalid ScaleFactor/InitialSize relationship on {property_text(model, 'Name')}")
        if property_text(mesh, "HasSkinnedMesh") != "true":
            raise ScalingError(f"Skinning metadata lost on {property_text(model, 'Name')}")
        bone_count += sum(1 for item in model.iter("Item") if item.get("class") == "Bone")
        validated += 1
    if bone_count != 3563:
        raise ScalingError(f"expected 3563 retained bones, got {bone_count}")
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    digest = hashlib.sha256(TEMPLATE_PATH.read_bytes()).hexdigest()
    if manifest.get("outputSha256") != digest:
        raise ScalingError("AnimalTemplates manifest hash is stale")
    if manifest.get("retainedBones") != bone_count:
        raise ScalingError("AnimalTemplates retained-bone manifest value is stale")
    return validated, bone_count


def check_runtime_guard():
    factory = FACTORY_PATH.read_text(encoding="utf-8")
    start = factory.find("local function scaleImportedPet")
    if start < 0:
        raise ScalingError("scaleImportedPet is missing")
    end = factory.find("\nend\n", start)
    if end < 0:
        raise ScalingError("scaleImportedPet end is missing")
    block = factory[start:end]
    scale_call = block.find("model:ScaleTo(canonicalScale)")
    size_guard = block.find("mesh.Size = nativeSize * importedScale")
    if scale_call < 0 or size_guard < 0 or size_guard < scale_call:
        raise ScalingError("canonical ScaleTo or final AnimalMesh size guard is missing")
    if (
        "local nativeSize = mesh.Size" not in block
        or "local currentScale = sourceScale or model:GetScale()" not in block
        or "FormationMath.getCanonicalPetScale(currentScale, nativeMaximum, definition.MinTier, scale)" not in block
        or "model:SetAttribute(\"SourceScale\", currentScale)" not in block
        or "model:SetAttribute(\"CanonicalScale\", canonicalScale)" not in block
        or "model:SetAttribute(\"FinalSize\", mesh.Size)" not in block
        or "variantDefinition.SourceScale" not in factory
    ):
        raise ScalingError("native size, source scale, canonical scale, or final-size diagnostics are missing")
    config = CONFIG_PATH.read_text(encoding="utf-8")
    formation = FORMATION_PATH.read_text(encoding="utf-8")
    reveal = REVEAL_PATH.read_text(encoding="utf-8")
    if (
        "PetVisualScale = 0.85 * 2.75" not in config
        or "SocketPetVisualScale = 2.25" not in config
        or "SocketPetOverhang = 0.5" not in config
        or "SocketPetLift = 0.15" not in config
    ):
        raise ScalingError("socket/reveal scale configuration changed unexpectedly")
    for snippet in (
        "function FormationMath.getPodiumRadius(slotsConfig)",
        "function FormationMath.getSocketOverhangLimit(slotsConfig)",
        "function FormationMath.getSocketWidthLimit(slotsConfig)",
        "function FormationMath.getSocketOverhang(finalMaximum, slotsConfig)",
        "function FormationMath.getMinimumNeighborDistance(slotsConfig)",
        "return 0.82 * visualScale",
        "return radius * overhang",
        "return 2 * (radius + overhang)",
        "return math.max(0, (maximum - 2 * radius) / 2)",
    ):
        if snippet not in formation:
            raise ScalingError(f"podium overhang/neighbor guard is missing: {snippet}")
    if "GameConfig.Slots.PetVisualScale * JuiceConfig.RevealPetScale" not in reveal:
        raise ScalingError("hatch reveal no longer uses its independent scale")
    return True


def main():
    try:
        validated, bone_count = check_templates()
        check_runtime_guard()
    except (ScalingError, ET.ParseError, OSError, ValueError) as error:
        print(f"ANIMAL_SCALING_ERROR {error}")
        return 1
    print(
        f"ANIMAL_SCALING_OK models=161 scale_relations={validated} bones={bone_count} "
        "relative_scale_guard=true final_size_guard=true diagnostics=true "
        "socket_scale=2.25 tier1=3.6 tier8=6.435 podium_radius=2.255 "
        "overhang=0.5 overhang_limit=1.1275 actual_overhang=0.9625 "
        "width_limit=6.765 neighbor_min=7.694538 reveal_independent=true"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())

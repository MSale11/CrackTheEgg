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
    normalized = 0
    for model in models:
        if property_text(model, "ScaleFactor") != "1":
            raise ScalingError(f"unnormalized ScaleFactor on {property_text(model, 'Name')}")
        model_meshes = [item for item in model.iter("Item") if item.get("class") == "MeshPart"]
        if len(model_meshes) != 1:
            raise ScalingError(f"invalid mesh count on {property_text(model, 'Name')}")
        mesh = model_meshes[0]
        initial = vector(mesh, "InitialSize")
        size = vector(mesh, "size")
        if initial is None or size is None or any(not math.isclose(a, b, rel_tol=0, abs_tol=1e-6) for a, b in zip(initial, size)):
            raise ScalingError(f"InitialSize/size mismatch on {property_text(model, 'Name')}")
        normalized += 1
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    digest = hashlib.sha256(TEMPLATE_PATH.read_bytes()).hexdigest()
    if manifest.get("outputSha256") != digest:
        raise ScalingError("AnimalTemplates manifest hash is stale")
    return normalized


def check_runtime_guard():
    factory = FACTORY_PATH.read_text(encoding="utf-8")
    start = factory.find("local function scaleImportedPet")
    if start < 0:
        raise ScalingError("scaleImportedPet is missing")
    end = factory.find("\nend\n", start)
    if end < 0:
        raise ScalingError("scaleImportedPet end is missing")
    block = factory[start:end]
    scale_call = block.find("model:ScaleTo(importedScale)")
    size_guard = block.find("mesh.Size = nativeSize * importedScale")
    if scale_call < 0 or size_guard < 0 or size_guard < scale_call:
        raise ScalingError("final AnimalMesh size guard is missing or runs before ScaleTo")
    if "local nativeSize = mesh.Size" not in block:
        raise ScalingError("native size capture is missing")
    config = CONFIG_PATH.read_text(encoding="utf-8")
    reveal = REVEAL_PATH.read_text(encoding="utf-8")
    if "PetVisualScale = 0.85 * 2.75" not in config or "SocketPetVisualScale = 0.12 * 2.75" not in config:
        raise ScalingError("socket/reveal scale configuration changed unexpectedly")
    if "GameConfig.Slots.PetVisualScale * JuiceConfig.RevealPetScale" not in reveal:
        raise ScalingError("hatch reveal no longer uses its independent scale")
    return True


def main():
    try:
        normalized = check_templates()
        check_runtime_guard()
    except (ScalingError, ET.ParseError, OSError, ValueError) as error:
        print(f"ANIMAL_SCALING_ERROR {error}")
        return 1
    print(f"ANIMAL_SCALING_OK models=161 normalized={normalized} final_size_guard=true reveal_independent=true")
    return 0


if __name__ == "__main__":
    sys.exit(main())

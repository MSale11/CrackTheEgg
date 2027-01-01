import argparse
import re
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EXPECTED_UPGRADE_ORDER = ["AutoFire", "AutoFireSpeed", "Caliber", "FireRate", "ShellBreaker"]


def read(relative):
    return (ROOT / relative).read_text()


def get_upgrade_order(text):
    match = re.search(r"local upgradeDefinitions = \{(.*?)\n\}", text, re.DOTALL)
    if match is None:
        return []
    return re.findall(r'\bid = "([^"]+)"', match.group(1))


def require(errors, relative, snippets):
    text = read(relative)
    for snippet in snippets:
        if snippet not in text:
            errors.append(f"{relative}: missing {snippet!r}")


def check_source(errors):
    require(
        errors,
        "src/client/InventoryClient.lua",
        [
            "if not latestInventory or not selectedSlotIndex then",
            "if activeTab ~= \"Pets\" or not inventory or not selectedSlotIndex then",
            "autoEquipButton.Visible = selectedSlotIndex ~= nil",
            "if autoEquipInFlight or not selectedSlotIndex then",
            "PetCombatMath.evaluateInventorySlotUnlock(latestInventory, slotIndex, GameConfig)",
            "PetCombatMath.evaluateInventorySlotUnlock(inventory, slotIndex, GameConfig)",
            "InterfaceShellMath.formatInventorySummary(inventory, availableSlots)",
        ],
    )
    inventory = read("src/client/InventoryClient.lua")
    for forbidden in (
        "local slotIndex = latestInventory.unlockedSlots + 1",
        "local slotIndex = inventory.unlockedSlots + 1",
        "isNearMarketplace",
        "%d free Slots",
        "%d/%d free",
    ):
        if forbidden in inventory:
            errors.append(f"InventoryClient: forbidden {forbidden!r}")
    if inventory.count("local slotIndex = selectedSlotIndex") < 2:
        errors.append("InventoryClient: unlock display and request must both use selectedSlotIndex")

    require(
        errors,
        "src/server/TeamService.lua",
        [
            "local function isNearPetSlot(player, slotIndex)",
            "station.slotModels[index]",
            "GameConfig.Slots.InteractionDistance + 2",
            "not TeamService.isNearMarketplace(player) and not isNearPetSlot(player, payload.slotIndex)",
            "PetCombatMath.evaluateSlotUnlock(current, payload.slotIndex, GameConfig, groupContext)",
            "seat.CanTouch = false",
            "prompt.ClickablePrompt = true",
            "station.seat:Sit(humanoid)",
        ],
    )
    require(
        errors,
        "src/client/UIPetCardClient.lua",
        [
            "Instance.new(\"SpecialMesh\")",
            "specialMesh.MeshId = meshId",
            "specialMesh.TextureId = textureId",
            "specialMesh.Scale = Vector3.new(sourceScale, sourceScale, sourceScale)",
            "specialMesh.Offset = sourceMesh.PivotOffset.Position",
            "specialMesh.VertexColor",
            "sourceMesh.TextureID",
            "viewport.Ambient = Color3.fromRGB(255, 255, 255)",
            "viewport.LightColor = Color3.fromRGB(255, 255, 255)",
            "portrait.PrimaryPart = mesh",
            "mesh.Size = Vector3.new(definition.Size[1], definition.Size[2], definition.Size[3])",
            "local relativeCFrame = model:GetPivot():ToObjectSpace(sourceMesh.CFrame)",
            "mesh.CFrame = relativeCFrame",
            "portrait:GetBoundingBox()",
            "PortraitMath.getFaceFocusOffset(portraitSize)",
            "local cameraDirection = PortraitMath.CameraDirection",
            "PortraitMath.getCameraDistance(",
            "viewport:SetAttribute(\"PortraitAspectRatio\", aspectRatio)",
            "viewport:SetAttribute(\"PortraitMargin\", 0.82)",
            "viewport:SetAttribute(\"PortraitFocusOffset\"",
            "viewport:SetAttribute(\"PortraitMeshScale\", specialMesh.Scale)",
            "viewport:SetAttribute(\"PortraitMeshOffset\", specialMesh.Offset)",
            "worldModel:Destroy()",
            "viewport:SetAttribute(\"PortraitSource\", \"AnimalTemplate\")",
            "viewport:SetAttribute(\"PortraitMaterial\", \"StaticSpecialMesh\")",
        ],
    )
    style = read("src/client/UIStyleClient.lua")
    contrast = style.split("local function applyButtonTextContrast", 1)[1].split("local function styleButton", 1)[0]
    for snippet in (
        "button.TextColor3 = C.Text",
        "button.TextTransparency = 0",
        "button.TextStrokeTransparency = 1",
        "textStroke.Enabled = false",
        "local tab = string.match(button.Name, \"^Tab_\") ~= nil",
        "button.ZIndex = math.max(button.ZIndex, 4)",
    ):
        if snippet not in contrast:
            errors.append(f"UIStyleClient: final button contrast missing {snippet!r}")
    for snippet in (
        "local function hasContent(instance)",
        "child:IsA(\"GuiObject\") and not isStyleHelper(child)",
        "highlight.Visible = not instance:IsA(\"TextButton\") and not hasContent(instance)",
    ):
        if snippet not in style:
            errors.append(f"UIStyleClient: content-safe highlight missing {snippet!r}")
    for relative in (
        "src/client/InventoryClient.lua",
        "src/client/MarketplaceClient.lua",
        "src/client/PetIndexClient.lua",
    ):
        if "button.TextColor3 = UIStyleClient.Colors.Muted" in read(relative):
            errors.append(f"{relative}: tab creation must not start with muted text")

    require(
        errors,
        "src/shared/CannonConfig.lua",
        [
            "AutoFire = 6",
            "AutoFireSpeed = 6",
            "AutoFire = { Levels = { 100, 200, 400, 800, 1600, 3200 } }",
            "AutoFireSpeed = { Levels = { 100, 200, 400, 800, 1600, 3200 } }",
            "AutoFireDamageMultipliers = { 0.5, 0.56, 0.62, 0.68, 0.74, 0.8 }",
            "AutoFireSpeedMultipliers = { 0.5, 0.56, 0.62, 0.68, 0.74, 0.8 }",
            "function CannonConfig.getUpgradeLockReason",
            "function CannonConfig.migrateData",
            "data.cannon.autoFireSpeed = if damageLevel == 0 then 0 else math.max(1, speedLevel)",
        ],
    )
    cannon = read("src/shared/CannonConfig.lua")
    speed = cannon.split("function CannonConfig.getAutoFireSpeedMultiplier", 1)[1].split(
        "function CannonConfig.getAutoFireStats", 1
    )[0]
    if "1 +" in speed:
        errors.append("CannonConfig: Auto-Speed must be a total multiplier, not a bonus")
    require(
        errors,
        "src/server/CannonService.lua",
        [
            "AutoFireSpeed = \"autoFireSpeed\"",
            "MonetizationService.getAutoFireDamageMultiplier(player, data.cannon.autoFire)",
            "CannonConfig.getAutoFireSpeedMultiplier(data.cannon.autoFireSpeed)",
            "CannonConfig.getUpgradeLockReason(",
            "if payload.upgrade == \"AutoFire\" and currentLevel == 0 then",
            "current.cannon.autoFireSpeed = 1",
        ],
    )
    require(
        errors,
        "src/server/DataManager.lua",
        ["autoFireSpeed = 0", "CannonConfig.migrateData(data)"],
    )
    require(
        errors,
        "src/server/HatchPoolService.lua",
        [
            "autoFireSpeed = data.cannon.autoFireSpeed",
            "autoFireSpeedMultiplier = CannonConfig.getAutoFireSpeedMultiplier(data.cannon.autoFireSpeed)",
        ],
    )
    require(
        errors,
        "src/shared/RemoteSchemas.lua",
        ["autoFireSpeed = numberField", "autoFireSpeedMultiplier = numberField", '"AutoFireSpeed"'],
    )
    require(
        errors,
        "src/client/MarketplaceClient.lua",
        [
            "displayName = \"Auto-Turret Damage\"",
            "displayName = \"Auto-Turret Speed\"",
            "CannonConfig.getAutoFireDamageMultiplier(level)",
            "CannonConfig.getAutoFireSpeedMultiplier(level)",
            "Included with Damage Level 1",
            "CannonConfig.getUpgradeLockReason(definition.id, level, latestState.autoFire)",
        ],
    )
    marketplace = read("src/client/MarketplaceClient.lua")
    upgrade_order = get_upgrade_order(marketplace)
    if upgrade_order != EXPECTED_UPGRADE_ORDER:
        errors.append(f"MarketplaceClient: expected upgrade order {EXPECTED_UPGRADE_ORDER}, got {upgrade_order}")
    if "ACTIVATE" in marketplace:
        errors.append("MarketplaceClient: Auto-Turret must use BUY, not ACTIVATE")
    require(
        errors,
        "src/client/GameHudClient.lua",
        ["autoFireSpeedMultiplier", "%d%% Damage · %d%% Speed"],
    )
    require(errors, "src/shared/UIAssetConfig.lua", ['AutoFireSpeed = "FireRate"'])
    require(
        errors,
        "src/shared/MonetizationConfig.lua",
        ["Automatic shots with 100% damage instead of 50–80%; purchased Auto-Speed is unchanged."],
    )


def check_template_tree(errors, path, label):
    def item_name(item):
        properties = item.find("Properties")
        name = properties.find("string[@name='Name']") if properties is not None else None
        return name.text if name is not None else None

    try:
        root = ET.parse(path).getroot()
    except (ET.ParseError, OSError) as error:
        errors.append(f"{label}: unable to inspect AnimalTemplates: {error}")
        return
    base = next(
        (
            item
            for item in root.iter("Item")
            if item.get("class") == "Folder" and item_name(item) == "BaseAnimals"
        ),
        None,
    )
    if base is None:
        errors.append(f"{label}: BaseAnimals folder is missing")
        return
    for pet_id in ("Goldfish", "Owl"):
        model = next((item for item in base.findall("Item") if item_name(item) == pet_id), None)
        if model is None:
            errors.append(f"{label}: {pet_id} Base template is missing")
            continue
        mesh = next((item for item in model.iter("Item") if item_name(item) == "AnimalMesh"), None)
        if mesh is None:
            errors.append(f"{label}: {pet_id} AnimalMesh is missing")
            continue
        properties = mesh.find("Properties")
        skinned = properties.find("bool[@name='HasSkinnedMesh']") if properties is not None else None
        if skinned is None or skinned.text != "true":
            errors.append(f"{label}: {pet_id} no longer covers the skinned-mesh portrait case")
        if not any(item.get("class") == "Bone" for item in model.iter("Item")):
            errors.append(f"{label}: {pet_id} skeleton is missing from the template fixture")


def check_built(errors, place):
    text = Path(place).read_text(errors="replace")
    upgrade_order = get_upgrade_order(text)
    if upgrade_order != EXPECTED_UPGRADE_ORDER:
        errors.append(f"Built place: expected upgrade order {EXPECTED_UPGRADE_ORDER}, got {upgrade_order}")
    for snippet in (
        "isNearPetSlot",
        "specialMesh.MeshId = meshId",
        "specialMesh.TextureId = textureId",
        "specialMesh.Scale = Vector3.new(sourceScale, sourceScale, sourceScale)",
        "specialMesh.Offset = sourceMesh.PivotOffset.Position",
        "PortraitFocusOffset",
        "PortraitMeshScale",
        "PortraitMeshOffset",
        "StaticSpecialMesh",
        "hasContent",
        "textStroke.Enabled = false",
        "AutoFireDamageMultipliers",
        "AutoFireSpeedMultipliers",
        "autoFireSpeedMultiplier",
        "AutoFireSpeed = \"autoFireSpeed\"",
        "current.cannon.autoFireSpeed = 1",
        "Included with Damage Level 1",
        "formatInventorySummary",
        "seat.CanTouch = false",
        "prompt.ClickablePrompt = true",
        "station.seat:Sit(humanoid)",
    ):
        if snippet not in text:
            errors.append(f"Built place: missing {snippet!r}")
    for snippet in ("AutoFireStatMultiplier", "getAutoFireStatMultiplier", "Damage/Speed"):
        if snippet in text:
            errors.append(f"Built place: forbidden legacy Auto-Turret path {snippet!r}")
    check_template_tree(errors, Path(place), "built place")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--place")
    args = parser.parse_args()
    errors = []
    check_source(errors)
    check_template_tree(errors, ROOT / "assets/runtime/AnimalTemplates.rbxmx", "source")
    built = args.place is not None
    if built:
        check_built(errors, args.place)
    if errors:
        for error in errors:
            print(f"INVENTORY_AUTO_TURRET_ERROR {error}")
        return 1
    print(
        "INVENTORY_AUTO_TURRET_OK podium_context=true portrait_mesh=true mesh_scale=true face_focus=true white_tabs=true "
        f"auto_levels=6 auto_order=damage_speed_first speed_total=true speed_level_one_included=true content_safe=true static_portrait=true templates=goldfish+owl built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

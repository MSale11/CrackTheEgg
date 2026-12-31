import argparse
import json
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BOARDS = ("DamageBoard", "HatchBoard", "TierBoard")


def require(errors, relative, snippets):
    text = (ROOT / relative).read_text()
    for snippet in snippets:
        if snippet not in text:
            errors.append(f"{relative}: missing {snippet!r}")


def forbid(errors, relative, snippets):
    text = (ROOT / relative).read_text()
    for snippet in snippets:
        if snippet in text:
            errors.append(f"{relative}: forbidden {snippet!r}")


def check_model(errors):
    path = ROOT / "assets/runtime/Leaderboard.model.json"
    if not path.is_file():
        errors.append("missing assets/runtime/Leaderboard.model.json")
        return
    model = json.loads(path.read_text())
    children = {child.get("Name"): child for child in model.get("Children", [])}
    expected_sizes = {
        "LeaderboardBase": [54, 1.0, 26],
        "LeaderboardRoof": [54, 0.8, 3],
    }
    for board in BOARDS:
        expected_sizes[board] = [15, 16, 0.8]
        expected_sizes[board + "Text"] = [14.2, 15.2, 0.12]
    for name, expected in expected_sizes.items():
        child = children.get(name)
        actual = child and child.get("Properties", {}).get("Size")
        if actual != expected:
            errors.append(f"Leaderboard.model.json: {name} expected {expected}, got {actual}")
    for board in BOARDS:
        sign = children.get(board + "Text", {})
        surfaces = [child for child in sign.get("Children", []) if child.get("Name") == board + "Surface"]
        if len(surfaces) != 1:
            errors.append(f"Leaderboard.model.json: expected one {board}Surface")
            continue
        surface = surfaces[0]
        surface_properties = surface.get("Properties", {})
        if surface_properties.get("CanvasSize") != [512, 512]:
            errors.append(f"Leaderboard.model.json: {board}Surface CanvasSize must be 512x512")
        if surface_properties.get("SizingMode") != "FixedSize":
            errors.append(f"Leaderboard.model.json: {board}Surface must use FixedSize")
        if surface_properties.get("LightInfluence") != 0 or surface_properties.get("ZOffset") != 1:
            errors.append(f"Leaderboard.model.json: {board}Surface needs LightInfluence=0 and ZOffset=1")
        if surface_properties.get("AlwaysOnTop") is not False:
            errors.append(f"Leaderboard.model.json: {board}Surface must disable AlwaysOnTop")
        labels = {child.get("Name"): child for child in surface.get("Children", [])}
        for suffix in ("Title", "List"):
            label = labels.get(board + suffix)
            properties = label and label.get("Properties", {})
            if not properties or properties.get("TextColor3") != [1.0, 1.0, 1.0]:
                errors.append(f"Leaderboard.model.json: {board}{suffix} must use white text")
            if not properties or properties.get("TextStrokeTransparency") != 0 or properties.get("ZIndex") != 2:
                errors.append(f"Leaderboard.model.json: {board}{suffix} needs an opaque stroke and ZIndex=2")
        for suffix, expected_size in (("Title", 30), ("List", 28)):
            label = labels.get(board + suffix)
            properties = label and label.get("Properties", {})
            if not properties or properties.get("TextScaled") is not False or properties.get("TextSize") != expected_size:
                errors.append(f"Leaderboard.model.json: {board}{suffix} must use fixed TextSize={expected_size}")
            if not properties or properties.get("TextWrapped") is not False:
                errors.append(f"Leaderboard.model.json: {board}{suffix} must use TextWrapped=false")
        list_properties = labels.get(board + "List", {}).get("Properties", {})
        if list_properties.get("ClipsDescendants") is not True:
            errors.append(f"Leaderboard.model.json: {board}List must clip overflow")


def check_built(errors, place):
    if not place.is_file():
        errors.append(f"missing place: {place}")
        return
    root = ET.parse(place).getroot()
    parents = {child: parent for parent in root.iter() for child in parent}

    def item_name(item):
        name = item.find("./Properties/string[@name='Name']")
        return name.text if name is not None else None

    world = next((item for item in root.findall(".//Item") if item_name(item) == "ColossusHatch-World"), None)
    if world is None:
        errors.append("built place: missing Workspace.ColossusHatch-World")
        return

    def in_world(item):
        current = item
        while current in parents:
            current = parents[current]
            if current is world:
                return True
        return False

    by_name = {}
    for item in root.findall(".//Item"):
        name = item_name(item)
        if name and in_world(item):
            by_name.setdefault(name, []).append(item)
    base = by_name.get("LeaderboardBase", [])
    if len(base) != 1:
        errors.append("built place: expected one LeaderboardBase")
    else:
        size = base[0].find("./Properties/Vector3[@name='size']")
        values = [size.findtext(axis) for axis in ("X", "Y", "Z")] if size is not None else None
        if not values or any(abs(float(actual) - expected) > 0.0001 for actual, expected in zip(values, (54, 1, 26))):
            errors.append(f"built place: LeaderboardBase expected 54x1x26, got {values}")
    for board in BOARDS:
        for suffix, expected_size in (("Title", 30), ("List", 28)):
            labels = by_name.get(board + suffix, [])
            if len(labels) != 1:
                errors.append(f"built place: expected one {board}{suffix}")
                continue
            label = labels[0]
            wrapped = label.find("./Properties/bool[@name='TextWrapped']")
            scaled = label.find("./Properties/bool[@name='TextScaled']")
            if wrapped is None or wrapped.text != "false" or scaled is None or scaled.text != "false":
                errors.append(f"built place: {board}{suffix} must use fixed size and TextWrapped=false")
            text_size = label.find("./Properties/int[@name='TextSize']")
            if text_size is None:
                text_size = label.find("./Properties/float[@name='TextSize']")
            if text_size is None or abs(float(text_size.text) - expected_size) > 0.0001:
                errors.append(f"built place: {board}{suffix} expected TextSize={expected_size}")
            color = label.find("./Properties/Color3[@name='TextColor3']")
            color_values = [color.findtext(axis) for axis in ("R", "G", "B")] if color is not None else None
            if not color_values or any(abs(float(value) - 1) > 0.0001 for value in color_values):
                errors.append(f"built place: {board}{suffix} must use white text")
            stroke = label.find("./Properties/float[@name='TextStrokeTransparency']")
            if stroke is None or abs(float(stroke.text)) > 0.0001:
                errors.append(f"built place: {board}{suffix} needs an opaque text stroke")
            if suffix == "List":
                clips = label.find("./Properties/bool[@name='ClipsDescendants']")
                if clips is None or clips.text != "true":
                    errors.append(f"built place: {board}List must clip overflow")
        surfaces = by_name.get(board + "Surface", [])
        if len(surfaces) != 1:
            errors.append(f"built place: expected one {board}Surface")
            continue
        canvas = surfaces[0].find("./Properties/Vector2[@name='CanvasSize']")
        values = [canvas.findtext(axis) for axis in ("X", "Y")] if canvas is not None else None
        if values != ["512", "512"]:
            errors.append(f"built place: {board}Surface expected CanvasSize 512x512, got {values}")
        light = surfaces[0].find("./Properties/float[@name='LightInfluence']")
        offset = surfaces[0].find("./Properties/float[@name='ZOffset']")
        if light is None or abs(float(light.text)) > 0.0001 or offset is None or abs(float(offset.text) - 1) > 0.0001:
            errors.append(f"built place: {board}Surface needs LightInfluence=0 and ZOffset=1")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = []
    check_model(errors)
    require(errors, "assets/blender/create_static_stations.py", [
        "platform(\"Leaderboard\", 54, 26, 1.2)",
        "panel = block(name, (15, 16, 0.8)",
        "canvas_size=(512, 512)",
        "scaled=False, text_size=30",
        "text_size=28",
        "clips_descendants=True",
        "wrapped=False, align_x=\"Left\", align_y=\"Top\"",
        "leaderboard_panel(\"DamageBoard\", \"TOP BOSS DAMAGE · SESSION\", -17, \"Orange\")",
        "leaderboard_panel(\"TierBoard\", \"HIGHEST EGG TIER\", 17, \"Purple\")",
        "block(\"LeaderboardPodium\"",
    ])
    forbid(errors, "assets/blender/create_static_stations.py", [
        "block(name, (15.2, 12, 0.8)",
        "wrapped=True, align_x=\"Left\", align_y=\"Top\"",
    ])
    require(errors, "src/server/AssetFactory.lua", [
        "Vector3.new(54, 1, 26)",
        "Vector3.new(15, 16, 0.8)",
        "Vector3.new(14.2, 15.2, 0.12)",
        "gui.CanvasSize = Vector2.new(512, 512)",
        "gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize",
        "gui.LightInfluence = 0",
        "gui.ZOffset = 1",
        "titleLabel.TextStrokeTransparency = 0",
        "titleLabel.TextScaled = false",
        "titleLabel.TextSize = 30",
        "listLabel.TextStrokeTransparency = 0",
        "listLabel.TextScaled = false",
        "listLabel.TextSize = 28",
        "listLabel.TextWrapped = false",
        "listLabel.ClipsDescendants = true",
        "createLeaderboardPanel(model, \"DamageBoard\", \"TOP BOSS DAMAGE · SESSION\", -17, C.Orange)",
        "createLeaderboardPanel(model, \"TierBoard\", \"HIGHEST EGG TIER\", 17, C.Purple)",
    ])
    forbid(errors, "src/server/AssetFactory.lua", [
        "Vector3.new(15.2, 12, 0.8)",
        "listLabel.TextWrapped = true",
    ])
    require(errors, "src/shared/StationLayoutMath.lua", [
        "{ Id = \"Leaderboard\", Config = \"Leaderboards\", Width = 54, Depth = 38, OffsetZ = -6",
    ])
    require(errors, "src/client/LeaderboardClient.lua", [
        "local LeaderboardMath = require(Shared.LeaderboardMath)",
        "LeaderboardMath.formatEntries(snapshot[board.key], board.kind)",
    ])
    forbid(errors, "src/client/LeaderboardClient.lua", ["local function formatEntries"])
    require(errors, "src/shared/LeaderboardMath.lua", [
        "function LeaderboardMath.formatEntries",
        "local MAX_DISPLAY_NAME_LENGTH = 16",
        "local function formatCompactValue",
        r'gsub("[\r\n]+", " ")',
        "return table.concat(lines, \"\\n\")",
    ])
    built = False
    if args.place:
        check_built(errors, args.place)
        built = not errors
    if errors:
        for error in errors:
            print(f"LEADERBOARD_DISPLAY_ERROR {error}")
        return 1
    print(
        "LEADERBOARD_DISPLAY_OK width=54 depth=38 panel=15x16 canvas=512 "
        f"title_font=30 list_font=28 wrapped=false explicit_lines=true built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())

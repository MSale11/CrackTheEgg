import argparse
import ast
import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LUA_STRING = re.compile(r'"(?:\\.|[^"\\])*"')
PLAYER_TEXT_KEYS = {"Text", "ActionText", "ObjectText"}
EXACT_GERMAN = {"An", "Aus", "Ja", "Nein", "Keiner", "Kein Trait", "MENÜ", "EI"}
GERMAN_WORDS = {
    "ab",
    "abgeholt",
    "abholen",
    "abgelegt",
    "ablegen",
    "abziehen",
    "alle",
    "als",
    "auch",
    "auf",
    "aus",
    "ausgerüstet",
    "ausrüsten",
    "ausgewählt",
    "auswählen",
    "archiviert",
    "archivierte",
    "anlegen",
    "aufzeichnung",
    "aufgezeichnet",
    "auto-feuer",
    "bei",
    "beim",
    "beitreten",
    "belohnung",
    "belohnungen",
    "bereit",
    "bezahlt",
    "bestätigt",
    "bestätigung",
    "bestand",
    "bis",
    "da",
    "damit",
    "das",
    "dass",
    "deaktiviert",
    "dein",
    "deine",
    "deinem",
    "deinen",
    "deiner",
    "dem",
    "den",
    "denn",
    "der",
    "des",
    "die",
    "dies",
    "diese",
    "dieser",
    "dieses",
    "dir",
    "du",
    "durch",
    "ein",
    "eine",
    "einem",
    "einen",
    "einer",
    "eines",
    "endgültig",
    "endlevel",
    "entdeckt",
    "entdecken",
    "ergebnis",
    "erhält",
    "erhältst",
    "erhalte",
    "erhalten",
    "erreichbar",
    "erspielbar",
    "erspielt",
    "feuern",
    "feuerrate",
    "fehlt",
    "fehlte",
    "fortschritt",
    "freigeschaltet",
    "freischalten",
    "freischaltung",
    "fusioniert",
    "fusionieren",
    "fusionslab",
    "fusionsvorschau",
    "gegner",
    "gekauft",
    "gelegt",
    "gleich",
    "gruppe",
    "gesamt",
    "gesperrt",
    "geöffnet",
    "gewählt",
    "hier",
    "hinweis",
    "historische",
    "historischer",
    "geladen",
    "ich",
    "im",
    "inaktiv",
    "ins",
    "ist",
    "ja",
    "je",
    "jetzt",
    "kaliber",
    "kanone",
    "kein",
    "keine",
    "keinen",
    "keiner",
    "klicke",
    "klicken",
    "konnte",
    "kosten",
    "legt",
    "lege",
    "legen",
    "leer",
    "liegt",
    "manuell",
    "markt",
    "marktplatz",
    "marktplatzdaten",
    "meilenstein",
    "meilensteine",
    "mir",
    "mich",
    "mit",
    "montags",
    "muss",
    "nach",
    "nein",
    "recicelt",
    "recycelt",
    "neues",
    "nicht",
    "niedrigste",
    "niedrigster",
    "niedrigstes",
    "noch",
    "nur",
    "öffnen",
    "oder",
    "ohne",
    "pausiert",
    "rechts",
    "runde",
    "runden",
    "rundenende",
    "rundenfund",
    "rundenfunde",
    "sammlung",
    "schaden",
    "schalenbrecher",
    "schlag",
    "schließen",
    "schloss",
    "schon",
    "schuss",
    "schüsse",
    "schicht",
    "seltenheit",
    "serverseitig",
    "serverseitige",
    "sie",
    "sind",
    "sitzen",
    "sofort",
    "soll",
    "sockel",
    "stufe",
    "treffer",
    "tierrekord",
    "turm",
    "um",
    "unbekannt",
    "unbekannte",
    "unbekannter",
    "unbekanntes",
    "ungültig",
    "ungültige",
    "ungültiger",
    "ungültiges",
    "unentdeckt",
    "uns",
    "unser",
    "unsere",
    "unter",
    "variante",
    "varianten",
    "verfügbar",
    "vom",
    "von",
    "vor",
    "vorhanden",
    "vorübergehend",
    "wähle",
    "wählen",
    "waren",
    "weg",
    "werden",
    "werde",
    "wie",
    "wird",
    "wir",
    "zu",
    "zum",
    "zur",
    "zurück",
    "zusammen",
    "zwischen",
}
GERMAN_PATTERN = re.compile(
    r"[ÄÖÜäöüß]|\b(?:" + "|".join(re.escape(word) for word in sorted(GERMAN_WORDS, key=len, reverse=True)) + r")\b",
    re.IGNORECASE,
)
REQUIRED = {
    "src/shared/InterfaceShellMath.lua": [
        '{ Id = "PetSlots", Label = "PET SLOTS" }',
        '{ Id = "Rebirth", Label = "REBIRTH", Enabled = true }',
    ],
    "src/shared/PetItemConfig.lua": [
        '{ Id = "Extract", Label = "EXTRACT TRAIT" }',
        '{ Id = "Apply", Label = "APPLY TRAIT" }',
    ],
    "src/shared/EggTiers.lua": [
        'DisplayName = "Common"',
        'DisplayName = "Ice"',
        'DisplayName = "Fire"',
        'DisplayName = "Magma"',
        'DisplayName = "Legendary"',
        'DisplayName = "Mythic"',
        'DisplayName = "Galaxy"',
    ],
    "src/client/PetIndexClient.lua": [
        "Current Pet Collection · Rebirth Milestones: Quests",
        'list.Name = "PetIndexList"',
        'Remotes.waitFor("RequestPetIndex")',
        'Remotes.waitFor("PetIndexChanged")',
    ],
    "src/client/QuestClient.lua": [
        "local function renderRebirthMilestones()",
        "Remotes.waitFor(\"RequestPetIndex\")",
        "Remotes.waitFor(\"ClaimPetIndexReward\")",
        "Remotes.waitFor(\"PetIndexChanged\")",
        '"REBIRTH MILESTONES · CLAIM AGAIN AFTER REBIRTH"',
        "local tabCount = #InterfaceShellMath.QuestTabs",
    ],
    "assets/blender/create_static_stations.py": [
        '"MARKETPLACE"',
        '"FUSION LAB\\nBASE → GOLD → DIAMOND → RAINBOW\\nTRAITS & RARITY"',
        '"REBIRTH\\nRESET FOR A PERMANENT BONUS"',
        '"No entries yet"',
    ],
}
FORBIDDEN = {
    "src/client/PetIndexClient.lua": [
        "renderRebirthHistory",
        "latestHistoryLookup",
        "NOT RECORDED",
        "CollectionTabs",
        "activeTab",
        "RebirthConfig",
    ],
    "src/shared/PetIndexMath.lua": [
        "function PetIndexMath.archiveRebirth",
        "local function normalizeHistory",
        "snapshot.history =",
    ],
    "src/shared/RemoteSchemas.lua": [
        "local petIndexHistoryEntry",
        "history = { Type = \"table\", Items = petIndexHistoryEntry }",
    ],
    "src/server/RebirthService.lua": [
        "PetIndexMath.archiveRebirth",
    ],
    "src/shared/RebirthMath.lua": [
        "beforeReset",
        "ArchiveFailed",
    ],
    "src/client/RebirthClient.lua": [
        "ArchiveFailed",
    ],
}
BUILT_REQUIRED = (
    "MARKETPLACE",
    "FUSION LAB",
    "RESET FOR A PERMANENT BONUS",
    "No entries yet",
)


def german_match(value: str) -> str | None:
    match = GERMAN_PATTERN.search(value)
    if match:
        return match.group(0)
    stripped = value.strip()
    if stripped in EXACT_GERMAN:
        return stripped
    return None


def check_value(errors: list[str], origin: str, value: str) -> None:
    match = german_match(value)
    if match:
        errors.append(f"{origin}: German player-facing text {match!r} in {value!r}")


def check_lua(errors: list[str], path: Path) -> int:
    count = 0
    for line_number, line in enumerate(path.read_text().splitlines(), start=1):
        for match in LUA_STRING.finditer(line):
            count += 1
            check_value(errors, f"{path.relative_to(ROOT)}:{line_number}", match.group(0)[1:-1])
    return count


def check_python(errors: list[str], path: Path) -> int:
    tree = ast.parse(path.read_text(), filename=str(path))
    count = 0
    for node in ast.walk(tree):
        if isinstance(node, ast.Constant) and isinstance(node.value, str):
            count += 1
            check_value(errors, f"{path.relative_to(ROOT)}:{node.lineno}", node.value)
    return count


def check_runtime_value(errors: list[str], origin: str, node) -> int:
    count = 0
    if isinstance(node, dict):
        for key, value in node.items():
            if key in PLAYER_TEXT_KEYS and isinstance(value, str):
                count += 1
                check_value(errors, origin, value)
            count += check_runtime_value(errors, origin, value)
    elif isinstance(node, list):
        for value in node:
            count += check_runtime_value(errors, origin, value)
    return count


def check_required(errors: list[str]) -> None:
    for relative, snippets in REQUIRED.items():
        path = ROOT / relative
        if not path.is_file():
            errors.append(f"missing file: {relative}")
            continue
        text = path.read_text()
        for snippet in snippets:
            if snippet not in text:
                errors.append(f"{relative}: missing required English text/wiring {snippet!r}")
        for snippet in FORBIDDEN.get(relative, []):
            if snippet in text:
                errors.append(f"{relative}: forbidden removed archive path {snippet!r}")


def check_built(errors: list[str], place: Path) -> int:
    if not place.is_file():
        errors.append(f"missing place: {place}")
        return 0
    root = ET.parse(place).getroot()
    values = []
    for properties in root.findall(".//Properties"):
        for string in properties.findall("./string"):
            if string.attrib.get("name") in PLAYER_TEXT_KEYS and string.text:
                values.append(string.text)
                check_value(errors, f"built place {string.attrib['name']}", string.text)
    for snippet in BUILT_REQUIRED:
        if not any(snippet in value for value in values):
            errors.append(f"built place: missing visible English text {snippet!r}")
    raw = place.read_text(errors="replace")
    for snippet in (
        "renderRebirthMilestones",
        "RequestPetIndex",
        "ClaimPetIndexReward",
    ):
        if snippet not in raw:
            errors.append(f"built place: missing tab wiring {snippet!r}")
    for snippet in (
        "function PetIndexMath.archiveRebirth",
        "PetIndexMath.archiveRebirth(current",
        "local petIndexHistoryEntry",
        "renderRebirthHistory",
        "latestHistoryLookup",
        "NOT RECORDED",
        "ArchiveFailed",
        "beforeReset",
        "function InterfaceShellMath.getCollectionTabState",
        "InterfaceShellMath.getCollectionTabState(",
        "snapshot.history =",
    ):
        if snippet in raw:
            errors.append(f"built place: forbidden removed archive path {snippet!r}")
    return len(values)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors: list[str] = []
    check_required(errors)
    lua_count = 0
    for directory in ("src", "tests"):
        for path in sorted((ROOT / directory).rglob("*.lua")):
            lua_count += check_lua(errors, path)
    python_count = check_python(errors, ROOT / "assets/blender/create_static_stations.py")
    runtime_count = 0
    for path in sorted((ROOT / "assets/runtime").glob("*.model.json")):
        model = json.loads(path.read_text())
        runtime_count += check_runtime_value(errors, str(path.relative_to(ROOT)), model)
    built_count = 0
    if args.place:
        built_count = check_built(errors, args.place)
    if errors:
        for error in errors:
            print(f"ENGLISH_GAME_TEXT_ERROR {error}")
        return 1
    print(
        "ENGLISH_GAME_TEXT_OK "
        f"lua_strings={lua_count} generator_strings={python_count} runtime_strings={runtime_count} "
        f"tabs=DAILY,WEEKLY,NORMAL,REBIRTH|PETS archives=removed built_strings={built_count} "
        f"built={str(args.place is not None).lower()}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())

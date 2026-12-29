import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCHEMA_PATH = ROOT / "src/shared/RemoteSchemas.lua"
REGISTRY_PATH = ROOT / "src/shared/Remotes.lua"
MANIFEST_PATH = ROOT / "tests/RemoteWiringManifest.lua"
DEFINITION_PATTERN = re.compile(
    r'\{\s*Name = "([^"]+)",\s*Kind = "([^"]+)",\s*Direction = "([^"]+)"', re.S
)
REGISTRY_PATTERN = re.compile(r'\{\s*Name = "([^"]+)",\s*Kind = "([^"]+)"', re.S)
INCOMING_PATTERN = re.compile(
    r'(?:remotes\.(\w+)|Remotes\.get\("(\w+)"\))\s*\.\s*OnServer(Invoke|Event)\b'
)
GUARD_PATTERN = re.compile(
    r'RemoteValidation\.validate\(\s*player\s*,\s*"(\w+)"\s*,\s*payload\s*\)', re.S
)
OUTGOING_PATTERN = re.compile(
    r'(?:remotes\.(\w+)|Remotes\.get\("(\w+)"\)|(\w+))\s*:\s*(?:FireClient|FireAllClients)\b'
)
ALIAS_PATTERN = re.compile(r'local\s+(\w+)\s*=\s*Remotes\.get\("(\w+)"\)')
WAIT_PATTERN = re.compile(r'Remotes\.waitFor\("(\w+)"\)')


class WiringError(Exception):
    pass


def load_definitions():
    text = SCHEMA_PATH.read_text()
    rows = DEFINITION_PATTERN.findall(text)
    definitions = {}
    for name, kind, direction in rows:
        if name in definitions:
            raise WiringError(f"duplicate schema remote: {name}")
        definitions[name] = (kind, direction)
    if not definitions:
        raise WiringError("no remote schemas found")
    return definitions


def check_registry(definitions):
    text = REGISTRY_PATH.read_text()
    rows = REGISTRY_PATTERN.findall(text)
    if not rows:
        if "ipairs(RemoteSchemas.Definitions)" not in text:
            raise WiringError("Remotes.lua neither declares nor consumes RemoteSchemas.Definitions")
        return len(definitions)
    registry = {}
    for name, kind in rows:
        if name in registry:
            raise WiringError(f"duplicate registered remote: {name}")
        registry[name] = kind
    expected = {name: kind for name, (kind, _) in definitions.items()}
    if registry != expected:
        raise WiringError(f"registry mismatch: expected={expected}, actual={registry}")
    return len(registry)


def scan_server(definitions):
    incoming = {}
    outgoing = set()
    guards = set()
    unresolved = []
    for path in sorted((ROOT / "src/server").glob("*.lua")):
        text = path.read_text()
        if "Remotes.validate(" in text:
            unresolved.append(f"{path.name}: legacy Remotes.validate call remains")
        for name in GUARD_PATTERN.findall(text):
            if name not in definitions or definitions[name][1] != "ClientToServer":
                unresolved.append(f"{path.name}: invalid guard for {name}")
            guards.add(name)
        for table_name, direct_name, handler_kind in INCOMING_PATTERN.findall(text):
            name = table_name or direct_name
            expected_kind = "Invoke" if definitions.get(name, (None, None))[0] == "RemoteFunction" else "Event"
            if name not in definitions:
                unresolved.append(f"{path.name}: unknown incoming remote {name}")
            elif definitions[name][1] != "ClientToServer" or handler_kind != expected_kind:
                unresolved.append(f"{path.name}: wrong incoming wiring for {name}")
            incoming[name] = handler_kind
        aliases = dict(ALIAS_PATTERN.findall(text))
        for table_name, direct_name, alias in OUTGOING_PATTERN.findall(text):
            name = table_name or direct_name or aliases.get(alias)
            if not name:
                unresolved.append(f"{path.name}: unresolved outgoing remote {alias}")
                continue
            if name not in definitions:
                unresolved.append(f"{path.name}: unknown outgoing remote {name}")
            elif definitions[name][1] != "ServerToClient":
                unresolved.append(f"{path.name}: wrong outgoing direction for {name}")
            outgoing.add(name)
    if unresolved:
        raise WiringError("; ".join(unresolved))
    return set(incoming), outgoing, guards


def scan_clients(definitions):
    text = "\n".join(path.read_text() for path in sorted((ROOT / "src/client").glob("*.lua")))
    for name in WAIT_PATTERN.findall(text):
        if name not in definitions:
            raise WiringError(f"unknown client remote: {name}")
    expected = {name for name, (_, direction) in definitions.items() if direction == "ClientToServer"}
    referenced = {name for name in expected if f'"{name}"' in text}
    return referenced


def render_manifest(incoming, outgoing, client_references, guards):
    sections = (
        ("Incoming", sorted(incoming)),
        ("Guards", sorted(guards)),
        ("Outgoing", sorted(outgoing)),
        ("ClientReferences", sorted(client_references)),
    )
    lines = ["return {"]
    for section, names in sections:
        lines.append(f"  {section} = {{")
        lines.extend(f"    {json.dumps(name)}," for name in names)
        lines.append("  },")
    lines.append("}")
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    try:
        definitions = load_definitions()
        registry_count = check_registry(definitions)
        incoming, outgoing, guards = scan_server(definitions)
        client_references = scan_clients(definitions)
        expected_incoming = {
            name for name, (_, direction) in definitions.items() if direction == "ClientToServer"
        }
        expected_outgoing = {
            name for name, (_, direction) in definitions.items() if direction == "ServerToClient"
        }
        if incoming != expected_incoming:
            raise WiringError(
                f"incoming mismatch: missing={sorted(expected_incoming - incoming)}, "
                f"undocumented={sorted(incoming - expected_incoming)}"
            )
        if guards != expected_incoming:
            raise WiringError(
                f"guard mismatch: missing={sorted(expected_incoming - guards)}, "
                f"undocumented={sorted(guards - expected_incoming)}"
            )
        if outgoing != expected_outgoing:
            raise WiringError(
                f"outgoing mismatch: missing={sorted(expected_outgoing - outgoing)}, "
                f"undocumented={sorted(outgoing - expected_outgoing)}"
            )
        if client_references != expected_incoming:
            raise WiringError(
                f"client mismatch: missing={sorted(expected_incoming - client_references)}, "
                f"undocumented={sorted(client_references - expected_incoming)}"
            )
        rendered = render_manifest(incoming, outgoing, client_references, guards)
        if args.write:
            MANIFEST_PATH.write_text(rendered)
        elif not MANIFEST_PATH.exists() or MANIFEST_PATH.read_text() != rendered:
            raise WiringError("tests/RemoteWiringManifest.lua is stale; run scripts/validate_remote_wiring.py --write")
    except WiringError as error:
        print(f"REMOTE_WIRING_ERROR {error}")
        return 1
    print(
        f"REMOTE_WIRING_OK registry={registry_count} incoming={len(incoming)} "
        f"guards={len(guards)} outgoing={len(outgoing)} client={len(client_references)}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())

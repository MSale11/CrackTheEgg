import hashlib
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "assets" / "ColossusHatch_P0_Starterpack.zip"
files = [ROOT / "assets" / "README.md", ROOT / "contracts" / "asset_anchors.md"]
for folder in (ROOT / "assets" / "generated", ROOT / "assets" / "blender"):
    files.extend(
        path for path in folder.rglob("*")
        if path.is_file() and "__pycache__" not in path.parts and path.suffix != ".pyc"
    )

with ZipFile(OUTPUT, "w", ZIP_DEFLATED, compresslevel=9) as archive:
    for path in sorted(files):
        archive.write(path, Path("COLOSSUS_HATCH") / path.relative_to(ROOT))

with ZipFile(OUTPUT) as archive:
    assert archive.testzip() is None
    names = archive.namelist()
    assert len([name for name in names if name.endswith(".fbx")]) == 15
    assert "COLOSSUS_HATCH/assets/generated/ColossusHatch_P0_Starterpack.blend" in names
    assert "COLOSSUS_HATCH/assets/generated/previews/Starterpack_ContactSheet.png" in names

digest = hashlib.sha256(OUTPUT.read_bytes()).hexdigest()
print(f"ZIP_OK {len(files)} files {OUTPUT} sha256={digest}")

# Blender-Generierung

## Voraussetzungen

- Blender 4.5 oder neuer; erzeugt und geprüft mit **Blender 4.5.18 LTS**.
- Python 3 mit **Pillow** nur für das Kontaktblatt.
- Für die FBX-Validierung wird Blender erneut headless gestartet.

## Paket neu erzeugen

Im Repository-Stammverzeichnis:

```bash
blender -b --factory-startup --python assets/blender/generate_starter_pack.py -- assets/generated
python3 assets/blender/create_contact_sheet.py assets/generated
blender -b --factory-startup --python assets/blender/validate_starter_pack.py -- assets/generated
python3 assets/blender/package_starter_pack.py
```

Unter Windows kann statt `blender` der vollständige Pfad zur `blender.exe` nötig sein. Für Pillow gegebenenfalls vorher `python -m pip install Pillow` ausführen.

**Achtung:** Die Generierung überschreibt die gleichnamigen Dateien in `assets/generated/`. Eigene manuelle Änderungen vorher sichern.

## Runtime-Plattformen und statische Stationen neu erzeugen

```bash
python3 assets/blender/create_runtime_platform.py
python3 assets/blender/create_static_stations.py
```

`create_runtime_platform.py` liest Spielerzahl, Radien, Ringwinkel, Bossposition und Brückenwerte aus `src/shared/GameConfig.lua` und erzeugt `StarterPlatform.model.json`, `BossPlatform.model.json` sowie `PlayerPlatforms.model.json` mit acht Spielerplattformen und acht Brücken. `create_static_stations.py` erzeugt die fünf Service-Stationen einschließlich Marketplace mit konfigurierbarem `VisualScale` und `PromptDistance`; nur numerische `Size`-Listen und Positionen werden skaliert, GUI-`UDim2`-Werte bleiben unverändert. Bei Modellen mit Rojo-PrimaryPart-Referenz stehen Instanz-Attribute und `Rojo_Target_PrimaryPart`/`Rojo_Id` gemeinsam im oberen `attributes`-Block, damit Rojo im Build sowohl die PrimaryPart-Verknüpfung als auch Attribute wie `ForwardX`, `ForwardZ`, `StaticWorld` und `VisualScale` erhält. Beide Generatoren verwenden ausschließlich die Python-Standardbibliothek und sind reproduzierbar.

## Nature-Deko neu erzeugen

```bash
python3 assets/blender/create_nature_decor.py
```

Das Skript benötigt nur die Python-Standardbibliothek und liest `src/shared/NatureDecorConfig.lua` sowie `assets/runtime/NatureTemplates.rbxmx`. Es erzeugt `assets/runtime/NatureDecor.rbxmx` und `NatureDecor.manifest.json`, prüft gemessene Bounds, konservative Footprints, eindeutige Referents, PrimaryParts und Kollisionsflags. Es entfernt leere Legacy-`NetAssetRef`-Einträge aus den Templates, kopiert alle noch referenzierten SharedString-Definitionen in die Deko-Datei und bricht bei fehlenden Referenzen oder leeren `NetAssetRef` ab. Die tatsächlichen Union-`Content`-Asset-URIs bleiben unverändert. Die 19 Templates sind eine kuratierte Teilmenge der owner-bereitgestellten `assets/studio-import/NatureStarter.rbxm`; das Original bleibt unverändert erhalten.

## Skripte

- `generate_starter_pack.py`: erstellt Materialien, Modelle, Anker, FBX-Exporte, die Blend-Datei und Renderings.
- `create_contact_sheet.py`: erzeugt das beschriftete Kontaktblatt aus `manifest.json` und den Einzelbildern.
- `create_runtime_platform.py`: erzeugt die Haupt-, Boss- und acht Spielerplattformen sowie acht Brücken aus der Shared-Config.
- `create_static_stations.py`: erzeugt fünf statische Service-Stationen, skaliert den Marketplace und erhält PrimaryParts sowie Instanz-Attribute im Rojo-Build.
- `create_nature_decor.py`: skaliert und platziert die 19 Nature-Templates zu 25 statischen Deko-Modellen und prüft Footprints, SharedString-Referenzen und Studio-kompatible NetAssetRef-Daten.
- `validate_starter_pack.py`: importiert jede FBX sowie die Gesamtdatei erneut und prüft Meshes, Dreiecke, Bounding Boxes und Anker.
- `package_starter_pack.py`: erstellt und prüft `assets/ColossusHatch_P0_Starterpack.zip` mit Standardbibliothek.

Die Modelle verwenden Blender **Z als Up-Achse und -Y als Front**. Der FBX-Export verwendet `axis_forward="-Z"` und `axis_up="Y"`. Maßstab und Materialdarstellung müssen nach dem Roblox-Import trotzdem kontrolliert werden.

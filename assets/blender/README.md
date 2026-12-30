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

`create_runtime_platform.py` erzeugt `StarterPlatform.model.json` und `BossPlatform.model.json` für die gemeinsame Hauptplattform und die separate Egg-Plattform sowie `GalleryIslands.model.json` mit acht Graybox-Satelliteninseln und ihren begehbaren Brücken. Die Inselwinkel, Orbitradien, Plattformmaße, Brückenüberlappungen und die freie Eier-Achse kommen aus `GameConfig.World.GalleryIslands`; `GalleryLayoutMath.lua` stellt dieselben Werte für Tests bereit. `create_static_stations.py` erzeugt die sechs Service-Stationen mit ihren Ankern, SurfaceGuis, Prompts und PrimaryPart-Referenzen; der Marketplace verwendet das konfigurierbare `VisualScale` und `PromptDistance`. Nur numerische `Size`-Listen und Positionen werden skaliert, GUI-`UDim2`-Werte bleiben unverändert. Bei Modellen mit Rojo-PrimaryPart-Referenz stehen Instanz-Attribute und `Rojo_Target_PrimaryPart`/`Rojo_Id` gemeinsam im oberen `attributes`-Block, damit Rojo im Build sowohl die PrimaryPart-Verknüpfung als auch Attribute wie `StaticWorld`, `StationType` und `VisualScale` erhält. Beide Generatoren verwenden ausschließlich die Python-Standardbibliothek und sind reproduzierbar. `create_static_stations.py` liest Config-Kataloge mit Tabs oder StyLua-Spaces und erzeugt sechs Service-Stationen einschließlich des Recyclers bei 135° auf dem gemeinsamen Ring. Die spielbezogenen CannonPads, Turrets, HatchConsoles und Pet-Podeste werden nicht von diesen Generatoren erzeugt: Ihre lokalen Mehrspieler-Ringe stehen in `GameConfig.lua`, `FormationMath.lua`, `StationLayoutMath.lua` und `TeamService.lua`. Pro Turret verwendet das Runtime-Layout zehn Podeste auf einer 30 × 10 Studs Ellipse und eine 3× HatchConsole 16 Studs vor dem Turret.

## Nature-Deko neu erzeugen

```bash
python3 assets/blender/create_nature_decor.py
```

Das Skript benötigt nur die Python-Standardbibliothek und liest `src/shared/NatureDecorConfig.lua` sowie `assets/runtime/NatureTemplates.rbxmx`. Es erzeugt `assets/runtime/NatureDecor.rbxmx` und `NatureDecor.manifest.json`, prüft gemessene Bounds, konservative Footprints, eindeutige Referents, PrimaryParts und Kollisionsflags. Es entfernt leere Legacy-`NetAssetRef`-Einträge aus den Templates, kopiert alle noch referenzierten SharedString-Definitionen in die Deko-Datei und bricht bei fehlenden Referenzen oder leeren `NetAssetRef` ab. Die tatsächlichen Union-`Content`-Asset-URIs bleiben unverändert. Die 19 Templates sind eine kuratierte Teilmenge der owner-bereitgestellten `assets/studio-import/NatureStarter.rbxm`; das Original bleibt unverändert erhalten.

## Animal-Templates neu erzeugen

```bash
python3 assets/blender/create_animal_templates.py
```

Das Skript benötigt Python-Standardbibliothek und Rojo 7.8+ (`ROJO` optional als Pfad). Es konvertiert die unveränderte Owner-Datei `assets/studio-import/ANimals.rbxm` über ein kurzlebiges Projekt im Repository und erzeugt `assets/runtime/AnimalTemplates.rbxmx`, das Manifest mit SHA-256-Hashes sowie `src/shared/AnimalVariants.lua`. Es prüft 42 Tiernamen, 161 Originalmodelle, 771 ParticleEmitter, 692 aktivierte Emitter und 117 PointLights. Bones, alte Texture-Instanzen, leere Animationscontroller/Animators und SharedString-/Physics-Metadaten werden entfernt; verbleibende PrimaryPart-/WeldConstraint-Referenzen müssen auflösbar sein. Fehlende Hamster-/Crab-Varianten werden nur in der Config als prozedural mit Frog-/Goldfish-Donoren ergänzt, nicht als zusätzliche Original-Templates ausgegeben. Snail bleibt bei Diamond.

## Skripte

- `generate_starter_pack.py`: erstellt Materialien, Modelle, Anker, FBX-Exporte, die Blend-Datei und Renderings.
- `create_contact_sheet.py`: erzeugt das beschriftete Kontaktblatt aus `manifest.json` und den Einzelbildern.
- `create_runtime_platform.py`: erzeugt die gemeinsame Hauptplattform, die separate Boss-/Egg-Plattform und acht Galerie-Satelliten mit Brücken aus der zentralen Gallery-Config.
- `create_static_stations.py`: erzeugt sechs statische Service-Stationen, skaliert den Marketplace konfigurierbar und erhält PrimaryParts sowie Instanz-Attribute im Rojo-Build.
- `create_nature_decor.py`: skaliert und platziert die 19 Nature-Templates zu 25 statischen Deko-Modellen und prüft Footprints, SharedString-Referenzen und Studio-kompatible NetAssetRef-Daten.
- `create_animal_templates.py`: erzeugt schlanke Animal-Original-Templates, VFX-/Referenzprüfung, Manifest und die autoritative Varianten-Asset-Config aus dem Owner-RBXM.
- `validate_starter_pack.py`: importiert jede FBX sowie die Gesamtdatei erneut und prüft Meshes, Dreiecke, Bounding Boxes und Anker.
- `package_starter_pack.py`: erstellt und prüft `assets/ColossusHatch_P0_Starterpack.zip` mit Standardbibliothek.

Die Modelle verwenden Blender **Z als Up-Achse und -Y als Front**. Der FBX-Export verwendet `axis_forward="-Z"` und `axis_up="Y"`. Maßstab und Materialdarstellung müssen nach dem Roblox-Import trotzdem kontrolliert werden.

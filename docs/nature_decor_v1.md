# Nature-Deko v1

## Owner-freigegebener Umfang

Das owner-bereitgestellte [Stud Nature Starter Pack](https://create.roblox.com/store/asset/97424713340885/Stud-Nature-Starter-Pack) wird für Bäume und Deko um den zentralen Marktplatz verwendet. Die fünf Service-Stationen rücken gleichzeitig auf einen 3/4-Kreis mit **60 Studs Radius um Z = 25** zusammen. Spielmechanik, Pets, Eier, Lootpols, Remotes und DataStore-Schemata werden nicht verändert.

## Quelle und Auswahl

- Originaldatei: `assets/studio-import/NatureStarter.rbxm`, Asset-ID `97424713340885`.
- Die eingebettete Pack-Doku nennt **SYLINKTEN Studios**, Version `1.0.0-rc.1`, und erlaubt die Nutzung in eigenen Experiences einschließlich kommerzieller Experiences. Ein erneutes Hochladen oder Verkaufen des Packs selbst ist nicht erlaubt.
- `assets/runtime/NatureTemplates.rbxmx` enthält nur die **19 tatsächlich verwendeten Originalmodelle**. Das Showcase-Layout, `Trees/Alternatives`, `Editable_PartVersions`, Props/Fantasy und sämtliche Skripte sind nicht Bestandteil der Laufzeit.
- Die optionalen Wind-Skripte werden nicht integriert. In der statischen Deko werden veraltete Wind-/Mesh-Cache-Metadaten entfernt; Meshes, Unions, Texturen und ihre vorhandenen Asset-Referenzen bleiben erhalten.
- Für die Studio-Kompatibilität entfernt der Generator **26 leere Legacy-`SolidMeshHolder`-`NetAssetRef`** aus den Templates und dieselben leeren Referenzen aus den platzierten Kopien. Die tatsächliche Union-Geometrie wird über die unverändert erhaltenen `Content`-Asset-URIs geladen; es werden keine Mesh-IDs erfunden oder Pack-IDs als Mesh-IDs verwendet.

## Statische World und Runtime-Fallback

`default.project.json` mappt:

- `assets/runtime/NatureDecor.rbxmx` nach `Workspace/ColossusHatch-World/NatureDecor`; die 25 Modelle sind daher vor Play sichtbar und in Studio editierbar.
- `assets/runtime/NatureTemplates.rbxmx` nach `ReplicatedStorage/AssetPacks/NatureTemplates`; diese Templates dienen ausschließlich als Fallback und werden nicht als Showcase in die World gestellt.

`NatureDecorService` Initialisierung ist über `InitGuard` optional. Vorhandene statische Modelle werden nicht neu positioniert. Nur `CanQuery`, `CanTouch`, `Anchored` und Dokumentationsattribute werden abgesichert. Fehlt `NatureDecor`, klont der Service die Templates, skaliert und pivotiert sie mit derselben Base-Point-Regel und setzt dieselben Kollisionsflags. Fehlende Templates oder ein Placements-Fehler blockieren den Core nicht.

Alle Naturteile sind nicht abfragbar und nicht berührbar. Nur die sieben unsichtbaren Baum-`Collider` sind kollidierend; Canopies, Büsche, Steine, Blumen und Gras sind nicht kollidierend. Jedes Platzierungsmodell besitzt eine auf seinen Collider beziehungsweise ersten BasePart gesetzte `PrimaryPart`.

## Platzierungen

| Id | Template | X | Z | Scale | RotationY |
| --- | --- | ---: | ---: | ---: | ---: |
| Tree_Oak_East | Stud_Oak_Large | 145 | 0 | 0.34 | 15 |
| Tree_Pine_Northeast | Stud_Pine_Large | 90 | 120 | 0.34 | -20 |
| Tree_Cherry_North | Stud_CherryBlossom_Large | 0 | 145 | 0.34 | 30 |
| Tree_Oak_Northwest | Stud_Oak_Large | -90 | 120 | 0.28 | 25 |
| Tree_Pine_West | Stud_Pine_Large | -145 | 0 | 0.36 | -15 |
| Tree_Cherry_Southwest | Stud_CherryBlossom_Large | -135 | -60 | 0.32 | 40 |
| Tree_Pine_Southeast | Stud_Pine_Large | 135 | -60 | 0.34 | -35 |
| Bush_East | Stud_Bush_Round | 135 | 35 | 0.8 | 0 |
| Bush_Northeast | Stud_Bush_Berry_Small | 110 | 70 | 0.75 | 20 |
| Bush_West | Stud_Bush_Round_Small | -135 | 35 | 0.85 | 0 |
| Bush_Northwest | Stud_Bush_BlossomYellow_Small | -110 | 70 | 0.8 | -20 |
| Bush_North_East | Stud_Bush_Berry | 70 | 130 | 0.55 | 15 |
| Bush_North_West | Stud_Bush_BlossomPink | -70 | 130 | 0.55 | -15 |
| Rock_East | Stud_Rock_Mossy_Medium | 140 | 55 | 0.65 | 20 |
| Rock_West | Stud_Rock_Mossy_Large | -140 | 55 | 0.5 | -20 |
| Rock_Southeast | Stud_Rock_Mossy_Small | 145 | -40 | 1 | 0 |
| Rock_Southwest | Stud_Rock_Mossy_Small | -145 | -40 | 1 | 0 |
| Flower_Market_East_A | Stud_Flower_Daisy | 14 | 82 | 1.5 | 0 |
| Flower_Market_West_A | Stud_Flower_TulipPink | -14 | 82 | 1.5 | 0 |
| Flower_Market_East_B | Stud_Flower_Sunflower | 14 | 92 | 1.5 | 0 |
| Flower_Market_West_B | Stud_Flower_Lavender | -14 | 92 | 1.5 | 0 |
| Flower_Center_East | Stud_Flower_TulipYellow | 20 | 30 | 1.5 | 0 |
| Flower_Center_West | Stud_Flower_Bluebell | -20 | 30 | 1.5 | 0 |
| Grass_East | Stud_GrassTuft | 100 | -20 | 2 | 0 |
| Grass_West | Stud_GrassTuft | -100 | -20 | 2 | 0 |

Die aus der RBXMX gemessenen unskalierten Width-/Height-/Depth-Werte stehen direkt bei jeder Platzierung in `src/shared/NatureDecorConfig.lua`. `assets/runtime/NatureDecor.manifest.json` enthält zusätzlich Source-/Placed-/Conservative-Bounds, PrimaryParts und SHA-256-Hashes der Original- und Template-Datei.

## Generator

```bash
python3 assets/blender/create_nature_decor.py
```

Der Generator verwendet ausschließlich die Python-Standardbibliothek. Er prüft die Config gegen die gemessenen Template-Bounds, vergibt eindeutige Referents, skaliert `Size`/`size`/`InitialSize`, transformiert CFrame und PivotOffset, setzt PrimaryParts und Kollisionsflags und verwirft Skripte. Außerdem entfernt er leere Legacy-`NetAssetRef`, kopiert jede noch referenzierte SharedString-Definition in die Ausgabe und bricht bei unaufgelösten Referenzen oder verbliebenen leeren `NetAssetRef` ab. Anschließend schreibt er RBXMX und Manifest. Die aktuelle Ausgabe umfasst **25 Platzierungen, 43 BaseParts, 7 Baum-Collider und 5 SharedString-Definitionen**.

## Stationslayout und Abstände

| Element | Position |
| --- | --- |
| Leaderboard | X = 42,43 / Z = −17,43 |
| FusionStation | X = 55,43 / Z = 47,96 |
| Marketplace | X = 0 / Z = 85 |
| RebirthStation | X = −55,43 / Z = 47,96 |
| IndexWall | X = −42,43 / Z = −17,43 |
| Spielerplattformen | 8 × Radius 70 auf Ring 260; Brücken je 14 × 8 Studs |

`StationLayoutMath` prüft orientierte Rechtecke einschließlich Index-Konsole, Spielerformationen und Natur. Die acht Formationen folgen jeweils der lokalen Achse ihrer eigenen Spielerplattform zum Ei, mit fünf Slots links und fünf rechts. Aktuelle Messwerte:

- Minimaler Service-/Spielerformations-Abstand: **121,0724 Studs** zwischen Fusion und Player_2.
- Minimaler Service-/Service-Abstand: **23,9658 Studs** zwischen Leaderboard und Fusion.
- Minimaler Service-/Natur-Abstand: **2,6088 Studs** zwischen Marketplace und Flower_Market_East_B; der Marketplace ist jetzt 2× skaliert.
- Minimaler Spielerformations-/Natur-Abstand: **45,6309 Studs** zwischen Player_1 und Rock_Southeast.
- Minimaler Spielerformations-Abstand: **56,4903 Studs** zwischen Player_3 und Player_4.
- Maximaler Formationsradius: **62,6907 Studs** bei 70 Studs Radius der eigenen Spielerplattform.
- Minimaler Spielerplattform-Abstand: **37,8505 Studs**; minimaler Abstand zur Bossplattform: **7,0031 Studs**.
- Maximaler Naturradius: **157,3251 Studs**, innerhalb `RailClearanceRadius = 157.5`.
- Der Viertelkreis **225°–315°** zum Ei bleibt frei von Service-Stationen und Natur.

## Verifikation

- **170 Standalone-Tests**, davon neun `StationLayoutMath`- und drei `UIAssetConfig`-Tests; **96 Luau-Dateien** kompilieren fehlerfrei und der gezielte Analyzer endet mit Exit `0`.
- Generator: `NATURE_DECOR_OK templates=19 placements=25 base_parts=43 tree_colliders=7 shared_strings=5 empty_net_asset_refs=0`; ein erneuter Export aus dem Original-RBXM ist nach dem Entfernen derselben 26 leeren Legacy-Referenzen bytegleich mit `NatureTemplates.rbxmx`.
- Plattform-/Stationsgeneratoren: `RUNTIME_PLATFORMS_OK player_platforms=8 bridges=8` und `STATIC_STATIONS_OK models=5 index_sockets=53 index_anchors=53`; zwei aufeinanderfolgende Läufe aller drei Generatoren sind für elf erzeugte Dateien byte-identisch.
- Rojo 7.8.1: Build erfolgreich mit **2.679.850 Bytes**. Die gebaute Place enthält 25 NatureDecor-Modelle, 19 Templates, 43 BaseParts, acht Spielerplattformen, acht Brücken, acht `PlatformForward`-Marker und gültige PrimaryParts; CFrames, Sizes, Richtungsattribute und JSON-/Build-Transformationen stimmen mit den Generator-Dateien überein.
- Studio-Kompatibilitätsprüfung der erzeugten XML: **323 SharedString-Referenzen**, **0 fehlende Definitionen**, **0 `NetAssetRef`** und alle **62 Union-`Content`-URIs** aus Templates und Platzierungen weiterhin vorhanden. Das tatsächliche Öffnen in Roblox Studio bleibt ein separater Abnahmenpunkt.
- Require-Auflösung: **333 Referenzen**, davon 187 relativ und 146 Shared, **0 fehlend**.

## Offene Abnahme

1. Die neu erzeugte Place in Roblox Studio öffnen und bestätigen, dass der frühere Fehler `Invalid type conversion from BinaryString to NetAsset` nicht mehr auftritt.
2. Visuelle Prüfung aller Bäume, Unions, Texturen, Skalierungen und PrimaryParts in Roblox Studio vor und während Play.
3. Kontrolle, dass keine Deko Spawn, CannonPads, Pet-Formationen, Prompts, Kameras oder die Ei-Sichtachse blockiert.
4. Desktop-/Mobile-/Gamepad-Lauf mit 1/2/4/8 Spielern sowie Speicher-, Instance-Count- und FPS-Messung.
5. Fallback testen, indem `NatureDecor` in einer lokalen Studio-Kopie entfernt wird; dabei dürfen keine Core-Fehler entstehen.
6. Die Pack-Rechte bei einer etwaigen öffentlichen Verteilung der Originaldateien gesondert prüfen; dieser Task integriert nur die owner-bereitgestellten Modelle in das Spiel.
7. In Studio alle acht Plattformen, Brücken und 5/5-Formationen sowie Marketplace, Turret und HatchConsole in 2× prüfen; `PlatformTop`-Position und `ForwardX`/`ForwardZ` an einer lokalen Kopie ändern und bestätigen, dass Formation, Spawn, Sitz und Dismount folgen.
8. Prompt-, Kamera-, Kollisions- und Ei-Sichtlinien an allen acht Plattformen prüfen; Plattformen und Brücken dürfen Client-Aim und Server-LOS nicht blockieren.

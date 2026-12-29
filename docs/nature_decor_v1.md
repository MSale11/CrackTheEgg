# Nature-Deko v1

## Owner-freigegebener Umfang

Das owner-bereitgestellte [Stud Nature Starter Pack](https://create.roblox.com/store/asset/97424713340885/Stud-Nature-Starter-Pack) wird für Bäume und Deko um den zentralen Marktplatz verwendet. Die sechs Service-Stationen liegen auf einem 3/4-Kreis mit **60 Studs Radius um Z = 25**; der Recycler bei **135°** ergänzt den bestehenden Kreis, ohne den Ei-Sektor zu verkleinern. Die Nature-Platzierungen selbst bleiben unverändert; Pets, Eier, Lootpols, Remotes und DataStore-Schemata werden durch diese Layout-Ergänzung nicht verändert.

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
| RecycleStation | X = −42,43 / Z = 67,43; 135° auf dem Service-Ring |
| RebirthStation | X = −55,43 / Z = 47,96 |
| IndexWall | X = −42,43 / Z = −17,43 |
| Turret-Reihen | Z = −130, −90, 5, 90 |
| Pet-Formationen | Lokale 30 × 10 Studs Ellipse um jeden Turret; fünf Podeste links und fünf rechts |

`StationLayoutMath` prüft orientierte Rechtecke einschließlich Index-Konsole, **96 einzelner Spieler-Footprints** (pro Spieler zehn Podeste, eine HatchConsole und ein Turret) und Natur. Aktuelle Messwerte:

- Minimaler Abstand innerhalb einer Formation: **1,8325 Studs** zwischen Player_2_Slot_8 und Player_2_Slot_9.
- Minimaler Abstand zwischen verschiedenen Spielern: **8,4173 Studs** zwischen Player_0_Slot_5 und Player_2_Console.
- Minimaler Service-/Spielerabstand: **5,2662 Studs** zwischen Fusion und Player_7_Console.
- Minimaler Service-/Service-Abstand: **6,0760 Studs** zwischen Recycle und Rebirth.
- Minimaler Natur-/World-Abstand: **2,6088 Studs** zwischen Flower_Market_East_B und Marketplace.
- Maximaler Naturradius: **157,3251 Studs**, innerhalb `RailClearanceRadius = 157.5`.
- Maximaler Service-/Spieler-Flächenradius: **167,7690 Studs** bei 180 Studs Plattformradius.
- Die Ringe sind einschließlich Podesten **64,51 Studs** breit. Die 3× HatchConsole steht 16 Studs auf der lokalen Ei-Achse vor dem jeweiligen Turret.
- Der Viertelkreis **225°–315°** zum Ei bleibt frei von Service-Stationen und Natur.

## Verifikation

- **187 Standalone-Tests**, davon zehn `QuestMath`-, neun `StationLayoutMath`-, vier `FormationMath`- und drei `UIAssetConfig`-Tests; **101 Luau-Dateien** kompilieren fehlerfrei und der gezielte Analyzer endet mit Exit `0`.
- Generator: `NATURE_DECOR_OK templates=19 placements=25 base_parts=43 tree_colliders=7 shared_strings=5 empty_net_asset_refs=0`; ein erneuter Export aus dem Original-RBXM ist nach dem Entfernen derselben 26 leeren Legacy-Referenzen bytegleich mit `NatureTemplates.rbxmx`. Alle zehn Runtime-Dateien bleiben über zwei Generatorläufe byte-identisch.
- Rojo 7.8.1: Build erfolgreich mit **2.317.753 Bytes**. Die gebaute Place enthält 25 NatureDecor-Modelle, 19 Templates, 43 BaseParts, gültige PrimaryParts und keine Nature-Skripte; CFrames und Sizes stimmen mit der Generator-Datei überein.
- Studio-Kompatibilitätsprüfung der erzeugten XML: **323 SharedString-Referenzen**, **0 fehlende Definitionen**, **0 `NetAssetRef`** und alle **62 Union-`Content`-URIs** aus Templates und Platzierungen weiterhin vorhanden. Das tatsächliche Öffnen in Roblox Studio bleibt ein separater Abnahmenpunkt.
- Require-Auflösung: **361 Referenzen**, davon 196 relativ und 165 Shared, **0 fehlend**.

## Offene Abnahme

1. Die neu erzeugte Place in Roblox Studio öffnen und bestätigen, dass der frühere Fehler `Invalid type conversion from BinaryString to NetAsset` nicht mehr auftritt.
2. Visuelle Prüfung aller Bäume, Unions, Texturen, Skalierungen und PrimaryParts in Roblox Studio vor und während Play.
3. Kontrolle, dass keine Deko Spawn, CannonPads, Pet-Ringe, Prompts, Kameras oder die Ei-Sichtachse blockiert.
4. Desktop-/Mobile-/Gamepad-Lauf mit 1/2/4/8 Spielern sowie Speicher-, Instance-Count- und FPS-Messung.
5. Fallback testen, indem `NatureDecor` in einer lokalen Studio-Kopie entfernt wird; dabei dürfen keine Core-Fehler entstehen.
6. Die Pack-Rechte bei einer etwaigen öffentlichen Verteilung der Originaldateien gesondert prüfen; dieser Task integriert nur die owner-bereitgestellten Modelle in das Spiel.
7. Ringoptik, Position und Größe der HatchConsole sowie Sitz, Absteigen, Kamera, Prompts, Sichtlinien und Schussbahnen an jedem lokalen Turret-Frame visuell und im echten Mehrspieler-Lauf prüfen.

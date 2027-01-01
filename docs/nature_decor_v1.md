# Nature-Deko v1

## Owner-freigegebener Umfang

Das owner-bereitgestellte [Stud Nature Starter Pack](https://create.roblox.com/store/asset/97424713340885/Stud-Nature-Starter-Pack) wird für Bäume und Deko rund um die neue Hauptinsel verwendet. Die 25 Platzierungen wurden für die erhöhte Terrasse, die zwei Viererreihen und die sechs Stationen neu validiert; der alte 60-Studs-Service-Ring existiert nicht mehr. Pets, Eier, Lootpols, Remotes, DataStore-Schemata und die acht äußeren Galerie-Inseln bleiben unverändert.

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
| Tree_Oak_East | Stud_Oak_Large | 136.798 | 95.787 | 0.34 | 15 |
| Tree_Pine_Northeast | Stud_Pine_Large | 109.917 | 130.994 | 0.34 | -20 |
| Tree_Cherry_North | Stud_CherryBlossom_Large | -77.5 | 134.234 | 0.34 | 30 |
| Tree_Oak_Northwest | Stud_Oak_Large | -108.631 | 129.462 | 0.28 | 25 |
| Tree_Pine_West | Stud_Pine_Large | -138.437 | 96.934 | 0.36 | -15 |
| Tree_Cherry_Southwest | Stud_CherryBlossom_Large | -160.387 | -14.032 | 0.32 | 40 |
| Tree_Pine_Southeast | Stud_Pine_Large | 160.387 | -14.032 | 0.34 | -35 |
| Bush_East | Stud_Bush_Round | 124.865 | 104.774 | 0.8 | 0 |
| Bush_Northeast | Stud_Bush_Berry_Small | 119.501 | 119.501 | 0.75 | 20 |
| Bush_West | Stud_Bush_Round_Small | -142.894 | 82.5 | 0.85 | 0 |
| Bush_Northwest | Stud_Bush_BlossomYellow_Small | -120.915 | 120.915 | 0.8 | -20 |
| Bush_North_East | Stud_Bush_Berry | 14.555 | 166.365 | 0.55 | 15 |
| Bush_North_West | Stud_Bush_BlossomPink | -28.999 | 164.463 | 0.55 | -15 |
| Rock_East | Stud_Rock_Mossy_Medium | 167.105 | 44.776 | 0.65 | 20 |
| Rock_West | Stud_Rock_Mossy_Large | -167.105 | 44.776 | 0.5 | -20 |
| Rock_Southeast | Stud_Rock_Mossy_Small | 156.929 | -57.117 | 1 | 0 |
| Rock_Southwest | Stud_Rock_Mossy_Small | -156.929 | -57.117 | 1 | 0 |
| Flower_Market_East_A | Stud_Flower_Daisy | 26.915 | 152.645 | 1.5 | 0 |
| Flower_Market_West_A | Stud_Flower_TulipPink | -14.381 | 164.372 | 1.5 | 0 |
| Flower_Market_East_B | Stud_Flower_Sunflower | 27.61 | 156.584 | 1.5 | 0 |
| Flower_Market_West_B | Stud_Flower_Lavender | -26.915 | 152.645 | 1.5 | 0 |
| Flower_Center_East | Stud_Flower_TulipYellow | 28.305 | 160.524 | 1.5 | 0 |
| Flower_Center_West | Stud_Flower_Bluebell | -44.776 | 167.105 | 1.5 | 0 |
| Grass_East | Stud_GrassTuft | 149.822 | 86.5 | 2 | 0 |
| Grass_West | Stud_GrassTuft | -149.822 | 86.5 | 2 | 0 |

Die aus der RBXMX gemessenen unskalierten Width-/Height-/Depth-Werte stehen direkt bei jeder Platzierung in `src/shared/NatureDecorConfig.lua`. `assets/runtime/NatureDecor.manifest.json` enthält zusätzlich Source-/Placed-/Conservative-Bounds, PrimaryParts und SHA-256-Hashes der Original- und Template-Datei.

## Generator

```bash
python3 assets/blender/create_nature_decor.py
```

Der Generator verwendet ausschließlich die Python-Standardbibliothek. Er prüft die Config gegen die gemessenen Template-Bounds, vergibt eindeutige Referents, skaliert `Size`/`size`/`InitialSize`, transformiert CFrame und PivotOffset, setzt PrimaryParts und Kollisionsflags und verwirft Skripte. Außerdem entfernt er leere Legacy-`NetAssetRef`, kopiert jede noch referenzierte SharedString-Definition in die Ausgabe und bricht bei unaufgelösten Referenzen oder verbliebenen leeren `NetAssetRef` ab. Anschließend schreibt er RBXMX und Manifest. Die aktuelle Ausgabe umfasst **25 Platzierungen, 43 BaseParts, 7 Baum-Collider und 5 SharedString-Definitionen**.

## Stationslayout und Abstände

| Element | Position |
| --- | --- |
| Leaderboard | X = 55 / Z = 65; RotationY = 180 |
| FusionStation | X = −130 / Z = 60; RotationY = −90 |
| Marketplace | X = −65 / Z = 65; RotationY = 180 |
| RecycleStation | X = 50 / Z = 136; RotationY = 0 |
| RebirthStation | X = 130 / Z = 60; RotationY = 90 |
| IndexWall | X = −50 / Z = 136; RotationY = 0 |
| Terrasse | Rechteck 266 × 134; Zentrum X = 0 / Z = −49; Top Y = 6 |
| Turret-Reihen | Z = −87 und −12; X = −100 / −33,333333 / 33,333333 / 100 |
| Pet-Formationen | Lokale 26 × 10 Studs Ellipse um jeden Turret; fünf Podeste links und fünf rechts |
| Brunnen | X = 0 / Z = 110; Radius 12; Plaza Radius 26 |

`StationLayoutMath` prüft orientierte Rechtecke einschließlich **96 einzelner Spieler-Footprints** (pro Spieler zehn Podeste, eine HatchConsole und ein Turret), sechs Service-Footprints, fünf Main Structures, 25 Nature-Footprints und acht Gallery-Bridges. Aktuelle Messwerte:

- Minimaler Abstand innerhalb einer Formation: **1,441719 Studs** zwischen Player_3_Slot_8 und Player_3_Slot_9.
- Minimaler Abstand zwischen verschiedenen Spielern: **9,994415 Studs** zwischen Player_5_Slot_3 und Player_6_Slot_8.
- Minimaler Service-/Spielerabstand: **41,524774 Studs** zwischen Rebirth und Player_7_Slot_6.
- Minimaler Service-/Service-Abstand: **12 Studs** zwischen Fusion und Marketplace.
- Minimaler Service-/Nature-Abstand: **2,950000 Studs** zwischen Fusion und Bush_West.
- Minimaler Natur-/World-Abstand: **2,950000 Studs** zwischen Bush_West und Fusion.
- Minimaler Nature-/Nature-Abstand: **2,328750 Studs** zwischen Flower_Market_East_A und Flower_Market_East_B.
- Minimaler Gallery-Bridge-/Nature-Abstand: **2,311011 Studs** zwischen GalleryBridge_04 und Bush_North_West.
- Maximaler Naturradius: **176,899315 Studs**, innerhalb `RailClearanceRadius = 177`.
- Maximaler Service-/Spieler-Flächenradius: **165,604952 Studs** bei 180 Studs Plattformradius.
- Terrasse: sämtliche Spieler-Footprints liegen innerhalb des Rechtecks; die höchste Terrassenecke liegt bei **176,479461 Studs** innerhalb der 180-Studs-Main-Platform. Nature/Terrasse haben mindestens **19,722954 Studs** Abstand.
- Die Formationen sind einschließlich Podesten **56,51 Studs** breit. Die 3× HatchConsole steht 16 Studs auf der lokalen Ei-Achse vor dem jeweiligen Turret.
- Der Viertelkreis **225°–315°** zum Ei bleibt frei von Service-Stationen und Natur; der größere Gallery-Eiersektor **220–320°** bleibt ebenfalls frei.

## Verifikation

> **Historischer Messstand vor dem Live-QA-Fix-Paket:** Die globalen Gesamtwerte in dieser Aufzählung bleiben unverändert als Verlauf erhalten. Aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md); themenspezifische Contract-Beschreibungen bleiben erhalten.

- Damals: **336 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.040 Warnungen / 0 Parse Errors**, StyLua Exit `0` und **517 Requires ohne fehlende Referenz** (`282` script-relative / `235` shared / `21` client-init).
- Generator: `NATURE_DECOR_OK templates=19 placements=25 base_parts=43 tree_colliders=7 shared_strings=5 empty_net_asset_refs=0`. Hauptinsel, Stationen und Nature sind nach wiederholter Generierung byteidentisch.
- Rojo 7.8.1: Build damals erfolgreich mit **11.967.835 Bytes**. Alle **17 Source-Validatoren** und **16 place-fähigen Validatoren** waren grün, einschließlich `MAIN_LAYOUT_OK ... primary_parts=7 layout_version=7 rotations=verified built=true` und `GALLERY_ISLANDS_OK ... built=true`.
- Die erzeugte XML wird statisch auf Referenzen, PrimaryParts und Kollisionsflags geprüft. Das tatsächliche Öffnen, die Union-Darstellung und das Laufzeitverhalten in Roblox Studio bleiben separate Abnahmenpunkte.

## Offene Abnahme

Gezielte Studio-QA über MCP ist teilweise erfolgt; die vollständige Studio-Abnahme ist noch nicht abgeschlossen. Die folgenden Punkte beschreiben den Umfang dieser Gesamtabnahme. Statische Prüfungen ersetzen keine visuelle oder Performance-Abnahme; physische Geräte und echte Mehrspieler-Läufe bleiben offen.

1. Die neu erzeugte Place in Roblox Studio öffnen und bestätigen, dass der frühere Fehler `Invalid type conversion from BinaryString to NetAsset` nicht mehr auftritt.
2. Visuelle Prüfung aller Bäume, Unions, Texturen, Skalierungen und PrimaryParts in Roblox Studio vor und während Play.
3. Kontrolle, dass keine Deko Spawn, CannonPads, Pet-Ringe, Prompts, Kameras oder die Ei-Sichtachse blockiert.
4. Desktop-/Mobile-/Gamepad-Lauf mit 1/2/4/8 Spielern sowie Speicher-, Instance-Count- und FPS-Messung.
5. Fallback testen, indem `NatureDecor` in einer lokalen Studio-Kopie entfernt wird; dabei dürfen keine Core-Fehler entstehen.
6. Die Pack-Rechte bei einer etwaigen öffentlichen Verteilung der Originaldateien gesondert prüfen; dieser Task integriert nur die owner-bereitgestellten Modelle in das Spiel.
7. Ringoptik, Position und Größe der HatchConsole sowie Sitz, Absteigen, Kamera, Prompts, Sichtlinien und Schussbahnen an jedem lokalen Turret-Frame visuell und im echten Mehrspieler-Lauf prüfen.

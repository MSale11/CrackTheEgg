# Hauptinsel und Stationen v1

## Verbindlicher Umfang

Dieser Stand setzt den Hauptinsel- und Stationsumbau aus den Owner-Bildvorlagen als prozedurale Low-poly-Roblox-Geometrie um. Layout **v7** behält den rechteckigen hinteren Steinhof und die v6-Wegachsen bei, dreht Pet Index und Recycler mit `RotationY = 0` zur mittleren Querstraße und entfernt dadurch die beiden unteren Diagonalwege. Leaderboard rückt auf **X = 55** nach innen; Fusion und Rebirth liegen bei **X = ±130 / Z = 60** und richten ihre Fronten mit **−90° / +90°** zur Mittelachse. Sieben Segmente bilden den zusammenhängenden Steinplatz. Es werden keine Gemini-3D-Modelle, neuen Asset-IDs oder importierten Animationen vorgetäuscht. Die acht äußeren Galerie-Inseln samt Brücken, die Boss-Plattform bei **Z = −330**, `Boss.VisualMultiplier = 20`, DataStore **v7**, Menüs, Prompts, Remotes, Server-Guards, Monetarisierung und Spielregeln bleiben unverändert.

## Hauptinsel und rechteckiger Spielerhof

`GameConfig.World.MainTerrace` und `GameConfig.Station` sind die autoritativen Werte. `assets/blender/create_runtime_platform.py` erzeugt daraus `StarterPlatform.model.json`; `StationLayoutMath.lua` verwendet dieselben Werte für Footprints und Tests.

| Element | Verbindlicher Wert |
| --- | --- |
| Main Platform | Radius **180**, `PlatformTop` als PrimaryPart; unverändert |
| Terrasse | Rechteck **266 × 134 Studs**, Zentrum **X = 0 / Z = −49**, Oberkante **Y = 6** |
| Terrassengrenzen | Hinterkante **Z = −116**, Vorderkante **Z = 18**; vollständig innerhalb der Main Platform |
| Terrassenbelag | `PlayerTerraceBase` **266 × 5,8 × 134**, `PlayerTerraceTop` **266 × 0,2 × 134**, beide `Shape = Block`; **50** Fliesen im 10×5-Raster |
| Spielerreihen | **Z = −87 und −12**, jeweils vier Pads |
| Pad-Spalten | **X = −100 / −33,333333 / 33,333333 / 100** |
| Pad-Geometrie | `PlayerPad_01` bis `PlayerPad_08`, jeweils **0,18 × 56 × 56**, Mitte **Y = 6,09**, Beschriftung **P1–P8** |
| Treppen | Mitte, links und rechts an der Vorderkante; je **6 Steps**, insgesamt **18** |
| Mittlere Treppe | X **0**, Breite **24**, Run **14**, Footprint-Mitte **Z = 25**, äußere Kante **Z = 32** |
| Seitentreppen | X **±105**, Breite **16**, Run **20**, Footprint-Mitte **Z = 28**, äußere Kante **Z = 38** |
| Geländer | **7** rechteckige Rim-Segmente und **7** Rail-Segmente mit Öffnungen für alle drei Treppen; **43 eindeutige Pfosten**, keine doppelten Eckpfosten |
| Brunnen | **X = 0 / Z = 110**, Radius **12**, Becken, Wasser, Sockel und **8 Jets**; `FountainPlaza` mit Radius **26** |
| Spawn | `StarterSpawn` bei **X = 0 / Y = 6,5 / Z = 10**, Size **6 × 1 × 6** |
| Wege und Rand | **7** verbundene Segmente: Mittelachse **24**, hintere/vordere Querachse je **26**, Stationszweige **18**, Seitentreppen-Zugänge **16 Studs** breit; unterschiedliche Y-Lagen vermeiden koplanares Flackern; `MainEdgeStone` behält Galerien-/Eier-Achs-Aussparungen |

Das Wegnetz besteht aus `Path_CenterStairs`, `Path_CrossBack`, `Path_CrossFront`, den Stationsanschlüssen `Path_Marketplace` und `Path_Leaderboard` sowie den kurzen Seitenzugängen `Path_Fusion` und `Path_Rebirth`. `Path_Index` und `Path_Recycle` sind entfernt. Die hintere Querachse bei **Z = 48** überlappt die Seitentreppen um **3 Studs**. Die vordere Querachse liegt auf der Brunnenmitte **Z = 110** und reicht von **X = −65 bis 55**. Marketplace und Leaderboard werden über rechtwinklige Verbinder bei **X = −65 beziehungsweise 55** angeschlossen. Index und Recycler liegen mit ihren Footprint-Mitten bei **Z = 130**; ihre Fronten bei **Z = 114** liegen innerhalb der **26 Studs** breiten Querachse. Fusion und Rebirth haben Footprint-Mitten bei **X = −124 beziehungsweise +124 / Z = 60** und kurze Anschlüsse an die hintere Querachse. `LayoutVersion = 7`, `FountainZ`, `FountainPlazaRadius`, `BranchPathWidth = 18` und `CrossPathWidth = 26` werden im Built-Place repliziert.

Alle Spieler-Footprints liegen vollständig innerhalb des Rechtecks. Ihre gemessenen Außengrenzen sind **X = −127,630167 bis 127,630167** und **Z = −105,299009 bis 2,744719**. Die höchste Terrassenecke liegt bei Radius **176,479461 < 180**. Die acht Formationen verwenden weiterhin lokale Ellipsen mit **26 × 10 Studs Radius**; bei `VisualScale = 2.75` beträgt die Reihenbreite einschließlich Podesten **56,51 Studs**. Der vordere Bereich um Brunnen und Spawn bleibt offen.

## Sechs Stationen

Alle Stationen sind statische Rojo-Modelle unter `Workspace/ColossusHatch-World`, bereits vor Play editierbar und mit `WorldPositioned = true` versehen. `TeamService` positioniert diese Modelle nicht erneut. Nur fehlende Modelle erhalten den vereinfachten prozeduralen Fallback aus `AssetFactory`.

| Station | Basisposition X / Z | Footprint-Mitte X / Z | Width × Depth | Zugang und Modell |
| --- | --- | --- | --- | --- |
| Marketplace | **−65 / 65** | **−65 / 71** | **52 × 42** | Prompt **16**; drei Stände, nur `MarketplaceCounter` ist funktional, beide `MarketplaceSideCounter_*` sind Dekor |
| Fusion | **−130 / 60** | **−124 / 60** | **34 × 42** | Prompt **8**; genau **3** Input-Pylone und Anker plus `FusionCauldron`, `FusionResult` und Konsole; Front bei **−108 / 60** zur Mitte |
| Recycle | **50 / 136** | **50 / 130** | **36 × 42** | Prompt **8**; Machine Body, Hopper, Förderband, drei Zahnräder, Sammelbehälter und grüner Core; Front bei **50 / 114** auf der Querstraße |
| Rebirth | **130 / 60** | **124 / 60** | **34 × 44** | Prompt **8**; Steinportal, Arch, Flügel, Cyan-/Violett-Core, Kristalle und Treppen; Front bei **108 / 60** zur Mitte |
| Pet Index | **−50 / 136** | **−50 / 130** | **32 × 42** | Prompt **8**; aufgeschlagenes Buch und Hologramm öffnen ausschließlich das bestehende Menü; Front bei **−50 / 114** auf der Querstraße |
| Leaderboard | **55 / 65** | **55 / 71** | **54 × 38** | passiv, kein Prompt; Steinplattform, Treppen, Geländer, drei Tafeln, Sign, Crown und dreiteiliges Podest |

Alle Service-Footprints verwenden `OffsetZ = −6` und enthalten Grundplatte, Treppen und Interaktionsfläche. Marketplace und Leaderboard behalten `RotationY = 180`. Pet Index und Recycler verwenden `RotationY = 0`, wodurch ihre Footprint-Mitten von **Z = 142 auf 130** wandern und die Konsolen zur Querstraße zeigen. Fusion verwendet `RotationY = −90` mit Footprint-Mitte **X = −124**, Rebirth `RotationY = 90` mit Mitte **X = 124**; ihre Fronten zeigen dadurch in positive beziehungsweise negative X-Richtung zur Mittelachse. Runtime-Fallbacks verwenden dieselben konfigurierten Rotationen über `movePrimaryPartToRotation`.

### Marketplace und Fusion

Der Marketplace behält seine bestehenden Menüs **TURRET / PET SLOTS** und den Server-Näheguard. Die beiden seitlichen Stände besitzen `Decorative = true` und keinen eigenen Prompt. Das Fusionslab behält **FUSION / EXTRACT TRAIT / APPLY TRAIT / RARITY**, die Rezeptkette **Base → Gold → Diamond → Rainbow**, Trait- und Rarity-Regeln sowie seine serverseitigen Prüfungen. Das Schild zeigt weiterhin **FUSION LAB**, die Rezeptkette und **TRAITS & RARITY**.

### Pet Index und Leaderboard

Das Index-Modell heißt aus Kompatibilität weiterhin `IndexWall`, ist aber ein **Buch ohne physische Pet-Galerie**. `IndexPetSocket_*`, `IndexPetAnchor_*` und `IndexWallProgress` sind entfernt. Das Menü zeigt ausschließlich die aktuelle Sammlung und den aktuellen Rebirth-Fortschritt; R1–R10-Archive und History-Tabs sind entfernt. Vorhandene Legacy-Rohdaten bleiben stored-only erhalten. Die Rebirth-Meilensteine in QUESTS und die bestehende Index-Näheprüfung für Claims bleiben unverändert.

Das Leaderboard behält **Top Boss Damage / Total Hatches / Highest Egg Tier**, maximal **8** einzeilige Einträge und `TextWrapped = false`. Die Basis misst **54 × 1 × 26 Studs**, der vollständige Interaktionsfootprint **54 × 38**. Jedes Panel misst **15 × 16 Studs**, sein Sign **14,2 × 15,2**. Die Bildbeschriftungen aus der Vorlage waren keine neuen Kategorien.

## Eindeutige PrimaryParts und Generierung

Jedes der sieben Modelle `StarterPlatform`, `Marketplace`, `FusionStation`, `RecycleStation`, `RebirthStation`, `IndexWall` und `Leaderboard` besitzt eine nachweislich aufgelöste `PrimaryPart`-Referenz. Die gleiche JSON-Datei wird **nicht zusätzlich** unter `ReplicatedStorage.AssetPacks.StationTemplates` eingebunden: Doppelte `Rojo_Id`-Werte hätten die Referenzen mehrdeutig gemacht. Optionale zukünftige Templates müssen eigene eindeutige IDs erhalten; die vorhandenen Runtime-Fallbacks bleiben davon unberührt.

```bash
python3 assets/blender/create_runtime_platform.py
python3 assets/blender/create_static_stations.py
python3 assets/blender/create_nature_decor.py
rojo build default.project.json -o /tmp/ColossusHatch.rbxlx
python3 scripts/validate_main_layout.py
python3 scripts/validate_main_layout.py --place /tmp/ColossusHatch.rbxlx
```

`BossPlatform.model.json` und `GalleryIslands.model.json` bleiben bei der Hauptinsel-Generierung byteidentisch. Ihre SHA-256-Hashes sind gegenüber dem vorherigen Commit unverändert. CI führt alle drei Generatoren aus, prüft `git diff --exit-code -- assets/runtime` und lässt den Main-Layout-Validator vor und nach dem Rojo-Build laufen.

## Gemessene Footprint-Abstände

Die folgenden Werte sind orientierte Kantenabstände aus `StationLayoutMath`, keine Mittelpunktsabstände. Die Specs verlangen durchgehend positive Clearance. Die Terrasse wird separat auf Containment und Clearance geprüft, weil Spieler absichtlich auf ihr liegen.

| Prüfung | Minimum / Maximum |
| --- | ---: |
| Maximaler Spieleradius | **160,188677** |
| Maximaler Service- und Spieleradius | **165,604952** |
| Maximaler Naturradius | **176,899315** ≤ RailClearance **177** |
| Maximaler Terrasseneckenradius | **176,479461** ≤ Main Platform **180** |
| Eigene Formation | **1,441719** |
| Verschiedene Spieler | **9,994415** |
| Service / Service | **12,000000** zwischen Fusion und Marketplace |
| Service / Spieler | **41,524774** zwischen Rebirth und `Player_7_Slot_6` |
| Service / Nature | **2,950000** zwischen Fusion und Bush_West |
| Spieler / Nature | **25,578957** |
| Nature / Nature | **2,328750** |
| Nature / World | **2,950000** |
| Service / Main Structure | **5,000000** zwischen Fusion und LeftStairs |
| Spieler / Main Structure | **11,673427** |
| Main Structure / Main Structure | **5,000000** |
| Service / Terrasse | **25,000000** zwischen Fusion und PlayerTerrace |
| Nature / Terrasse | **19,722954** |
| Main Structure / Gallery Bridge | **50,175335** |
| Terrasse / Gallery Bridge | **14,456369** |
| Gallery Bridge / Spieler | **21,655553** |
| Gallery Bridge / Service | **17,865989** zwischen Recycle und GalleryBridge_03 |
| Gallery Bridge / Nature | **2,311011** |

CenterStairs und StarterSpawn besitzen genau **5 Studs** Abstand. Der Eier-Sektor **220–320°** und die äußere Gallery-Geometrie bleiben unverändert.

## Verifikation und offene Studio-Abnahme

> **Historischer Messstand vor dem Live-QA-Fix-Paket:** Die globalen Gesamtwerte im folgenden Absatz bleiben unverändert als Verlauf erhalten. Aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md); themenspezifische Contract-Beschreibungen bleiben erhalten.

Damals verifiziert waren **336 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.040 Warnungen / 0 Parse Errors**, StyLua Exit `0`, **517 Requires ohne fehlende Referenz** und ein Rojo-Build mit **11.967.835 Bytes**. Alle **17 Source-Validatoren** und **16 place-fähigen Validatoren** waren grün; die drei Runtime-Generatoren erzeugten ihre **14 Runtime-Dateien** bei Wiederholung byteidentisch. `tests/StationLayoutMath.spec.lua` prüft Spielerorigins, rechteckige Terrasse, Service-Footprints, Frontachsen, Main Structures, Nature und Mehrspieler-Abstände; `tests/GalleryLayoutMath.spec.lua` prüft zusätzlich alle Brücken gegen das neue Layout. `scripts/validate_main_layout.py` prüft Source und Built-Place auf Modellmerkmale, Positionen und CFrame-Rotationen, rechteckige `Block`-Formen, eindeutige Rail-Pfosten, genau sieben Weg-Positionen und -Größen, entfernte `Path_Index`/`Path_Recycle`, den Brunnenplatz, Prompt-Anzahl, konfigurierte Fallback-Rotationen, fehlende physische Index-Galerie und PrimaryParts:

```text
MAIN_LAYOUT_OK terrace=266x134 rectangular=true pads=8 pad_diameter=56 rail_posts=43 unique_posts=true steps=18 paths=7 plaza=26 cross=26 stations=6 fusion_inputs=3 market_stands=3 functional_stands=1 index_book=true primary_parts=7 layout_version=7 rotations=verified built=true
```

Eine aus den generierten CFrames erzeugte Top-down-Skizze bestätigt den rechteckigen Hof, acht enthaltene Pads, die nach vorne zur Querstraße gedrehten Index-/Recycler-Konsolen, die zur Mitte ausgerichteten Fusion-/Rebirth-Konsolen und sieben Wegesegmente ohne die beiden unteren Diagonalen; sie ist kein Roblox-Rendering. Gezielte Studio-QA über MCP ist teilweise erfolgt, ersetzt aber nicht die vollständige Studio-Abnahme. Diese umfasst die optische Übereinstimmung mit den Bildvorlagen, die wahrgenommene Größe des Hofs, Lesbarkeit der Schilder, Begehbarkeit von Terrasse/Treppen/Brunnen und allen Stationen, Kamera, Kollisionen, Prompt-Reichweiten, Sichtachsen, Mehrspieler-Verhalten, Instance Count, Speicher und FPS. Statische Tests ersetzen diese visuelle und Performance-Abnahme nicht. Physische Geräte und echte Mehrspieler-Läufe bleiben offen.

# Hauptinsel und Stationen v1

## Verbindlicher Umfang

Dieser Stand setzt den unterbrochenen Hauptinsel- und Stationsumbau aus den Owner-Bildvorlagen als prozedurale Low-poly-Roblox-Geometrie um. Es werden keine Gemini-3D-Modelle, neuen Asset-IDs oder importierten Animationen vorgetäuscht. Die acht bereits freigegebenen äußeren Galerie-Inseln samt Brücken, die Boss-Plattform bei **Z = −330**, `Boss.VisualMultiplier = 20`, DataStore **v7**, Menüs, Prompts, Remotes, Server-Guards und Spielregeln bleiben unverändert.

## Hauptinsel und Spielerterrasse

`GameConfig.World.MainTerrace` und `GameConfig.Station` sind die autoritativen Werte. `assets/blender/create_runtime_platform.py` erzeugt daraus `StarterPlatform.model.json`; `StationLayoutMath.lua` verwendet dieselben Werte für Footprints und Tests.

| Element | Verbindlicher Wert |
| --- | --- |
| Main Platform | Radius **180**, `PlatformTop` als PrimaryPart |
| Terrasse | Zentrum **X = 0 / Z = −29**, Radius **151**, Oberkante **Y = 6** |
| Spielerreihen | **Z = −96 und −16**, jeweils vier Pads |
| Pad-Spalten | **X = −100 / −33,333333 / 33,333333 / 100** |
| Pad-Geometrie | `PlayerPad_01` bis `PlayerPad_08`, jeweils **0,12 × 64 × 64**, Beschriftung **P1–P8** |
| Treppen | Mitte, links und rechts; je **6 Steps**, insgesamt **18** |
| Mittlere Treppe | Breite **24**, Run **14** |
| Seitentreppen | Winkel **±15°**, Breite **16**, Run **20** |
| Brunnen | **X = 0 / Z = 150**, Radius **12**, Becken, Wasser, Sockel und **8 Jets** |
| Spawn | `StarterSpawn` bei **X = 0 / Y = 6,5 / Z = 20**, Size **6 × 1 × 6** |
| Wege und Rand | **6** Stationswege, steinerne Terrasse, Geländer und `MainEdgeStone` mit Galerien-/Eier-Achs-Aussparungen |

Die höchste Spieler-Footprint-Ecke liegt **148,584311 Studs** vom Terrassenzentrum entfernt und damit innerhalb des Radius **151**. Die acht Formationen verwenden weiterhin lokale Ellipsen mit **26 × 10 Studs Radius**; bei `VisualScale = 2.75` beträgt die Reihenbreite einschließlich Podesten **56,51 Studs**.

## Sechs Stationen

Alle Stationen sind statische Rojo-Modelle unter `Workspace/ColossusHatch-World`, bereits vor Play editierbar und mit `WorldPositioned = true` versehen. `TeamService` positioniert diese Modelle nicht erneut. Nur fehlende Modelle erhalten den vereinfachten prozeduralen Fallback aus `AssetFactory`.

| Station | Basisposition X / Z | Footprint-Mitte X / Z | Width × Depth | Zugang und Modell |
| --- | --- | --- | --- | --- |
| Marketplace | **−90 / 90** | **−90 / 96** | **52 × 42** | Prompt **16**; drei Stände, nur `MarketplaceCounter` ist funktional, beide `MarketplaceSideCounter_*` sind Dekor |
| Fusion | **−140 / 50** | **−140 / 56** | **34 × 42** | Prompt **8**; genau **3** Input-Pylone und Anker plus `FusionCauldron`, `FusionResult` und Konsole |
| Recycle | **50 / 136** | **50 / 142** | **36 × 42** | Prompt **8**; Machine Body, Hopper, Förderband, drei Zahnräder, Sammelbehälter und grüner Core |
| Rebirth | **140 / 50** | **140 / 56** | **34 × 44** | Prompt **8**; Steinportal, Arch, Flügel, Cyan-/Violett-Core, Kristalle und Treppen |
| Pet Index | **−50 / 136** | **−50 / 142** | **32 × 42** | Prompt **8**; aufgeschlagenes Buch und Hologramm öffnen ausschließlich das bestehende Menü |
| Leaderboard | **90 / 90** | **90 / 96** | **54 × 38** | passiv, kein Prompt; Steinplattform, Treppen, Geländer, drei Tafeln, Sign, Crown und dreiteiliges Podest |

Alle Service-Footprints verwenden `OffsetZ = −6` und `RotationY = 180`; dadurch liegt ihre vollständige Mitte jeweils **6 Studs** hinter der Basisposition. Die Footprints enthalten Grundplatte, Treppen und Interaktionsfläche, nicht nur die sichtbare Basis.

### Marketplace und Fusion

Der Marketplace behält seine bestehenden Menüs **TURRET / PET SLOTS** und den Server-Näheguard. Die beiden seitlichen Stände besitzen `Decorative = true` und keinen eigenen Prompt. Das Fusionslab behält **FUSION / EXTRACT TRAIT / APPLY TRAIT / RARITY**, die Rezeptkette **Base → Gold → Diamond → Rainbow**, Trait- und Rarity-Regeln sowie seine serverseitigen Prüfungen. Das Schild zeigt weiterhin **FUSION LAB**, die Rezeptkette und **TRAITS & RARITY**.

### Pet Index und Leaderboard

Das Index-Modell heißt aus Kompatibilität weiterhin `IndexWall`, ist aber ein **Buch ohne physische Pet-Galerie**. `IndexPetSocket_*`, `IndexPetAnchor_*` und `IndexWallProgress` sind entfernt. Sammlung, R1–R10-Archive und die Rebirth-Meilensteine in QUESTS bleiben unverändert; die bestehende Index-Näheprüfung für Claims bleibt ebenfalls bestehen.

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

`BossPlatform.model.json` und `GalleryIslands.model.json` bleiben bei der Hauptinsel-Generierung byteidentisch. CI führt alle drei Generatoren aus, prüft `git diff --exit-code -- assets/runtime` und lässt den Main-Layout-Validator vor und nach dem Rojo-Build laufen.

## Gemessene Footprint-Abstände

Die folgenden Werte sind orientierte Kantenabstände aus `StationLayoutMath`, keine Mittelpunktsabstände. Die Specs verlangen durchgehend positive Clearance.

| Prüfung | Minimum / Maximum |
| --- | ---: |
| Maximaler Spieleradius | **166,037832** |
| Maximaler Service- und Spieleradius | **176,615401** |
| Maximaler Naturradius | **176,899315** ≤ RailClearance **177** |
| Maximaler Terrassenradius der Spieler | **148,584311** ≤ **151** |
| Eigene Formation | **1,441719** |
| Verschiedene Spieler | **9,996321** |
| Service / Service | **4,000000** |
| Service / Spieler | **42,856182** |
| Service / Nature | **2,744199** |
| Spieler / Nature | **26,701471** |
| Nature / Nature | **2,328750** |
| Nature / World | **2,477074** |
| Service / Main Structure | **12,218737** |
| Spieler / Main Structure | **23,847578** |
| Main Structure / Gallery Bridge | **6,568681** |
| Gallery Bridge / Spieler | **24,581241** |
| Gallery Bridge / Service | **5,865989** |
| Gallery Bridge / Nature | **2,311011** |

Fountain und CenterStairs besitzen genau **2 Studs** Abstand. Der rechte Treppenfootprint liegt bei **X = 155,514058 / Z = 12,669866**. Der Eier-Sektor **220–320°** und die äußere Gallery-Geometrie bleiben unverändert.

## Verifikation und offene Studio-Abnahme

Aktuell verifiziert sind **314 Standalone-Tests**, **138 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.022 Warnungen / 0 Parse Errors**, StyLua Exit `0`, **506 Requires ohne fehlende Referenz** und ein Rojo-Build mit **11.910.610 Bytes**. Alle **16 Source-Validatoren** und **15 place-fähigen Validatoren** sind grün; die drei Runtime-Generatoren erzeugen ihre Dateien bei Wiederholung byteidentisch. `tests/StationLayoutMath.spec.lua` prüft Spielerorigins, Terrasse, Service-Footprints, Main Structures, Nature und Mehrspieler-Abstände; `tests/GalleryLayoutMath.spec.lua` prüft zusätzlich alle Brücken gegen das neue Layout. `scripts/validate_main_layout.py` prüft Source und Built-Place auf Modellmerkmale, Positionen, Prompt-Anzahl, fehlende physische Index-Galerie und PrimaryParts:

```text
MAIN_LAYOUT_OK terrace=151 pads=8 steps=18 stations=6 fusion_inputs=3 market_stands=3 functional_stands=1 index_book=true primary_parts=7 built=true
```

Roblox Studio und physische Geräte sind in der Linux-Sandbox nicht verfügbar. Offen bleiben die optische Übereinstimmung mit den Bildvorlagen, Lesbarkeit der Schilder, Begehbarkeit von Terrasse/Treppen/Brunnen und allen Stationen, Kamera, Kollisionen, Prompt-Reichweiten, Sichtachsen, Mehrspieler-Verhalten, Instance Count, Speicher und FPS. Die statischen Tests ersetzen diese Abnahme nicht.

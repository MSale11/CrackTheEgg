# Galerie-Satelliteninseln v1 – Graybox

## Verbindlicher Umfang

Die Owner-Vorlage zeigt acht kleine Inseln paarweise um die Main-Insel. Oben Richtung Ei bleibt eine große freie Achse; auch zwischen den beiden vorderen Inseln bleibt eine schmale Lücke. Dieser Schritt setzt **nur die acht Plattformen und ihre Brücken** um. Das Aussehen ist bewusst Graybox und noch nicht die finale Galerie-Gestaltung.

Nicht enthalten sind Galerien, Pet-Showcases, Besitz- oder Spielerzuordnung, Spawns, Prompts, neue Remotes oder DataStore-Felder. Die acht äußeren Inseln und Brücken wurden beim späteren Hauptinsel- und Stationsumbau unverändert übernommen; Boss, Ei und Spielregeln bleiben ebenfalls unverändert. Die neue Terrasse und die sechs Stationen sind in [`main_station_layout_v1.md`](main_station_layout_v1.md) dokumentiert.

## Anordnung

`GameConfig.World.GalleryIslands` ist die autoritative Config. `src/shared/GalleryLayoutMath.lua` berechnet daraus dieselben Positionen für Tests, während `assets/blender/create_runtime_platform.py` das Rojo-Modell erzeugt.

| Modell | Winkel | Zentrum X | Zentrum Z |
| --- | ---: | ---: | ---: |
| `GalleryIsland_01` | 0° | 270,000 | 0,000 |
| `GalleryIsland_02` | 40° | 206,832 | 173,553 |
| `GalleryIsland_03` | 80° | 46,885 | 265,898 |
| `GalleryIsland_04` | 100° | −46,885 | 265,898 |
| `GalleryIsland_05` | 140° | −206,832 | 173,553 |
| `GalleryIsland_06` | 180° | −270,000 | 0,000 |
| `GalleryIsland_07` | 210° | −233,827 | −135,000 |
| `GalleryIsland_08` | 330° | 233,827 | −135,000 |

Der Orbitradius beträgt **270 Studs**, der Plattformradius **45 Studs** und die Oberkante **Y = 0**. Damit liegt die äußere Inselkante bei Radius **315**. Der kleinste Abstand zwischen zwei Inseln beträgt **3,770016 Studs** zwischen den Winkeln 80° und 100°.

Die Eier-Achse liegt bei **270°**. Der Sektor zwischen **220° und 320°** bleibt vollständig frei; keine Inselplattform und keine Brücke ragt in diesen Sektor. Die beiden ei zugewandten Inselzentren liegen deshalb bei **210° und 330°**. Unter Einbeziehung der runden Plattformränder und aller Brückenecken misst der freie Sektor **100,811864°**. Der kleinste gemessene Abstand einer Satelliteninsel zur bestehenden Boss-Plattform beträgt **169,466747 Studs**.

## Plattformen und Brücken

Jedes `GalleryIsland_<nn>` enthält genau zwei Parts:

- `GalleryPlatform_<nn>`: kollidierende Cylinder-Plattform mit **2 × 90 × 90 Studs**, Mittelpunkt **Y = −1**, `PrimaryPart` des Modells.
- `GalleryBridge_<nn>`: kollidierender Block mit **6 × 1 × 61 Studs**, Mittelpunkt **Y = −0,5**, radial zum Inselwinkel ausgerichtet.

Die Brücke beginnt bei Radius **172** und damit **8 Studs innerhalb** der 180-Studs-Main-Insel. Sie endet bei Radius **233** und damit **8 Studs innerhalb** der Satelliteninsel. Ihr Mittelpunkt liegt bei Radius **202,5**. Durch die Überlappung auf beiden Seiten existiert keine Sprungkante oder Lücke beim Betreten.

Die aktuellen maximalen Radien betragen **160,188677 Studs** für Spieler, **165,604952 Studs** für Service/Spieler und **176,899315 Studs** für Nature. Insbesondere Nature ragt über den radialen Brückenbeginn bei **172 Studs** hinaus; außerdem können orientierte Rechtecke trotz kleinerem Mittelpunktsradius in eine Brücke ragen. Die Tests prüfen deshalb jeden orientierten Brücken-Footprint gegen alle Spieler-, Stations-, Main-Structure-, Terrassen- und Nature-Footprints. Der kleinste gemessene Abstand bleibt **2,311011 Studs** zwischen GalleryBridge_04 und Bush_North_West; Terrasse und GalleryBridge_08 haben **14,456369 Studs** Abstand.

Jedes Modell trägt `GalleryIndex`, `Angle`, `StaticWorld = true` und `ReservedForGallery = true`. Diese Attribute reservieren lediglich den späteren Verwendungszweck und weisen noch keinem Spieler eine Insel zu.

## Spätere Galerien und optionale Skalierung

Später kann jede Insel eine spielereigene Galerie mit jeweils einem Showcase pro Pet-Art erhalten. Zuordnung, Persistenz, Besitzprüfungen, Pet-Anker und Menü-Interaktion sind dafür eigene, noch nicht implementierte Aufgaben.

Die aktuelle Main-Insel bleibt bei **180 Studs Radius**. Falls ein späterer Full-Footprint-Stand mehr Platz benötigt, darf sie vergrößert werden. Dann müssen **Ei, Ei-Plattform und ihre Positionen einheitlich mit skaliert** und Kamera, Schussreichweiten, Projektile, Weakspot-/Armor-Raycasts, Sichtlinien und sämtliche Kollisionen erneut geprüft werden. Eine optische Skalierung ändert nicht automatisch HP, DPS oder Belohnungen.

## Umgesetzte angrenzende Designentscheidungen

Der spätere Hauptinsel- und Stationsumbau hat die Owner-Klarstellungen übernommen, ohne diese acht äußeren Inseln zu verändern:

- **Fusion:** genau drei Input-Pylone plus zentraler Ergebnis-Kessel.
- **Marketplace:** nur der mittlere Stand ist funktional; die seitlichen Stände sind Dekoration. Die Menü-Tabs bleiben unverändert.
- **Leaderboard:** Die bisherigen Kategorien und einzeiligen Einträge bleiben verbindlich; Treppen, Geländer und Podest sind im Full-Footprint enthalten.
- **Pet Index:** Das Buch dient nur als Zugang zum bestehenden Index-Menü; die physische Pet-Galerie und Weltfortschrittsanzeige sind entfernt.

Positionen, Modellmerkmale und Clearance-Werte stehen in [`main_station_layout_v1.md`](main_station_layout_v1.md).

## Prüfung

```bash
luau scripts/standalone-tests.lua
python3 assets/blender/create_runtime_platform.py
python3 scripts/validate_gallery_islands.py
python3 scripts/validate_main_layout.py
rojo build default.project.json -o /tmp/ColossusHatch.rbxlx
python3 scripts/validate_gallery_islands.py --place /tmp/ColossusHatch.rbxlx
python3 scripts/validate_main_layout.py --place /tmp/ColossusHatch.rbxlx
```

`tests/GalleryLayoutMath.spec.lua` prüft Winkel, Orbitpositionen, Brückenverbindungen, ungültige Eingaben, Inseln- und Boss-Abstände, die Plattformränder und Brückenecken am Eier-Sektor sowie Überschneidungen mit dem aktuellen Layout. `scripts/validate_gallery_islands.py` prüft die generierten Modelle und nach dem Build die tatsächliche Place-Hierarchie, Maße, Kollisionsflags, Rotationen, Attribute und `PrimaryPart`-Referenzen.

## Gesamtverifikation

> **Historischer Messstand vor dem Live-QA-Fix-Paket:** Die folgenden globalen Gesamtwerte bleiben unverändert als Verlauf erhalten. Aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md).

Damals lokal verifiziert: **336 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.040 erlaubte Warnungen / 0 Parse Errors**, StyLua Exit `0` und **517 Requires ohne fehlende Referenz** (`282` script-relative / `235` shared / `21` client-init). Remote-Wiring blieb **40 / 24 / 24 / 16 / 24**. Alle **17 Source-Validatoren** und **16 place-fähigen Repository-Validatoren** waren grün. Sämtliche Runtime-Dateien waren nach erneuter Generierung byteidentisch. Der Rojo-Build umfasste **11.967.835 Bytes**.

```text
GALLERY_ISLANDS_OK islands=8 bridges=8 orbit=270 platform_radius=45 bridge_length=61 egg_gap=100 clear_egg_gap=100.811864 min_island_gap=3.770016 min_boss_clearance=169.466747 built=true
MAIN_LAYOUT_OK terrace=266x134 rectangular=true pads=8 pad_diameter=56 rail_posts=43 unique_posts=true steps=18 paths=7 plaza=26 cross=26 stations=6 fusion_inputs=3 market_stands=3 functional_stands=1 index_book=true primary_parts=7 layout_version=7 rotations=verified built=true
```

Gezielte Studio-QA über MCP ist teilweise erfolgt; statische Tests und Rojo ersetzen die vollständige Begehung nicht. Diese umfasst alle acht Brücken in beide Richtungen, Kanten und Kamera, die sichtbare freie Eier-Achse sowie Kollisionen, Fallsicherheit und FPS mit mehreren Spielern. Die vollständige Studio-Abnahme, physische Geräte und echte Mehrspieler-Läufe bleiben offen.

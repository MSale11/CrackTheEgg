# Galerie-Satelliteninseln v1 – Graybox

## Verbindlicher Umfang

Die Owner-Vorlage zeigt acht kleine Inseln paarweise um die Main-Insel. Oben Richtung Ei bleibt eine große freie Achse; auch zwischen den beiden vorderen Inseln bleibt eine schmale Lücke. Dieser Schritt setzt **nur die acht Plattformen und ihre Brücken** um. Das Aussehen ist bewusst Graybox und noch nicht die finale Galerie-Gestaltung.

Nicht enthalten sind Galerien, Pet-Showcases, Besitz- oder Spielerzuordnung, Spawns, Prompts, neue Remotes, DataStore-Felder und Änderungen an Turrets, Stationen, Boss oder Ei. Die aktuellen Spielregeln und die bestehende Main-Bebauung bleiben unverändert.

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

Der bisherige maximale Radius von Spielern, Stationen und Nature beträgt **167,768994 Studs**. Der Brückenbeginn bei **172 Studs** liegt darüber; die Tests prüfen zusätzlich jeden orientierten Brücken-Footprint gegen alle bisherigen Spieler-, Stations- und Nature-Footprints.

Jedes Modell trägt `GalleryIndex`, `Angle`, `StaticWorld = true` und `ReservedForGallery = true`. Diese Attribute reservieren lediglich den späteren Verwendungszweck und weisen noch keinem Spieler eine Insel zu.

## Spätere Galerien und optionale Skalierung

Später kann jede Insel eine spielereigene Galerie mit jeweils einem Showcase pro Pet-Art erhalten. Zuordnung, Persistenz, Besitzprüfungen, Pet-Anker und Menü-Interaktion sind dafür eigene, noch nicht implementierte Aufgaben.

Die aktuelle Main-Insel bleibt bei **180 Studs Radius**. Falls ein späterer Full-Footprint-Stand mehr Platz benötigt, darf sie vergrößert werden. Dann müssen **Ei, Ei-Plattform und ihre Positionen einheitlich mit skaliert** und Kamera, Schussreichweiten, Projektile, Weakspot-/Armor-Raycasts, Sichtlinien und sämtliche Kollisionen erneut geprüft werden. Eine optische Skalierung ändert nicht automatisch HP, DPS oder Belohnungen.

## Angrenzende Designentscheidungen

Für den späteren Stationsumbau gelten die Owner-Klarstellungen aus demselben Designdurchgang:

- **Fusion:** drei Input-Pylone plus zentraler Ergebnis-Kessel, nicht vier funktionale Inputs.
- **Marketplace:** nur der mittlere Stand erhält eine Funktion; die seitlichen Stände bleiben Dekoration. Die vorhandenen Menü-Tabs bleiben unverändert.
- **Leaderboard:** Die bisherigen Kategorien und einzeiligen Einträge bleiben verbindlich; Treppen, Geländer und Podest müssen in den Full-Footprint eingerechnet werden.
- **Pet Index:** Das Buch dient nur als Zugang zum bestehenden Index-Menü. Eine physische Pet-Galerie am Buch ist nicht erforderlich; die heutigen Menü-Inhalte bleiben unverändert.

## Prüfung

```bash
luau scripts/standalone-tests.lua
python3 assets/blender/create_runtime_platform.py
python3 scripts/validate_gallery_islands.py
rojo build default.project.json -o /tmp/ColossusHatch.rbxlx
python3 scripts/validate_gallery_islands.py --place /tmp/ColossusHatch.rbxlx
```

`tests/GalleryLayoutMath.spec.lua` prüft Winkel, Orbitpositionen, Brückenverbindungen, ungültige Eingaben, Inseln- und Boss-Abstände, die Plattformränder und Brückenecken am Eier-Sektor sowie Überschneidungen mit dem aktuellen Layout. `scripts/validate_gallery_islands.py` prüft die generierten Modelle und nach dem Build die tatsächliche Place-Hierarchie, Maße, Kollisionsflags, Rotationen, Attribute und `PrimaryPart`-Referenzen.

## Gesamtverifikation

Aktuell lokal verifiziert: **313 Standalone-Tests**, **138 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.040 erlaubte Warnungen / 0 Parse Errors**, StyLua Exit `0` und **506 Requires ohne fehlende Referenz** (`274` script-relative / `232` shared / `20` client-init). Remote-Wiring bleibt **40 / 24 / 24 / 16 / 24**. Alle **15 Source-Validatoren** und **14 place-fähigen Repository-Validatoren** sind grün. Sämtliche Runtime-Dateien sind nach erneuter Generierung byteidentisch. Der Rojo-Build umfasst **11.394.775 Bytes**.

```text
GALLERY_ISLANDS_OK islands=8 bridges=8 orbit=270 platform_radius=45 bridge_length=61 egg_gap=100 clear_egg_gap=100.811864 min_island_gap=3.770016 min_boss_clearance=169.466747 built=true
```

Offen bleibt die echte Studio-Abnahme: alle acht Brücken in beide Richtungen begehen, Kanten und Kamera prüfen, die freie Eier-Achse sichtbar kontrollieren und mit mehreren Spielern auf Kollisionen, Fallsicherheit und FPS achten. Linux-Tests und Rojo ersetzen diese Begehung nicht.

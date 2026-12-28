# UI-Shell v1

## Owner-freigegebener Umfang

Diese Änderung ist eine **UI-Shell auf einem unabhängigen Branch von `origin/main`**. Sie arrangiert das HUD nach den fünf neuen Referenzbildern und verwendet vorhandene Spieldaten. Quests, Items, Werkzeuge und eine neue Quest-Währung werden **nicht** als funktionierende Spielsysteme eingeführt. Eier, Pets, Lootpols, Traits, Rarity, Rebirth-Werte und Monetarisierung werden nicht neu balanciert.

## Layout

| Bereich | Umsetzung |
| --- | --- |
| Oben mittig | Bestehende Boss-Healthbar mit Ei-Name, Tier, Schicht, Schicht-HP und Gesamt-HP bleibt erhalten. |
| Oben rechts | Bestehende Coins-Anzeige; direkt darunter eine deaktivierte Anzeige **QUEST-WÄHRUNG · BALD** mit `—`. |
| Links | Vier rechteckige Buttons untereinander: **Backpack**, **Collection**, **Quests · bald**, **Shop**. Jeder besitzt ein eigenes prozedurales Text-Icon, einen Farbverlauf und eine dunkle Kontur. |
| Unten mittig | **ToolToolbar** mit Auto-Status und fünf deaktivierten Slots `1` bis `5`, jeweils mit `BALD`. |
| Unten rechts | **Options** öffnet das vorhandene Einstellungsfenster. Der Button liegt oberhalb der Toolbar, damit er sich auch auf schmalen Viewports nicht mit ihr überdeckt. |
| Kompakt/Sitz | Navigation, Toolbar und Options werden ausgeblendet. Im kompakten Modus erscheint `CompactNavigation`; Coins, Quest-Platzhalter, Boss-HP und Turret-HUD bleiben sichtbar. |

`HudShellClient` skaliert die linke Navigation bei Viewport-Höhen unter 700 beziehungsweise 500 Pixeln und reagiert auf `ViewportSize`-Änderungen. Toasts liegen oberhalb von Options und Toolbar.

## Daten und Tabs

| Element | Datenstand und Verhalten |
| --- | --- |
| Backpack → Pets | Verwendet weiterhin `RequestInventory`/`InventoryChanged` sowie die vorhandenen Equip-, Unequip-, Unlock- und Auto-Equip-Remotes. |
| Backpack → Eggs | Zeigt acht serverseitig aus `DataManager` abgeleitete Ei-Zeilen in Tier-Reihenfolge: `eggId`, `displayName`, `tier`, `count`, `submitted`. Negative oder ungültige Anzeige-Werte werden auf `0` normalisiert. Der Tab verändert den eingereichten Egg nicht. |
| Backpack → Items | Sichtbar, aber `Active = false`, `Selectable = false`, `AutoButtonColor = false`; kein Item-Remote und keine erfundenen Gegenstände. |
| Collection → Pets | Zeigt die vorhandene persistente Pet-Sammlung, den aktuellen Rebirth-Fortschritt und die vorhandenen Meilensteine über `RequestPetIndex`. Die Ansicht kann über die Navigation geöffnet werden; Claims bleiben serverseitig an die IndexWall-Nähe gebunden. |
| Collection → R1–R10 | Tab R1 wird ab einem Rebirth freigeschaltet, R2 ab zwei usw. bis R10 ab zehn. Freigeschaltete Tabs zeigen ausdrücklich einen leeren historischen Platzhalter. Das aktuelle Save enthält keine Snapshots früherer Sammlungsrunden; es werden keine Funde erfunden. |
| Quests → Daily/Weekly/Normal | Drei sichtbare, deaktivierte Tabs in einem eigenen modalen Fenster. Kein Quest-Fortschritt, keine Belohnung, kein Remote und keine Speicherung. |
| Tool-Slots 1–5 | Fünf sichtbare, deaktivierte Platzhalter ohne `Activated`-Handler. Die bisherigen Hotkeys **1 Inventar, 2 Markt, 3 Fusion, 4 Rebirth, 5 Index** bleiben bis zu einem echten Werkzeug-System unverändert und werden in den Einstellungen ausdrücklich von den Tool-Platzhaltern abgegrenzt. |
| Shop | Öffnet weiterhin über `MarketplaceClient.toggleNearby` das vorhandene Fenster mit Turret-, Pet-Sockel- und Offers-Tabs. Außerhalb der Nähe erscheint der bestehende Weg-Hinweis. Diese UI-Änderung öffnet keine Käufe weltweit. |
| Options | Verwendet das vorhandene Fenster für Animationen, Tooltips, kompaktes HUD, Kamera-/Steuerungshinweise und Credits. |

Die neue Quest-Währungsanzeige ist bewusst **nicht** mit den vorhandenen `shards` oder `gems` verbunden. Deren bestehende Quellen bleiben unverändert.

## Stil und Assets

`UIStyleClient` und `HudShellClient` verwenden eine eigene Palette mit kräftigen Blau-, Pink-, Orange-, Gold- und Cyan-Verläufen, dunklen Konturen, abgerundeten Karten und konturierter Schrift. Alle Icons sind prozedurale Textzeichen. Es werden keine Originaldateien, Decals, Icons, Skripte oder Runtime-Asset-IDs aus den Referenz-Packs geladen oder kopiert. Details stehen in `docs/THIRD_PARTY_NOTICES.md`.

## Eingabe und Modul-Isolierung

- `Quests` wird über den vorhandenen `MenuInputClient` wie die anderen modalen Fenster geöffnet und geschlossen.
- `GameHudClient` requirt das optionale `PetIndexClient` nicht mehr direkt. `init.client.lua` registriert den Collection-Callback erst nach erfolgreicher `InitGuard`-Initialisierung; ein optionaler Fehler blockiert den Core-HUD nicht.
- Die vorhandenen Hotkeys, D-pad-Weltaktionen, Kamera-/Maus-Snapshots, Turret-Sperren und Gamepad-Fokuslogik bleiben bestehen.
- Deaktivierte Platzhalter besitzen keine Serveraufrufe. Die einzige Server-Erweiterung ist das read-only `eggs`-Feld im vorhandenen Inventory-Snapshot; das DataStore-Schema bleibt unverändert.

## Bewusst offen

1. Visuelle Abnahme aller Fenster, Tabs, Icons, Kontraste und Viewport-Größen in Roblox Studio auf Desktop, Mobile und Gamepad.
2. Owner-Entscheidung und Save-Migration für echte historische Rebirth-Sammlungs-Snapshots.
3. Eigene System-Sprints für Quests, Quest-Währung, Items und Werkzeuge einschließlich Hotkey-Konfliktlösung und Server-Autorität.
4. Separate QA der bestehenden Diskrepanz zwischen Dokumentation und `CannonService.upgrade`: Die aktuelle Main-Basis prüft bei Turret-Upgrades keine Marktplatz-Distanz. Diese UI-Shell ändert dieses Verhalten nicht und öffnet den Shop daher weiterhin nur über den bisherigen Nähe-Pfad.
5. Echte DataStore-, Mehrspieler-, Performance- und Store-Tests sind durch die Linux-Sandbox nicht abgedeckt.

## Verifikation

Der aktuelle Stand umfasst **163 bestandene Standalone-Tests**, **91 fehlerfrei kompilierte Luau-Dateien**, Analyzer Exit `0` für die neuen reinen Module/Specs, **320 auflösbare Requires ohne fehlende Referenz** und einen erfolgreichen Rojo-Build mit **1.062.697 Bytes**. Stationslayout, statische Welt, IndexWall-Schrift und der neue UI-Shell-Static-Check bestehen ebenfalls. Reine Logik ist durch `tests/InterfaceShellMath.spec.lua` und `tests/InventoryMath.spec.lua` abgesichert; diese Prüfungen ersetzen keine Studio-Abnahme. Details stehen in `tasks/ui-shell.md`.

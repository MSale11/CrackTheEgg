# UI-Shell v1

## Owner-freigegebener Umfang

Diese Änderung ist eine **UI-Shell auf einem unabhängigen Branch von `origin/main`**. Sie arrangiert das HUD nach den fünf neuen Referenzbildern und verwendet vorhandene Spieldaten. Quests, Items und eine neue Quest-Währung werden **nicht** als funktionierende Spielsysteme eingeführt. Die zuvor angefragte ToolToolbar und die Inventar-Bindung auf Taste 1 wurden nach Owner-Feedback wieder entfernt. Eier, Pets, Lootpols, Traits, Rarity, Rebirth-Werte und Monetarisierung werden nicht neu balanciert.

## Layout

| Bereich | Umsetzung |
| --- | --- |
| Oben mittig | Bestehende Boss-Healthbar mit Ei-Name, Tier, Schicht, Schicht-HP und Gesamt-HP bleibt erhalten. |
| Oben rechts | Bestehende Coins-Anzeige mit echtem Coins-Icon; direkt darunter eine deaktivierte Anzeige **QUEST-WÄHRUNG · BALD** mit `—` und Gems-Icon. |
| Links | Vier rechteckige Buttons untereinander: **Backpack**, **Collection**, **Quests · bald**, **Shop**. Sie verwenden die echten Pack-Icons **Inventory**, **Leaderboard**, **Quests** und **Shop**, jeweils mit Farbverlauf und dunkler Kontur. |
| Unten mittig | Nur eine schmale Auto-Status-Textzeile ohne Panel, Werkzeug-Slots oder Input-Handler. |
| Unten rechts | **Options** mit Settings-Icon öffnet das vorhandene Einstellungsfenster und ist vertikal von Auto-Status und Toasts getrennt. |
| Kompakt/Sitz | Navigation, Auto-Status und Options werden ausgeblendet. Im kompakten Modus erscheint `CompactNavigation`; Coins, Quest-Platzhalter, Boss-HP und Turret-HUD bleiben sichtbar. |

`HudShellClient` skaliert die linke Navigation bei Viewport-Höhen unter 700 beziehungsweise 500 Pixeln und reagiert auf `ViewportSize`-Änderungen. Toasts liegen oberhalb von Auto-Status und Options.

## Daten und Tabs

| Element | Datenstand und Verhalten |
| --- | --- |
| Backpack → Pets | Verwendet weiterhin `RequestInventory`/`InventoryChanged` sowie die vorhandenen Equip-, Unequip-, Unlock- und Auto-Equip-Remotes. |
| Backpack → Eggs | Zeigt acht serverseitig aus `DataManager` abgeleitete Ei-Zeilen in Tier-Reihenfolge: `eggId`, `displayName`, `tier`, `count`, `submitted`. Negative oder ungültige Anzeige-Werte werden auf `0` normalisiert. Der Tab verändert den eingereichten Egg nicht. |
| Backpack → Items | Sichtbar, aber `Active = false`, `Selectable = false`, `AutoButtonColor = false`; kein Item-Remote und keine erfundenen Gegenstände. |
| Collection → Pets | Zeigt die vorhandene persistente Pet-Sammlung, den aktuellen Rebirth-Fortschritt und die vorhandenen Meilensteine über `RequestPetIndex`. Die Ansicht kann über die Navigation geöffnet werden; Claims bleiben serverseitig an die IndexWall-Nähe gebunden. |
| Collection → R1–R10 | Tab R1 wird ab einem Rebirth freigeschaltet, R2 ab zwei usw. bis R10 ab zehn. Freigeschaltete Tabs zeigen ausdrücklich einen leeren historischen Platzhalter. Das aktuelle Save enthält keine Snapshots früherer Sammlungsrunden; es werden keine Funde erfunden. |
| Quests → Daily/Weekly/Normal | Drei sichtbare, deaktivierte Tabs in einem eigenen modalen Fenster. Kein Quest-Fortschritt, keine Belohnung, kein Remote und keine Speicherung. |
| Taste 1 | **Frei** und ohne Inventar-Bindung. Backpack öffnet über **I**, Gamepad **Y**, den linken Button oder einen Pet-Sockel. Die Hotkeys **2 Markt, 3 Fusion, 4 Rebirth, 5 Index** bleiben unverändert. Eine ToolToolbar existiert nicht. |
| Shop | Öffnet weiterhin über `MarketplaceClient.toggleNearby` das vorhandene Fenster mit Turret-, Pet-Sockel- und Offers-Tabs. Außerhalb der Nähe erscheint der bestehende Weg-Hinweis. Diese UI-Änderung öffnet keine Käufe weltweit. |
| Options | Verwendet das vorhandene Fenster für Animationen, Tooltips, kompaktes HUD, Kamera-/Steuerungshinweise und Credits. |

Die neue Quest-Währungsanzeige ist bewusst **nicht** mit den vorhandenen `shards` oder `gems` verbunden. Deren bestehende Quellen bleiben unverändert.

## Stil und Assets

`UIStyleClient` und `HudShellClient` verwenden eine eigene Palette mit kräftigen Blau-, Pink-, Orange-, Gold- und Cyan-Verläufen, dunklen Konturen, abgerundeten Karten und konturierter Schrift. `UIAssetConfig` enthält acht Image-IDs, die direkt aus `Templates/ImageLabels` und `AssetIds` der owner-bereitgestellten `uiIcons.rbxm` verifiziert wurden:

| Verwendung | Pack-Template | Image-ID |
| --- | --- | --- |
| Backpack | Inventory | `rbxassetid://95338657327605` |
| Collection | Leaderboard | `rbxassetid://122400187905753` |
| Quests | Quests | `rbxassetid://77359789350483` |
| Shop | Shop | `rbxassetid://132000942692847` |
| Options | Settings | `rbxassetid://109558273647021` |
| Coins | Coins | `rbxassetid://132123388448433` |
| Quest-Währungsplatzhalter | Gems | `rbxassetid://108846984313264` |
| Schließen-Buttons | Close | `rbxassetid://93352627659643` |

`UIAssetClient` erzeugt nicht interaktive `ImageLabel` mit `ScaleType.Fit`; die bisherigen Buchstaben bleiben nur als Fallback bei fehlender Config erhalten. `UIStyleClient` wendet das Close-Icon zentral auf vorhandene Schließen-Buttons an. Die DemoGallery, ImageButtons und Skripte des Packs werden nicht geladen. Aus dem kostenpflichtigen Simulator-GUI-Pack werden weiterhin keine Dateien oder Runtime-IDs verwendet. Details und Rechte stehen in `docs/THIRD_PARTY_NOTICES.md`.

## Eingabe und Modul-Isolierung

- `Quests` wird über den vorhandenen `MenuInputClient` wie die anderen modalen Fenster geöffnet und geschlossen.
- `GameHudClient` requirt das optionale `PetIndexClient` nicht mehr direkt. `init.client.lua` registriert den Collection-Callback erst nach erfolgreicher `InitGuard`-Initialisierung; ein optionaler Fehler blockiert den Core-HUD nicht.
- Taste 1 ist frei; die Hotkeys 2–5, D-pad-Weltaktionen, Kamera-/Maus-Snapshots, Turret-Sperren und Gamepad-Fokuslogik bleiben bestehen.
- Deaktivierte Platzhalter besitzen keine Serveraufrufe. Die einzige Server-Erweiterung ist das read-only `eggs`-Feld im vorhandenen Inventory-Snapshot; das DataStore-Schema bleibt unverändert.

## Bewusst offen

1. Visuelle Abnahme aller Fenster, Tabs, Icons, Kontraste und Viewport-Größen in Roblox Studio auf Desktop, Mobile und Gamepad.
2. Owner-Entscheidung und Save-Migration für echte historische Rebirth-Sammlungs-Snapshots.
3. Eigene System-Sprints für Quests, Quest-Währung und Items einschließlich Server-Autorität.
4. Separate QA der bestehenden Diskrepanz zwischen Dokumentation und `CannonService.upgrade`: Die aktuelle Main-Basis prüft bei Turret-Upgrades keine Marktplatz-Distanz. Diese UI-Shell ändert dieses Verhalten nicht und öffnet den Shop daher weiterhin nur über den bisherigen Nähe-Pfad.
5. Echte DataStore-, Mehrspieler-, Performance- und Store-Tests sind durch die Linux-Sandbox nicht abgedeckt.
6. Visuelle Studio-Abnahme aller acht Spielerplattformen, Brücken, lokal zentrierten 5/5-Formationen sowie des 2×-Marketplace, 2×-Turrets und der 2×-HatchConsole.
7. Studio-Test, dass geänderte `PlatformTop`-Positionen und `ForwardX`/`ForwardZ`-Attribute von Formation, Turret, Pets, Spawn und Dismount übernommen werden.
8. Prompt-, Sitz-/Absteig-, Kamera-, Kollisions- und Ei-Sichtlinienprüfung an allen acht Plattformen auf Desktop, Mobile und Gamepad; Plattformen und Brücken dürfen keine Schüsse blockieren.
9. Leave/Rejoin und Fallback-Test: Frei werdende `platformIndex`-Werte dürfen nicht doppelt belegt werden; nach Entfernen einer Plattform in einer lokalen Kopie müssen Attribut-/Marker-Fallback und Formation weiterhin funktionieren.

## Verifikation

Der aktuelle Stand umfasst **175 bestandene Standalone-Tests**, **96 fehlerfrei kompilierte Luau-Dateien**, Analyzer Exit `0` für die sieben geprüften reinen Module/Specs, **335 auflösbare Requires ohne fehlende Referenz** (187 relativ, 148 Shared, 14 Client-Init) und einen erfolgreichen Rojo-Build mit **2.688.737 Bytes**. Neun `StationLayoutMath`-Tests sichern die lokalen 5/5-Formationen, Plattform-/Brückenmaße und Abstände. Der Asset-Validator bestätigt acht gebaute Spielerplattformen, acht Brücken, acht `PlatformForward`-Marker, gültige PrimaryParts sowie übereinstimmende Positionen, Sizes, Rotationen und serialisierte `ForwardX`/`ForwardZ`-Attribute. Marketplace ist mit 20 × 1 × 14 Studs Basis und 16 Studs Prompt nachweisbar 2× skaliert; Client-Aim und Server-LOS schließen `PlayerPlatforms` aus. Die bisherigen UI-, IndexWall- und Nature-Prüfungen bestehen weiterhin: 20 Pack-Icons mit acht direkten Template-Zuordnungen, 25 Nature-Modelle, 19 Templates, 43 BaseParts, **323 auflösbare SharedString-Referenzen, 0 fehlende Definitionen, 0 `NetAssetRef` und alle 62 Union-`Content`-URIs**. Reine Logik ist durch `tests/InterfaceShellMath.spec.lua`, `tests/InventoryMath.spec.lua`, `tests/FusionMath.spec.lua`, `tests/FormationMath.spec.lua`, `tests/StationLayoutMath.spec.lua` und `tests/UIAssetConfig.spec.lua` abgesichert; diese Prüfungen ersetzen keine Studio-Abnahme. Details stehen in `tasks/ui-shell.md` und `docs/nature_decor_v1.md`.

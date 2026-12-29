# UI-Shell v1

## Owner-freigegebener Umfang

Die UI-Shell arrangiert das HUD nach den Referenzbildern und verwendet vorhandene Spieldaten. Nach dem Owner-Feedback heißen die sichtbaren Buttons **BAG**, **INDEX**, **QUESTS** und **SHOP**, die Navigation ist schmaler und die ehemaligen Quest-Platzhalter sind durch ein echtes System ersetzt. **Items** zeigt jetzt echte Trait-Items, Gems und Rarity-Shards; historische Rebirth-Sammlungs-Snapshots bleiben ausdrücklich deaktivierte Platzhalter. Die ToolToolbar und die Inventar-Bindung auf Taste 1 bleiben entfernt.

## Layout

| Bereich | Umsetzung |
| --- | --- |
| Oben mittig | Bestehende Boss-Healthbar mit Ei-Name, Tier, Schicht, Schicht-HP und Gesamt-HP bleibt erhalten. |
| Oben rechts | Bestehende Coins-Anzeige mit echtem Coins-Icon; direkt darunter **GEMS** mit Gems-Icon und echtem Serverwert. |
| Links | Vier rechteckige Buttons: **BAG**, **INDEX**, **QUESTS**, **SHOP** mit den Pack-Icons **Inventory**, **Leaderboard**, **Quests** und **Shop**. Maximalbreite **140 statt 156 Pixel**, Außenabstand 16, Button-Inset 2, Buttonhöhe 48, Abstand 8, Icon 34 und zentrierter Text 9–13 Pixel. |
| Unten mittig | Nur eine schmale Auto-Status-Textzeile ohne Panel, Werkzeug-Slots oder Input-Handler. |
| Unten rechts | **Options** mit Settings-Icon öffnet das vorhandene Einstellungsfenster. Links davon liegt der ausdrücklich temporäre **+1000 COINS**-Testbutton mit 124 × 40 Pixeln und 12 Pixel Abstand. |
| Kompakt/Sitz | Navigation, Auto-Status und Options werden ausgeblendet. Im kompakten Modus erscheint `CompactNavigation`; Coins, Gems, Boss-HP und Turret-HUD bleiben sichtbar. |

`HudShellClient` begrenzt die Breite über `InterfaceShellMath.getNavigationWidth` auf Viewportbreite minus zwei Außenabstände, skaliert bei Höhen unter 700 beziehungsweise 500 Pixeln und reagiert auf `ViewportSize`-Änderungen. Zentrierte Labels mit `TextScaled` und 2 Pixel Button-Inset verhindern abgeschnittene rechte Ränder. Toasts liegen oberhalb von Auto-Status und Options.

## Daten und Tabs

| Element | Datenstand und Verhalten |
| --- | --- |
| Bag → Pets | Verwendet `RequestInventory`/`InventoryChanged` sowie die vorhandenen Equip-, Unequip-, Unlock- und Auto-Equip-Remotes. |
| Bag → Eggs | Zeigt acht serverseitig aus `DataManager` abgeleitete Ei-Zeilen in Tier-Reihenfolge: `eggId`, `displayName`, `tier`, `count`, `submitted`. Der Tab verändert den eingereichten Egg nicht. |
| Bag → Items | Aktiv; echte Trait-Item-Stapel, Gems und sechs Rarity-Shard-Bestände aus `RequestInventory`. |
| Index → Pets | Zeigt die vorhandene persistente Pet-Sammlung, den aktuellen Rebirth-Fortschritt und die vorhandenen Meilensteine über `RequestPetIndex`. Claims bleiben serverseitig an die IndexWall-Nähe gebunden. |
| Index → R1–R10 | Tabs schalten nach der jeweiligen Rebirth-Zahl frei. Freigeschaltete historische Tabs bleiben gekennzeichnete Platzhalter, weil keine früheren Sammlungs-Snapshots vorhanden sind. |
| Quests → Daily/Weekly/Normal | Je drei echte Quests mit serverseitigem Fortschritt, Fortschrittsbalken, Belohnungstexten und Claim-Buttons. Daily resetet täglich um 00:00 UTC, Weekly montags um 00:00 UTC; Normal bleibt persistent. Details stehen in `docs/quests_v1.md`. |
| Taste 1 | **Frei** und ohne Inventar-Bindung. Bag öffnet über **I**, Gamepad **Y**, den linken Button oder einen Pet-Sockel. Die Hotkeys **2 Markt, 3 Fusion, 4 Rebirth, 5 Index** bleiben unverändert. |
| Marktplatz | **E** oder **2** öffnet in Stationsnähe ausschließlich **TURRET** und **PET-SOCKEL** über `MarketplaceClient.toggleNearby`. |
| Shop | Öffnet über `MarketplaceClient.toggleShop` ortsunabhängig **ROBUX & PASSES** mit Server-Katalog, Ownership-Refresh und Store-Prompts. Der Offers-Tab existiert nicht mehr im Marktplatz. |
| Options | Verwendet das vorhandene Fenster für Animationen, Tooltips, kompaktes HUD, Kamera-/Steuerungshinweise und Credits. |

Die Gems-Anzeige verwendet den vorhandenen persistenten `gems`-Wert aus `RequestState`, `InventoryChanged` und Quest-Snapshots. Quests können Coins, Shards und Gems belohnen; es wurde keine zusätzliche Währung erfunden.

## Stil und Assets

`UIStyleClient`, `HudShellClient` und `QuestClient` verwenden eine eigene Palette mit kräftigen Blau-, Pink-, Orange-, Gold- und Cyan-Verläufen, dunklen Konturen, abgerundeten Karten und konturierter Schrift. `UIAssetConfig` enthält acht Image-IDs, die direkt aus `Templates/ImageLabels` und `AssetIds` der owner-bereitgestellten `uiIcons.rbxm` verifiziert wurden:

| Verwendung | Pack-Template | Image-ID |
| --- | --- | --- |
| Bag | Inventory | `rbxassetid://95338657327605` |
| Index | Leaderboard | `rbxassetid://122400187905753` |
| Quests | Quests | `rbxassetid://77359789350483` |
| Shop | Shop | `rbxassetid://132000942692847` |
| Options | Settings | `rbxassetid://109558273647021` |
| Coins | Coins | `rbxassetid://132123388448433` |
| Gems | Gems | `rbxassetid://108846984313264` |
| Schließen-Buttons | Close | `rbxassetid://93352627659643` |

`UIAssetClient` erzeugt nicht interaktive `ImageLabel` mit `ScaleType.Fit`; die bisherigen Buchstaben bleiben nur als Fallback bei fehlender Config erhalten. Die DemoGallery, ImageButtons und Skripte des Packs werden nicht geladen. Aus dem kostenpflichtigen Simulator-GUI-Pack werden weiterhin keine Dateien oder Runtime-IDs verwendet. Details und Rechte stehen in `docs/THIRD_PARTY_NOTICES.md`.

## Eingabe und Modul-Isolierung

- `QuestClient` registriert `Quests` genau einmal über `MenuInputClient`; `HudShellClient` öffnet nur noch über diese Modulgrenze das Fenster.
- `GameHudClient` requirt das optionale `PetIndexClient` nicht direkt. `init.client.lua` registriert den Index-Callback erst nach erfolgreicher `InitGuard`-Initialisierung.
- Taste 1 ist frei; Hotkeys 2–5, D-pad-Weltaktionen, Kamera-/Maus-Snapshots, Turret-Sperren und Gamepad-Fokuslogik bleiben bestehen.
- Echte Trait-Items und Rarity-Shards verwenden die validierten Pet-Item-/Recycling-Remotes und das DataStore-Schema v5. Historische Index-Tabs besitzen weiterhin keine Serveraufrufe. Echte Quests verwenden ihre eigenen validierten Remotes.

## Temporärer Creator-Testbutton

Rechts unten ergänzte `TempCoinClient` auf Owner-Wunsch einen kleinen **+1000 COINS**-Button. Er liegt mit `AnchorPoint = (1,1)` und `Position = (1,-160,1,-20)` links neben Options, ist **124 × 40 Pixel** groß und verwendet DisplayOrder **13**. Außerhalb von Studio ist nur `player.UserId == game.CreatorId` berechtigt. Negative ganzzahlige Test-UserIds werden ausschließlich in Studio für Play Solo akzeptiert; positive fremde IDs bleiben gesperrt.

Jeder akzeptierte Klick sendet ein leeres Payload an `TempGrantCoins`. `TempCoinService` prüft Schema und Berechtigung erneut und addiert ausschließlich den serverseitigen Config-Wert **1000** innerhalb von `DataManager.updatePlayer`. State, Inventory, Notice und Save-Prozess verwenden die vorhandenen Wege. `scripts/validate_temp_coin_grant.py` sichert Creator-Prüfung, Position, leeres Payload und Fixed-Amount-Verhalten auch in CI.

Diese Funktion ist **nur für Tests** vorgesehen. Zum Deaktivieren genügt `GameConfig.TempCoinGrant.Enabled = false`. Die vollständigen Entfernungsschritte für Module, Remote, Tests, Validator und CI stehen in `contracts/remotes_and_schemas.md`.

## Bewusst offen

1. Visuelle Abnahme aller Fenster, Tabs, Icons, Kontraste und Viewport-Größen in Roblox Studio auf Desktop, Mobile und Gamepad, insbesondere der rechten Navigationsränder und des ortsunabhängigen SHOP-Fensters.
2. Owner-Entscheidung und Save-Migration für echte historische Rebirth-Sammlungs-Snapshots.
3. Eigene System-Sprints für historische Rebirth-Sammlungs-Snapshots und weitere Item-Arten; Trait-Items und Rarity-Shards sind bereits in [`pet_items_v1.md`](pet_items_v1.md) umgesetzt.
4. Separate QA der bestehenden Diskrepanz zwischen Dokumentation und `CannonService.upgrade`.
5. Echte DataStore-, Mehrspieler-, Performance- und Store-Tests sind durch die Linux-Sandbox nicht abgedeckt. Für Quests sind insbesondere v2 → v3, Rejoin, UTC-Reset und Doppelclaims zu prüfen.
6. Die visuelle Abnahme der Turret-Ringe und 3× HatchConsoles sowie echte 1/2/4/8-Spieler-Läufe für Sitz, Absteigen, Kamera, Prompts, Sichtlinien, Schussbahnen und Performance bleiben offen.

## Verifikation

Der aktuelle Stand umfasst **227 bestandene Standalone-Tests**, **121 fehlerfrei kompilierte Luau-Dateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei erlaubten Warnungen, StyLua und **451 auflösbare Requires ohne fehlende Referenz** (245 relativ, 206 Shared, 19 Client-Init). Das Remote-Wiring ist mit **42 Registries / 26 eingehend / 26 Guards / 16 ausgehend / 26 Client-Referenzen** grün. `TEMP_COIN_GRANT_OK` bestätigt Creator-ID, Studio-Test-IDs, Live-Creator-only, 1000 Coins, Bottom-right-Position, leeres Payload und serverseitige Gutschrift. Der Rojo-Build ist mit **11.110.788 Bytes** erfolgreich und enthält Button, Remote und Guards sowie den unveränderten Sockel-Scale. Die Interface-Tests sichern weiterhin die viewport-abhängige Navigationsbreite und genau zwei Marktplatz-Tabs; die statische Follow-up-Prüfung bestätigt den ortsunabhängigen SHOP und die validierten Monetarisierungspfade.

Die vorherigen Layout-Prüfungen bleiben bestanden: lokale Ellipsen mit **30 × 10 Studs Radius**, fünf Podesten links/rechts, **64,51 Studs** Ringbreite, Turret-Reihen **Z = −130, −90, 5 und 90** mit Spaltenabständen **120/120/180/120** und separate Bossplattform. Marketplace und Turret bleiben 2× skaliert; die HatchConsole verwendet **3×** und steht **16 Studs** auf der lokalen Ei-Achse vor dem Turret. Die orientierte Prüfung von **96 einzelnen Footprints** ergibt **1,832533 Studs** minimalen Eigenabstand, **8,417349 Studs** zwischen Spielern, **5,266229 Studs** Service-/Spielerabstand, **2,60875 Studs** Naturabstand und **167,768994 Studs** maximalen Flächenradius. Statische Welt, IndexWall-Schrift, Nature- und UI-Interaktionsprüfungen bestehen; diese Prüfungen ersetzen keine Studio- oder echte Mehrspieler-Abnahme. Details stehen in `tasks/ui-shell.md`, `tasks/quests.md` und `docs/nature_decor_v1.md`.

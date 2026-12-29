# UI-Shell v1

## Owner-freigegebener Umfang

Die UI-Shell arrangiert das HUD nach den Referenzbildern und verwendet vorhandene Spieldaten. Nach dem Owner-Feedback heißen die sichtbaren Buttons **BAG**, **INDEX**, **QUESTS** und **SHOP**, die Navigation ist schmaler und die ehemaligen Quest-Platzhalter sind durch ein echtes System ersetzt. **Items** zeigt echte Trait-Items, Gems und Rarity-Shards. Der Index folgt verbindlich **PETS → REBIRTH → R1–R10**: aktuelle Meilensteine liegen im eigenen **REBIRTH**-Tab, R1–R10 zeigen echte Rebirth-Archive und nicht rekonstruierbare Runden vor v6 als **NOT RECORDED**. Die ToolToolbar und die Inventar-Bindung auf Taste 1 bleiben entfernt.

## Verbindliche Spieltext-Sprache

Alle sichtbaren Spieltexte verwenden Englisch, einschließlich Tooltips, Quests, Prompts, Benachrichtigungen, Config-Beschreibungen und Welt-Schilder. Interne IDs und Save-/Remote-Schemas bleiben unverändert. `scripts/validate_english_game_text.py` verhindert deutsche Resttexte in Source, Generator, Runtime und Built-Place und prüft die Index-Tab-Reihenfolge.

## Layout

| Bereich | Umsetzung |
| --- | --- |
| Oben mittig | Bestehende Boss-Healthbar mit Ei-Name, Tier, Schicht, Schicht-HP und Gesamt-HP bleibt erhalten. |
| Oben rechts | Bestehende Coins-Anzeige mit echtem Coins-Icon; direkt darunter **GEMS** mit Gems-Icon und echtem Serverwert. Darunter ein grünes Panel mit weißem Rahmen für die persönliche nominale Turret- + Pet-DPS als **`/sec`** aus `StateChanged.dps`. |
| Links | Vier rechteckige Buttons: **BAG**, **INDEX**, **QUESTS**, **SHOP** mit den Pack-Icons **Inventory**, **Leaderboard**, **Quests** und **Shop**. Maximalbreite **140 statt 156 Pixel**, Außenabstand 16, Button-Inset 2, Buttonhöhe 48, Abstand 8, Icon 34 und zentrierter Text 9–13 Pixel. |
| Unten mittig | Nur eine schmale Auto-Status-Textzeile ohne Panel, Werkzeug-Slots oder Input-Handler. |
| Unten rechts | **Options** mit Settings-Icon öffnet das vorhandene Einstellungsfenster und ist vertikal von Auto-Status und Toasts getrennt. |
| Kompakt/Sitz | Navigation, Auto-Status und Options werden ausgeblendet. Im kompakten Modus erscheint `CompactNavigation`; Coins, Gems, DPS, Boss-HP und Turret-HUD bleiben sichtbar. |

`HudShellClient` begrenzt die Breite über `InterfaceShellMath.getNavigationWidth` auf Viewportbreite minus zwei Außenabstände, skaliert bei Höhen unter 700 beziehungsweise 500 Pixeln und reagiert auf `ViewportSize`-Änderungen. Zentrierte Labels mit `TextScaled` und 2 Pixel Button-Inset verhindern abgeschnittene rechte Ränder. Toasts liegen oberhalb von Auto-Status und Options.

## Daten und Tabs

| Element | Datenstand und Verhalten |
| --- | --- |
| Bag → Pets | Verwendet `RequestInventory`/`InventoryChanged` sowie die vorhandenen Equip-, Unequip-, Unlock- und Auto-Equip-Remotes. |
| Boss-Runde | Seit v7 spawnt der Server automatisch genau ein gemeinsames Zufalls-Ei. Es gibt keinen Bag-Tab für Eier, kein `SubmitEgg` und kein Auto-Refill; BAG enthält nur **PETS / ITEMS**. |
| Bag → Items | Aktiv; echte Trait-Item-Stapel, Gems und sechs Rarity-Shard-Bestände aus `RequestInventory`. |
| Index → Pets | Zeigt ausschließlich die vorhandene persistente Pet-Sammlung und den aktuellen Rebirth-Fortschritt über `RequestPetIndex`. |
| Index → Rebirth | Eigener, immer freigeschalteter Tab für ausschließlich die aktuellen Meilensteine und Claims. Nach jedem Rebirth können sie erneut erspielt werden; Claims bleiben serverseitig an die IndexWall-Nähe gebunden. |
| Index → R1–R10 | Archive erst ab Tab 3; Tabs schalten nach der jeweiligen Rebirth-Zahl frei. Neue Rebirths archivieren Sammlung, Rundenfunde, Claims, Hatch-Zahl und Zeitpunkt in `petIndex.history`; die Ansicht ist lesend. Ältere Runden ohne Daten heißen ausdrücklich **NOT RECORDED**. |
| Quests → Daily/Weekly/Normal | Je drei echte Quests mit serverseitigem Fortschritt, Fortschrittsbalken, Belohnungstexten und Claim-Buttons. Daily resetet täglich um 00:00 UTC, Weekly montags um 00:00 UTC; Normal bleibt persistent. Details stehen in `docs/quests_v1.md`. |
| Taste 1 | **Frei** und ohne Inventar-Bindung. Bag öffnet über **I**, Gamepad **Y**, den linken Button oder einen Pet-Sockel. Die Hotkeys **2 Markt, 3 Fusion, 4 Rebirth, 5 Index** bleiben unverändert. |
| Marktplatz | **E** oder **2** öffnet in Stationsnähe ausschließlich **TURRET** und **PET SLOTS** über `MarketplaceClient.toggleNearby`. Kanonen- und Sockelkäufe prüfen Distanz, Kosten und Fortschritt serverseitig erneut. |
| Recycler | Die eigenständige Station bei **X = −42,43 / Z = 67,43** liegt bei **135°** im Service-Kreis zwischen Marktplatz und Rebirth. E/Gamepad X öffnet **RECYCLING STATION**; `RecyclePet` akzeptiert nur noch Recycler-Nähe, nicht mehr den Marktplatz. |
| Shop | Öffnet über `MarketplaceClient.toggleShop` ortsunabhängig **ROBUX & PASSES** mit genau acht Offers aus Store v2, Ownership-Refresh und Store-Prompts. Alle Store-IDs sind vorerst 0; der Offers-Tab existiert nicht mehr im Marktplatz. |
| Options | Verwendet das vorhandene Fenster für Animationen, Tooltips, kompaktes HUD, Kamera-/Steuerungshinweise und Credits. |

Die Gems-Anzeige verwendet den vorhandenen persistenten `gems`-Wert aus `RequestState`, `InventoryChanged` und Quest-Snapshots. Quests können Coins, Shards und Gems belohnen; es wurde keine zusätzliche Währung erfunden. Die DPS-Anzeige verwendet ausschließlich `StateChanged.dps`: manuelle Turret-DPS plus gültig ausgerüstete Pet-DPS inklusive permanenter Rebirth-/Damage-Boosts, ohne situative Boni. Formations-, Währungs-, Monetarisierungs- und Kanonen-Upgrade-Änderungen aktualisieren sie über die vorhandenen Server-Broadcasts.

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
- Echte Trait-Items und Rarity-Shards verwenden die validierten Pet-Item-/Recycling-Remotes und das DataStore-Schema v7. Historische Index-Tabs verwenden denselben typisierten `RequestPetIndex`-/`PetIndexChanged`-Snapshot wie die aktuelle Sammlung; es gibt keinen separaten Historie-Remote. Echte Quests verwenden ihre eigenen validierten Remotes.

## Bewusst offen

1. Visuelle Abnahme aller Fenster, Tabs, Icons, Kontraste und Viewport-Größen in Roblox Studio auf Desktop, Mobile und Gamepad, insbesondere der rechten Navigationsränder und des ortsunabhängigen SHOP-Fensters.
2. Echte DataStore-Migration und Rejoin für v6 → v7 sowie die bewusst nicht rekonstruierbaren Index-Runden vor v6.
3. Weitere Item-Arten; Trait-Items, Rarity-Shards und historische Rebirth-Snapshots sind bereits umgesetzt.
4. Studio-QA der Marktplatz-Distanz-, Doppelklick- und Alternativfreischaltungen für `UpgradeCannon` und `UnlockSlot` sowie der Recycler-Ringposition, des freien Ei-Sektors, der zwei Marktplatz-Tabs und der ausschließlich recycler-nahen `RecyclePet`-Prüfung.
5. Echte DataStore-, Mehrspieler-, Performance- und Store-Tests sind durch die Linux-Sandbox nicht abgedeckt. Für Quests sind insbesondere v2 → v3, Rejoin, UTC-Reset und Doppelclaims zu prüfen.
6. Die visuelle Abnahme der Turret-Ringe und 3× HatchConsoles sowie echte 1/2/4/8-Spieler-Läufe für Sitz, Absteigen, Kamera, Prompts, Sichtlinien, Schussbahnen und Performance bleiben offen.

## Verifikation

Der aktuelle Stand umfasst **247 bestandene Standalone-Tests**, **122 fehlerfrei kompilierte Luau-Dateien** einschließlich Tests/Skripten, Luau-LSP Exit `0`, Selene **0 Errors** bei erlaubten Warnungen, StyLua und **450 auflösbare Requires ohne fehlende Referenz**. Das Remote-Wiring bleibt mit **40 Registries / 24 eingehend / 24 Guards / 16 ausgehend / 24 Client-Referenzen** grün. Der temporäre Test-Button bleibt vollständig entfernt. Interface-Tests sichern Navigationsbreite, die Reihenfolge **PETS → REBIRTH → R1–R10** und historische Zustände; `validate_english_game_text.py` prüft Source, Generator, Runtime und Built-Place. Die GDD-Completion- und Boss-Egg-Validatoren prüfen v7, Outbox, Archive, Slot-Alternativen, automatische Boss-Eier, Store v2, Marktplatz-Guards und Built-Place. Details und externe Blocker stehen in [`gdd_completion_v1.md`](gdd_completion_v1.md).

Die aktuellen Layout-Prüfungen bestehen: lokale Ellipsen mit **30 × 10 Studs Radius**, fünf Podesten links/rechts, **64,51 Studs** Ringbreite, Turret-Reihen **Z = −130, −90, 5 und 90** mit Spaltenabständen **120/120/180/120** und separate Bossplattform. Marketplace und Turret bleiben 2× skaliert; die HatchConsole verwendet **3×** und steht **16 Studs** auf der lokalen Ei-Achse vor dem Turret. Die orientierte Prüfung von **96 einzelnen Footprints** ergibt **1,832533 Studs** minimalen Eigenabstand, **8,417349 Studs** zwischen Spielern, **2,491070 Studs** Service-/Spielerabstand, **2,60875 Studs** Naturabstand und **167,768994 Studs** maximalen Flächenradius. Statische Welt, IndexWall-Schrift, Nature- und UI-Interaktionsprüfungen bestehen; diese Prüfungen ersetzen keine Studio- oder echte Mehrspieler-Abnahme. Details stehen in `tasks/ui-shell.md`, `tasks/quests.md` und `docs/nature_decor_v1.md`.

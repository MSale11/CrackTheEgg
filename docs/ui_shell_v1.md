# UI-Shell v1

## Owner-freigegebener Umfang

Die UI-Shell arrangiert das HUD nach den Owner-Referenzbildern und verwendet vorhandene Spieldaten. Nach dem Owner-Feedback heißen die sichtbaren Buttons **BAG**, **INDEX**, **QUESTS** und **SHOP**, die Navigation ist quadratisch und die ehemaligen Quest-Platzhalter sind durch ein echtes System ersetzt. Der aktuelle verbindliche Glossy-Stil steht in [`reference_ui_v1.md`](reference_ui_v1.md). **Items** zeigt echte Trait-Items, Gems und Rarity-Shards. Der Index zeigt ausschließlich die aktuelle **PETS**-Sammlung ohne R1–R10- oder History-Tabs; die aktuellen Meilensteine liegen im vierten Tab **REBIRTH** unter **QUESTS**. Vorhandene Legacy-Rohdaten werden weder repliziert noch angezeigt oder neu archiviert. Die ToolToolbar und die Inventar-Bindung auf Taste 1 bleiben entfernt.

## Verbindliche Spieltext-Sprache

Alle sichtbaren Spieltexte verwenden Englisch, einschließlich Tooltips, Quests, Prompts, Benachrichtigungen, Config-Beschreibungen und Welt-Schilder. Interne IDs und übrige Save-/Remote-Schemas bleiben unverändert; nur das PetIndex-Snapshot und die entfernte Archivfunktion ändern sich wie in Abschnitt 53 dokumentiert. `scripts/validate_english_game_text.py` verhindert deutsche Resttexte in Source, Generator, Runtime und Built-Place und prüft die Index-Tab-Reihenfolge.

## Layout

| Bereich | Umsetzung |
| --- | --- |
| Oben mittig | Schwebende Boss-Healthbar mit FredokaOne-Titel und Sparkles, Ei-Name, Tier, zentrierter Layer-Pill, pinkem HP-Verlauf, Schicht-HP und einzeiligen Gesamt-Stats. |
| Oben rechts | Coins- und Gems-Pills mit prozeduralen Icons, echten Serverwerten und grünen Plus-Buttons, die nur den Shop öffnen. Darunter eine grüne DPS-Pill für die persönliche nominale Turret- + Pet-DPS als **`/sec`** aus `StateChanged.dps` und eine **LevelMeter**-Pill mit Level und XP-Fortschritt. |
| Links | Vier quadratische **76×76-Pixel-Buttons**: **BAG**, **INDEX**, **QUESTS**, **SHOP** mit prozeduralen Icons. Außenabstand 16, Button-Inset 0, Abstand 10, Icon-Höhe 70 %, Label-Höhe 30 % und zentrierter Text 9–14 Pixel. |
| Unten mittig | Nur eine schmale Auto-Status-Textzeile ohne Panel, Werkzeug-Slots oder Input-Handler. |
| Unten rechts | Runder **Options**-Button mit prozeduralem Settings-Icon; er öffnet das vorhandene Einstellungsfenster und ist vertikal von Auto-Status und Toasts getrennt. |
| Kompakt/Sitz | Navigation, Auto-Status und Options werden ausgeblendet. Im kompakten Modus erscheint `CompactNavigation`; Coins, Gems, DPS, Level/XP, Boss-HP und Turret-HUD bleiben sichtbar. |

`HudShellClient` begrenzt die Breite über `InterfaceShellMath.getNavigationWidth` auf Viewportbreite minus zwei Außenabstände, skaliert bei Höhen unter 700 beziehungsweise 500 Pixeln und reagiert auf `ViewportSize`-Änderungen. Zentrierte Labels mit `TextScaled` und 0 Pixel Button-Inset nutzen die volle Quadratbreite. Toasts liegen oberhalb von Auto-Status und Options.

Zentrale Fenster verwenden `UIStyleClient.fitPanelToViewport` mit absoluten, auf den sichtbaren Viewport geclampten Pixelmaßen. `InterfaceShellMath.PanelViewport` reserviert 16 Pixel pro Seite, 40 Pixel oben und 20 Pixel unten; der Y-Mittelpunkt versetzt sich um 10 Pixel; `getPanelCenterOffset` kompensiert den Screen-Ursprung und `CloseButtonInset = 8` hält den Close-Button innerhalb der oberen Panel-Ecke. Pro Achse kombinieren `getVisibleViewportDimension` und der Styler `Camera.ViewportSize` mit `ScreenGui.AbsoluteSize` und wählen die kleinere gültige positive Dimension. Der Styler reagiert auf beide Änderungs-Signale und misst sichtbare Fenster zusätzlich pro `RenderStepped` nach; ungültige Viewports ergeben zunächst 0 statt übergroßer Maximalmaße. Damit bleiben Floating-Header, Close-Button, Footer und BottomBevel auch bei abweichenden Studio-Dock-/Kamera-Maßen sichtbar. Bag, Index, Quests, Marketplace, Fusion, Pet-Items, Recycling, Rebirth und Options sind angemeldet.

## Daten und Tabs

| Element | Datenstand und Verhalten |
| --- | --- |
| Bag → Pets | Verwendet `RequestInventory`/`InventoryChanged` sowie die vorhandenen Equip-, Unequip-, Unlock- und Auto-Equip-Remotes. |
| Boss-Runde | Seit v7 spawnt der Server automatisch genau ein gemeinsames Zufalls-Ei. Es gibt keinen Bag-Tab für Eier, kein `SubmitEgg` und kein Auto-Refill; BAG enthält nur **PETS / ITEMS**. |
| Bag → Items | Aktiv; echte Trait-Item-Stapel, Gems und sechs Rarity-Shard-Bestände aus `RequestInventory`. |
| Index → Pets | Zeigt ausschließlich die vorhandene persistente Pet-Sammlung und den aktuellen Rebirth-Fortschritt über `RequestPetIndex`. |
| Index → Legacy-History | Entfernt: keine R1–R10-Tabs, keine Archivdarstellung und keine neuen Einträge. Vorhandene `petIndex.history`-Rohdaten bleiben wertgleich stored-only erhalten, werden aber nicht repliziert oder angezeigt. |
| Quests → Daily/Weekly/Normal | Je drei echte Quests mit serverseitigem Fortschritt, Fortschrittsbalken, Belohnungstexten und Claim-Buttons. Daily resetet täglich um 00:00 UTC, Weekly montags um 00:00 UTC; Normal bleibt persistent. Details stehen in `docs/quests_v1.md`. |
| Quests → Rebirth | Vierter Tab für die aktuellen Meilensteine und Claims über `RequestPetIndex`, `PetIndexChanged` und `ClaimPetIndexReward`. Nach jedem Rebirth können sie erneut erspielt werden; Claims bleiben serverseitig an die IndexWall-Nähe gebunden. |
| Taste 1 | **Frei** und ohne Inventar-Bindung. Bag öffnet über **I**, Gamepad **Y**, den linken Button oder einen Pet-Sockel. Die Hotkeys **2 Markt, 3 Fusion, 4 Rebirth, 5 Index** bleiben unverändert. |
| Marktplatz | **E** oder **2** öffnet in Stationsnähe ausschließlich **TURRET** und **PET SLOTS** über `MarketplaceClient.toggleNearby`. Kanonen- und Sockelkäufe prüfen Distanz, Kosten und Fortschritt serverseitig erneut. |
| Recycler | Die eigenständige Station bei **X = 50 / Z = 136** liegt im vorderen Stationsbereich zwischen Pet Index und Leaderboard. E/Gamepad X öffnet **RECYCLING STATION**; `RecyclePet` akzeptiert nur noch Recycler-Nähe, nicht mehr den Marktplatz. |
| Shop | Öffnet über `MarketplaceClient.toggleShop` ortsunabhängig **SHOP · ROBUX & PASSES** mit genau acht Offers aus Store v2 als zweispaltiges Grid, Ownership-Refresh und Store-Prompts. Alle Store-IDs sind vorerst 0; der Offers-Tab existiert nicht mehr im Marktplatz, dessen Titel **UPGRADE MARKET** lautet. |
| Options | Verwendet das vorhandene Fenster für Animationen, Tooltips, kompaktes HUD, Kamera-/Steuerungshinweise und Credits. |

Die Gems-Anzeige verwendet den vorhandenen persistenten `gems`-Wert aus `RequestState`, `InventoryChanged` und Quest-Snapshots. Quests können Coins, Shards und Gems belohnen; es wurde keine zusätzliche Währung erfunden. Die DPS-Anzeige verwendet ausschließlich `StateChanged.dps`: manuelle Turret-DPS plus gültig ausgerüstete Pet-DPS inklusive permanenter Rebirth-/Damage-Boosts, ohne situative Boni. Formations-, Währungs-, Monetarisierungs- und Kanonen-Upgrade-Änderungen aktualisieren sie über die vorhandenen Server-Broadcasts. Die LevelMeter-Pill verwendet `level`, `levelXp`, `nextLevelXp` und `levelMaxReached` aus demselben State; Hatch-XP kommt ausschließlich aus der deduplizierten Server-Reward-Mutation.

## Stil und Assets

`UIThemeConfig` enthält die exakten Owner-RGB-Werte; `UIStyleClient` erzeugt daraus DarkWindow-/PrimaryBlue-/Action-Gradienten, BottomBevel, äußeren Rahmen, weißen Gloss-Rahmen, TopHighlight und Textkonturen. `hasContent` zeigt TopHighlights nur noch auf inhaltsleeren Deko-Frames; Tabs erhalten `ZIndex ≥ 4` und finale weiße Schrift, damit keine Overlay-Frames Inhalte überdecken. Titel verwenden FredokaOne, Stats GothamBlack. Dynamische Buttons und Frames aktualisieren ihre Gradienten bei neuen Hintergrundfarben, damit Auswahl- und Statusfarben nicht von einem alten `UIGradient` überdeckt werden. Tabs und Claim-/Locked-Aktionen erhalten dauerhaft weiße, nicht transparente Schrift ohne aktive native oder zusätzliche Textkontur auf dem farbigen Hintergrund; Tabs nutzen 11–18 Pixel und Claim-Buttons 10–14 Pixel mit `TextScaled`. `refreshTextContrast` wendet diese feste Regel nach dynamischen Updates und nach dem Rendern erneut an. Normale Labels verwenden genau einen UIStroke statt doppelter nativer und UI-Konturen. TextButtons werden nicht über ihren eigenen Inhalt gehoben; Pet-Karten verwenden explizite Header-/Viewport-/Badge-/Info-Layer. Der Gamepad-Fokus verwendet einen separaten `SelectionFocusStroke` nur bei aktiviertem Gamepad. `UIAssetClient` erzeugt primär **28 prozedurale 128×128-EditableImage-Icons**. Die folgenden acht Image-IDs wurden direkt aus `Templates/ImageLabels` und `AssetIds` der owner-bereitgestellten `uiIcons.rbxm` verifiziert und bleiben ausschließlich als **PackFallback** erhalten:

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

`UIAssetClient` weist die prozeduralen Images über `AssetService:CreateEditableImage` und `Content.fromObject` nicht interaktiven `ImageLabel` mit `ScaleType.Fit` zu. Da Roblox EditableImage in veröffentlichten Spielen standardmäßig blockiert, folgt bei einem Fehler bei acht Icons die verifizierte Berry-ID als `PackFallback`; für alle 28 Icons existiert zusätzlich eine konfigurierte sichtbare `GlyphFallback`. Close nutzt bei Blockierung direkt `×`. `IconSource` diagnostiziert `ProceduralEditableImage`, `PackFallback` oder `GlyphFallback`. `UIPetCardClient` ergänzt quadratische Rarity-Karten und Viewport-Portraits aus den vorhandenen Animal-Templates. Die UI-Klone verwenden jetzt ein statisches `Part + SpecialMesh` mit der autoritativen `MeshId` und `ColorMap`. Der nachgewiesene `?`-Fehler kam von der ungültigen `LightEnergy`-Zuweisung am `ViewportFrame`, nicht von den Bones; sie ist entfernt und `TextureID` ist korrigiert. Dadurch bleibt das Skinning der Welt-Meshes unangetastet, während das Portrait keine Bones benötigt; `SmoothPlastic`, normalisiertes helles Viewport-Lighting und der dunkle Portrait-Hintergrund bleiben erhalten. Particles, PointLights und VFX-Hilfsgeometrie werden nicht in das statische UI-Modell übernommen. `PetCardRoot` schützt die Karteninhalte vor generischer Nachbearbeitung, und ein `pcall`-Fallback verhindert leere halbe Karten bei Portrait-Fehlern. Welt-Pets und Original-Templates bleiben unverändert. Die DemoGallery, ImageButtons und Skripte des Berry-Packs werden nicht geladen. Es werden keine neuen Asset-IDs erfunden und keine Owner-Referenzpixel kopiert. Aus dem kostenpflichtigen Simulator-GUI-Pack werden weiterhin keine Dateien oder Runtime-IDs verwendet. Details und Rechte stehen in `docs/THIRD_PARTY_NOTICES.md` und `docs/reference_ui_v1.md`.

## Eingabe und Modul-Isolierung

- `QuestClient` registriert `Quests` genau einmal über `MenuInputClient`; `HudShellClient` öffnet nur noch über diese Modulgrenze das Fenster.
- `GameHudClient` requirt das optionale `PetIndexClient` nicht direkt. `init.client.lua` registriert den Index-Callback erst nach erfolgreicher `InitGuard`-Initialisierung.
- Taste 1 ist frei; Hotkeys 2–5, D-pad-Weltaktionen, Kamera-/Maus-Snapshots, Turret-Sperren und Gamepad-Fokuslogik bleiben bestehen.
- Echte Trait-Items und Rarity-Shards verwenden die validierten Pet-Item-/Recycling-Remotes und das DataStore-Schema v9. Der Index verwendet den typisierten `RequestPetIndex`-/`PetIndexChanged`-Snapshot ohne `history`; es gibt keine History-Tabs und keinen Historie-Remote. Echte Quests verwenden ihre eigenen validierten Remotes.

## Bewusst offen

Gezielte Studio-QA über MCP ist teilweise erfolgt; die vollständige Studio-Abnahme ist noch nicht abgeschlossen. Die folgenden Punkte beschreiben den Umfang der offenen Gesamt- und Geräteabnahme. Statische Prüfungen ersetzen keine visuelle, akustische oder Performance-Abnahme.

1. Visuelle Abnahme aller Fenster, Tabs, Icons, Kontraste und Viewport-Größen in Roblox Studio auf Desktop, Mobile und Gamepad. Dazu gehören die echte EditableImage-/Glyph-Darstellung, FredokaOne-Metriken, BottomBevel/ZIndex, Floating-Header und Close-Abstände, Grid-/Scroll-Layouts, Viewport-Kameras, rechte Navigationsränder, das ortsunabhängige SHOP-Fenster sowie Rahmenstabilität und Tab-Lesbarkeit während echter Boss-Schaden-, Quest- und Gamepad-Wechsel.
2. Echte DataStore-Migration und Rejoin bis v9 einschließlich wertgleich erhaltener, nicht replizierter `petIndex.history`-Legacy-Rohdaten, genau einmaliger Hatch-XP, erhaltener Level-/XP-Anzeige und Rebirth ohne neue Archive.
3. Weitere Item-Arten; Trait-Items und Rarity-Shards sind bereits umgesetzt, historische Rebirth-Snapshots sind dagegen vollständig entfernt.
4. Studio-QA der Marktplatz-Distanz-, Doppelklick- und Alternativfreischaltungen für `UpgradeCannon` und `UnlockSlot` sowie der Recycler-Position und der neuen Stationsfootprints, des freien Ei-Sektors, der zwei Marktplatz-Tabs und der ausschließlich recycler-nahen `RecyclePet`-Prüfung.
5. Echte DataStore-, Mehrspieler-, Performance- und Store-Tests bleiben offene Abnahmen und werden durch statische Prüfungen nicht ersetzt. Für Quests sind insbesondere v2 → v3, Rejoin, UTC-Reset und Doppelclaims zu prüfen.
6. Die visuelle Abnahme der Turret-Ringe und 3× HatchConsoles sowie echte 1/2/4/8-Spieler-Läufe für Sitz, Absteigen, Kamera, Prompts, Sichtlinien, Schussbahnen und Performance bleiben offen. Physische Geräte sind weiterhin erforderlich.

## Verifikation

> **Historischer Messstand vor dem Live-QA-Fix-Paket:** Die globalen Gesamtwerte im folgenden Absatz bleiben unverändert als Verlauf erhalten. Aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md); themenspezifische Contract-Beschreibungen bleiben erhalten.

Der damalige Stand umfasste **336 bestandene Standalone-Tests**, **143 fehlerfrei kompilierte Luau-Dateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **3.040 erlaubten Warnungen** und **0 Parse Errors**, StyLua Exit `0` sowie **517 auflösbare Requires ohne fehlende Referenz** (`282` script-relative / `235` shared / `21` client-init). Das Remote-Wiring blieb mit **40 Registries / 24 eingehend / 24 Guards / 16 ausgehend / 24 Client-Referenzen** grün. Der temporäre Test-Button bleibt vollständig entfernt. Interface- und Theme-Tests sichern die 76×76-Navigation, Viewport-Clamps einschließlich kleiner und ungültiger Viewports, exakte Referenzwerte, 28 eindeutige Icons und Aliase, **DAILY / WEEKLY / NORMAL / REBIRTH**, ausschließlich die aktuelle **PETS**-Sammlung ohne History-Tabs, die feste weiße Button-Schrift sowie Removal und Legacy-Rohdatenerhalt. `validate_reference_ui.py` prüft zusätzlich content-sichere Highlights, Tab-`ZIndex ≥ 4` und den statischen Portrait-Pfad; `validate_inventory_auto_turret.py` prüft diesen Pfad sowie die unveränderten Goldfish-/Owl-Skinned-Mesh-Templates einschließlich Bones in Source und Built-Place. Alle **17 Source-Validatoren** und **16 place-fähigen Repository-Validatoren** waren grün. Der Rojo-Build umfasste damals **11.967.835 Bytes**; `REFERENCE_UI_OK ... content_safe=true static_portrait=true built=true`, `INVENTORY_AUTO_TURRET_OK ... content_safe=true static_portrait=true templates=goldfish+owl built=true`, `GDD_COMPLETION_OK ... history=removed legacy_raw_preserved=true built=true` und `MAIN_LAYOUT_OK ... primary_parts=7 layout_version=7 rotations=verified built=true` bestätigten denselben Export. Details und externe Blocker stehen in [`gdd_completion_v1.md`](gdd_completion_v1.md) und [`reference_ui_v1.md`](reference_ui_v1.md).

Die aktuellen Layout-Prüfungen bestehen: lokale Ellipsen mit **26 × 10 Studs Radius**, fünf Podesten links/rechts, **56,51 Studs** Ringbreite, zwei Viererreihen bei **Z = −87/−12** auf dem rechteckigen **266 × 134** Hof mit Top **Y = 6** und separate Bossplattform. Marketplace verwendet **1×**, Turret **2×**; die HatchConsole verwendet **3×** und steht **16 Studs** auf der lokalen Ei-Achse vor dem Turret. Die orientierte Prüfung von **96 einzelnen Spieler-Footprints** ergibt zusammen mit Services, Main Structures, Nature und Gallery-Bridges **1,441719 Studs** minimalen Eigenabstand, **9,994415 Studs** zwischen Spielern, **41,524774 Studs** Service-/Spielerabstand, **2,950000 Studs** Service-/Nature-Abstand und **165,604952 Studs** maximalen Service-/Spieleradius. Der Index ist ein Buch ohne physische Pet-Wand; statische Welt-, Nature- und UI-Interaktionsprüfungen bestehen. Diese Prüfungen ersetzen weder die vollständige Studio-Abnahme noch echte Mehrspieler-Läufe. Details stehen in [`main_station_layout_v1.md`](main_station_layout_v1.md) und [`nature_decor_v1.md`](nature_decor_v1.md).

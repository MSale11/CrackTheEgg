# Reference UI v1 – Glossy Simulator Style

## Verbindliche Quelle und Scope

Die drei owner-bereitgestellten Referenzbilder und die anschließende Owner-Spezifikation definieren den aktuellen visuellen Stil. Übernommen werden Farbwerte, Layer-Aufbau, Typografie und Layout-Ideen. **Nicht übernommen werden die Beispiel-Spielwerte der KI-Bilder**: kostenlose Fusion, aktuelle Trait-/Rarity-Kosten, acht Store-Angebote, DataStore v7, englische Spieltexte, Server-Guards und alle bestehenden Remote-Schemas bleiben unverändert. Es wurden keine Referenzpixel als UI-Hintergrund verwendet.

Die zentrale Datenquelle ist [`src/shared/UIThemeConfig.lua`](../src/shared/UIThemeConfig.lua). Sie ist reine Luau-Datenlogik ohne Roblox-APIs und wird in den Standalone-Tests geprüft. [`src/client/UIStyleClient.lua`](../src/client/UIStyleClient.lua) wandelt die Werte in Roblox-`Color3`-, Gradient- und UI-Instanzen um.

## Farbpalette

| Rolle | Oben / Hauptfarbe | Unten / Bevel |
| --- | --- | --- |
| DarkWindow | `Color3.fromRGB(48, 56, 115)` | `Color3.fromRGB(28, 33, 74)` |
| InnerPanel / InnerDark | `Color3.fromRGB(35, 42, 92)` | `Color3.fromRGB(22, 26, 58)` |
| PrimaryBlue | `Color3.fromRGB(65, 165, 255)` | `Color3.fromRGB(28, 105, 225)` |
| ActionGreen | `Color3.fromRGB(115, 235, 75)` | `Color3.fromRGB(45, 175, 40)`; Bevel `25, 110, 22` |
| ActionGold | `Color3.fromRGB(255, 225, 75)` | `Color3.fromRGB(245, 145, 20)` |
| ActionPurple | `Color3.fromRGB(195, 105, 255)` | `Color3.fromRGB(125, 45, 215)` |
| ActionRed | `Color3.fromRGB(255, 95, 95)` | `Color3.fromRGB(205, 35, 45)` |
| LockedGrey | `Color3.fromRGB(110, 120, 145)` | `Color3.fromRGB(70, 78, 98)` |
| Boss HP | `Color3.fromRGB(255, 75, 145)` | `Color3.fromRGB(205, 35, 95)` |

Weitere feste Werte sind SteelBlue `135, 175, 255`, Navy `18, 22, 48`, TextOutline `15, 18, 38`, GoldText `255, 215, 65`, Mint `85, 245, 195` und IceBlue `185, 205, 245`. Rarity-Karten verwenden Common `110, 120, 145`, Rare `45, 175, 40`, Epic `125, 45, 215`, Legendary `205, 35, 45`, Mythic `245, 145, 20` und Godly `85, 245, 195`.

## Glossy-Layer und Typografie

Jedes zentrale Fenster, jede Karte und jeder Button erhält über den gemeinsamen Styler:

1. **BottomBevel:** ein gleich großer Frame mit 5 Pixeln Y-Offset und `ZIndex = parent.ZIndex - 1`; die Farbe wird von der aktuellen Hauptfarbe abgeleitet. Fenster verwenden `18, 22, 50`, grüne Aktionen `25, 110, 22`.
2. **UICorner:** 18 Pixel für Fenster, 12 für Karten und 10 für Buttons/Tabs; Währungs-Pills und runde Close-Buttons verwenden `UDim.new(0.5, 0)`.
3. **Doppelter Rahmen:** außen 3 Pixel Navy beziehungsweise 3,5 Pixel SteelBlue bei Fenstern; innen 2 Pixel Weiß mit `Transparency = 0.25` und `ApplyStrokeMode = Border`.
4. **TopHighlight:** weißer Frame mit 92 % Breite, 22 % Höhe und `Transparency = 0.78`, aber nur auf inhaltsleeren Deko-Frames. `hasContent` erkennt echte `GuiObject`-Kinder und deaktiviert den Highlight auf Fenstern, Karten und anderen Containern, damit er weder Tabs noch Pet-Inhalte überdeckt.

Titel und Button-Labels verwenden **FredokaOne**, Zahlen und Stats **GothamBlack**, Fließtext weiterhin Gotham. Normale Labels verwenden genau einen kontextuellen UIStroke; der native TextStroke wird dafür transparent geschaltet, damit keine doppelte Kontur kleine Schrift überdeckt. Tabs sowie `CLAIMED`/`LOCKED`-Aktionen verwenden `TextScaled`, 11–18 beziehungsweise 10–14 Pixel und dauerhaft weiße, nicht transparente Schrift ohne aktive native oder zusätzliche Textkontur auf dem farbigen Button-Hintergrund. `UIStyleClient.refreshTextContrast` wendet diese feste Regel nach dynamischen Tab-/Status-Updates und nach jedem gerenderten Tree erneut an; `applyButtonTextContrast` setzt abschließend `TextStrokeTransparency = 1` und deaktiviert den zusätzlichen `ReferenceTextStroke` an Buttons, damit keine späte Style-Reihenfolge die Schrift wieder verdunkelt. Eine leuchtdichteabhängige Umschaltung auf dunkle Schrift findet nicht mehr statt. Tabs erhalten zusätzlich `ZIndex ≥ 4`; `applyButtonTextContrast` erzwingt auch bei späteren Updates weiterhin weiße Tab-Schrift. TextButtons werden nicht mehr über ihren eigenen Inhalt gehoben; Pet-Karten besitzen explizite Layer für Header, Viewport, Badges und Info-Leiste. Der Cyan-Gamepad-Fokus liegt in einem separaten `SelectionFocusStroke`, wird nur bei aktiviertem Gamepad angezeigt und verändert keine Theme-Rahmen mehr.

Dynamische Buttons und Frames speichern ihren letzten Hintergrund. Bei Änderungen zwischen LockedGrey, ActionGreen, ActionGold, ActionRed oder Selection wird auch der Gradient aktualisiert; ein alter `UIGradient` überdeckt keine neue Zustandsfarbe mehr. Vorhandene individuelle Karten-Gradienten bleiben beim ersten Styling erhalten.

## Viewport- und Rahmenstabilität

`InterfaceShellMath.getPanelSize` clamped jede zentrale Fenstergröße auf den aktuellen sichtbaren Viewport und die bisherige Maximalgröße. Reserviert sind **16 Pixel pro Seite**, **40 Pixel oben** für Floating-Header/Close-Button und **20 Pixel unten** für BottomBevel, Footer und Abstand. Der Mittelpunkt erhält einen Y-Offset von 10 Pixeln. `UIStyleClient.fitPanelToViewport` kombiniert `Camera.ViewportSize` und `ScreenGui.AbsoluteSize`: Pro Achse wird die kleinere gültige positive Dimension verwendet, damit ein veralteter oder vom Studio-Dock abweichender Kamera-Wert das Fenster nicht wieder über den sichtbaren Bereich hinaus vergrößert. Der Styler setzt absolute Pixelmaße, reagiert auf Änderungen beider Viewport-Quellen und misst sichtbare Fenster zusätzlich pro `RunService.RenderStepped` nach. Ungültige oder noch nicht verfügbare Viewport-Maße fallen auf **0 × 0** statt auf übergroße Maximalmaße zurück; erste Messung, `task.defer`, Visible-Wechsel und RenderStep holen die gültige Größe nach. Bag, Index, Quests, Marketplace, Fusion, Pet-Items, Recycling, Rebirth und Options sind angemeldet. Bag besitzt die Instanznamen `Title` und `Close` sowie geprüfte Abstände von **8 Pixeln** Liste→AUTO-EQUIP, **14 Pixeln** bis Unlock und **38 Pixeln** bis Footer.

Quest-Listen werden nicht mehr bei jedem allgemeinen `StateChanged` neu angefragt und aufgebaut. `QuestService.notifyChanged` sendet nach tatsächlichem Hatch-/Discovery-, Layer-, Fusions- oder Rebirth-Fortschritt einen frischen `QuestChanged`-Snapshot. Der Client fragt beim Öffnen einmal über `RequestQuests` ab und empfängt danach die Pushes. Dadurch entfallen die bis zu zehn Listen-Rebuilds pro Sekunde bei Boss-Schaden und das damit verbundene Rahmenflackern.

## HUD und Fenster-Layout

- **Navigation:** vier quadratische **76 × 76 Pixel** Buttons mit 10 Pixeln Abstand und 16 Pixeln Außenabstand. Icons belegen 70 % der Höhe, Labels die unteren 30 %. Die Breite bleibt über `InterfaceShellMath.getNavigationWidth` viewport-sicher.
- **Currencies:** Coins und Gems sind rechtsbündige Pills mit überstehendem Icon links und grünem Plus-Button rechts. Beide Plus-Buttons öffnen ausschließlich den vorhandenen Shop; sie erzeugen keine Währung. Die DPS-Pill bleibt direkt darunter.
- **Boss:** schwebender DarkWindow-Balken mit FredokaOne-Titel und Sparkles, zentrierter PrimaryBlue-`LAYER x/y`-Pill, pinkem HP-Verlauf und einzeiligen GothamBlack-Stats.
- **Combo-HUD:** Eigenes `ComboHudGui` mit `ComboBar`, Basisgröße `0.46 × 92 Pixel` und Limits 340–640 × 78–104 Pixel. `ComboBar` verwendet wieder `AnchorPoint = (0.5, 1)` und `Position = (0.5, 0, 1, -28)`; die Breite bleibt 46 % des ScreenGui mit Limits 340–640 Pixel. Die späteren Absolute-Fit-/`GetInsetArea`-Erweiterungen und `Fit*`-Diagnoseattribute sind entfernt. Der Owner-Befund zeigte, dass der angedockte Studio **Asset Manager** die Leiste überdeckte; nach dem Schließen war sie vollständig sichtbar. Für Studio-QA müssen untere angedockte Fenster geschlossen oder seitlich verschoben werden. Dunkelvioletter `#3B2954 → #221436`-Verlauf, 3-Pixel-`OuterGold`, `InnerBevel`/`InnerHighlight` und Corner 16/13 bilden den Doppelrahmen. Die zentrierte FredokaOne-RichText-Zeile mit GothamBlack-Fallback zeigt `COMBO x n • DMG • ⚡ SPIN` ohne Umbruch. Der `COMBO TIMER` nutzt ClipFrame, Violett-Gold-Verlauf, sieben Ticks und `RenderStepped`-Smoothing. Vier `✦`-Sparkles sind prozedural. Hit-Pop, Low-Time-Puls und Fade sind integriert; bei **Combo x0 oder Timer 0** blendet die Leiste aus. Sie erscheint nur im Turret-Sitz bei aktivem Boss, positiver Combo/Restzeit und ohne Interface-Protection. Das generische UI-Styling läuft nicht über dieses ScreenGui.
- **Fenster:** PrimaryBlue-Floating-Header mit 52 Pixeln Höhe und −18 Pixeln Y-Offset, passendem prozeduralen Header-Icon sowie rundem rotem Close-Button an der oberen rechten Ecke.
- **Pet-Karten:** quadratische Karten mit Rarity-Header, echtem Animal-Viewport, Variant-/Trait-Badges und dunkler Info-Leiste für Name, DPS und Aktion.
- **Shop:** zweispaltiges `UIGridLayout` mit 148 Pixel hohen Offer-Karten. Refresh und Luck-Status liegen in einem separaten `ShopTools`-Bereich über dem Grid.
- **Fusion:** Inventar-Grid rechts, drei vertikale Slots links und Ergebnisvorschau daneben. Drag-and-Drop und Auto-Select verwenden dieselben Auswahl-IDs wie zuvor.
- **Rebirth:** rote Reset- und grüne Keep-Karten mit Warning-/Check-Icons; die bereite Hauptaktion ist gold, die finale Bestätigung rot.
- **Index:** **PETS → R1–R10** mit Collection und lesenden History-Portraits. Die aktuellen Meilensteine mit echten Fortschrittsbalken und Claims liegen im vierten Tab **REBIRTH** unter **QUESTS** (**DAILY / WEEKLY / NORMAL / REBIRTH**).

Die verbindlichen Combo-Formeln, der persönliche Damage-Scope, die Lobby-Synchronisation und die offenen Audio-/Multiplayer-Tests sind in [`combo_rotation_v1.md`](combo_rotation_v1.md) dokumentiert.

## Prozedurale Icons und Fallbacks

[`src/client/UIAssetClient.lua`](../src/client/UIAssetClient.lua) erzeugt **28 Icons mit 128 × 128 Pixeln** zur Laufzeit über `AssetService:CreateEditableImage`, `DrawCircle`, `DrawRectangle`, `DrawTriangle` und `Content.fromObject`. Die offizielle API-Verwendung ist in der Roblox-Dokumentation für [AssetService](https://create.roblox.com/docs/reference/engine/classes/AssetService) und [EditableImage](https://create.roblox.com/docs/reference/engine/classes/EditableImage) beschrieben.

Enthalten sind Backpack, Collection, Quests, Shop, Options, Coins, Gems, Close, Fusion, Rebirth, Recycle, Cannon, FireRate, ShellBreaker, AutoTurret, PetSlots, CombatBundle, CoinBoost, DamageBoost, TeamSlot, Luck, Warning, Check, Lock, Star, Pet, Trait und Rarity. Aliase wie `Caliber → Cannon`, `AutoFire → AutoTurret` und die Luck-/TeamSlot-Offers werden in `UIAssetConfig` aufgelöst. `scripts/validate_reference_ui.py` vergleicht die Config-Liste vollständig mit den vorhandenen Drawern.

Roblox dokumentiert unter **Enabling for Published Experiences**, dass `EditableImage` in veröffentlichten Spielen standardmäßig fehlschlägt, solange **Allow Mesh / Image APIs** nicht aktiviert ist. Die UI ist deshalb nicht auf diese Experience-Einstellung angewiesen:

1. Funktioniert die API, wird `ProceduralEditableImage` verwendet. Die Zuweisung erfolgt ausschließlich über `ImageContent`; ein nachfolgendes Leeren von `Image` überschreibt den Content nicht mehr.
2. Bei acht Navigations-/Währungs-Icons steht anschließend eine verifizierte Berry-ID als **PackFallback** bereit.
3. Für **alle 28 kanonischen Icons** enthält `UIAssetConfig.FallbackGlyphs` eine sichtbare Glyphe. Fehlt sowohl EditableImage als auch ein Pack-Fallback, erscheint diese als **GlyphFallback**. Close verwendet bei blockierter API direkt **×**, damit der Schließen-Button nicht leer bleibt.

Es werden keine neuen Asset-IDs erfunden und keine Uploads durchgeführt. `IconSource` diagnostiziert `ProceduralEditableImage`, `PackFallback` oder `GlyphFallback`. Der Validator vergleicht Drawer und Glyphen jeweils vollständig mit den 28 Config-Einträgen. Für die vollständigen prozeduralen Zeichnungen kann der Owner optional **Experience Settings → Security → Allow Mesh / Image APIs** aktivieren; für die sichtbare Fallback-Darstellung ist das nicht erforderlich.

## Animal-Portraits

`UIPetCardClient` clont vorhandene Templates aus `ReplicatedStorage.AssetPacks.AnimalTemplates` in ein `ViewportFrame` mit `WorldModel` und eigener Kamera. Variante und prozedurale Tints kommen aus `AnimalVariants`; Rarity, DPS, Trait und Equip-Status kommen aus dem Server-Snapshot. Legacy-Pets ohne Template und unentdeckte Index-Einträge erhalten einen prozeduralen Paw- beziehungsweise `?`-Fallback.

Alle **161 Welt-Meshes bleiben `HasSkinnedMesh = true` mit allen 3.563 Bones**. Der Owner-Meldewert `PortraitError: LightEnergy is not a valid member of ViewportFrame` bewies dagegen, dass die ungültige Zuweisung `viewport.LightEnergy = 1.25` **vor der Template-Verarbeitung** den `pcall`-Fallback mit `?` auslöste; die Bones waren nicht die nachgewiesene Ursache. Diese Zuweisung ist entfernt und der Textur-Fallback verwendet jetzt die korrekte Property `TextureID`. Der aktuelle Pfad `createStaticPortraitMesh` erzeugt weiterhin ausschließlich für die UI ein neues **`Part + SpecialMesh`**: `MeshType = FileMesh`, autoritative `MeshId` und `ColorMap` als `TextureId`, prozeduraler Tint über `VertexColor`, konfigurierte `AnimalVariants.Size` und die relative Original-`CFrame` aus `model:GetPivot():ToObjectSpace(sourceMesh.CFrame)`. Das statische Modell benötigt keine Bones und verändert weder Welt-Pets noch exportierte Templates oder VFX.

Der Portrait-Hintergrund bleibt dunkles InnerDark, Ambient/LightColor sind weiß und die Lichtrichtung ist normalisiert. Es gibt keine `LightEnergy`-Zuweisung mehr. Die Kamera verwendet `portrait:GetBoundingBox()` nicht mehr mit einem pauschalen Faktor **2,4**. `PortraitMath.getCameraDistance` projiziert alle acht Ecken gegen **FOV 32**, das tatsächliche oder aus der UDim2-Größe abgeleitete Viewport-Seitenverhältnis und **0,82 Margin**; ein Near-Padding verhindert eine Kamera innerhalb der Bounds. Repliziert werden `PortraitBounds`, `PortraitDistance`, `PortraitAspectRatio` und `PortraitMargin`. Die Tests prüfen die Owl-Maße sowie alle **42 Tiere / 167 Varianten** gegen vier unterschiedliche Karten-/Listen-Seitenverhältnisse einschließlich eines schmalen Viewports. `PortraitMaterial = StaticSpecialMesh` diagnostiziert den erfolgreichen Pfad. `PetCardRoot` und das neue content-abhängige `hasContent` verhindern generische Overlay-Fehler; der `pcall`-Fallback bleibt für fehlende, ungültige oder weiterhin fehlschlagende Templates erhalten. `validate_inventory_auto_turret.py` prüft in Source und Built-Place zusätzlich die realen Goldfish-/Owl-Base-Templates einschließlich `HasSkinnedMesh` und Bones sowie den eingebauten `StaticSpecialMesh`-Pfad.

## Options und Audio-Regler

Das Optionsfenster besitzt einen scrollbaren `SettingsContent`-Bereich und wird über `UIStyleClient.fitPanelToViewport(settingsPanel, 600, 620, 0.86, 0.86)` begrenzt. **Music Volume** und **Sound Effects Volume** sind unabhängige sessionlokale Kanäle mit Slider, Prozentanzeige, −/+-Buttons in **5-%-Schritten** und eigenem **ON/OFF**-Schalter. Standard sind **100 % und Enabled = true**, damit die bisherigen individuellen Sound-Volumes unverändert bleiben.

`AudioSettingsClient` erzeugt zwei lokale `SoundGroup`-Instanzen unter `SoundService` und initialisiert vor `TurretClient`, `GameHudClient` und `MusicClient`. Es erfasst vorhandene und spätere Sounds in **`SoundService` und `Workspace`**; `BackgroundMusic_1/2` werden als Music klassifiziert, Combo-, Turret- und `CannonShotSound` als SFX. Die Gruppenlautstärke multipliziert die vorhandenen Basis-Volumes. ON/OFF setzt nur die effektive Gruppenlautstärke auf 0, ohne Sliderwerte zu löschen, Sounds zu stoppen oder die Musikposition beziehungsweise `Ended`-Sequenz zu verändern. Es gibt keine Remotes, DataStore-Felder oder Server-Änderungen. `tests/AudioSettingsMath.spec.lua` und `scripts/validate_audio_settings.py` sichern Mathematik, Kategoriezuordnung, Init-Reihenfolge und UI-Verträge; der Validator läuft in CI vor und nach dem Build.

## Verifikation

Aktuell lokal verifiziert:

- **329 Standalone-Tests**, davon fünf `UIThemeConfig`-Tests, erweiterte `UIAssetConfig`-Tests für 28 Icons sowie InterfaceShellMath-, ComboMath-, BossMath- und RemoteSchemas-Tests.
- **143 kompilierte Luau-Dateien**, Luau-LSP Exit `0`, StyLua grün.
- Selene **0 Errors** bei 3.069 erlaubten Warnungen und **0 Parse Errors**.
- **519 Requires ohne fehlende Referenz** (`282` script-relative / `237` shared / `21` client-init); Remote-Wiring weiterhin **40 / 24 / 24 / 16 / 24**.
- `REFERENCE_UI_OK version=2 colors=exact icons=28 navigation=76x76 grids=inventory,fusion,shop,recycle headers=floating quest_tabs=4 contrast=white refit=true menu_coverage=8 card_layers=true inventory_bottom=true content_safe=true static_portrait=true built=true`.
- Alle **17 Source-Validatoren** und **16 place-fähigen Repository-Validatoren** grün, einschließlich `COMBO_HUD_OK hierarchy=ComboHudGui/ComboBar rich_text=true clip_timer=true smooth=true hit_pop=true low_time=true zero_hidden=true api=true ticks=7 sparkles=4 procedural=true built=true`.
- `INVENTORY_AUTO_TURRET_OK ... content_safe=true static_portrait=true templates=goldfish+owl built=true` bestätigt denselben Export.
- Rojo-Build mit **11.963.897 Bytes**; English-, Leaderboard-, Boss-Egg-, GDD-Completion-, Combo-Rotation-, Combo-HUD-, Cannon-Audio-, Music-, Audio-Settings-, Boss-Visuals-, Armor-Presentation-, Weakspot-Presentation-, Reference-UI- und Inventory-/Auto-Turret-Follow-up-Validatoren mit `built=true`, Animal-Scaling zusätzlich erfolgreich gegen denselben Built-Place.

CI führt `python3 scripts/validate_reference_ui.py` und `python3 scripts/validate_inventory_auto_turret.py` vor dem Build sowie beide Skripte mit `--place /tmp/ColossusHatch.rbxlx` nach dem Build aus. Der Follow-up-Validator sichert zusätzlich den ausgewählten Podest-Kontext, die statischen SpecialMesh-Portraits mit realen Goldfish-/Owl-Skinned-Mesh-Fixtures, content-sichere Highlights und die finale weiße Button-Schrift, sechs Damage-/Speed-Stufen, totale Speed-Multiplikatoren und die kostenlos enthaltene Speed-Stufe 1. Der Validator prüft zusätzlich die 28 Glyph-Fallbacks, acht Menü-Clients und sechs Tab-Familien, die feste weiße Button-Schrift, deaktivierte Button-Textkonturen, Karten-ZIndex-Ebenen, Bounding-Box-Kameras, RenderStep-Viewports, die BAG-Abstandsgeometrie, entkoppelte Fokus-Strokes und die Quest-/PetIndex-Push-Verdrahtung ohne generisches State-Polling. `scripts/validate_combo_rotation.py` und `scripts/validate_combo_hud.py` laufen in beiden Phasen und sichern Rotation, Damage-Scope, Pet-Ziele, State-Felder, freigegebene Nicht-PSE-Audio-IDs sowie ComboBar-Hierarchie, RichText, Clip-Timer, Ticks, Sparkles, Smoothing, Hit-Pop, Low-Time-Warnung, API, `zero_hidden=true` und die einfache Bottom-Anchor-Position. `scripts/validate_boss_visuals.py` prüft zusätzlich fünf Weakspots mit Zwei-Treffer-Respawn, acht Armor-Platten mit 3–8 aktiven Stufen, halb große flache Träger, skalierten Radius, 0-Schaden-Blocks, Crit-/BLOCKED-Popups und `combo_zero_hidden=true` in Source und Built-Place.

## Offene Abnahme

Roblox Studio und physische Geräte sind in der Linux-Sandbox nicht verfügbar. Offen bleiben insbesondere die vollständigen, zentrierten statischen SpecialMesh-Portraits ohne abgeschnittene Ausschnitte, das verschwundene graue Tab-Overlay und die echte EditableImage-/Glyph-Darstellung auf der verwendeten Roblox-Version, Icon-Erkennbarkeit, FredokaOne-Textmetriken, Bevel-/ZIndex-Verhalten, Floating-Header- und Close-Button-Abstände, Grid- und Scroll-Layouts auf Desktop/Mobile/Gamepad, Viewport-Kamerawinkel sowie Instance Count, Speicher und FPS mit großen Inventaren und mehreren Spielern. Auch die sichtbare Rahmenstabilität während echter Boss-Schaden-, Quest- und Gamepad-Wechsel muss auf Geräten bestätigt werden. Die ComboBar muss in der laufenden Sitzung bei **geschlossenem oder seitlich verschobenem Asset Manager** geprüft werden; dieser Studio-Dock überdeckte sie zuvor. Combo-Rotation, alle fünf Weakspot-Ringe mit Zwei-Treffer-Respawn und skaliertem Trefferadius, die 3–8 comboabhängig aktiven Armor-Platten, CRIT-/BLOCKED-Popups, die Okklusion durch die Ei-Rückseite, Welds/Mitrotation, goldene Speed-Ringe über 1,2× und die ComboBar einschließlich RichText-Lesbarkeit, Clip-Timer, sieben Ticks, Sparkles, Hit-Pop, Low-Time-Puls sowie dem Ein-/Ausblenden bei aktivem Combo, x0 und Timeout müssen in Studio und auf Geräten geprüft werden. Die tatsächliche Wiedergabe, der Loop-Übergang ab 2,0×, das Pitch-Verhalten und der Mix der konfigurierten Sounds bleiben ebenfalls offen. Statische und Built-Place-Prüfungen ersetzen diese visuelle, akustische und performancebezogene Abnahme nicht.

Lokaler Build:

```bash
rojo build default.project.json -o ColossusHatch.rbxlx
```

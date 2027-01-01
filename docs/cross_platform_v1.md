# Cross-Platform UI/UX v1 — Sprint 6

Dieses Dokument ergänzt `docs/GDD.md` um die umgesetzten Desktop-, Mobile- und Gamepad-Verbesserungen aus GDD 2 und Sprint 6. Das Master-GDD bleibt unverändert. Alle neuen Angaben sind Slice-Defaults, keine nachträglich in das GDD hineingelesenen Zitate.

## Touch-Weakspot-Assist

- `GameConfig.Turret.TouchWeakspotAssistRadius = 0.35` legt den Assist-Radius als **35 % der kleineren Viewport-Dimension** um die Bildmitte fest.
- Nur wenn `UserInputService.TouchEnabled` aktiv ist und der State einen `weakspotPosition` enthält, projiziert `TurretClient` diesen vorhandenen Server-Anker mit `camera:WorldToViewportPoint` in den Screen.
- Liegt der sichtbare Weakspot innerhalb des Radius, verwendet der Touch-Schuss genau diese replizierte Position. Andernfalls bleiben der normale Kamera-Raycast und die bisherige Layer-Projektion unverändert.
- `CrossPlatformMath.isWeakspotAssistActive` kapselt Sichtbarkeit, endliche Geometrie, Viewport-Größen und die normalisierte Distanz. Desktop und Gamepad erhalten keinen neuen Aim-Assist.
- Der Client erhält dadurch keine Damage- oder Weakspot-Autorität: `CannonService` prüft weiterhin Payload, Sitz, aktive Schicht, Ellipsoid, Distanz, Sichtlinie, Cooldown und den Weakspot-Abstand serverseitig.

## Hotkeys 1–5 (1 frei)

Die Tastenbelegung ist ein dokumentierter Slice-Standard:

| Taste | Aktion | Zugangsregel |
| --- | --- | --- |
| **1** | **Frei – keine Aktion** | Inventar ausschließlich über `I`, Gamepad **Y**, Backpack oder Pet-Sockel |
| **2** | Marktplatz öffnen/schließen | Nur in der bisherigen Marktplatz-Nähe (`PromptDistance + 2`) |
| **3** | Fusionslab öffnen/schließen | Nur in der bisherigen Fusionsstation-Nähe |
| **4** | Rebirth öffnen/schließen | Nur in der bisherigen Rebirth-Station-Nähe |
| **5** | Pet-Index öffnen/schließen | Nur in der bisherigen IndexWall-Nähe |

Die Tasten **2–5** schließen ihr jeweils zugeordnetes offenes Menü auch bei GUI-Verarbeitung; **Taste 1 hat keine Bindung**. Beim Öffnen gilt weiterhin `not gameProcessed`. `MarketplaceClient.toggleNearby` wird vom HUD und von Taste 2 gemeinsam verwendet. Fusion, Rebirth und Pet-Index bleiben optional über ihre vorhandenen `InitGuard`-Blöcke initialisiert. Serverseitige Aktions-, Distanz-, Coins- und Fortschrittsprüfungen bleiben unverändert; die Hotkeys erzeugen keine neuen Remotes oder Payloads.

## UI-Shell und kompaktes HUD

- `HudShellClient` bündelt links **Backpack**, **Collection**, **Quests · bald** und **Shop** mit den verifizierten Berry-Icons **Inventory**, **Leaderboard**, **Quests** und **Shop**. Unten mittig steht nur eine schmale Auto-Status-Textzeile ohne `ToolToolbar` oder Slots; unten rechts öffnet **Options** mit Settings-Icon die vorhandenen Einstellungen. Coins, Gems-Platzhalter und Schließen-Buttons verwenden ebenfalls die zugeordneten Pack-Icons.
- Die Einstellung **Kompaktes HUD** blendet `MainNavigation`, `AutoStatus` und `Options` aus. Im kompakten Modus erscheint `CompactNavigation` mit **MENÜ** und stellt sie durch `settings.Compact = false` wieder her.
- Während eines gültigen Turret-Sitzes blendet `applyActionVisibility` Navigation, Auto-Status, Options und `CompactNavigation` aus. Coins, der deaktivierte Quest-Währungsplatzhalter, Boss-HP, Turret-HUD und modale Menüs bleiben unverändert.
- Options liegt unten rechts; Auto-Status und Toasts sind vertikal davon getrennt. Die linke Navigation skaliert bei Höhen unter 700 beziehungsweise 500 Pixeln über `UIScale` und ein `ViewportSize`-Signal.
- Der separate `InventoryToggle` bleibt ausgeblendet; das Inventar wird über **Backpack**, **I/Y** oder einen Pet-Sockel geöffnet. **Taste 1 ist frei.** `SliceDebugClient` ist standardmäßig unsichtbar und wird optional mit **F3** eingeblendet.
- Der `TurretSeat` verhindert mit `CanTouch = false` nur das ungewollte Sitzen beim Überlaufen. Der vorhandene Sitz-Prompt bleibt der bewusste alternative Weg und ist mit `ClickablePrompt = true` für Maus und Touch ausdrücklich aktiv; **E**, Prompt-Klick/Tap und Debug-Button verwenden denselben serverseitig geprüften `ToggleTurretSeat`-/`Seat:Sit`-Pfad.
- Es gibt keine Tool-Slots und keine Werkzeug-Belegung. Die Hotkeys **2 Markt, 3 Fusion, 4 Rebirth, 5 Index** bleiben unverändert; **1** löst keine Inventar-Aktion mehr aus.
- Die Einstellung gilt nur für die aktuelle Client-Session.

## Gamepad-Fokusmarkierung

- `MenuInputClient.init()` wird vor den übrigen Client-Modulen initialisiert und verfolgt `GuiService.SelectedObject` ereignisgesteuert, ohne Render- oder Heartbeat-Schleife.
- Ein ausgewählter `GuiButton` erhält einen deutlichen Cyan-`UIStroke` mit Dicke 3 und Transparenz 0. Fehlt ein Rahmen, wird temporär `SelectionFocusStroke` erzeugt.
- Beim Auswahlwechsel oder Schließen werden Farbe, Dicke, Transparenz und `Enabled` des ursprünglichen Rahmens wiederhergestellt; ein eigens erzeugter Fokus-Rahmen wird zerstört.
- Die vorhandene Gamepad-Navigation und die `AutoSelectGuiEnabled`-/`SelectedObject`-Logik der einzelnen Menüs bleiben bestehen. Die Markierung verändert keine Kamera-, Maus- oder Serverdaten.

## D-pad-Weltbelegung und Schnellzugriff

Der Owner hat die Belegungswahl an den Game Dev Agent delegiert. Der festgelegte Slice-Standard ist:

| D-pad | Aktion außerhalb geöffneter Menüs | Zugangsregel |
| --- | --- | --- |
| **Up** | Marktplatz öffnen | Nur in der bisherigen Marktplatz-Nähe (`PromptDistance + 2`) |
| **Right** | Fusionslab öffnen | Nur in der bisherigen Fusionsstation-Nähe |
| **Down** | Pet-Index öffnen | Nur in der bisherigen IndexWall-Nähe |
| **Left** | Rebirth-Fenster öffnen | Nur in der bisherigen Rebirth-Station-Nähe; der Reset bleibt eine separate Zwei-Klick-Bestätigung |

Links/rechts folgt der Weltposition von Rebirth (−X) und Fusion (+X); Up/Down priorisiert den häufigen Upgrade-Zugang vor der Sammlung. **Inventar bleibt auf I/Gamepad Y**, die Hotkeys **2–5** sowie E-/X-/Touch-Prompts bleiben zusätzlich erhalten; **Taste 1 bleibt frei**. Das D-pad schließt keine Menüs; dafür bleibt **B** zuständig.

`GamepadNavigationClient` bündelt die vier Richtungen und ruft nur registrierte Client-Handler auf. Die Weltbelegung wird ausschließlich bei aktivem Gamepad, ohne `gameProcessed`, ohne aktives `MenuInputClient`-Menü und ohne `Humanoid.SeatPart` ausgeführt. Sie verwendet `InputBegan`, aber kein `ContextActionService` und kein `Sink`: Innerhalb geöffneter Menüs kehrt der Handler sofort zurück, sodass die vorhandene `GuiService`-Navigation unverändert bleibt. Rechte/linke Sticks, Kamera, Charakterbewegung, **X/Y/B**, **R2** und das Feuern erhalten keine neuen Bindungen. Es gibt keine Kamera-, Maus- oder `Workspace.TimeScale`-Schreibzugriffe und keine Frame-Schleife.

Die Handler verwenden dieselben Nähe-Funktionen wie die Hotkeys und keine neuen Remotes oder Payloads. Erfolglose Nähe-Prüfungen erzeugen einen HUD-Hinweis; ein nicht initialisiertes optionales Modul meldet seinen Schnellzugriff als vorübergehend nicht verfügbar. Die serverseitigen Distanz-, Aktions-, Coins- und Fortschrittsprüfungen bleiben unverändert.

## Bewusst offen

- **Geräte-Abnahme:** Touch-Assist-Radius, Hotkey- und D-pad-Erreichbarkeit, Nähe-Hinweise, kompakte Darstellung, Fokus-Kontrast, unveränderte Menünavigation und Framezeit müssen auf echten Desktop-, Mobil- und Gamepad-Geräten in Roblox Studio getestet werden. Die Linux-Sandbox kann diese Laufzeit- und FPS-Prüfung nicht ersetzen.

## Verifikation

`tests/CrossPlatformMath.spec.lua` enthält sechs Tests: drei für Touch-Radius/Sichtbarkeit, Viewport-Normalisierung und ungültige Geometrie sowie drei für die vier eindeutigen D-pad-Aktionen, ungültige Richtungen/Handler und die Welt-Input-Sperren. Statische Prüfungen kontrollieren außerdem alle fünf Hotkeys und Nähe-Regeln, die optionalen Client-Guards, Aktionsleisten-/Compact-Restore, ausgeblendete Dauer-Overlays und F3-Debug, Fokus-Erzeugung/-Wiederherstellung, die vier D-pad-Registrierungen samt Nähe, fehlendes `ContextActionService`/`Sink` und unveränderte Sticks/X/Y/B/R2. Der aktuelle Stand umfasst **131 bestandene Standalone-Tests**, **81 fehlerfrei kompilierte Luau-Dateien**, **240 auflösbare Requires** (davon 107 skriptrelativ), **14 Client-Module** und einen erfolgreichen Rojo-Build mit **645.968 Bytes**; alle bisherigen Regressionstests bestehen ebenfalls.

## Owner-Follow-up – ToolToolbar entfernt

- Die obige Sprint-6-Verifikation ist historisch. Für die aktuelle Shell gilt: **Taste 1 ist frei**, Inventar öffnet über **I/Y**, Backpack oder Pet-Sockel, die Hotkeys **2–5** bleiben unverändert und es existiert keine `ToolToolbar` mehr.
- Der Auto-Status bleibt als schmale Textzeile ohne Panel oder Input-Handler erhalten. Options liegt wieder direkt unten rechts.
- Follow-up verifiziert: **91 kompilierte Luau-Dateien**, **163 Standalone-Tests**, Analyzer Exit `0`, **320 Requires ohne fehlende Referenz**, bestandene UI-/Layout-/Static-World-Checks und Rojo-Build mit **1.061.256 Bytes**. Die gebaute Place enthält keine `ToolToolbar`-/`ToolSlot_`-Instanzen.

## Owner-Follow-up – Berry-Icons und zentriertes Nature-Layout

- Die Navigation verwendet jetzt die direkt aus dem Berry-RBXM verifizierten Icons; **Taste 1 bleibt frei**, I/Y und Hotkeys 2–5 sind unverändert und weiterhin existiert keine ToolToolbar.
- Die Service-Stationen liegen auf einem 60-Studs-Ring um Z = 25; die orientierte Prüfung einschließlich Natur und Index-Konsole besteht mit 6,20 Studs minimalem Service-/Spieler-Abstand.
- Aktueller Follow-up: **96 kompilierte Luau-Dateien**, **168 Standalone-Tests**, Analyzer Exit `0`, **333 Requires ohne fehlende Referenz** und Rojo-Build mit **2.266.595 Bytes**. Die gebaute Place enthält 25 NatureDecor-Modelle, 19 Templates und keine `ToolToolbar`-/`ToolSlot_`-Instanzen.
- Die visuelle Icon-, Natur-, Prompt-, Geräte- und FPS-Abnahme bleibt offen; Details stehen in `docs/ui_shell_v1.md`, `docs/nature_decor_v1.md` und `tasks/ui-shell.md`.

## Studio-Kompatibilitätsfix – Nature-RBXMX

- Der Generator entfernt die leeren Legacy-`SolidMeshHolder`-`NetAssetRef` aus 26 Templates und 36 Platzierungen und kopiert alle fünf noch referenzierten SharedString-Definitionen in die Deko-Ausgabe. Die 62 tatsächlichen Union-`Content`-Asset-URIs bleiben unverändert.
- Stand nach dem Studio-Kompatibilitätsfix: Rojo-Build mit **2.271.952 Bytes**, **323 SharedString-Referenzen**, **0 fehlende Definitionen** und **0 `NetAssetRef`**.

## Owner-Follow-up – Solo-Ei-Achse und Skalierung

- `Slots.FormationCenterX = 0` zentriert die Podestreihen für die aktuelle Solo-Ansicht exakt zwischen Main- und Eggplattform. Die Slots verwenden 0,5× Skalierung und 6 Studs Abstand; Turret, HatchConsole und Marketplace verwenden 2×.
- Aktueller Stand: **174 Standalone-Tests**, **96 kompilierte Luau-Dateien**, **335 Requires ohne fehlende Referenz** und Rojo-Build mit **2.273.226 Bytes**. Minimaler Service-/Formationsabstand **7,745 Studs**, Naturabstand **2,60875 Studs**. Das Mehrspieler-Formation-Layout und die visuelle Geräteabnahme bleiben offen.

## Owner-Follow-up – Mehrspieler-Ringe und HatchConsole

- Jeder Turret besitzt einen lokalen Frame zum Ei und zehn Podeste auf einer Ellipse mit **30 × 10 Studs Radius**, fünf links und fünf rechts. Die HatchConsole ist **3×** skaliert und steht **16 Studs** auf derselben Achse vor dem Turret. Turret und Marketplace bleiben 2×; die Turret-Reihen verwenden Spaltenabstände **120/120/180/120**.
- Aktueller Stand: **176 Standalone-Tests**, **96 kompilierte Luau-Dateien**, **335 Requires ohne fehlende Referenz** und Rojo-Build mit **2.283.006 Bytes**. Die 96 Einzel-Footprints ergeben **1,832533 Studs** minimalen Eigenabstand, **8,417349 Studs** zwischen Spielern, **5,266229 Studs** Service-/Spielerabstand, **2,60875 Studs** Naturabstand und **167,768994 Studs** maximalen Radius. Visuelle Geräte- und echte Mehrspieler-Abnahme bleiben offen.

## Owner-Follow-up – Quests und kompakte Navigation

- Die sichtbaren Buttons heißen **BAG / INDEX / QUESTS / SHOP** und die Navigation ist von 196 auf **156 Pixel** reduziert. Inventar und Pet-Index verwenden dieselben kurzen Titel. Die Anzeige unter Coins heißt **GEMS** und zeigt den echten Serverwert.
- `QuestClient` bietet aktive Daily-/Weekly-/Normal-Tabs mit Fortschrittsbalken und Claims über `MenuInputClient`. Neun serverseitige Quests belohnen vorhandene Coins, Shards und Gems; Daily resetet täglich um 00:00 UTC, Weekly montags, Normal bleibt persistent.
- Aktueller Stand: **187 Standalone-Tests**, **101 kompilierte Luau-Dateien**, **361 Requires ohne fehlende Referenz** und Rojo-Build mit **2.317.753 Bytes**. DataStore v3, fünf autoritative Fortschritts-Hooks und atomare Claims sind durch Unit- und statische Prüfungen abgedeckt. Visuelle Geräte-, echte DataStore- und Mehrspieler-Abnahme bleiben offen. Details stehen in `docs/quests_v1.md`.

## Owner-Follow-up – Viewport-sicherer SHOP

- Die Navigation verwendet maximal **140 Pixel** Breite, **16 Pixel** Außenabstand und 2 Pixel Button-Inset. `InterfaceShellMath.getNavigationWidth` begrenzt die Breite auf schmalen Viewports; zentrierte Labels mit `TextScaled` verhindern abgeschnittene rechte Ränder und reduzieren den bisherigen Leerraum.
- **SHOP** öffnet über `MarketplaceClient.toggleShop` ortsunabhängig **ROBUX & PASSES**. Der Marktplatz an **E/Taste 2** besitzt nur noch **TURRET** und **PET-SOCKEL**. Für Store-Prompts entfällt die Marktplatz-Distanz; Offer-, Kontext-, Ownership-, Cooldown-, Store-ID- und Receipt-Prüfungen bleiben serverseitig.
- Aktueller Stand: **188 Standalone-Tests**, **101 kompilierte Luau-Dateien**, **362 Requires ohne fehlende Referenz** und Rojo-Build mit **2.320.211 Bytes**. Reale Store-IDs, Prompt-Käufe und die visuelle Geräteabnahme bleiben offen.

## Aktueller Nachtrag – Hauptinsel- und Stationslayout

Dieser Nachtrag ist für das aktuelle Layout maßgeblich; die älteren Follow-up-Abschnitte oben bleiben als historischer Verlauf unverändert. Die acht Turrets stehen in zwei Viererreihen bei **Z = −87/−12** und **X = −100/−33,333333/33,333333/100** auf dem rechteckigen **266 × 134** Hof mit Zentrum **Z = −49** und Top **Y = 6**. Die Pads messen **56 Studs Durchmesser**. Die Formationen verwenden **26 × 10 Studs** und **56,51 Studs** Gesamtbreite; Turret skaliert weiter **2×**, Marketplace jetzt **1×**, HatchConsole **3×**. Die Stationen liegen bei **Marketplace −65/65 (180°), Fusion −130/60 (−90°), Recycle 50/136 (0°), Rebirth 130/60 (90°), PetIndex −50/136 (0°) und Leaderboard 55/65 (180°)**. Index und Recycler zeigen zur Querstraße bei **Z = 110**, ihre Fronten bei **Z = 114** ersetzen die beiden unteren Diagonalwege; es verbleiben **sieben Wegesegmente**. Hotkeys, D-pad-Zuordnung, Nähe-Guards, modale Eingabe und alle Spielregeln bleiben unverändert.

> **Historischer Messstand vor dem Live-QA-Fix-Paket:** Die globalen Gesamtwerte im folgenden Absatz bleiben unverändert als Verlauf erhalten. Aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md); die Layout- und Contract-Angaben bleiben erhalten.

Damals verifiziert waren **336 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.040 Warnungen**, StyLua, **517 Requires**, alle **17 Source-/16 Built-Validatoren** und ein Rojo-Build mit **11.967.835 Bytes**. Die minimalen orientierten Abstände betragen **1,441719 Studs** innerhalb einer Formation, **9,994415** zwischen Spielern, **41,524774** Service/Spieler und **2,311011** Gallery-Bridge/Nature. Details stehen in [`main_station_layout_v1.md`](main_station_layout_v1.md). Gezielte Studio-QA über MCP ist teilweise erfolgt; die vollständige visuelle Studio-/Geräteabnahme und echte Mehrspieler-Abnahme bleiben offen.

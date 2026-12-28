# Sprint 6 — UI/UX Cross-Platform

GDD-Referenz: Zielgruppen/Plattformen und Sprint 6 „UI/UX Cross-Platform“. Vorhandene Desktop-, Touch- und Gamepad-Pfade werden erweitert, ohne die server-autoritative Ziel-, Distanz- und Aktionsprüfung zu verlagern.

## Tickets

### CH-035 — Touch-Assist, Hotkeys, Compact-UI und Gamepad-Fokus

- [x] Touch-Weakspot-Assist mit `TouchWeakspotAssistRadius = 0.35` relativ zur kleineren Viewport-Dimension und ausschließlicher Verwendung des replizierten `weakspotPosition` implementieren.
- [x] Normale Raycast-/Layer-Projektion außerhalb des Assist-Radius sowie Desktop und Gamepad unverändert lassen; serverseitige Ellipsoid-, Distanz-, Sichtlinien-, Cooldown- und Weakspot-Prüfung nicht verändern.
- [x] Slice-Hotkeys festlegen und umsetzen: **1 Inventar, 2 Marktplatz, 3 Fusion, 4 Rebirth, 5 Pet-Index**; Stationsmenüs nur in bisheriger Nähe öffnen und zugeordnete Menüs mit derselben Taste schließen.
- [x] `MarketplaceClient.toggleNearby` vom HUD und Hotkey gemeinsam verwenden; Fusion-, Rebirth- und Pet-Index-InitGuard-Isolierung unverändert lassen.
- [x] Kompaktes HUD blendet jetzt `Navigation` und `Offers` aus; `CompactNavigation` mit **MENÜ** stellt beide wieder her.
- [x] `MenuInputClient` markiert `GuiService.SelectedObject` ereignisgesteuert mit Cyan-`UIStroke` und stellt beim Wechsel/Schließen Farbe, Dicke, Transparenz und `Enabled` wieder her; keine Frame-Schleife.
- [x] Drei `CrossPlatformMath`-Tests für Radius/Sichtbarkeit, Viewport-Normalisierung und ungültige Geometrie sowie statische Sprint-6-Prüfungen ergänzen.
- [ ] Studio-Test für Touch-Assist an/außerhalb des Radius, alle Hotkeys und Nähe-Ablehnungen, Compact-Restore und Gamepad-Fokus auf echten Geräten.

### CH-036 — D-pad-Weltbelegung und Schnellzugriff

- [x] Owner hat die Belegungswahl delegiert; Slice-Standard: **Up Marktplatz, Right Fusion, Down Pet-Index, Left Rebirth**. Inventar bleibt auf **1/I/Y**, alle bisherigen Zugänge bleiben erhalten.
- [x] `GamepadNavigationClient` führt die Weltaktionen nur bei aktivem Gamepad, ohne `gameProcessed`, ohne offenes Menü und ohne Sitzbelegung aus; alle Stationen behalten ihre bisherigen Nähe-Regeln.
- [x] Kollisionsprüfung gegen Kamera, Charakterbewegung, Sticks, Gamepad-X/Y/B/R2 und modale Navigation bestanden; keine `ContextActionService`-/`Sink`-Bindung, keine Kamera-/Maus-/TimeScale-Schreibzugriffe und keine Frame-Schleife.
- [x] Innerhalb geöffneter Menüs bleibt die vorhandene `GuiService`-Navigation unverändert; **B** schließt weiterhin, das D-pad schließt nicht.
- [x] Nähe-Feedback über das vorhandene HUD, drei neue `CrossPlatformMath`-Tests und statische Sprint-6-Prüfungen ergänzt.
- [ ] Studio-Test der vier Weltaktionen, Nähe-Ablehnungen, Sitzsperre und unveränderten Menünavigation auf einem echten Gamepad.

### CH-037 — Cross-Platform-Geräteabnahme

- [ ] Desktop: Maus, Linksklick/Halten, F/R2-Alternativen, Hotkeys 1–5, Rechtsklick-Kamera und Menü-Rückgabe prüfen.
- [ ] Mobil: großen FEUER-Button, Weakspot-Assist, Compact-Navigation und sichtbare Spielfläche auf verschiedenen Viewport-Größen prüfen.
- [ ] Gamepad: R2, rechter Stick, vier D-pad-Weltaktionen samt Nähe/Sitzsperre, D-pad-Navigation in Menüs, Fokus-Kontrast sowie B/X/Y-Aktionen und Menüwechsel prüfen.
- [ ] Framezeit und Eingabe-Latenz mit 1/2/4/8 Spielern gegen 60 FPS Desktop und 30–45 FPS mobil messen.

## Verifikation CH-035

- [x] 110 Standalone-Tests mit der Luau-CLI, davon drei neue `CrossPlatformMath`-Tests.
- [x] Luau-Syntaxcheck für 69 Source-/Testdateien und `git diff --check`.
- [x] Sprint-6-Static-Check: Touch-Assist und Normalisierung, fünf Hotkeys mit Nähe-Regeln, unveränderte optionale Guards, Compact-Restore und Fokus-Restore ohne Frame-Schleife.
- [x] Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx` mit 549.359 Bytes; 196 Requires auflösbar, davon 82 skriptrelativ; 13 Client-Module und 13 direkte Client-Init-Requires.
- [x] Alle bisherigen Interaktions-, Layout-, Modal-, Rebirth-, Pet-Index-, Leaderboard-, Juice-, Evolution- und Join-Intro-Prüfungen bestanden; `docs/GDD.md` blieb unverändert.
- [x] Secret-Scan über alle 23 geänderten/neuen Dateien ohne Befund.
- [ ] Roblox-Studio- und echte Geräte-Tests; in der Linux-Sandbox nicht verfügbar.

## Verifikation CH-036

- [x] 113 Standalone-Tests mit der Luau-CLI, davon sechs `CrossPlatformMath`-Tests einschließlich drei neuer D-pad-Tests.
- [x] Luau-Syntaxcheck für 70 Source-/Testdateien und `git diff --check`.
- [x] Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx` mit 555.401 Bytes; 205 Requires auflösbar, davon 89 skriptrelativ; 14 Client-Module und 14 direkte Client-Init-Requires.
- [x] Statische D-pad-Prüfung: vier Registrierungen und Nähe-Regeln, Menü-/Sitzsperre, kein `ContextActionService`/`Sink`, keine neuen Stick-/X/Y/B/R2-Bindungen, keine Kamera-/Maus-/TimeScale-Zugriffe und keine Frame-Schleife.
- [x] Alle bisherigen Interaktions-, Layout-, Modal-, Rebirth-, Pet-Index-, Leaderboard-, Juice-, Evolutions-, Join-Intro-, Trait- und CH-035-Prüfungen bestanden; `docs/GDD.md` blieb unverändert.
- [x] Secret-Scan über alle 19 geänderten/neuen CH-036-Dateien ohne Befund.

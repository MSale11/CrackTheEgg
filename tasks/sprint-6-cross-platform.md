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

- [ ] Owner-Belegung für D-pad **Up/Down/Left/Right außerhalb geöffneter Menüs** festlegen: welche Stationen oder Schnellaktionen auf den vier Richtungen liegen sollen.
- [ ] Erst nach dieser Festlegung Implementierung und Kollisionsprüfung gegen Kamera, Charakterbewegung, vorhandene Gamepad-Y/X/B-Aktionen und modale Navigation vornehmen.
- [ ] Innerhalb geöffneter Menüs bleibt die vorhandene `GuiService`-Navigation unverändert; keine eigenmächtig erfundene Weltbelegung einführen.

### CH-037 — Cross-Platform-Geräteabnahme

- [ ] Desktop: Maus, Linksklick/Halten, F/R2-Alternativen, Hotkeys 1–5, Rechtsklick-Kamera und Menü-Rückgabe prüfen.
- [ ] Mobil: großen FEUER-Button, Weakspot-Assist, Compact-Navigation und sichtbare Spielfläche auf verschiedenen Viewport-Größen prüfen.
- [ ] Gamepad: R2, rechter Stick, D-pad-Navigation in Menüs, Fokus-Kontrast sowie B/X/Y-Aktionen und Menüwechsel prüfen.
- [ ] Framezeit und Eingabe-Latenz mit 1/2/4/8 Spielern gegen 60 FPS Desktop und 30–45 FPS mobil messen.

## Verifikation CH-035

- [x] 110 Standalone-Tests mit der Luau-CLI, davon drei neue `CrossPlatformMath`-Tests.
- [x] Luau-Syntaxcheck für 69 Source-/Testdateien und `git diff --check`.
- [x] Sprint-6-Static-Check: Touch-Assist und Normalisierung, fünf Hotkeys mit Nähe-Regeln, unveränderte optionale Guards, Compact-Restore und Fokus-Restore ohne Frame-Schleife.
- [x] Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx` mit 549.359 Bytes; 196 Requires auflösbar, davon 82 skriptrelativ; 13 Client-Module und 13 direkte Client-Init-Requires.
- [x] Alle bisherigen Interaktions-, Layout-, Modal-, Rebirth-, Pet-Index-, Leaderboard-, Juice-, Evolution- und Join-Intro-Prüfungen bestanden; `docs/GDD.md` blieb unverändert.
- [x] Secret-Scan über alle 23 geänderten/neuen Dateien ohne Befund.
- [ ] Roblox-Studio- und echte Geräte-Tests; in der Linux-Sandbox nicht verfügbar.

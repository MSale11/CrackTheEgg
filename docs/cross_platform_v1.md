# Cross-Platform UI/UX v1 — Sprint 6

Dieses Dokument ergänzt `docs/GDD.md` um die umgesetzten Desktop-, Mobile- und Gamepad-Verbesserungen aus GDD 2 und Sprint 6. Das Master-GDD bleibt unverändert. Alle neuen Angaben sind Slice-Defaults, keine nachträglich in das GDD hineingelesenen Zitate.

## Touch-Weakspot-Assist

- `GameConfig.Turret.TouchWeakspotAssistRadius = 0.35` legt den Assist-Radius als **35 % der kleineren Viewport-Dimension** um die Bildmitte fest.
- Nur wenn `UserInputService.TouchEnabled` aktiv ist und der State einen `weakspotPosition` enthält, projiziert `TurretClient` diesen vorhandenen Server-Anker mit `camera:WorldToViewportPoint` in den Screen.
- Liegt der sichtbare Weakspot innerhalb des Radius, verwendet der Touch-Schuss genau diese replizierte Position. Andernfalls bleiben der normale Kamera-Raycast und die bisherige Layer-Projektion unverändert.
- `CrossPlatformMath.isWeakspotAssistActive` kapselt Sichtbarkeit, endliche Geometrie, Viewport-Größen und die normalisierte Distanz. Desktop und Gamepad erhalten keinen neuen Aim-Assist.
- Der Client erhält dadurch keine Damage- oder Weakspot-Autorität: `CannonService` prüft weiterhin Payload, Sitz, aktive Schicht, Ellipsoid, Distanz, Sichtlinie, Cooldown und den Weakspot-Abstand serverseitig.

## Hotkeys 1–5

Die Tastenbelegung ist ein dokumentierter Slice-Standard:

| Taste | Aktion | Zugangsregel |
| --- | --- | --- |
| **1** | Inventar öffnen/schließen | Wie bisher über `I` und Gamepad **Y** überall verfügbar |
| **2** | Marktplatz öffnen/schließen | Nur in der bisherigen Marktplatz-Nähe (`PromptDistance + 2`) |
| **3** | Fusionslab öffnen/schließen | Nur in der bisherigen Fusionsstation-Nähe |
| **4** | Rebirth öffnen/schließen | Nur in der bisherigen Rebirth-Station-Nähe |
| **5** | Pet-Index öffnen/schließen | Nur in der bisherigen IndexWall-Nähe |

Die Zahlentasten schließen ihr jeweils zugeordnetes offenes Menü auch bei GUI-Verarbeitung. Beim Öffnen gilt weiterhin `not gameProcessed`. `MarketplaceClient.toggleNearby` wird jetzt vom HUD und vom Hotkey gemeinsam verwendet. Fusion, Rebirth und Pet-Index bleiben optional über ihre vorhandenen `InitGuard`-Blöcke initialisiert. Serverseitige Aktions-, Distanz-, Coins- und Fortschrittsprüfungen bleiben unverändert; die Hotkeys erzeugen keine neuen Remotes oder Payloads.

## Einklappbare Seitennavigation

- Die Einstellung **Kompaktes HUD** blendet jetzt sowohl `Navigation` als auch `Offers` aus, nicht mehr nur die Vorteilskarte.
- Im kompakten Modus erscheint der kleine Button `CompactNavigation` mit der Beschriftung **MENÜ**. Er stellt die vollständige Navigation durch `settings.Compact = false` wieder her.
- Branding, Coins, Boss-HP, Turret-HUD und modale Menüs bleiben sichtbar. Die Einstellung gilt wie bisher nur für die aktuelle Client-Session.

## Gamepad-Fokusmarkierung

- `MenuInputClient.init()` wird vor den übrigen Client-Modulen initialisiert und verfolgt `GuiService.SelectedObject` ereignisgesteuert, ohne Render- oder Heartbeat-Schleife.
- Ein ausgewählter `GuiButton` erhält einen deutlichen Cyan-`UIStroke` mit Dicke 3 und Transparenz 0. Fehlt ein Rahmen, wird temporär `SelectionFocusStroke` erzeugt.
- Beim Auswahlwechsel oder Schließen werden Farbe, Dicke, Transparenz und `Enabled` des ursprünglichen Rahmens wiederhergestellt; ein eigens erzeugter Fokus-Rahmen wird zerstört.
- Die vorhandene Gamepad-Navigation und die `AutoSelectGuiEnabled`-/`SelectedObject`-Logik der einzelnen Menüs bleiben bestehen. Die Markierung verändert keine Kamera-, Maus- oder Serverdaten.

## Bewusst offen

- **D-pad-Weltbelegung:** Außerhalb geöffneter Menüs ist nicht festgelegt, welche Station oder Schnellaktion auf D-pad Up/Down/Left/Right liegen soll. Eine eigene Belegung könnte Kamera, Bewegung oder Menünavigation kollidieren und wird deshalb nicht eigenmächtig eingeführt. Innerhalb der Menüs bleibt die vorhandene Gamepad-Navigation unverändert.
- **Geräte-Abnahme:** Touch-Assist-Radius, Hotkey-Erreichbarkeit, kompakte Darstellung, Fokus-Kontrast und Framezeit müssen auf echten Desktop-, Mobil- und Gamepad-Geräten in Roblox Studio getestet werden. Die Linux-Sandbox kann diese Laufzeit- und FPS-Prüfung nicht ersetzen.

## Verifikation

`tests/CrossPlatformMath.spec.lua` enthält drei Tests für Radius und Sichtbarkeit, Normalisierung durch die kleinere Viewport-Dimension sowie ungültige Geometrie. Statische Prüfungen kontrollieren außerdem alle fünf Hotkeys und Nähe-Regeln, die optionalen Client-Guards, Compact-Restore, Fokus-Erzeugung/-Wiederherstellung und das Fehlen einer Fokus-Frame-Schleife. Der aktuelle Stand umfasst **110 bestandene Standalone-Tests**, **69 fehlerfrei kompilierte Luau-Dateien**, **196 auflösbare Requires** und einen erfolgreichen Rojo-Build mit **549.359 Bytes**; alle bisherigen Regressionstests bestehen ebenfalls.

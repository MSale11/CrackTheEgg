# Geschütz-Evolution v1 — Caliber-basierte Optik-Stufen

Dieses Dokument ergänzt `docs/GDD.md` um die owner-freigegebene Slice-Umsetzung der visuellen Geschütz-Evolutionsstufen. Das Master-GDD bleibt unverändert.

## Verbindliche Regel

Die Evolutionsstufe und die normale Tracer-Farbe werden ausschließlich aus dem persistenten serverseitigen **`cannon.caliber`**-Level abgeleitet. FireRate, ShellBreaker, AutoFire, Pets, Rebirths und Client-Angaben beeinflussen die Optik-Stufe nicht. Schaden, Upgrade-Kosten und das Caliber-Maxlevel 15 bleiben unverändert. Die separat freigegebenen Starter-/Super-Cannon-Skins aus Sprint 7 sind ein optionales Körper-Overlay und verändern weder diese Stufe noch ihre Schwellen oder Tracer-Regel.

| Stufe | Caliber-Level | Körperfarbe / Material | Glow und Tracer | PointLight |
| --- | --- | --- | --- | --- |
| **Bronze** | 1–4 | warmes Bronze / Metal | orange-gold | Helligkeit 0,8, Reichweite 12 |
| **Stahl** | 5–9 | kühles Stahlgrau / Metal | eisblau | Helligkeit 1,4, Reichweite 16 |
| **Plasma** | 10–14 | dunkelblau / SmoothPlastic | cyan | Helligkeit 2,6, Reichweite 22 |
| **Void** | 15 | dunkelviolett / Neon | violett | Helligkeit 4, Reichweite 28 |

Die GDD-Formulierung „alle 10 Stufen“ ist mit dem gleichzeitig bestehenden Caliber-Maxlevel 15 nicht für vier erreichbare Stufen vereinbar. Der Owner hat deshalb für diesen Slice ausdrücklich die kompakten Schwellen **1–4 / 5–9 / 10–14 / 15** gewählt. Diese Ergänzung ersetzt nicht die GDD; eine spätere Rückkehr zu 10er-Schritten erfordert eine separate Balancing-Entscheidung.

## Server-Logik und Darstellung

- `CannonConfig.EvolutionStages` enthält die vier Stufen, Grenzwerte, Farben, Materialien und Lichtwerte. `CannonConfig.getEvolutionStage(level)` klemmt ungültige beziehungsweise zu große Level auf den gültigen Caliber-Bereich und liefert deterministisch genau eine Stufe.
- `TeamService.applyCannonEvolution` wendet die aus den Spielerdaten abgeleitete Stufe auf die eigene Kanone an. Die Aktualisierung erfolgt beim Join/Rejoin, nach jedem erfolgreichen Caliber-Kauf und nach dem Rebirth-Reset auf Caliber 1. Danach kann `AssetFactory.applyCannonSkin` ein verifiziertes Starter- oder Super-Cannon-Overlay auf Körper, Glow und denselben Muzzle-PointLight legen; Super Cannon hat Priorität. Ohne Skin wird die Caliber-Darstellung wiederhergestellt.
- `AssetFactory.applyCannonEvolution` verändert nur die vorhandenen Kanonen-Bauteile: `Base`, `Carriage`, `Wheel`, `Barrel`, `BarrelShroud` und `MuzzleBrake` verwenden die Körperfarbe beziehungsweise das Körpermaterial; `WheelHub`, `MuzzleGlow` und `EnergyStrip` verwenden die Glow-Farbe mit Neon-Material. Anker, Transparenz und Kollisionsregeln bleiben unverändert.
- Unter `MuzzleGlow` wird genau ein wiederverwendeter `PointLight` namens `CannonEvolutionLight` geführt. Es gibt keine Render-/Heartbeat-Schleife und keine zusätzlichen Lichter pro Schuss.
- Das Kanonenmodell repliziert die Attribute `CannonEvolution`, `CannonEvolutionMinLevel` und `CannonEvolutionMaxLevel` für Inspektion und Diagnose.
- Normale `CannonTracer` verwenden die Glow-Farbe der aktuellen Stufe und replizieren `CannonEvolution`; Weakspot-Tracer bleiben zur eindeutigen Treffer-Rückmeldung rot. Ihre vorhandene Lebensdauer von 0,15 Sekunden bleibt unverändert.
- Ein Fehler bei der Optik-Aktualisierung nach einem Caliber-Kauf wird mit `[Cannon] Evolution presentation failed` protokolliert. Der bereits serverseitig validierte Kauf und der Save-Prozess werden dadurch nicht als fehlgeschlagen zurückgemeldet.

## Marktplatz und Verträge

Der Kaliber-Eintrag im Marktplatz zeigt die aktuelle Optik-Stufe im Namen, deren Glow-Farbe an Rahmen und Schadenswert sowie beim Stufenwechsel die nächste Stufe mit ihrem Freischalt-Level. Die Anzeige leitet sich aus demselben `CannonConfig` und dem frischen serverseitigen State-Snapshot ab. Für die Caliber-Evolution selbst sind keine zusätzlichen Remotes oder Payload-Felder erforderlich; die separat dokumentierten Monetarisierungsfelder gehören zu Sprint 7. Die verbindlichen Anker stehen in `contracts/asset_anchors.md`.

## Verifikation und offene Abnahme

`tests/CannonConfig.spec.lua` prüft alle Stufengrenzen, ungültige und über dem Maximum liegende Level, das unveränderte Maxlevel 15, lückenlose Bereiche sowie vollständige und unterschiedliche Optik-Konfigurationen. Statische Prüfungen kontrollieren zusätzlich die ausschließliche Caliber-Verdrahtung, Join-/Upgrade-/Rebirth-Aktualisierung, die Wiederverwendung genau eines PointLight, Tracer-Farben und die Marktplatz-Anzeige. Der aktuelle Stand umfasst **131 bestandene Standalone-Tests**, **81 fehlerfrei kompilierte Luau-Dateien**, **240 auflösbare Requires** und einen erfolgreichen Rojo-Build mit **645.968 Bytes**; alle bisherigen Regressionstests bestehen ebenfalls. Normale Tracer verwenden einen Generation-geschützten Pool aus maximal 64 Instanzen; Weakspot-Farbe und Caliber-only-Logik bleiben unverändert.

Die tatsächliche Optik, Lesbarkeit und Performance müssen weiterhin in Roblox Studio mit 1/2/4/8 Spielern abgenommen werden. Die Linux-Sandbox kann keine Studio-FPS-Messung durchführen. Audio-Mix und das separate optionale Join-Intro bleiben davon unberührt.

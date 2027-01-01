# Geschütz-Evolution v1 — Caliber-basierte Optik-Stufen

Dieses Dokument ergänzt `docs/GDD.md` um die owner-freigegebene Slice-Umsetzung der visuellen Geschütz-Evolutionsstufen. Das Master-GDD bleibt unverändert.

## Verbindliche Regel

Die Evolutionsstufe und die normale Tracer-Farbe werden ausschließlich aus dem persistenten serverseitigen **`cannon.caliber`**-Level abgeleitet. FireRate, ShellBreaker, AutoFire, AutoFireSpeed, Pets, Rebirths und Client-Angaben beeinflussen die Optik-Stufe nicht. Upgrade-Kosten und das Caliber-Maxlevel 15 bleiben unverändert. Für den v8-Balancing-Durchlauf wurde der Basisschaden auf **10** erhöht; die Cooldown-Kurve bleibt bei der zuvor halbierten Werte. Dadurch verdoppelt sich die nominale DPS gegenüber dem vorherigen Stand auf jedem Upgrade-Level. Die entfernten Starter-/Super-Cannon-Skins aus Sprint 7 sind seit Store v2 kein Körper-Overlay mehr; ausschließlich die Caliber-Stufe bestimmt die Optik.

| Stufe | Caliber-Level | Körperfarbe / Material | Glow und Tracer | PointLight |
| --- | --- | --- | --- | --- |
| **Bronze** | 1–4 | warmes Bronze / Metal | orange-gold | Helligkeit 0,8, Reichweite 12 |
| **Stahl** | 5–9 | kühles Stahlgrau / Metal | eisblau | Helligkeit 1,4, Reichweite 16 |
| **Plasma** | 10–14 | dunkelblau / SmoothPlastic | cyan | Helligkeit 2,6, Reichweite 22 |
| **Void** | 15 | dunkelviolett / Neon | violett | Helligkeit 4, Reichweite 28 |

Die GDD-Formulierung „alle 10 Stufen“ ist mit dem gleichzeitig bestehenden Caliber-Maxlevel 15 nicht für vier erreichbare Stufen vereinbar. Der Owner hat deshalb für diesen Slice ausdrücklich die kompakten Schwellen **1–4 / 5–9 / 10–14 / 15** gewählt. Diese Ergänzung ersetzt nicht die GDD; eine spätere Rückkehr zu 10er-Schritten erfordert eine separate Balancing-Entscheidung.

## Feuerrate und nominale DPS

Level 1 verwendet jetzt **10 Schaden / 0,4 s = 25 DPS**. Über alle Level gilt `Schaden = 10 × 1.18^(Level−1)` und `Cooldown = max(0.125, 0.4 − (Level−1) × 0.02)`. Gegenüber der vorherigen Kurve mit 5 Basisschaden ist die nominale DPS auf jedem Level verdoppelt; `CannonConfig.getDps` und die Regressionstests sichern diese neue Kurve. AutoFire Damage und AutoFire Speed verwenden auf derselben neuen Basis getrennte totale Multiplikatoren von 50–80 % in sechs Stufen; Damage-Stufe 1 enthält Speed-Stufe 1 mit 50 % kostenlos. Mastery setzt nur den Auto-Schaden auf 100 %, ohne Weakspot-Bonus der Automatik. Die optischen Evolutionsschwellen und Upgrade-Kosten bleiben unverändert.

## Server-Logik und Darstellung

- `CannonConfig.EvolutionStages` enthält die vier Stufen, Grenzwerte, Farben, Materialien und Lichtwerte. `CannonConfig.getEvolutionStage(level)` klemmt ungültige beziehungsweise zu große Level auf den gültigen Caliber-Bereich und liefert deterministisch genau eine Stufe.
- `TeamService.applyCannonEvolution` wendet die aus den Spielerdaten abgeleitete Stufe auf die eigene Kanone an. Die Aktualisierung erfolgt beim Join/Rejoin, nach jedem erfolgreichen Caliber-Kauf, nach dem Rebirth-Reset auf Caliber 1 und bei Monetarisierungs-Refreshs. Es wird kein Starter-/Super-Cannon-Skin mehr aufgelegt.
- `AssetFactory.applyCannonEvolution` verändert nur die vorhandenen Kanonen-Bauteile: `Base`, `Carriage`, `Wheel`, `Barrel`, `BarrelShroud` und `MuzzleBrake` verwenden die Körperfarbe beziehungsweise das Körpermaterial; `WheelHub`, `MuzzleGlow` und `EnergyStrip` verwenden die Glow-Farbe mit Neon-Material. Anker, Transparenz und Kollisionsregeln bleiben unverändert.
- Unter `MuzzleGlow` wird genau ein wiederverwendeter `PointLight` namens `CannonEvolutionLight` geführt. Es gibt keine Render-/Heartbeat-Schleife und keine zusätzlichen Lichter pro Schuss.
- Das Kanonenmodell repliziert die Attribute `CannonEvolution`, `CannonEvolutionMinLevel` und `CannonEvolutionMaxLevel` für Inspektion und Diagnose.
- Normale `CannonTracer` verwenden die Glow-Farbe der aktuellen Stufe und replizieren `CannonEvolution`; Weakspot-Tracer bleiben zur eindeutigen Treffer-Rückmeldung rot. Ihre vorhandene Lebensdauer von 0,15 Sekunden bleibt unverändert.
- Ein Fehler bei der Optik-Aktualisierung nach einem Caliber-Kauf wird mit `[Cannon] Evolution presentation failed` protokolliert. Der bereits serverseitig validierte Kauf und der Save-Prozess werden dadurch nicht als fehlgeschlagen zurückgemeldet.
- Akzeptierte manuelle und automatische Schüsse starten zusätzlich einen wiederverwendeten positionsbezogenen `CannonShotSound` am vorhandenen `Cannon_Muzzle`. Die owner-ausgewählte Asset-ID, der akzeptierte-Schuss-Scope, das Cap von höchstens acht Instanzen und das ausdrücklich dokumentierte Reupload-Risiko stehen in [`cannon_audio_v1.md`](cannon_audio_v1.md) und [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).

## Marktplatz und Verträge

Der Kaliber-Eintrag im Marktplatz zeigt die aktuelle Optik-Stufe im Namen, deren Glow-Farbe an Rahmen und Schadenswert sowie beim Stufenwechsel die nächste Stufe mit ihrem Freischalt-Level. Die Anzeige leitet sich aus demselben `CannonConfig` und dem frischen serverseitigen State-Snapshot ab. Für die Caliber-Evolution selbst sind keine zusätzlichen Remotes oder Payload-Felder erforderlich; die separat dokumentierten Monetarisierungsfelder gehören zu Store v2. Die verbindlichen Anker stehen in `contracts/asset_anchors.md`.

## Verifikation und offene Abnahme

`tests/CannonConfig.spec.lua` prüft alle Stufengrenzen, ungültige und über dem Maximum liegende Level, das unveränderte Maxlevel 15, lückenlose Bereiche sowie vollständige und unterschiedliche Optik-Konfigurationen. Statische Prüfungen kontrollieren zusätzlich die ausschließliche Caliber-Verdrahtung, Join-/Upgrade-/Rebirth-Aktualisierung, die Wiederverwendung genau eines PointLight, Tracer-Farben und die Marktplatz-Anzeige.

> **Historischer Messstand vor dem Live-QA-Fix-Paket:** Die folgenden globalen Gesamtwerte bleiben unverändert als Verlauf erhalten. Aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md).

Der damalige Stand umfasste **336 bestandene Standalone-Tests**, **143 fehlerfrei kompilierte Luau-Dateien**, **517 auflösbare Requires** und einen erfolgreichen Rojo-Build mit **11.967.835 Bytes**; alle bisherigen Regressionstests bestanden ebenfalls. Normale Tracer verwenden einen Generation-geschützten Pool aus maximal 64 Instanzen; Weakspot-Farbe und Caliber-only-Logik bleiben unverändert.

Gezielte Studio-QA über MCP ist teilweise erfolgt. Die vollständige Abnahme von Optik, Lesbarkeit und Performance in Roblox Studio mit 1/2/4/8 Spielern sowie auf physischen Geräten bleibt offen; statische Prüfungen ersetzen keine Studio-FPS-Messung. Der Schusssound ist in [`cannon_audio_v1.md`](cannon_audio_v1.md) separat dokumentiert; der übrige Audio-Mix und das separate optionale Join-Intro bleiben offene Abnahmepunkte.

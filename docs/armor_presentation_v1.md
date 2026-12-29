# Armor-Platten-Präsentation v1

## Verbindlicher Umfang

Diese Änderung überträgt die grafischen Weakspot-Verbesserungen auf die vorhandenen Armor-Platten, ohne deren Spielmechanik zu verändern. Die Platten behalten ihre eigene Metall-/Warnstreifen-Identität. Weakspot-Fadenkreuze, Weakspot-Lebensdauer und der innere 8-Sekunden-Timer werden **nicht** kopiert.

Die logischen `ArmorPlate`-Trefferboxen bleiben unverändert bei **0,36 × 0,475 × 0,008 native Studs**. Position, Größe, CFrame, `CanQuery`, die zuvor vereinbarte flache Platzierung und die obere/untere 10-%-Kappensperre werden durch die Präsentation nicht verändert. Sichtbar aktiv und serverseitig treffbar bleiben **min(3 + höchste aktive Lobby-Combo, 8)** Platten.

## Grafik und Animation

`AssetFactory.createArmorGui` erweitert die vorhandene `ArmorGui` um:

- drei gerundete Gold-Weiß-Glow-Ebenen in `Color3.fromRGB(255, 235, 110)` mit **0,86 / 0,76 / 0,64 Transparency**,
- eine dunkle `ArmorFill`-Fläche mit **0,25 Transparency**,
- einen **6 px** Gold-Weiß-Außenrahmen und einen **3 px** eisblauen Innenrahmen,
- einen leuchtenden Armor-Core, verstärkte Nieten und die vorhandenen gelb-schwarzen Hazard-Stripes,
- einen weißen `ArmorHitFlash` mit `AlwaysOnTop = false` und `ZOffset = 0`.

Zwei verschachtelte Frames mit eigenen `UIScale`-Instanzen trennen die Animationsquellen:

1. `ArmorPresentationScale` startet bei **1,45** und wird serverseitig für Pop- und Hit-Animationen verwendet.
2. `ArmorPulseScale` wird klientseitig in `WeakspotVisualClient` mit **0,035 Amplitude** und **3 rad/s** pulsiert.

Beim Aktivieren einer Platte läuft ein Back/Out-Pop über **0,35 Sekunden** von 5 % auf die Basis-Skala. Neu durch die Combo aktivierte Platten erhalten denselben Pop. Ein serverseitig bestätigter Armor-Block startet einen **0,18-sekündigen** Quad/Out-Hit auf das **1,35-Fache** der Präsentationsskala, einen weißen Flash von **0,05 auf 1 Transparency** und eine Back/Out-Rückführung über **0,22 Sekunden**. Generation-Tokens und Tween-Cancellation verhindern veraltete Animationen; beim erneuten Einblenden wird der Flash zurückgesetzt.

Diese Tweens verändern ausschließlich `UIScale.Scale` und `BackgroundTransparency`. Sie verändern ausdrücklich **nicht** `BasePart.Size`, `BasePart.CFrame` oder `CanQuery`.

## Treffer und Synchronisation

`HatchPoolService.getTargetInfo` ergänzt die internen Armor-Einträge um `Instance` und `Index`, damit `recordArmorBlock` die betroffene GUI animieren kann. Diese Referenzen werden nicht repliziert und verändern keine Remote-Schemas. `CannonService` und `recordArmorBlock` validieren den Treffer weiterhin serverseitig gegen dieselbe logische Platte.

Ein bestätigter Armor-Treffer verursacht weiterhin **0 Schaden**, zeigt **BLOCKED** und löscht die persönliche Combo. Pet-Schüsse, Rewards, Combo-Staffel, Layer-Wechsel und die vorhandene gemeinsame Boss-Rotation bleiben unverändert. Die Client-Seite entscheidet weiterhin nicht über Treffer oder Schaden.

## Verifikation und offene Abnahme

`tests/WeakspotVisualMath.spec.lua` prüft die Armor-Präsentationswerte gegen die Weakspot-Feedbackwerte sowie die unveränderte 3–8-Staffel. `scripts/validate_boss_visuals.py` prüft Source und Built-Place auf Glow, verschachtelte Scales, Pop/Puls/Hit-Verdrahtung und verbietet `Size`-, `CFrame`- und `CanQuery`-Mutationen im Armor-Animationspfad. Die Ausgabe `ARMOR_PRESENTATION_OK ... hitbox_unchanged=true` dokumentiert diesen statischen Vertrag.

Aktuell lokal verifiziert sind **298 Standalone-Tests**, **135 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.982 erlaubten Warnungen und 0 Parse Errors, StyLua, **500 Requires ohne fehlende Referenz** und ein Rojo-Build mit **11.326.929 Bytes**. `ARMOR_PRESENTATION_OK scale=1.45 glow=255,235,110 pop=true pulse=true hit=true hitbox_unchanged=true built=true` sowie alle bisherigen Built-Place-Validatoren sind grün.

Roblox Studio und physische Geräte sind in der Linux-Sandbox nicht verfügbar. Offen bleiben die tatsächliche Glow-/Rahmen-Darstellung, die 1,45× UI-Skalierung auf gekrümmten Ei-Oberflächen, Okklusion auf der Ei-Rückseite, Pop/Puls/Hit-Timing, Warnstreifen-Lesbarkeit, Treffergefühl und Performance mit bis zu acht Platten pro Layer und mehreren Spielern. Statische Prüfungen und der Rojo-Build ersetzen diese visuelle Abnahme nicht.

```bash
rojo build default.project.json -o ColossusHatch.rbxlx
```

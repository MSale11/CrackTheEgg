# Armor-Platten-Präsentation v1

## Verbindlicher Umfang

Diese Änderung überträgt die grafischen Weakspot-Verbesserungen auf die vorhandenen Armor-Platten, ohne deren Spielmechanik zu verändern. Die Platten behalten ihre eigene Metall-/Warnstreifen-Identität. Weakspot-Fadenkreuze, Weakspot-Lebensdauer und der innere 8-Sekunden-Timer werden **nicht** kopiert.

Die logischen `ArmorPlate`-Trefferboxen behalten ihre Größe von **0,36 × 0,475 × 0,008 native Studs**. Die Grafik-Tweens verändern weiterhin weder `Size`, `CFrame` noch `CanQuery`. Die Platzierung wird dagegen durch den separaten, aktuellen Oberflächen-Raycast korrigiert: Dabei ändert sich das `CFrame` derselben logischen Platte bewusst, damit sichtbare Schuppe und serverseitige Trefferbox deckungsgleich bleiben. Größe, obere/untere 10-%-Kappensperre und Spielregeln bleiben unverändert. Sichtbar aktiv und serverseitig treffbar bleiben **min(3 + höchste aktive Lobby-Combo, 8)** gültig ausgerichtete Platten.

## Oberflächenausrichtung

`HatchPoolService.createBossVisual` ruft `AssetFactory.alignArmorPlates` erst nach `model:ScaleTo`, dem World-Parenting und der finalen Layer-Positionierung auf. `raycastArmorSurface` verwendet wie der Weakspot-Pfad einen Include-Raycast ausschließlich gegen die skalierte Shell und übernimmt die echte `RaycastResult.Position` sowie `RaycastResult.Normal`. Die Ausrichtung lautet `CFrame.lookAt(hitPos + hitNormal * 0.05, hitPos + hitNormal)`; `ArmorSurfaceLift = 0.05` entspricht dem Weakspot-Lift.

Armor behält dabei seine eigene `SpawnCapExclusionFraction = 0.1` und wird **nicht** auf die Weakspot-Äquatorzone von 25–75 % beschränkt. `alignArmorPlates` bewegt die vorhandene logische `ArmorPlate`, erneuert ihren `WeldConstraint` und lässt die vorhandene `ArmorGui` sowie alle Präsentationsattribute unangetastet. Es entsteht weder eine visuelle Doppelplatte noch ein zweites Trefferobjekt. `getTargetInfo` liest Position, Size und CFrame anschließend von genau dieser ausgerichteten Platte.

Schlägt der Raycast fehl oder liegt der reale Treffer in der 10-%-Kappe, wird die Platte mit `ArmorSurfaceSource = "RaycastFailed"` protokolliert, über `ArmorSurfaceValid = false` dauerhaft als ungültig markiert, unsichtbar und nicht abfragbar gemacht; ihre GUI wird deaktiviert. Spätere Combo-Updates können sie nicht reaktivieren, und die Server-Targetliste schließt sie ausdrücklich aus. Erfolgreiche Platten replizieren `ArmorSurfaceSource = "Raycast"`, `ArmorSurfaceLift`, `ArmorSurfacePosition` und `ArmorSurfaceNormal` für die Studio-Diagnose.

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

`tests/WeakspotVisualMath.spec.lua` prüft die Armor-Präsentationswerte gegen die Weakspot-Feedbackwerte, den gemeinsamen **0,05-Lift**, die unabhängige 10-%-Kappe sowie die unveränderte 3–8-Staffel. `tests/BossMath.spec.lua` belegt zusätzlich, dass ein Armor-zulässiger Höhenbereich außerhalb der Weakspot-Äquatorzone liegen darf. `scripts/validate_boss_visuals.py` prüft Source und Built-Place auf Glow, verschachtelte Scales, Pop/Puls/Hit-Verdrahtung, Raycast nach World-Parenting, Normalen-/Lift-Ausrichtung, Weld-Erneuerung, unveränderte Size und den Fail-safe. `Size`-, `CFrame`- und `CanQuery`-Mutationen bleiben ausschließlich im Armor-Animationspfad verboten; die separate Platzierung setzt genau ein `plate.CFrame = surface.Frame`. Die Ausgabe `ARMOR_PRESENTATION_OK ... hitbox_size_unchanged=true surface_raycast=true armor_lift=0.05 fail_safe=true` dokumentiert diesen statischen Vertrag.

Die folgenden Gesamtwerte sind historisch (vor dem Live-QA-Fix-Paket); aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md). Damals lokal verifiziert waren **301 Standalone-Tests**, **135 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.962 erlaubten Warnungen und 0 Parse Errors, StyLua, **499 Requires ohne fehlende Referenz** und ein Rojo-Build mit **11.335.460 Bytes**. `ARMOR_PRESENTATION_OK scale=1.45 glow=255,235,110 pop=true pulse=true hit=true hitbox_size_unchanged=true surface_raycast=true armor_lift=0.05 fail_safe=true built=true` sowie alle elf Built-Place-Validatoren waren grün.

Roblox Studio ist über MCP verfügbar; die folgende visuelle Armor-Abnahme und Tests auf physischen Geräten sind noch nicht vollständig durchgeführt. Offen bleiben die tatsächliche flache Anlage ohne abstehende Kante auf dem importierten Mesh, die Glow-/Rahmen-Darstellung, die 1,45× UI-Skalierung auf gekrümmten Ei-Oberflächen, Okklusion auf der Ei-Rückseite, Pop/Puls/Hit-Timing, Warnstreifen-Lesbarkeit, Treffergefühl und Performance mit bis zu acht Platten pro Layer und mehreren Spielern. Zusätzlich muss in Studio kontrolliert werden, dass alle konfigurierten Richtungen auf jedem Ei-Mesh außerhalb der Kappe treffen; der statische Build kann reale Mesh-Raycasts nicht ausführen. Statische Prüfungen und der Rojo-Build ersetzen diese visuelle Abnahme nicht.

```bash
rojo build default.project.json -o ColossusHatch.rbxlx
```

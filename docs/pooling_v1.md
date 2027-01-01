# Object Pooling und Hit-Präsentation v1

Dieses Dokument ergänzt `docs/GDD.md` um GDD 10.8 „Pet-Pooling: Objekt-Pooling für Projektile, Funken und Damage-Zahlen“. Das Master-GDD bleibt unverändert. Alle Limits sind dokumentierte Slice-Defaults für das vorhandene 8-Spieler-/10-Slot-Setup und keine nachträglich in das GDD hineingelesenen Zitate.

## Pool-Limits

| Pool | Maximal angelegte Instanzen | Visuelle Lebensdauer / Freigabe |
| --- | --- | --- |
| `PetProjectile` | **96 Parts** | Eigene Flugzeit aus Distanz und `ProjectileSpeed`; Release nach dem Impact-Task |
| `CannonTracer` | **64 Parts** | **0,15 s** über `GameConfig.Turret.TracerLifetime` |
| `DebrisBurst` | **8 Models × 10 Fragmente = 80 Parts** | **0,15 s Hitstop + 1,0 s** Debris-Lifetime |
| `ImpactSpark` | **32 Parts** | **0,25 s**, Größe 0,65 → 0,05 und 1,25 Studs Aufstieg |
| `DamageNumber` | **24 Anker mit BillboardGui/TextLabel** | **0,8 s**, 3 Studs Aufstieg und Ausblendung |

`DebrisBurst` und `ImpactSpark` sind getrennte Pools: Layer-Trümmer werden nicht als Trefferfunken umetikettiert. Die Caps begrenzen sowohl aktive als auch verfügbare Instanzen. Ist kein freier Eintrag vorhanden und das Cap erreicht, wird der älteste aktive Eintrag wiederverwendet.

## Lifecycle und Generation-Schutz

- `EffectPoolMath` kapselt Cap, Active-/Available-Listen, Oldest-Active-Recycling, Release und Discard ohne Roblox-Side-Effects. Drei Unit-Tests decken Reuse, veraltete Generation-Tokens, Oldest-Active-Recycling und ungültige/gelöschte Einträge ab.
- `EffectPoolService` erzeugt eine Instanz nur, wenn kein verfügbarer Eintrag existiert und das Cap noch nicht erreicht ist. `TweenLifecycle` trennt und zerstört natürlich abgeschlossene oder abgebrochene Tweens genau einmal und entfernt sie identitätsbasiert aus dem Eintrag. Beim Freigeben wird zuerst eine frische Tween-Liste aktiviert, damit alte Callbacks den Reuse nicht verändern; die visuelle Instanz selbst wird mit `Parent = nil` deaktiviert, nicht zerstört.
- Jeder Acquire erhöht `entry.Generation`. Verzögerte Callbacks geben nur mit ihrer eigenen Generation frei. Ein später Callback eines alten Flugs, Hitstops oder einer Damage-Zahl kann daher einen bereits wiederverwendeten Eintrag nicht deaktivieren.
- Beim Oldest-Active-Recycling werden alte Tweens abgebrochen und der alte Parent gelöst, bevor der Eintrag neu konfiguriert wird. `Destroying` entfernt extern zerstörte Instanzen aus dem Pool, sodass sie nicht erneut verwendet werden.
- Für gepoolte Projektile, Tracer, Debris-Bursts, Impact-Sparks und Damage-Zahlen gibt es keinen `Debris:AddItem`-Destroy-Pfad mehr. Nicht gepoolte Hatch-Reveals und der eine Hatch-Strahl behalten ihre bisherigen Cleanup-Regeln.

## Bestätigter Schaden statt Client-Schätzwerten

- `HatchPoolService.recordShot` und `recordPetShot` berechnen weiterhin ausschließlich serverseitig mit `BossMath.damageLayer`. Erst danach erzeugt `presentHitEffect` einen Impact-Spark und eine Damage-Zahl aus dem tatsächlich bestätigten `dealt` beziehungsweise `totalDealt`.
- Pet-`totalDealt` enthält auch bestätigte sekundäre Trait-Schäden. Abgelehnte Treffer und `dealt = 0` erzeugen keine Hit-Präsentation. Cannon, Weakspot, Pet und Receipt verwenden weiße, rote, cyanfarbene beziehungsweise goldene Präsentation.
- Die optionalen internen `hitPosition`-Parameter bestimmen nur den visuellen Anker. Sie sind keine Remote-Payloads und liefern keine Damage-Autorität; visuelle Fallbacks verändern keine serverseitige Trefferprüfung.
- Pooling selbst ergänzt keine Remotes, Payload-Felder oder DataStore-Felder. Die separat dokumentierten Monetarisierungs-Schemata bleiben davon unberührt; Client-Eingaben können weder Schaden noch Damage-Zahlen festlegen.

## Fail-Safe und Combat-Trennung

- Pet-Projektile: Der Impact-Task wird unabhängig vom visuellen Setup geplant. Auch wenn die Präsentation fehlschlägt oder ein Part vor der eigenen Flugzeit wiederverwendet wird, läuft `recordPetShot` mit Zyklus-, Layer-, Besitz- und Equip-Revalidierung weiter. Nur das visuelle Release ist generation-gebunden.
- Cannon-Tracer: Die Präsentation läuft mit `pcall` vor `recordShot`; ein Tracer-Fehler verhindert keinen bestätigten Schuss.
- Debris, Impact-Sparks und Damage-Zahlen werden über die vorhandenen fail-safe Juice-Wrapper aufgerufen. Ein Präsentationsfehler verändert weder HP, Coins, Leaderboards, Layer-Break noch Hatch-Rewards.

## Verifikation und offene Abnahme

Die folgenden Gesamtwerte sind historisch (vor dem Live-QA-Fix-Paket); aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md). Der damalige Stand umfasste **131 bestandene Standalone-Tests**, **81 fehlerfrei kompilierte Luau-Dateien**, **240 auflösbare Requires** (davon 107 skriptrelativ), **14 Client-Module** und einen erfolgreichen Rojo-Build mit **645.968 Bytes**. Der Pooling-Static-Check kontrolliert alle fünf Caps, Generation-Guards, Tween-/Destroy-Cleanup, getrennte Combat-Pfade und die Verwendung bestätigter `dealt`-Werte; alle bisherigen Regressionstests bestanden ebenfalls.

Offen bleiben Roblox-Studio-Sichtprüfungen für Reuse unter Last, Lesbarkeit der Damage-Zahlen, Funken-/Tracer-Optik sowie echte Framezeit- und Speicher-Messungen mit 1/2/4/8 Spielern gegen 60 FPS Desktop und 30–45 FPS mobil. Die gezielte Combo-QA hat nach zwei Schuss-Batches jeweils 0 unparented Tweens bestätigt; die genannte vollständige Laufzeit- und FPS-Prüfung steht noch aus.

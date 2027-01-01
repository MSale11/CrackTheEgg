# Lokale Logging & Funnel-Telemetry v1

Dieses Dokument ergänzt `docs/GDD.md` um GDD 10.9 „Logging & Telemetry“. Der Owner hat **lokale Funnel-Logs** gewählt: strukturierte JSON-Zeilen ausschließlich in der Server-Ausgabe, kein externer Anbieter, keine Netzwerkaufrufe und keine Secrets. Das Master-GDD bleibt unverändert.

## Ausgabeformat und Präfixe

`TelemetryService` erzeugt mit `HttpService:JSONEncode` und `print` eine JSON-Zeile pro Event. Verbindliche Präfixe sind **`[HatchPool]`**, **`[Cannon]`** und **`[Receipt]`**. Jedes Payload enthält `event` und `timestamp`; Spieler-Events enthalten außerdem `userId` und `sessionTime`. Zeitstempel verwenden `os.time()`, Session-Zeiten `os.clock()`.

Es werden keine Roh-Remote-Payloads protokolliert. `TelemetryMath.sanitizeFields` akzeptiert nur einfache String-/Boolean-/finite Number-Werte mit sicheren Schlüsseln und blockiert unter anderem `receiptId`, `token`, `secret`, `password`, `cookie`, `authorization`, `robloxsecurity` und `displayName`. `event` und `timestamp` können durch Felder nicht überschrieben werden.

## Funnel und wiederkehrende Events

Der typische FTUE-Pfad ist **Join → Ei bereit → erster Cannon-Schuss → erster Layer-Break → erster Hatch → erster gefüllter Pet-Slot**. First-Events werden pro Spieler-Session nur nach erfolgreicher Log-Ausgabe markiert. Alternative Pet-/Co-op-Pfade werden nicht künstlich umsortiert; `getFunnelProgress` zählt abgeschlossene Schritte und nennt den ersten fehlenden Schritt.

| Event | Präfix | Häufigkeit und wichtige Felder |
| --- | --- | --- |
| `session_start` | `[HatchPool]` | Einmal pro Server; `placeId`, `ftueTargetSeconds = 120` |
| `player_join` | `[HatchPool]` | Nach `DataManager.loadPlayer`; `isNew`, `userId`, `sessionTime` |
| `cycle_started` | `[HatchPool]` | Pro Zyklus nach State-Broadcast; `cycleId`, `tier`, `playerCount`, `rolledTier`, `lobbyLevel`, `lobbyDps`, `safetyTierCap`, `safetyTargetSeconds`, `safetyRerolled`, `recoveryApplied` |
| `cycle_finished` | `[HatchPool]` | Pro gehatchtem Zyklus; `cycleId`, `tier`, `clearSeconds` für Safety-/Recovery-Auswertung |
| `egg_ready` | `[HatchPool]` | Erster bereiter Zyklus pro Spieler-Session; `cycleId`, `tier`, `eggId` |
| `egg_submitted` | `[HatchPool]` | Jeder erfolgreiche Submit vor dem zugehörigen Cycle-Start; `eggId` |
| `first_cannon_shot` | `[Cannon]` | Erster bestätigter Schuss pro Spieler-Session; `dealt`, `weakspot`, `automatic` |
| `layer_broken` | `[HatchPool]` | Jeder Break nach `LayerBroken`; `cycleId`, `layer`, `coinsAwarded` |
| `first_layer_break` | `[HatchPool]` | Erster Break pro Spieler-Session; gleiche Zyklusfelder |
| `hatch_completed` | `[HatchPool]` | Jeder aktuelle Online-Reward; `cycleId`, `petId`, `rarity`, `tier`, `variant` |
| `first_hatch` | `[HatchPool]` | Erster Online-Hatch vor der Slot-Formation; `cycleId`, `petId`, `rarity`, `tier` |
| `first_pet_slot` | `[HatchPool]` | Erste tatsächliche Formation mit `equippedCount > 0` |
| `cannon_upgrade` | `[Cannon]` | Jeder erfolgreiche Kauf; `upgrade`, `level`, `cost` |
| `receipt_processed` | `[Receipt]` | Jede Purchase-Entscheidung; `productId`, `productName`, `decision`, `reason` |
| `player_leave` | `[HatchPool]` | Vor DataManager-Release; `sessionSeconds`, Funnel-Fortschritt, `ftueCompleted` |
| `ftue_completed` | `[HatchPool]` | Neue Spieler nach erstem Hatch und erstem Slot; `elapsedSeconds`, `withinTarget`, Funnel-Fortschritt |
| `ftue_incomplete` | `[HatchPool]` | Neuer Spieler verlässt vor Completion; `elapsedSeconds`, `nextEvent`, Funnel-Fortschritt |

Es gibt bewusst kein Event für jeden Cannon- oder Pet-Schuss. Dadurch bleibt die lokale Log-Menge trotz automatischer Pet-Projektile begrenzt. Offline nachgereichte Rewards erzeugen weder beim Hatch noch beim späteren Join ein `hatch_completed` oder `first_hatch`; erfasst werden nur aktuelle Online-Hatches über `presentReveal = true`. Es gibt kein Auto-Hatch mehr; Offline-Rewards bleiben weiterhin von diesen Online-Events ausgeschlossen.

## FTUE-Auswertung

`TelemetryConfig.FtueTargetSeconds = 120` und `TelemetryConfig.FunnelSteps` zentralisieren Zielwert und Schritte. `isNew` wird nach dem Laden aus `totalHatches <= 0` und `#pets == 0` abgeleitet. Die Auswertung startet mit `recordPlayerReady` und endet mit dem späteren der beiden Zeitpunkte `first_hatch` und `first_pet_slot`. `withinTarget` ist genau dann `true`, wenn die verstrichene Zeit **höchstens 120 Sekunden** beträgt. Nur neue Spieler erhalten `ftue_completed` beziehungsweise `ftue_incomplete`; First-Events werden weiterhin für alle Spieler-Sessions protokolliert.

## Fail-Safe und Datenschutz

- Das eigentliche `print`/JSON-Encoding läuft mit `pcall`; ein Logging-Fehler verändert keine Damage-, Kauf-, Hatch-, Receipt- oder Return-Werte.
- First-Events werden erst nach erfolgreicher Ausgabe als gesehen markiert. Ein fehlgeschlagener Log kann beim nächsten tatsächlichen Ereignis erneut versucht werden.
- `TelemetryService` benötigt weder `DataManager` noch `TeamService` oder `HatchPoolService` und vermeidet so Require-Zyklen. Es gibt keine HTTP-GET/POST-/RequestAsync-/WebSocket-Aufrufe.
- Es werden keine DisplayNames, Receipt-IDs, Tokens, Cookies, Secrets oder externen Anbieter-Konfigurationen gespeichert. Die pseudonyme `userId` ist für die lokale Funnel-Zuordnung erforderlich.
- Telemetry selbst ergänzt keine Remotes, Payload- oder DataStore-Felder. Die separat dokumentierten Monetarisierungs-Remotes und Datenfelder sind keine Telemetry-Endpunkte. Die Auswertung liegt ausschließlich in der Server-Konsole beziehungsweise im Operator-Log.

## Verifikation und offene Abnahme

> **Historischer Messstand vor dem Live-QA-Fix-Paket:** Die globalen Gesamtwerte im folgenden Absatz bleiben unverändert als Verlauf erhalten. Aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md); themenspezifische Contract-Beschreibungen bleiben erhalten.

Der damalige Stand umfasste **336 bestandene Standalone-Tests**, **143 fehlerfrei kompilierte Luau-Dateien**, **517 auflösbare Requires** (`282` script-relative / `235` shared / `21` client-init) und einen erfolgreichen Rojo-Build mit **11.967.835 Bytes**. Vier `TelemetryMath`-Tests decken Sanitizing, First-Markierung, FTUE-Grenzen und Funnel-Fortschritt ab. Der Static-Check kontrolliert Präfixe, Event-Reihenfolge, Online-only-Hatches, Actual-Formation, Receipt-Pfade, sensitive Felder und das Fehlen externer Aufrufe.

Gezielte Studio-QA über MCP ist teilweise erfolgt. Die vollständige Abnahme umfasst weiterhin die Sichtprüfung der JSON-Zeilen in Roblox Studio, einen echten Neuer-Spieler-FTUE innerhalb/außerhalb von 120 Sekunden, die Auswertung von Level-Roll, Safety-Reroll, Clear-Zeiten und Recovery im Balance-Playtest, Rejoin-Verhalten sowie Log-Volumen und Performance. Physische Geräte und echte 1/2/4/8-Spieler-Läufe bleiben offen; statische Prüfungen ersetzen keine Performance-Abnahme. Ein externer Export ist ausdrücklich nicht Teil dieser Owner-Entscheidung.

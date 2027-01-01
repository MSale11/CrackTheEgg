# Colossus Hatch – P0 Persistence & Reward Stability, 2026-12-31

## 1. Baseline und Scope

| Punkt | Wert |
| --- | --- |
| Repository | `MSale11/CrackTheEgg` |
| Branch / PR | `vibe/technical-stability-audit-288d65` / Draft-PR #15, in place |
| Arbeits-Baseline | `c7ed9dbb053a3e3c3bab6dc12de997acfbd881b3` – `docs: record stability followup ci` |
| Referenzbasis | `vibe/main-station-layout-288d65` bei `fe2c4918239a048ae11bb141e614bb146c10bed6` |
| Remote-Prüfung | Lokaler Head und `origin/vibe/technical-stability-audit-288d65` waren zu Arbeitsbeginn identisch; der Taskbranch war jünger als die Referenzbasis. `main` wurde nicht verwendet. |
| Datum | 2026-12-31, UTC |
| Ausgangs-Tests | 363 Standalone-Tests grün |
| Ziel | Ausschließlich Persistenz, Reward-Sicherheit und produktionsnahe Regressionstests |

Keine Änderungen an Armor, Boss-HP, DPS, Safety/Recovery, Reward-Tiers, Last Hit, Pet-HP, XP-Kurve, Fusion, Auto-Turret-Preisen, Shard-Senken, Egg-Inventar, Rebirth, Map, Store-Offers, Store-IDs, Preisen oder Monetarisierungsregeln. DataStore bleibt **v9**; das zusätzliche `session.revision` ist ein optionaler Persistenznachweis, keine neue Gameplay-Save-Regel. `MaxProcessedRewards = 4096` und der extreme Fall `totalHatches = 1e308` bleiben unverändert.

## 2. Reproduktion auf der unveränderten Baseline

Die Testsuite lädt die tatsächlichen Luau-Module `DataManager`, `ReceiptHandler`, `HatchPoolService`, `PetIndexService` und `TeamService`. Nur Roblox-Dienste, Presentation-Services und der DataStore werden kontrolliert gefälscht. Test-Hooks werden ausschließlich beim Generieren des temporären Runners in den Quelltext eingefügt; sie existieren nicht in den produktiven Dateien.

Die finale Suite wurde zusätzlich gegen ein temporäres `git archive` von `c7ed9db` ausgeführt:

```text
BASELINE_EXIT=1
SERVER_STABILITY_TESTS total=19 failures=15
```

Zentrale rote Nachweise auf `c7ed9db`:

```text
saveCallerWaitsForItsOwnRevision:
  Second caller inherited the first save result

receiptDoesNotGrantWhenSessionDisappearsDuringSave:
  expected NotProcessedYet, got PurchaseGranted

finishHatchDoesNotClaimFailedRewardSave:
  expected 0 pets, got 1

offlineRewardCopyClearsOnlyAfterConfirmedMerge:
  Merge consumed the only recovery copy before save: expected 1, got 0
```

Ebenfalls rot waren die Fälle für After-Write-Fehler, Lock-Verlust vor Grant/Acknowledge, Unterbrechung nach dem Grant-Save, Legacy-Reparatur ohne Pending-Reward, Rejoin nach failed Release und die neuen Fail-closed-Zustände. Vier Kontrollen blieben auf der Baseline grün: tatsächliche v7-Migration mit vorhandener/fehlender XP und Legacy-History, failed Lock-Release sowie Reward vor/nach Release. Das trennt neue Regressionen von bereits funktionierendem Verhalten.

Auf dem Arbeitsstand lautet das Ergebnis anschließend:

```text
SERVER_STABILITY_TESTS total=19 failures=0
365 tests passed
```

## 3. Klassifikation und behobene Fehlerursachen

| ID | Klasse / Schwere | Code-Nachweis und Szenario | Ergebnis |
| --- | --- | --- | --- |
| P0-01 | CONFIRMED BUG / Critical | `DataManager.savePlayer` erfasste die Revision erst bei Ausführung und wartete auf irgendeinen pendenden Save. Ein zweiter Aufrufer konnte dessen `true` für eine ältere Revision übernehmen. | Zielrevision beim Aufruf, revisionsabhängiges Coalescing, `persistedRevision` und garantierter Folgesave |
| P0-02 | CONFIRMED BUG / Critical | Fehlende Session beziehungsweise Session-Mismatch konnte als Save-/Release-Erfolg gelten. Der echte Receipt-Pfad erreichte nach kontrolliertem Session-Verlust `PurchaseGranted`. | Fehlende Session ist `false`; Receipt prüft Mutationssperre und persistiert vor `notifyPurchase` |
| P0-03 | CONFIRMED BUG / Critical | Save-Fehler und `Session lock lost` sperrten weitere lokale Mutationen nicht. `mutateRewardSession` umging zusätzlich die normale Mutationssperre. | `saveFailed` und `lockLost` in `SessionActionMath`; produktive Mutationen fail-closed, Save-Retry nur bei `saveFailed` |
| P0-04 | CONFIRMED BUG / High | `finishHatch` ignorierte `DataManager.queueReward` und claimte trotzdem. Grant und Acknowledge erfolgten vor einem synchronen Save-Nachweis. | `queued == true` als Claim-Voraussetzung; Pending → Grant → Acknowledge mit je einem Save-Nachweis |
| P0-05 | CONFIRMED BUG / High | After-Write-Fehler und Abbruch nach dem Grant-Save konnten Pending-, Index-/XP-/Pet- und Acknowledge-Stände auseinanderlaufen lassen. | Idempotente Retry-State-Machine mit UID-Deduplizierung und Rejoin-Tests; keine verteilte Transaktion behauptet |
| P0-06 | CONFIRMED BUG / High | Der Load-Pfad löschte die server-lokale Offline-Kopie bereits beim lokalen Merge, vor einem erfolgreichen Save. | Recovery-Kopie bleibt bis zum Save ihrer Merge-Revision erhalten; nur übernommene Einträge werden danach entfernt |
| P0-07 | CONFIRMED BUG / Medium | Eine reine Legacy-Reparatur/Quarantäne ohne Pending-Grant hatte keinen abschließenden Save-Pfad. Equipment wurde nach Migration nicht erneut normalisiert. | Auch No-Pending-Migration wird gespeichert; Equipment-Normalisierung nach Repair/Quarantäne |
| P0-08 | CONFIRMED BUG / Critical | Ein Offline-Write nach Lock-Timeout konnte den alten Lock bestehen lassen; ein späterer Save der alten Session überschrieb den Offline-Reward, weil nur ein abweichender, noch gültiger Lock erkannt wurde. | Offline-Write entfernt abgelaufene Locks; Save verlangt exakte Lock-Ownership, Release erkennt fremde Locks |
| P0-09 | POTENTIAL RISK / High | Echte Roblox-UpdateAsync-Atomarität, Lock-Fencing, beliebig lange Yields, Bestandsdaten und verteilte Rejoin-Races sind mit dem Fake nicht messbar. | Ausdrücklich UNVERIFIED; keine Produktiv- oder Release-Behauptung |
| D-01 | DESIGN DECISION / High | Retention für `processedRewards`, Pending, Quarantäne und server-lokale Offline-Kopien ist nicht abschließend festgelegt. | Owner-Optionen in Abschnitt 6; bis zur Entscheidung Merge-Blocker, keine Policy-Änderung |
| X-01 | EXTERNAL BLOCKER / High | Studio, Geräte, echte DataStores, Multiplayer, Store, Audio und Asset-Rechte. | Unverändert offen; Release-Gate nicht schöngerechnet |

## 4. Konkrete Umsetzung

Zentrale Code-Referenzen im Arbeitsstand: `src/shared/SessionActionMath.lua:3-96` (State, Sperren, revisionsabhängiges `findPending`); `src/server/DataManager.lua:163-256` (Offline-Recovery und Save-Snapshot), `:298-344` (Folgesave), `:388-467` (Load/Rejoin), `:510-581` (Mutationssperren und Rollback), `:614-663` (`savePlayer`) und `:666-757` (Release); `src/server/ReceiptHandler.lua:41-53` (Rollback), `:89-101` (Mutationssperre) und `:180-197` (Save vor Purchase); `src/server/HatchPoolService.lua:588-696` (Grant/Presentation/Claim) und `:749-752` (Queue-Guard); `src/server/TeamService.lua:962-1021` (Getrennte Grant-/Presentation-Pfade). Die Produktionsregressionen stehen ab `tests/ServerStabilityProduction.spec.lua:105`.

### 4.1 Revisionssichere Saves

- `SessionActionMath.createState` führt `persistedRevision`, `saveFailed`, `lockLost` und `lastSaveError`.
- `createSaveAction` speichert `targetRevision` beim `savePlayer`-Aufruf. `saveSessionNow` erfasst `snapshotRevision` erst bei Ausführung und schreibt sie als `outgoing.session.revision`.
- `findPending(state, "save", targetRevision)` koalesziert nur mit einem Save, dessen Ziel die Aufruferrevision tatsächlich abdeckt.
- Nach einem erfolgreichen Snapshot prüft `ensureFollowUpSave`, ob `session.revision` inzwischen höher ist. Ein noch nicht abgedeckter Folgesave wird in dieselbe FIFO eingereiht; Reward- und Release-Actions werden nicht überholt.
- `savePlayer` gibt nur bei `result == true` **und** `persistedRevision >= targetRevision` `true` zurück. Eine fehlende oder ersetzte Session gibt `false` zurück.
- Der Release-Pfad wiederholt den finalen Snapshot, falls sich die Revision während des Saves geändert hat, bevor er den Lock entfernt.

### 4.2 Fail-closed Session- und Receipt-Verhalten

- `canMutate` blockiert `SessionLockLost`, `SessionSaveFailed`, `ReadOnlySession` und `SessionReleasing`.
- `canSave` blockiert Lock-Verlust und Read-only, erlaubt aber einen Recovery-Save nach einem gewöhnlichen Save-Fehler.
- `canRollback` erlaubt ausschließlich den korrektiven Receipt-Rollback nach `saveFailed`; bei Lock-Verlust, Read-only oder Release bleibt auch dieser gesperrt.
- `ReceiptHandler` fragt `getMutationBlockReason` vor einer lokalen Receipt-Mutation ab. Ein nur lokal sichtbarer `processedReceipts`-Marker gilt während einer Sperre nicht als durabler bereits verarbeiteter Kauf.
- `notifyPurchase` folgt weiterhin erst nach bestätigtem Save. Bei Fehler lautet die Entscheidung `NotProcessedYet`; der Rollback verwendet `updatePlayerForRollback` und einen eigenen Save-Nachweis.
- `loadPlayer` wartet auf ein Release nur bis `BindToCloseTimeout`, statt endlos zu Schleifen. Ein Orphan-Rejoin stellt den Save wieder her und bricht den geplanten Retry ab. Nach `lockLost` wird kein verworfener lokaler Stand produktiv weiterverwendet.
- Jeder produktive Save verlangt exakt die eigene `session.id` im aktuellen DataStore-Lock. Offline-Writes entfernen einen abgelaufenen Lock vor dem Enqueue; dadurch kann eine alte Session ihren Offline-Reward nicht mehr still überschreiben. Fremde Locks werden auch beim Release als Fehler behandelt.

### 4.3 Reward-State-Machine statt verteilter Transaktion

Pro Reward gilt die Reihenfolge:

1. Initialer Save stellt Pending-Daten und einen eventuell nötigen Recovery-Stand durable her.
2. Legacy-Migration und Grant laufen in den vorhandenen atomaren lokalen Mutationen.
3. Ein Grant-Save persistiert Index/XP/Quests, Pet und weiterhin Pending-Reward.
4. Acknowledge entfernt den Pending-Eintrag lokal; ein weiterer Save persistiert diesen Stand.
5. Erst danach laufen Pet-Visuals, Formation, Leaderboard, Telemetry, Juice, `HatchResult`, PetIndex- und Quest-Events.

`TeamService.addPet(..., true)` trennt dafür die Datenmutation von der Presentation. `TeamService.presentPetGrant` führt die sichtbaren Anteile später aus. `finishHatch` claimt nur bei `queueReward == true`.

**Grenzen:** Das ist keine atomare verteilte Transaktion über DataStore und Roblox-Events. Ein Abbruch nach Grant- aber vor Acknowledge-Save wird beim Rejoin über Pending-UID, Processed-Marker und vorhandene Pet-UID dedupliziert. Ein Abbruch nach durablem Acknowledge, aber vor Presentation, kann Visuals/Telemetry/Remote-Events auslassen. Externe Events sind deshalb **nicht exactly-once**. After-Write-Fehler bleiben mehrdeutig und werden durch Retry plus Deduplizierung behandelt, nicht durch eine erfundene Transaktionsgarantie.

### 4.4 Offline-Recovery und Legacy

- Offline-Kopien sind weiterhin nur server-lokal und **keine verteilte durable Queue**. Ein Prozessabsturz kann solche Kopien weiterhin verlieren.
- Beim Merge in eine Session bleibt die Kopie mit einer `offlineRecovery`-Revision erhalten. `clearRecoveredOfflineRewards` entfernt nach einem erfolgreichen Save nur die tatsächlich übernommenen Rewards; später hinzugekommene Kopien bleiben bestehen.
- Der echte Legacy-Pfad deckt Repair → Index → Pet-Grant → FindPet → Inventory-Snapshot/Schema → Acknowledge → Rejoin/Reintroduction ab.
- UID-Kollisionen und mehrdeutige Rewards bleiben mit vollständigen Datensätzen in stored-only Quarantäne. Es gibt keine stille Löschung und keine geratene Equipment-Zuordnung. Eindeutige Equipment-Refs werden repariert, mehrdeutige durch die vorhandene Normalisierung nicht falsch zugeordnet.

## 5. Regressionstests und Aussagegrenze

`scripts/test_server_stability.py` erzeugt mit Python-Stdlib einen temporären Luau-Runner aus den aktuellen Produktionsquellen. `tests/ServerStabilityProduction.spec.lua` enthält 19 Fälle:

- kontrollierter erster `UpdateAsync`-Halt, neue Mutation und zweiter `savePlayer` über den echten DataManager;
- Session-Verlust während Receipt und gewöhnlicher Receipt-Save-Fehler mit Rollback;
- Save-Fehler vor und nach einem Write, einschließlich mehrdeutigem After-Write-Ergebnis;
- `finishHatch` bei fehlgeschlagenem durablem Reward-Enqueue;
- Lock-Verlust vor Grant und vor Acknowledge, inklusive Retry/Rejoin ohne doppelte Grants;
- Unterbrechung nach Grant-Save und idempotente Reintroduction;
- Reward vor/nach Leave/Release, failed finaler Save, failed Lock-Release und Rejoin während Orphan-Retry;
- Offline-Merge mit Fehler vor der Bestätigung, Recovery nach failed Release und Fencing einer alten Session nach Lock-Timeout;
- Legacy-Vollpfad, Reparatur ohne Pending, Kollision, Ambiguität, Equipment und Inventory-Schema;
- tatsächlicher DataManager-Load für v7 mit fehlender XP, vorhandener XP und dormanter `petIndex.history`.

Die Mocks belegen die aufgerufene Produktionslogik und ihre Reihenfolge. Sie belegen **keine** echte Roblox-Laufzeit, echte DataStore-Atomarität oder reale Netz-Timings. Entsprechende Formulierungen wie „full-path“ beziehen sich nur auf die geladenen Luau-Servicepfade, nicht auf eine produktive Roblox-Integration.

## 6. Owner-Entscheidung: Retention bleibt Merge-Blocker

Ausgangswerte, keine neuen Messwerte: Level 80 bei **34.760 XP / 3.476 Hatches**; `MaxProcessedRewards = 4096` liegt damit nur etwa **620 weitere Hatches** darüber. Danach können neue Rewards und XP am `RewardRetentionLimit` scheitern; Pending kann Rebirth blockieren. Pending-, Quarantäne- und server-lokale Offline-Daten können weiter wachsen. Reale DataStore-Bytegrößen und Quotas wurden nicht gemessen und sind **UNVERIFIED**.

| Option | Daten- und Gameplay-Wirkung | Risiken / benötigte Entscheidung |
| --- | --- | --- |
| **A. Kompaktere Deduplizierung** | Gleiches Dedup-Verhalten mit weniger Speicher pro Marker; keine Eviction und keine XP-Kappung. | Versionierte Migration, kollisionssichere Kodierung und Bestandsdatenprüfung nötig. Vorher/nachher Bytegrößen an echten Testkopien messen. |
| **B. Versioniertes Archiv / Migration** | Aktive Dedup-Menge und ältere Marker werden getrennt versioniert; kann aktive Größe begrenzen. | Archivwachstum, gemeinsames Dedup über beide Bestände, Rebirth/Pending und Wiederherstellung müssen definiert werden. Kein stilles Abschneiden. |
| **C. Separater Outbox-/Dedup-Speicher** | Pending/Outbox und Dedup können vom Hauptspielstand getrennt wachsen und migriert werden. | Mehrere Keys sind keine atomare Transaktion; Locking, Orphans, Quotas, Rejoin und inkonsistente Zwischenstände benötigen ein eigenes Design. |
| **Status quo bis zur Entscheidung** | `4096` bleibt unverändert, neue Marker fail-closed, keine Eviction. | Spielbare Rewards/XP können an der Grenze stoppen; Pending und Quarantäne bleiben Wachstumsrisiken. Keine dauerhafte Lösung. |

Bis zur ausdrücklichen Owner-Auswahl werden weder die Zahl erhöht noch LRU/Eviction, Legacy-Truncation, XP-Kappung oder Precision-Migration implementiert. PR #15 bleibt deshalb Draft und wird nicht gemergt.

## 7. Verifikation und UNVERIFIED

Auf dem Arbeitsstand vollständig ausgeführt:

```text
Finale Suite gegen git archive c7ed9db:
  BASELINE_EXIT=1 / SERVER_STABILITY_TESTS total=19 failures=15

luau-compile über src tests scripts:
  LUAU_SYNTAX_OK=148

luau scripts/standalone-tests.lua:
  365 tests passed

python3 scripts/test_server_stability.py --luau /tmp/colossus-hatch-luau/luau:
  SERVER_STABILITY_TESTS total=19 failures=0

python3 -m unittest tests/test_release_gate.py -v:
  Ran 7 tests / OK

validate_balance_baseline.py --check-generated:
  BALANCE_BASELINE_OK scenarios=192 mixed=4 joinLeave=20 reproducible=True

Alle scripts/validate_*.py, danach place-fähige Validatoren gegen den Rojo-Place:
  SOURCE_VALIDATORS_OK=20 / BUILT_VALIDATORS_OK=19

Luau-LSP analyze / Selene / StyLua:
  ANALYZE_EXIT=0
  0 errors / 3053 warnings / 0 parse errors / STYLUA_EXIT=0

Requires und Remote-Wiring:
  REQUIRES_OK total=538 script_relative=299 shared=239 client_init=21 missing=0
  REMOTE_WIRING_OK registry=40 incoming=24 guards=24 outgoing=16 client=24

Rojo-Build und Reproduktion:
  PLACE_BYTES=12059313
  SHA-256 a251ded9b6b3d48760a8aa636f1d34a198ccd0287f8744d9fc29d463e3dfaf82
  Zweiter Place byteidentisch; 14 Runtime-Dateien und 2 Store-PNGs byteidentisch

scripts/release_gate.py --place /tmp/ColossusHatch.rbxlx:
  Exit 1 / RELEASE_GATE_SUMMARY ready=false blocked=7

git diff --check:
  exit 0
```

Der CI-Status wird erst nach Push für den exakten finalen Head beobachtet und im PR-Body festgehalten; ein grüner Lauf wird nicht vorab behauptet. Die finalen Working-/Staged-Secret-Scans und die Staged-Diff-Prüfung sind Teil der Delivery.

**UNVERIFIED** bleiben insbesondere:

- Roblox Studio, physische Geräte, echte Darstellung, Input, FPS und Speicher;
- produktive DataStores, reale Bestandsdaten, Bytegrößen, Quotas und echte v7→v9-Migration;
- echte `UpdateAsync`-Atomarität, After-Write-Timings, Session-Lock-Fencing und beliebig lange Service-Yields;
- echte Leave/Reward/Release/Rejoin-/Disconnect-Races, BindToClose und verteilte Offline-Recovery;
- mehrspielerische Grant-, Receipt-, Refund- und Presentation-Races;
- exactly-once Visuals, Telemetry und Remote-Events über Prozessabstürze hinweg;
- Store-, Audio-, Asset-Rechte- und Release-Abnahme.

Release-Bereitschaft wird nicht behauptet. Der Release-Gate darf weiterhin `ready=false blocked=7` melden; die Retention-Entscheidung ist zusätzlich ein Merge-Blocker für diesen PR.

## 8. Nachreview auf `e913026`: FIFO-Alter und durchgängige Mutationssperren

### 8.1 Neue Baseline und Reproduktion

Die Nachreview verwendet `e91302608dd2e72232c0cb5f06fac8bc8235e57f` als unveränderte Baseline; deren CI-Lauf 52998619436 war erfolgreich. Die auf diesen Stand erweiterte finale Suite wurde gegen ein frisches `git archive` ausgeführt:

```text
BASELINE_EXIT=1
SERVER_STABILITY_TESTS total=30 failures=9
```

Auf dem korrigierten Arbeitsstand lautet das Ergebnis `SERVER_STABILITY_TESTS total=30 failures=0`. Die gesunden Kontrollen `healthyCannonShotReachesRealBoss` und `healthyPetHeartbeatReachesRealImpact` sind auf beiden Ständen grün. Damit ist ausgeschlossen, dass die neuen Sperr-Tests lediglich wegen ungültiger Zielgeometrie oder eines bereits vorher nicht erreichbaren Schusspfads grün werden.

| ID | Klasse / Schwere | Reproduzierter Codepfad | Korrektur |
| --- | --- | --- | --- |
| R-01 | CONFIRMED BUG / Critical | Ein blockierter Save hält die FIFO. Eine ältere Reward-Action und danach `releasePlayer` werden eingereiht. `releasing = true` führt bei der älteren Reward-Action zu `SessionReleasing`; der Reward landet nur in `offlineRewards`, das Release persistiert ihn nicht und entfernt die Session. | `isCurrentActionBeforeRelease` erlaubt die `SessionReleasing`-Ausnahme ausschließlich für eine Reward-Action, vor der sich nachweislich eine Release-Action in derselben FIFO befindet. Spätere Rewards bleiben hinter dem Release. |
| R-02 | CONFIRMED BUG / Critical | `getData` blieb uneingeschränkt. Cannon-, Pet- und direkte Hatch-Schüsse veränderten nach `saveFailed`/`lockLost` weiterhin HP, Damage, Weakspot-Hits und Combos. Quest- und Monetization-Reads normalisierten denselben gesperrten Datenstand direkt. | `DataManager.assertMutable` und eine zentrale Prüfung in `getData`; zusätzliche Guards vor Layer-Break, Armor-Block, `recordShot` und `recordPetShot`. Receipt prüft die Sperre vor dem Datenzugriff. |

### 8.2 Produktionsnahe Regressionen

Der Harness lädt jetzt zusätzlich die echten `CannonService`-, `PetCombatService`-, `QuestService`- und `MonetizationService`-Module. Die bisherigen Noop-Mocks für Quest und Monetization wurden entfernt; nur externe Presentation, Telemetry und Benachrichtigungs-Spies bleiben kontrolliert.

Neue Fälle auf Baseline rot, nach dem Fix grün:

- `queuedRewardBeforeReleaseIsDurable`: Reward wartet hinter einem kontrollierten Save, Release wird danach eingereiht; der Reward muss vor dem Lock-Release durable sein und keine server-lokale Kopie benötigen.
- `cannonFireAfterSaveFailureDoesNotMutateBoss` und `directShotAfterLockLossDoesNotMutateBoss`: kein Cannon-/Direkt-Schaden nach der Sperre.
- `weakspotShotAfterLockLossDoesNotMutateState`: weder Weakspot-Hit-Zähler noch Combo, HP oder Damage verändern sich.
- `petHeartbeatAfterSaveFailureDoesNotScheduleImpact` und `inFlightPetShotAfterLockLossDoesNotMutateBoss`: keine neuen Pet-Impacts und keine Mutation durch bereits unterwegs befindliche Projektile.
- `armorBlockAfterSaveFailureDoesNotResetCombo`: kein Combo-Reset nach der Sperre.
- `questSnapshotAfterLockLossDoesNotNormalizeData` und `monetizationReadAfterSaveFailureDoesNotNormalizeData`: keine direkte `ensureData`-Mutation mehr über lesende Pfade.

Zentrale Referenzen im korrigierten Stand: `src/server/DataManager.lua:503-516` (`assertMutable`/`getData`), `:568-599` (FIFO-Alter und Reward-Mutation), `src/server/HatchPoolService.lua:773` (Layer-Break), `:842` (Armor), `:1033` (Cannon/Direkt-Schuss) und `:1090` (Pet-Impact). `src/server/ReceiptHandler.lua` prüft `getMutationBlockReason` vor `getData`.

### 8.3 Scope und offene Grenzen

Die vorhandenen 19 Persistenz-/Legacy-Fälle und 365 Standalone-Tests bleiben grün. Final verifiziert sind **148 Syntaxdateien**, **30/30 Produktions-Fälle**, **7 Release-Gate-Unit-Tests**, **20 Source- und 19 Built-Validatoren**, Luau-LSP Exit `0`, Selene **0 Errors / 3.053 Warnungen / 0 Parse Errors**, StyLua Exit `0`, **538 Requires ohne fehlende Referenz** und Remote-Wiring **40/24/24/16/24**. `BALANCE_BASELINE_OK scenarios=192 mixed=4 joinLeave=20 reproducible=True` bleibt unverändert. Der Rojo-Place umfasst **12.070.216 Bytes** mit SHA-256 `9c31c35da3795ae545ea17f7bbd5f86171b9ba18e70fd2268592e32d1ba76521`; ein zweiter Place sowie **14 Runtime-Dateien und 2 Store-PNGs** sind byteidentisch. Das Release-Gate bleibt erwartungsgemäß bei **`ready=false blocked=7`**. `git diff --check` ist sauber; finale Working-/Staged-Secret-Scans und der CI-Status für den neuen Head werden vor Delivery im PR-Body festgehalten.

Keine Änderung an Balancing, Store, XP-Kurve, Retention oder Save-Version. `MaxProcessedRewards = 4096` und die Owner-Optionen A/B/C aus Abschnitt 6 bleiben unverändert und weiter ein Merge-Blocker. Echte Roblox-Schuss-/Weakspot-/Pet-Visual-Races, produktive DataStores und Bestandsdaten, echte Lock-Fencing-Timings, Rejoin/Multiplayer und genau einmalige externe Events bleiben **UNVERIFIED**.

## 9. Nachreview auf `78f7b0c`: Reward-Verlust und Skalierungsregression durch die Lesesperre

### 9.1 Baseline und reproduzierter Befund

Die Remote-Prüfung bestätigte zu Arbeitsbeginn `78f7b0c4973706ec795098730ac00db6391862a0` als Head von `vibe/technical-stability-audit-288d65`; die PR-Basis bleibt `vibe/main-station-layout-288d65` bei `fe2c4918239a048ae11bb141e614bb146c10bed6`. Die Baseline-CI 53017582329 war erfolgreich. Ein frisches `git archive` dieser Baseline erhielt ausschließlich den finalen Testgenerator und die finalen Tests; alle Produktionsquellen blieben unverändert:

```text
BASELINE_EXIT=1
SERVER_STABILITY_TESTS total=36 failures=4
```

Rot waren genau:

```text
finishHatchAfterSaveFailurePreservesLuckyOfflineReward:
  Pre-existing save failure skipped queueReward: expected 1, got 0
finishHatchAfterLockLossPreservesLuckyOfflineReward:
  Pre-existing lock loss skipped queueReward: expected 1, got 0
mixedLobbyScalingSurvivesSaveFailure:
  Locked player was removed from lobby DPS: expected 86.03815789473684, got 25
mixedLobbyScalingSurvivesLockLoss:
  Locked player was removed from lobby DPS: expected 86.03815789473684, got 25
```

`healthyFinishHatchStillGrantsExactlyOneLuckyReward` und `snapshotLuckReadsAfterSaveFailureDoNotNormalizeData` blieben auf der Baseline grün. Auf dem korrigierten Stand lautet das Ergebnis `SERVER_STABILITY_TESTS total=36 failures=0`.

| ID | Klasse / Schwere | Code-Nachweis und reproduzibles Szenario | Korrektur und Nebenwirkungen |
| --- | --- | --- | --- |
| R-03 | CONFIRMED BUG / Critical | War ein verbundener, berechtigter Teilnehmer vor `finishHatch` bereits durch `saveFailed` oder `lockLost` gesperrt, warf `DataManager.getData` vor der Reward-Erzeugung. Der äußere `pcall` protokollierte nur „Reward failed“; `queueReward` wurde nie erreicht. Es entstand weder Pending- noch Offline-Recovery, obwohl der Hatch abgeschlossen wurde. | `finishHatch` liest Pity/Luck aus einem Deep-Copy-Snapshot und erreicht `queueReward` auch bei bestehender Sperre. Bei Snapshot-Fehler bleiben die initialisierten Pool-Werte erhalten statt neutral auf 0 zu fallen. `queueReward` bleibt fail-closed; die Offline-Kopie wird erst nach Rejoin gemergt und claimed. Keine zusätzliche Release-Ausnahme. |
| R-04 | CONFIRMED BUG / High | Dieselbe Guard-Regression entfernte gesperrte Spieler aus `getLobbyDps`, `getLobbyLevel`, `countCyclePets`, Server-Luck und Shatter. Ein äußerer Snapshot allein hätte DamageBoost noch auf 1 fallen lassen, weil `getNominalDps` erneut den gesperrten Monetization-Pfad aufrief. Die Mixed-Lobby verlor nachweislich DPS 86,03815789473684 → 25. | Reine Cycle-/Reward-Berechnungen verwenden `DataManager.getDataSnapshot`; DamageBoost wird aus demselben Snapshot berechnet. Server-/Rarity-Luck und Shatter lesen bei gesunden Sessions weiter live und nutzen den Snapshot nur nach einem fehlgeschlagenen gesperrten Live-Zugriff. Gesunde Schüsse erhalten dadurch keinen zusätzlichen Deep Copy pro Schuss. |
| R-05 | POTENTIAL RISK / Medium | Snapshots können bei großen Processed-/Legacy-Beständen Speicher und Rechenzeit benötigen. Die Freshness des letzten lokalen Standes nach einem echten verteilten `lockLost` ist mit dem Fake nicht beweisbar. | Deep Copies sind auf Cycle-/Reward-Berechnungen und den Fehlerfallback begrenzt, nicht auf jeden gesunden Schuss. Reale Speicher-/FPS-Kosten und verteilte Freshness bleiben **UNVERIFIED**; es wird keine verteilte Konsistenzgarantie behauptet. |

Die Skalierungsausgrenzung wird damit ausdrücklich als **durch den neuen Guard eingeführte Regression**, nicht als akzeptierte Design-Entscheidung klassifiziert. Das Lesen eines Snapshots ist keine Mutationsfreigabe: `getData`, `assertMutable`, Update-, Receipt- und Gameplay-Guards bleiben bestehen.

### 9.2 Konkrete Umsetzung

Zentrale Referenzen im korrigierten Stand:

- `src/server/DataManager.lua:516`: `getDataSnapshot` gibt ausschließlich `deepCopy(session.data)` zurück und ändert keinen Session-Zustand.
- `src/server/HatchPoolService.lua:300`, `:429-469`, `:695`, `:826`, `:1180`, `:1335`: Snapshot-basierte Entries, nominale/Lobby-DPS, Level, Reward-Pity/Luck, Shatter-Fallback, Pet-Zählung und Join-Cache.
- `src/server/MonetizationService.lua:34`, `:61-79`, `:299`: Live-Read mit Snapshot-Fallback, Normalisierung im Sperrfall nur auf der Kopie und optionales Datenargument für den Damage-Multiplikator.
- `finishHatch` claimt weiterhin nur bei `queued == true`. FIFO, `isCurrentActionBeforeRelease`, Pending → Grant → Acknowledge und Offline-Recovery wurden nicht verändert.

### 9.3 Regressionstests und Aussagegrenze

- Die beiden `finishHatch`-Fälle sperren die echte DataManager-Session **vor** dem Hatch-Abschluss. Entry-Caches starten bewusst neutral, damit ein reiner Cache-Fallback den Fehler nicht verdeckt. Mit kontrolliertem Roll 50 ergeben Pity 17/Luck 4 nach der echten `HatchMath` **Rare**, ohne Luck **Common**. Der Offline-Reward muss Rare und `pityAfter = 18` enthalten, vor Recovery darf kein Grant/Presentation erfolgen.
- Recovery wird für Save-Fehler und Lock-Verlust getrennt durch den echten Load-/Merge-/Claim-Pfad getrieben. Danach existieren genau ein Pet, ein Hatch, Pity 18 und eine Presentation; ein zweiter Claim erzeugt keine Duplikate. Der Lock-Verlust-Test simuliert Lock-Timeout und Rejoin, nicht echte Roblox-Verteilung.
- Die Healthy-Kontrolle durchläuft denselben Lucky-Reward normal durable und erzeugt im Test genau ein Ergebnis.
- Beide Mixed-Lobbys messen zuerst zwei gesunde Spieler und dann denselben Stand mit einem gesperrten stärkeren Spieler. DPS, Level, Pet-Anzahl, Server-Luck und Shatter müssen identisch bleiben; DamageBoost ist konfiguriert und owned, damit ein neutraler Multiplikator nicht unbemerkt akzeptiert wird.
- `snapshotLuckReadsAfterSaveFailureDoNotNormalizeData` belegt, dass `ensureData` auf der Kopie das leere echte `monetization`-Table nicht verändert.

Final lokal verifiziert:

```text
365 tests passed
SERVER_STABILITY_TESTS total=36 failures=0
Baseline git archive 78f7b0c: SERVER_STABILITY_TESTS total=36 failures=4
LUAU_SYNTAX_OK=148
Release-Gate-Unit-Tests: Ran 7 tests / OK
SOURCE_VALIDATORS_OK=20 / BUILT_VALIDATORS_OK=19
ANALYZE_EXIT=0
Selene: 0 errors / 3053 warnings / 0 parse errors
STYLUA_EXIT=0
REQUIRES_OK total=538 script_relative=299 shared=239 client_init=21 missing=0
REMOTE_WIRING_OK registry=40 incoming=24 guards=24 outgoing=16 client=24
BALANCE_BASELINE_OK scenarios=192 mixed=4 joinLeave=20 reproducible=True
PLACE_BYTES=12078928
SHA-256 bdd17d1a6a5636c09f1f24166192b0713f7d3d34901704526a61c49ae4e1c385
PLACE_REPRO_OK
ARTIFACT_REPRO_OK runtime=14 store_png=2
RELEASE_GATE_SUMMARY ready=false blocked=7
```

Der erste Validatorenloop wurde wegen fehlendem `LUAU` in der Shell-Umgebung abgebrochen und anschließend mit `export LUAU=/tmp/colossus-hatch-luau/luau` vollständig erfolgreich wiederholt; das war kein Code- oder Testfehler. Der Animal-Generator erzeugte alle Assets byteidentisch; seine tabbasierte Luau-Zwischenausgabe wurde mit dem Repository-StyLua auf den checked-in Stand formatiert, ebenso byteidentisch.

**UNVERIFIED** bleiben insbesondere echte Roblox-/Studio-/Geräte-Laufzeit, produktive DataStores und Bestandsdaten, echte UpdateAsync-/After-Write-/Lock-Timings, verteilte Snapshot-Freshness nach `lockLost`, Leave/Reward/Release/Rejoin-/Disconnect-Races, Prozessabsturz vor Rejoin, Multiplayer, reale Deep-Copy-Speicher-/FPS-Kosten, exactly-once externe Events sowie Store-, Audio- und Asset-Rechte-Abnahme. Server-lokale Offline-Kopien bleiben keine verteilte durable Queue.

Keine Balancing-, Store-, XP-, Retention- oder Save-Versionsänderung. `MaxProcessedRewards = 4096`, die Owner-Optionen A/B/C und `totalHatches = 1e308` bleiben unverändert; Retention bleibt ein Merge-Blocker. Release-Bereitschaft wird nicht behauptet. Finale Diff-/Secret-Prüfung, normaler Push und CI für den exakten Delivery-Head werden im PR-Body festgehalten.

## 10. Owner-Policy auf `d9b85c8`: autoritative Rolls und Deferred-Entitlement-Handoff

### 10.1 Baseline, Entscheidung und Klassifikation

Arbeits-Baseline ist `d9b85c84890a0261e245ce243b149407e6fb8a72` auf `vibe/technical-stability-audit-288d65`; lokaler Head und Remote waren zu Arbeitsbeginn identisch. Die PR-Basis bleibt `vibe/main-station-layout-288d65` bei `fe2c4918239a048ae11bb141e614bb146c10bed6`. `main` wurde nicht verwendet. Die bisherigen Abschnitte 8 und 9 bleiben historische Nachreviews; ihre pauschale Snapshot-Nutzung nach `lockLost` ist durch die ausdrückliche neuere Owner-Policy überholt.

Owner-Policy: Lokale Snapshots dürfen produktiv nur bei `saveFailed` weiterverwendet werden. Nach `lockLost`, `readOnly` oder `releasing` dürfen alte lokale Daten nicht mehr für Lobby-DPS, Level, Pet-Anzahl, Server-Luck, Shatter oder Hatch-Pity/Luck verwendet werden. Für einen Reward-Anspruch ohne lesbaren autoritativen Stand hat der Owner ausdrücklich **Durable Entitlement + Handoff** gewählt, nicht Memory-only-Deferral oder einen Offline-Roll ohne Haupt-Lock.

| ID | Klasse / Schwere | Code-Nachweis und reproduzierbares Szenario | Korrektur / verbleibende Grenze |
| --- | --- | --- | --- |
| R-06 | CONFIRMED BUG / Critical | Auf dem alten Stand konnte ein Server mit lokal Pity 17/Luck 4 trotz fremdem neueren Hauptstand alte DPS-, Pet-, Rarity- und Pity-Werte produktiv verwenden. Die isolierte Reproduktion ergab `stale_dps=25.000000`, `authoritative_dps=39.436605`, `stale_rarity=Rare`, `stale_pityAfter=18` und nach Recovery `recovered_pity=18` statt autoritativ 41; die durable Pity regressierte von 40 auf 18. | `SessionActionMath.canUseLocalSnapshot`, `DataManager.getCalculationData` und ausschließlich autoritative Rolls im Handoff. Gesunde Sessions lesen live ohne Copy, `saveFailed` weiter mit Copy; `lockLost`/`readOnly`/`releasing` werden ausgeschlossen. |
| R-07 | CONFIRMED BUG / Critical | War ein berechtigter Teilnehmer vor `finishHatch` gesperrt oder nicht mehr verbunden, durfte der vorherige Snapshot-Fallback nach der neuen Policy nicht mehr den Reward erzeugen. Ein reiner Warnlog oder Neutral-Fallback würde entweder den Anspruch verlieren oder veraltete Pity/Luck-Werte übernehmen. | `finishHatch` erzeugt eine GUID-Entitlement-UID und schreibt bei fehlendem Calculation-Stand ein ungerolltes Deferred-Entitlement. Erst der Load unter dem Haupt-Lock rollt aus dem durable Stand; kein Fallback auf `entry.pity` oder `entry.rarityLuckBonus`. |
| R-08 | POTENTIAL RISK / High | Haupt- und Deferred-Key sind zwei getrennte `UpdateAsync`-Operationen und damit keine atomare verteilte Transaktion. Server-lokale Memory-Kopien überleben keinen Prozessabsturz; Visuals, Telemetry und Remote-Events sind nicht exactly-once. | Idempotente Retry-State-Machine über die Entitlement-/Reward-UID: Roll unter Haupt-Lock → Pending-Haupt-Save → Deferred-Ack. UID-Prüfung gegen Pending, Processed und vorhandene Pets verhindert Doppel-Rolls. Echte Fencing-, Crash- und Rejoin-Timings bleiben **UNVERIFIED**. |
| R-09 | POTENTIAL RISK / Medium | Die alte gesunde Cycle-Berechnung erzeugte bei 4095 Markern fünf volle Snapshot-Copies. Atomare Mutationen und der DataStore-Save besitzen weiterhin eigene Kopien; reale Roblox-Speicher-/FPS-Kosten sind nicht aus dem Fake ableitbar. | Gesunde Calculation-Reads verwenden den Live-Stand ohne Deep Copy; `saveFailed` kopiert weiterhin. Synthetische Vorher/Nachher-Messung unter 10.3, keine produktive DataStore-Messung. |
| R-10 | CONFIRMED BUG / Medium | Die neuen No-Store-Deferred-Pfade referenzierten `persistenceRequired` vor seiner lokalen Deklaration. Luau-LSP meldete `Unknown global 'persistenceRequired'` und `LocalShadow`; im Studio-Memory-Fall wurde dadurch statt der lokalen Funktion ein nicht definiertes Global referenziert. | Forward-Deklaration in `src/server/DataManager.lua:141` und Zuweisung in `:335-337`. `studioMemoryDeferredHandoffDoesNotClaimDurablePersistence` in `tests/ServerStabilityProduction.spec.lua:726-757` durchläuft Deferral, Rejoin, autoritativen Memory-Roll, Claim und Duplikat-Retry ohne Store. |
| D-02 | DESIGN DECISION / High | `MaxProcessedRewards = 4096`, Pending, Quarantäne, Offline-Kopien und jetzt auch Deferred-Entitlements benötigen eine langfristige Retention-Policy. `totalHatches = 1e308` bleibt ebenfalls separat offen. | Keine Erhöhung, Eviction, Legacy-Truncation, XP-Kappung oder Precision-Migration. Owner-Optionen A/B/C aus Abschnitt 6 und der extreme Zahlenfall bleiben Merge-Blocker. |

### 10.2 Konkreter Handoff-Zustandsautomat

- `src/shared/SessionActionMath.lua:39-54`: `canUseLocalSnapshot` priorisiert `lockLost`, danach `readOnly` und `releasing`; `saveFailed` allein bleibt lesbar, aber nicht mutierbar.
- `src/server/DataManager.lua:770-788`: `getCalculationData` gibt gesund `session.data` ohne Copy zurück, bei `saveFailed` `deepCopy(session.data)` und sonst einen Fehler. `getDataSnapshot` bleibt eine ebenfalls gesperrte explizite Copy-API. `getData` und alle Mutations-Guards bleiben unverändert fail-closed. Deferred-Write steht in `:174-199`, der Handoff in `:564-630`, der Load in `:632-750` und die öffentliche Deferral-API in `:1056-1058`.
- `src/shared/RewardRollMath.lua:27-85`: Versionierte Entitlements werden in `:27-54` validiert; `roll` ab `:56` verwendet ausschließlich das übergebene autoritative `data.pity` beziehungsweise `pityOverride` und `data.monetization.rarityLuck`. Die bisherige Zufallsreihenfolge Rarity → Pet-ID → Trait sowie `variant = "Base"` bleiben erhalten. Die Reward-UID ist die Entitlement-ID.
- `src/server/HatchPoolService.lua:300-317`, `:441-473`, `:695-770`, `:819-830` und `:1173-1185`: `buildEntries`, `getLobbyDps`, `getLobbyLevel`, `finishHatch`, Shatter-Fallback und `countCyclePets` verwenden `getCalculationData`. Bei fehlendem erlaubten Stand wird `skipReveal = true` gesetzt und `DataManager.deferReward` aufgerufen; es gibt keinen gerollten Offline-Full-Reward aus altem Pity/Luck.
- `src/server/MonetizationService.lua:34-42`: Server-/Rarity-Luck und DamageBoost lesen über denselben Calculation-Pfad. Die `saveFailed`-Mixed-Lobby bleibt erhalten; die drei anderen Sperrgründe liefern keinen alten Scaling-Input.
- `src/shared/GameConfig.lua:348-349`: `DeferredKeyPrefix = "DeferredPlayer_"` und `DeferredVersion = 1`. Der Hauptspielstand bleibt **v9**; es gibt kein Main-Schema-v10 und keine XP-Migration.

Der Handoff in `DataManager.loadPlayer` führt offene Ack- und Memory-Kopien zusammen, liest `DeferredPlayer_<userId>`, verwirft keine ungültigen oder unbekannten Bestände still und sortiert gültige Entitlements nach `acquiredAt`, dann ID. Fehlende UIDs werden unter dem erworbenen Haupt-Lock mit `RewardRollMath.roll` und einer über den Batch fortgeschriebenen `pityCursor`-Kette in `pendingRewards` eingereiht. Erst ein erfolgreicher `savePlayer` für diese Haupt-Revision erlaubt das Entfernen der Deferred-Entitlements.

Dadurch gelten im Fake nachweisbar folgende Grenzen: Crash/Fehler vor dem Haupt-Save lässt das Entitlement bestehen; nach dem Haupt-Save vor dem Ack verhindern Pending-/Processed-/Pet-UIDs einen zweiten Roll; ein Ack-Fehler hinterlässt eine Ack-Kopie für den Retry, obwohl der Haupt-Reward bereits durable ist. Ein Deferred-Write-Fehler hinterlässt eine Memory-Kopie und meldet `false`; diese Kopie ist ausdrücklich **nicht** durable. Der Studio-Memory-Modus ist ebenso kein verteilter Persistenznachweis.

### 10.3 Regressionen und synthetische Copy-Messung

Aktuell lokal grün:

```text
366 tests passed
SERVER_STABILITY_TESTS total=49 failures=0
HEALTHY_CYCLE_READ_BENCHMARK markers=4095 calculation_calls=5 snapshot_calls=0
BENCH_SUMMARY runs=5 min=0.024227 median=0.025115 max=0.025528
```

Die 49 Server-Fälle umfassen 46 produktionsnahe Service-Fälle und drei direkte `RewardRollMath`-Fälle. Neu abgedeckt sind insbesondere:

- `finishHatchAfterLockLossDefersRollUntilAuthoritativeRejoin`: nach `lockLost` existiert nur ein ungerolltes Entitlement; nach Rejoin aus durablem Pity 17/Luck 4 entsteht genau ein `Rare/18`, danach genau ein Pet/Hatch/XP/Presentation und kein Duplikat beim zweiten Claim.
- `tests/ServerStabilityProduction.spec.lua:574-637`, `lockLostHandoffUsesNewerDurableStateWithoutRegression`: alter lokaler Stand Pity 17/Luck 4 gegen durablem Fremdstand Pity 40/Luck 0, XP 999, ein Pet und sieben Hatches. Vor Rejoin sind Scaling-DPS und Pet-Zahl 0; das Entitlement enthält weder `rarity` noch `pityAfter`. Nach Rejoin wird autoritative DPS >25 geladen, der Pending-Reward ist `Common/41`; nach Claim stehen Pity 41, XP 1009, zwei Pets und acht Hatches mit genau einem `HatchResult` fest. Ein zweiter Claim ändert nichts.
- `deferredMainSaveFailureRetainsEntitlementForRetry`, `deferredAcknowledgementFailureRetriesWithoutDuplicate` und `deferredWriteFailureRetainsMemoryUntilRetry`: getrennte Fehler vor Haupt-Save, vor Deferred-Ack und vor Deferred-Write.
- `studioMemoryDeferredHandoffDoesNotClaimDurablePersistence`: ohne Store bleibt das Entitlement zunächst nur im Memory; nach Rejoin wird aus dem frischen Memory-Hauptstand `Common/1` statt aus dem verworfenen lokalen Pity 17/Luck 4 gerollt. Claim und Retry erzeugen genau ein Pet und ein `HatchResult`. Das ist ein Funktionstest des Memory-Modus, kein Durability-Nachweis.
- `readOnlyFinishHatchDefersWithoutLocalRoll` und `releasingFinishHatchDefersWithoutLocalRoll`: kein lokaler Roll, Grant oder `HatchResult` nach diesen Sperrgründen.
- `mixedLobbyScalingSurvivesSaveFailure` bleibt unverändert grün. `mixedLobbyScalingExcludesLockLostInput`, `...ReadOnlyInput` und `...ReleasingInput` belegen dagegen, dass nur der gesunde schwächere Spieler in DPS/Level/Pets/Scaling eingeht; Server-Luck wird 0 und Shatter 1, statt die Boosts des gesperrten stärkeren Spielers zu übernehmen.
- `RewardRollMath.rollUsesAuthoritativePityAndActiveLuck`, `pityOverrideChainsWithoutFallingBackToStaleData` und `invalidEntitlementsAreRejected` testen den echten Roll samt UID, Luck, Pity-Kette und Validierung. `SessionActionMath.localSnapshotPolicyAllowsOnlyHealthyAndSaveFailedStates` testet auch die Priorität bei kombiniert gesetzten Flags.
- `tests/ServerStabilityProduction.spec.lua:526-572`, `healthyCycleNearMarkerLimitAvoidsSnapshotCopies`: füllt 4095 Marker, zählt echte DataManager-Aufrufe und gewährt anschließend genau einmal bis 4096 Marker mit einem Pet, einem Hatch, 10 XP und einem `HatchResult`.

Vor der Optimierung maß derselbe synthetische Fake-Harness bei 4095 Markern fünf volle Deep Copies mit Median **539,714 µs pro Copy**, **0,002861 s** für die fünf Snapshot-Zugriffe und **0,028977 s** Cycle-Wall-Time (fünf Läufe). In fünf finalen optimierten Läufen blieb die Suite jeweils bei 49/49 grün und erreichte `calculation_calls=5`, `snapshot_calls=0`; die Wall-Time betrug median **0,025115 s** bei Minimum **0,024227 s** und Maximum **0,025528 s**. Das ist eine streuende synthetische Größenordnungsmessung ohne Signifikanzaussage, keine produktive DataStore- oder Roblox-FPS-Messung; atomare Mutations-Backups und Save-Copies bleiben bestehen. Reale Speicher-, CPU- und FPS-Auswirkungen sind **UNVERIFIED**.

Weitere final lokal ausgeführte Checks:

```text
LUAU_SYNTAX_OK=150
Release-Gate-Unit-Tests: Ran 7 tests / OK
SOURCE_VALIDATORS_OK=20 / BUILT_VALIDATORS_OK=19
ANALYZE_EXIT=0
Selene: 0 errors / 3062 warnings / 0 parse errors
STYLUA_EXIT=0
REQUIRES_OK total=548 script_relative=300 shared=248 client_init=21 missing=0
REMOTE_WIRING_OK registry=40 incoming=24 guards=24 outgoing=16 client=24
BALANCE_BASELINE_OK scenarios=192 mixed=4 joinLeave=20 reproducible=True
PLACE_BYTES=12108950
SHA-256 f3792624c1abc9ab5edfd51cf5cbf547c69197c551144b894d051a51cb9004e8
PLACE_REPRO_OK
ARTIFACT_REPRO_OK runtime=14 store_png=2 animal_config=1
RELEASE_GATE_SUMMARY ready=false blocked=7
SECRET_SCAN_OK mode=working files=16 findings=0
```

### 10.4 Aussagegrenze und offene Owner-Punkte

Die Tests laden die echten Luau-Module und injizieren Fehler an DataManager-, HatchPool-, PetIndex-, Team-, Quest- und Monetization-Grenzen. Sie beweisen keine echte Roblox-Laufzeit, keine echte `UpdateAsync`-Atomarität und keine verteilte Exactly-once-Garantie. **UNVERIFIED** bleiben insbesondere Studio/Geräte, produktive DataStores und Bestandsdaten, reale Bytegrößen/Quotas, Lock-Fencing und After-Write-Timings, Prozessabsturz vor Rejoin, Leave/Reward/Release/Rejoin-/Disconnect-Races, Multiplayer, externe Events sowie Store-/Audio-/Asset-Rechte-Abnahme.

Keine Balancing-, Store-, XP-, Retention- oder Haupt-Save-Versionsänderung. `MaxProcessedRewards = 4096`, Owner-Optionen A/B/C und `totalHatches = 1e308` bleiben unverändert; Retention bleibt ein Merge-Blocker. Der Release-Gate darf weiterhin `ready=false blocked=7` melden. Release-Bereitschaft wird nicht behauptet; finale Diff-/Secret-Prüfung und CI für den exakten Delivery-Head werden im PR-Body festgehalten.

## 11. Variante A, In-flight-Lock-Verlust und Pending-Pity-Cursor auf `543b765`

### 11.1 Entscheidungszeitpunkt und Baseline

Arbeits-Baseline ist `543b7650e0758b8bb32160d1fbd667d4229fd117`; lokaler Head, Remote-Taskbranch und PR #15 waren zu Arbeitsbeginn identisch. Die Referenzbasis bleibt `vibe/main-station-layout-288d65` bei `fe2c4918239a048ae11bb141e614bb146c10bed6`. `main` wurde nicht verwendet.

Der Owner hat **Variante A – separate Warteliste über `DeferredPlayer_` – erst im Review-Auftrag vom `2026-12-31T19:56:20Z` als Architektur freigegeben**. Diese Freigabe wird nicht rückwirkend auf frühere Stände oder Reviews bezogen. Der Hauptspielstand bleibt **DataStore v9**. Sie ist keine Freigabe für einen Merge oder eine produktive Migration; Implementierung und QA bleiben in Owner-Checkliste 7d offen. Die offene Retention-Entscheidung aus 7c wird dadurch nicht aufgelöst.

| ID | Klasse / Schwere | Code-Nachweis und Szenario | Korrektur |
| --- | --- | --- | --- |
| R-11 | CONFIRMED BUG / Critical | Ein Roll konnte healthy beginnen und danach vor oder während `queueReward` durch `lockLost`, `readOnly` oder `releasing` gesperrt werden. Der Fehlerfallback legte dennoch einen fertigen Offline-Reward mit alter Rarity und `pityAfter` an. Vor-write und after-write mit neuem Fremdstand reproduzierten jeweils `Rare/18`. | `RewardRollMath.fromReward` und `deferBlockedRewardRoll` erzeugen nur ein ungerolltes Entitlement mit derselben UID. Matching lokale Kopien werden nur bei identischer UID, `cycleId` und `acquiredAt` verworfen. `saveFailed` behält den bisherigen Offline-Pfad. |
| R-12 | CONFIRMED BUG / High | `handoffDeferredRewards` initialisierte `pityCursor` nur aus `data.pity` und migrierte Legacy-Pending erst nach den neuen Rolls. Durable Pity 17 plus Pending `pityAfter = 18` erzeugte daher fälschlich 18 statt 19; mehrere Entitlements ergaben 18/18/19 statt 18/19/20. | Migration und Normalisierung laufen vor dem Roll. Der Cursor folgt dem letzten Pending-`pityAfter` in FIFO-/Claim-Reihenfolge und anschließend der Kette der neuen Rewards. |

### 11.2 Rot-Nachweis auf der unveränderten Baseline

Ein frisches `git archive` von `543b7650e0758b8bb32160d1fbd667d4229fd117` erhielt ausschließlich die neuen Tests und die After-Write-Fault-Injection des Harness; alle Produktionsquellen blieben unverändert:

```text
BASELINE_EXIT=1
SERVER_STABILITY_TESTS total=55 failures=6
```

Rot waren genau:

```text
deferredHandoffChainsMultipleEntitlementsAndRetry:
  expected 18/19/20, got 18/18/19
deferredHandoffMigratesPendingBeforeRollingAndUsesPendingPity:
  order=roll,migrate,migrate pityAfter=18
inFlightLockLossAfterWriteDefersSameUid:
  After-write lock loss created offline roll Rare/18: expected 0, got 1
inFlightLockLossBeforeWriteDefersSameUid:
  In-flight lock loss created offline roll Rare/18: expected 0, got 1
readOnlyAfterHealthyRollDefersInsteadOfOfflineReward:
  expected 0, got 1
releasingAfterHealthyRollDefersInsteadOfOfflineReward:
  expected 0, got 1
```

Die anderen 49 Fälle blieben auf der Baseline grün. Logs: `/tmp/p4-baseline-red-archive.log` und nach der letzten Testpräzisierung `/tmp/p4-baseline-red-final-tests.log`.

### 11.3 Umsetzung und grüne Regressionen

- `src/shared/RewardRollMath.lua:56-75`: `fromReward` überträgt nur die bereits versionierten Entitlement-Felder, setzt `skipReveal = true` und validiert das Ergebnis. Rewards ohne vollständige Metadaten behalten das bisherige Verhalten anderer `queueReward`-Aufrufer.
- `src/server/DataManager.lua:1075-1106`: `discardRolledReward` und `deferBlockedRewardRoll` verwerfen nur blockierte Rolls mit identischer UID, `cycleId` und `acquiredAt` aus lokalen Pending-/Offline-Kopien und schreiben anschließend das ungerollte Entitlement. `src/server/DataManager.lua:1108-1142`: `queueReward` nutzt diesen Pfad auch bei einem Session-Wechsel während der FIFO-Action.
- `src/server/DataManager.lua:564-570`: `finitePity` akzeptiert nur endliche Werte. `src/server/DataManager.lua:572-645`: Der Handoff migriert und normalisiert zuerst, liest danach den letzten Pending-`pityAfter` und erst anschließend die Deferred-Entitlements. Ein fehlender oder ungültiger Pending-Wert fällt auf den durable Pity-Stand zurück; ein legitimer Pity-Reset durch den letzten Pending-Reward bleibt erhalten.
- `tests/ServerStabilityProduction.spec.lua:879-955`: Vor-write und after-write starten den Roll healthy und ersetzen den DataStore-Stand durch einen neueren Fremdstand mit Pity 40, XP 999, einem Pet und sieben Hatches. Nach dem Fix existieren weder Offline- noch lokale Pending-Kopien des alten `Rare/18`-Rolls, sondern nur das ungerollte Entitlement mit derselben UID. Rejoin rollt autoritativ `Common/41`; Claim und Retry erzeugen genau ein Ergebnis ohne Pity-Regression.
- `tests/ServerStabilityProduction.spec.lua:957-999`: `readOnly` und `releasing` werden erst nach dem gesunden Roll vor `queueReward` gesetzt. Auch hier bleibt nur das ungerollte Entitlement; der bisherige `saveFailed`-Fall `finishHatchDoesNotClaimFailedRewardSave` bleibt grün und behält seinen Offline-Reward.
- `tests/ServerStabilityProduction.spec.lua:1001-1047`: Ein Legacy-Pending-Reward wird nachweislich vor dem Roll migriert (`migrate` vor `roll`). Durable Pity 17 plus Pending 18 ergibt Deferred Common mit Pity 18 und `pityAfter = 19`; Claim und zweiter Claim bleiben duplikatfrei.
- `tests/ServerStabilityProduction.spec.lua:1049-1101`: Zwei Deferred-Entitlements ergeben zusammen mit Pending 18 die Sequenz **18/19/20**. Ein Ack-Fehler und Retry lassen die Roll-Anzahl bei zwei, entfernen die Warteliste erst nach dem Haupt-Save und erzeugen nach Claim genau drei Pets/Hatches/XP-Ergebnisse ohne Pity-Regression.

Aktuell lokal grün:

```text
SERVER_STABILITY_TESTS total=55 failures=0
Baseline git archive 543b765: SERVER_STABILITY_TESTS total=55 failures=6
366 tests passed
LUAU_SYNTAX_OK=150
Release-Gate-Unit-Tests: Ran 7 tests / OK
SOURCE_VALIDATORS_OK=20 / BUILT_VALIDATORS_OK=19
ANALYZE_EXIT=0
Selene: 0 errors / 3062 warnings / 0 parse errors
STYLUA_EXIT=0
REQUIRES_OK total=548 script_relative=300 shared=248 client_init=21 missing=0
REMOTE_WIRING_OK registry=40 incoming=24 guards=24 outgoing=16 client=24
BALANCE_BASELINE_OK scenarios=192 mixed=4 joinLeave=20 reproducible=True
BENCH_SUMMARY runs=5 min=0.022891 median=0.023156 max=0.024619
PLACE_BYTES=12122300
SHA-256 ac7ea9e838fd15cd06f0593ab3a92715a1e1153419c8c2515d16dd906d6701df
PLACE_REPRO_OK
ARTIFACT_REPRO_OK runtime=14 store_png=2 animal_config=1
RELEASE_GATE_SUMMARY ready=false blocked=7
```

### 11.4 Scope und UNVERIFIED

Keine neuen Keys, Schemas, Features oder Retention-Regeln; keine Balancing-, Store-, XP- oder Haupt-Save-Versionsänderung. `MaxProcessedRewards = 4096` und `totalHatches = 1e308` bleiben unverändert. Variante A ist eine Architekturfreigabe für die vorhandene `DeferredPlayer_`-Warteliste, keine rückwirkende Freigabe, kein Merge und keine produktive Migration.

Echte Roblox-/Studio-/DataStore-Prüfungen, Bestandsdaten, Lock-Fencing, Rejoin und Multiplayer bleiben **UNVERIFIED**. After-write ist nur mit dem ausdrücklich geforderten neueren Fremdstand getestet; ein mehrdeutiges After-Write-Ergebnis ohne neueren Fremdstand ist nicht als atomar gelöst dargestellt. Memory-Kopien bleiben nicht durable und externe Events nicht exactly-once. Release-Bereitschaft wird nicht behauptet.

## 12. Retention „Messen + kompakt“ auf `9762230`

### 12.1 Owner-Auswahl und unveränderter produktiver Stand

Der Owner hat auf Baseline `9762230da669ff40de25711f83f9643a376c9ea0` **„Messen + kompakt“** gewählt. Diese Auswahl ersetzt nicht die noch offene konkrete Kapazitätszahl und ist keine Implementierungs-, Migrations- oder Merge-Freigabe. `MaxProcessedRewards = 4096`, DataStore **v9** und die freigegebene `DeferredPlayer_`-Warteliste bleiben unverändert. Es gibt keine Eviction, Legacy-Truncation, XP-Kappung, neuen DataStore-Keys oder Balancing-/Store-Änderungen. Ausschließlich lokale Modelle und Python-Stdlib wurden verwendet; es fanden keine externen DataStore-Zugriffe statt.

### 12.2 Messprotokoll und lokale Ergebnisse

Das reproduzierbare [Messprotokoll](reward_retention_2026-12-31.md) und sein [JSON-Nachweis](reward_retention_2026-12-31.json) messen deterministisches Compact-JSON als **lokale Schätzwerte**, nicht als Roblox-Serialisierung. Erfasst sind 0/3.476/4.096 Marker, zusätzliche 5.120 für die Kapazitätsprojektion sowie 8 Pending-, 8 Pet-, 4+4 Quarantäne- und 8 Deferred-Datensätze. Die UID-Mischung ist synthetisch; 90/10 GUID/Legacy ist ein Sensitivitätsfall und kein Bestandswert.

| Lokale Schätzung | current | Full-UID-Array | R2 |
| --- | ---: | ---: | ---: |
| 4.096 kanonische GUIDs, nur Marker | 180.274 B | 159.794 B | 122.964 B |
| 4.096 kanonische GUIDs, Reward-Teilmenge + Deferred | 186.672 B | 166.192 B | 129.362 B |
| 4.096 Legacy-UIDs, nur Marker | 139.314 B | 118.834 B | 139.348 B |

R2 spart im kanonischen Modell 31,790 % bei den Markern und 30,701 % in der Reward-Teilmenge, bei ausschließlichen Legacy-UIDs praktisch nichts. Die synthetische Python-Messung (fünf Prozesse × sieben Wiederholungen) zeigt geringere Decode-Peaks für R2, aber einen langsameren GUID-/Base64URL-Lookup als die Current-Map; das Full-UID-Array ist wegen linearer Suche am langsamsten. Diese Werte sind **keine Luau-/Roblox-CPU-, Speicher- oder FPS-Aussage**.

### 12.3 Bedingter Vorschlag und offene Freigabe

Die [einseitige Owner-Vorlage](reward_retention_proposal_2026-12-31.md) spezifiziert R2 innerhalb des vorhandenen `processedRewards`-Feldes: volle 128 Bit als 22 Base64URL-Zeichen für kanonische GUIDs, unveränderte Full-UIDs in einem separaten Fallback-Namespace, kein Kürzen von Hashes. Migration, Dedup über Processed/Pending/Pets/Deferred, Tests und Rollback durch verlustfreie Expansion sind beschrieben. **5120 Marker** werden nur bedingt vorgeschlagen (+25 %), wenn der real gemessene UID-Mix mindestens 10 % Byte-Reserve gegenüber dem heutigen 4096er Payload desselben Bestands lässt. Lokal sind das 14,244 % kanonisch und 11,197 % im 90/10-Mix, aber −23,917 % bei nur Legacy.

`REWARD_RETENTION_OK selfTests=OK markerCases=9 combinedCases=9 maxProcessedRewards=4096 proposed=5120 reproducible=True` und **6/6 Unittests** belegen die Modell-Roundtrips und Scope-Grenzen. Reale Bestandsdaten, UID-Mischung, Roblox-Bytegrößen/Quotas, Luau-Kosten, Migration und Rejoin bleiben **UNVERIFIED**. Für die finale Zahl ist eine separate ausdrückliche Freigabe echter DataStore-Testkopien erforderlich; bis dahin bleibt 4096 maßgeblich und Retention ein Merge-Blocker.

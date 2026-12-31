# Colossus Hatch – Stability-Follow-up 2026-12-31

## 1. Baseline, Auftrag und Owner-Policy

| Punkt | Wert |
| --- | --- |
| Repository | `MSale11/CrackTheEgg` |
| Branch / PR | `vibe/technical-stability-audit-288d65` / Draft-PR #15, in place |
| Ausgangs-Baseline | `6006aa65272b205a2503b03ba382e628b9f43450` – `feat: add technical stability audit` |
| Ältere Audit-Baseline | `fe2c4918239a048ae11bb141e614bb146c10bed6` – `feat: add level-based boss progression` |
| Remote-Prüfung | `origin/vibe/technical-stability-audit-288d65` war mit 2026-12-31T15:15:18Z die jüngste Spitze; danach folgten `origin/vibe/main-station-layout-288d65` mit `fe2c491` und ältere Branches. `main` wurde nicht als Baseline verwendet. |
| Datum | 2026-12-31, UTC |
| Ausgangsstand | 343 Standalone-Tests grün; Working Tree und Remote auf `6006aa6` identisch |
| Baseline-CI | [CI-Lauf 52988846223](https://github.com/MSale11/CrackTheEgg/actions/runs/52988846223) unabhängig als `completed/success` für exakt `6006aa65272b205a2503b03ba382e628b9f43450` gelesen |

Dieser Lauf bearbeitet ausschließlich die Owner-Nacharbeit zum ersten Audit: Reward-Atomarität, Legacy-Grants ohne UID, Marker-Retention, Read-only-/Save-/Release-Verhalten und Weakspot-Tracer/Test-API. Er ist **kein Balancing-Redesign**, keine Store-Entscheidung und keine Release-Freigabe. Store-Offers, IDs und Preise sowie Armor, Pet-HP, Safety/Recovery, XP-Kurve, Reward-Tiers, Auto-Turret-Kosten, Fusion, Rebirth, Shards/Gems und Map bleiben unverändert.

Die ausdrücklich vom Owner gewählte Policy lautet **„Reparatur + Fail-closed“**:

- Fehlende Legacy-UIDs werden deterministisch mit Kollisionsprüfung repariert; unklare Bestände werden vollständig quarantänisiert statt gelöscht oder geraten.
- `processedRewards` ist auf **4096 Marker pro Spieler** begrenzt. Ab der Grenze bleiben neue Rewards pending; alte Marker werden nicht evikt. Bereits verarbeitete Pending-Retries dürfen weiterhin heilen.
- Ein bereits größerer Legacy-Bestand wird nicht abgeschnitten. Er blockiert neue Marker, bis eine separate Owner-Migration erfolgt.

## 2. Reproduktion vor den Fixes

Die Baseline wurde zunächst unverändert mit 343 Tests grün gemessen. Ein temporäres Luau-Reproduktionsskript führte die tatsächlichen Shared-Funktionen und die bis dahin vorhandene Service-Mutationsreihenfolge aus; das Skript ist nicht Teil der Delivery.

```text
ATOMIC_REPRO firstOk=false
error=injected failure after processed marker
retryDuplicate=true marker=true indexHatches=1 totalHatches=0 xp=0 shards=0

LEGACY_REPRO firstEnqueue=true firstDuplicate=false storedUid=nil findPet=nil
firstAck=true secondEnqueue=true secondDuplicate=false totalHatches=2
sortOk=false sortError=attempt to compare string < nil

WEAKSPOT_API_REPRO expiresAt=108 hitsWithoutNow=2 respawnWithoutNow=true
```

Daraus folgen drei unterschiedliche Fehler: Ein Retry verwirft fehlende XP/Quests als Duplikat, ein Legacy-Reward erzeugt doppelte Zählung plus ein nicht auffindbares Pet und bricht die Inventar-Sortierung, und eine fehlende Zeitquelle umgeht die Weakspot-Prüfung. Die DataStore-Races sind zusätzlich direkt aus yieldenden `UpdateAsync`-Aufrufen und der fehlenden Session-Queue codebasiert nachgewiesen; ihre echte Roblox-Timings bleiben UNVERIFIED.

## 3. Klassifikation und Ergebnis

| ID | Befund | Klasse / Schwere | Ergebnis |
| --- | --- | --- | --- |
| F-01A | Processed-Marker und Teil-Effekte sind nicht atomar | CONFIRMED BUG / High | Behoben mit scoped Copy-on-Write und Boundary-Tests |
| F-03B | Legacy-Reward ohne UID erzeugt Duplikate und unbenutzbare Pets | CONFIRMED BUG / High | Behoben nach Owner-Policy mit Reparatur, Kollisionsprüfung und Quarantäne |
| F-04 | Read-only-Sessions mutieren weiter und melden Save-Erfolg | CONFIRMED BUG / High | Fail-closed gesperrt; Load trennt vor Attach |
| F-05 | Parallele Saves können ältere Snapshots nach neueren schreiben | CONFIRMED BUG / High | Pro Spieler serialisiert; Snapshot erst bei Verarbeitung, Revision schützt Dirty-State |
| F-06 | Leave, finale Rewards und Release überlappen | CONFIRMED BUG / High | Gemeinsame FIFO für Save/Reward/Release plus Orphan-Retry |
| F-07 | `processedRewards` wächst unbegrenzt | CONFIRMED BUG / High | Owner-Policy mit 4096 und Fail-closed umgesetzt; Notfall-Pending bleibt sichtbar |
| F-08 | Weakspot-Tracer vor akzeptierten Ergebnis; Tests ohne `now` | CONFIRMED BUG / Medium | Tracer nach `recordShot`, Zeitquelle verpflichtend |
| F-03 | Extreme Legacy-`totalHatches` können auf 0 XP migrieren | CONFIRMED BUG / Low | Unverändert offen; keine XP-Kappung oder neue Precision-Policy |
| B-01 | Nominale/reale DPS, Armor, Last Hit, Reward-Tiers, Economy | DESIGN DECISION | Nicht geändert; bisherige Baseline bleibt Messgrundlage |
| X-01 | Studio, Geräte, echte DataStores, Multiplayer, Store und Rechte | EXTERNAL BLOCKER | Weiter offen und ausdrücklich UNVERIFIED |

## 4. Behobene Befunde im Code

### F-01A – Reward-Mutation ist jetzt transaktional pro kritische Grenze

- **Code:** `src/shared/PlayerDataMath.lua:40-73`, `deepCopy`/`updateAtomic`; `src/server/DataManager.lua:378-389`, `updatePlayerAtomic`; `src/server/PetIndexService.lua:32-55`, `recordHatch`; `src/server/TeamService.lua:958-1010`, `validatePetGrant`/`addPet`; `src/server/HatchPoolService.lua:576-657`, `grantReward`/`claimPendingRewards`.
- **Szenario:** Fehler nach Processed-Marker, nach XP vor Quests, vor/während/nach Pet-Grant und während Acknowledge; anschließend Retry desselben Pending-Rewards.
- **Nachweis vorher:** Marker und Index blieben nach dem injizierten Fehler erhalten, `totalHatches=0`, `xp=0`, `shards=0`; der Retry meldete `duplicate=true` und heilte die fehlenden Effekte nicht.
- **Ursache:** `DataManager.updatePlayer` führte den Mutator direkt ohne Rollback aus. Der Marker wurde in `PetIndexMath.recordHatch` vor den späteren XP-/Quest-Mutationen gesetzt.
- **Fix:** `PlayerDataMath.updateAtomic` sichert eine Deep Copy und stellt bei einem Fehler denselben Root-Table mit allen verschachtelten Werten wieder her. Nur die kritischen Reward-/Pet-/Acknowledge-Pfade verwenden die neue atomare Variante; häufige übrige Gameplay-Mutationen werden nicht pauschal verteuert. Pet-UID und Identität werden vor der Index-Mutation validiert. Ein bestehender Pet-Grant wird UID-idempotent erneut präsentiert, statt beim Retry früh ohne Formation-Refresh zurückzukehren.
- **Nebenwirkungen:** Nach einem Rollback sind verschachtelte Table-Identitäten durch die wiederhergestellte Kopie ersetzt; Servicepfade brechen ab und lesen Pending-Daten erneut. Das ist wertgleich, aber externe gehaltene Referenzen dürfen nicht weiterverwendet werden. Nicht kritisches `updatePlayer` ist weiterhin nicht global transaktional.
- **Tests:** `tests/PlayerDataMath.spec.lua` prüft vollständigen Nested-Rollback und Commit. `tests/StabilityAudit.spec.lua` injiziert sieben Grenzen und vergleicht jeden Retry mit einer fehlerfreien Kontrollmutation für Pets, Pending, Marker, Index, Round-Hatches, `totalHatches`, XP, Shards, Pity, Highest Tier und Quests. Eine UID-Kollision wird vor jeder Index-Mutation abgelehnt.

### F-03B – Legacy-UID-Reparatur und Quarantäne decken den vollen Grant-Pfad ab

- **Code:** `src/shared/HatchRewardMath.lua:78-287`, `getLegacyUid`/`migrateLegacyData`; `src/server/DataManager.lua:96-103`, `migrateRewardData`, sowie Load-/Online-/Offline-Pfade; `src/shared/PetCombatMath.lua:15-45`, Identitätsvalidierung; `src/server/TeamService.lua:391-423`, Inventar-Sortierung, und `:958-1010`, Grant.
- **Szenario:** Pending-Reward und Inventar-Pet ohne UID, zwei gleiche Legacy-Pets, Kollision mit einer vorhandenen UID, zwei mehrdeutige Rewards gleicher stabiler Identität und erneute Einreichung einer bereits verarbeiteten Legacy-UID.
- **Nachweis vorher:** `storedUid=nil`, `findPet=nil`, zweiter Enqueue `true`, `totalHatches=2`; die Sortierung scheitert mit `string < nil`.
- **Ursache:** Die alte Fallback-Identität galt nur innerhalb der aktuellen Queue. `TeamService.addPet` speicherte `pet.uid` ohne Validierung; `PetCombatMath.findPet` akzeptiert nur String-UIDs und das Inventory-Schema verlangt ebenfalls einen String.
- **Fix:** Die deterministische UID wird aus `petId`, `acquiredAt`, Rarity, Tier, Variant und Trait mit zwei 32-bit-Hashes abgeleitet. Vorhandene UIDs und Processed-Marker werden auf Kollision geprüft. Mehrere fehlende Inventar-UIDs erhalten deterministische Suffixe; Equipment-Referenzen werden nur bei eindeutiger alter UID remappt. Kollisionen, ungültige Identitäten, mehrdeutige Rewards und bereits verarbeitete erneut eingereichte Legacy-Rewards werden mit vollem Datensatz in `petIndex.quarantinedPets` oder `petIndex.quarantinedRewards` verschoben. Die Migration läuft idempotent nach Offline-Enqueue und vor jedem Claim. Quarantäne und `petIndex.history` bleiben stored-only.
- **Nebenwirkungen:** Mehrdeutige legitime Altfälle werden bewusst nicht geraten und müssen manuell aus der Quarantäne migriert werden. Eine Kollision mit einer bereits gültigen UID fails vor der Index-Mutation closed und lässt den Reward pending. Es findet keine automatische Löschung, Zusammenführung oder nachträgliche XP-Rekonstruktion statt.
- **Tests:** `tests/HatchRewardMath.spec.lua` deckt deterministische Wiederholung, eindeutige Equipment-Reparatur, Suffixe, Kollisionen, Ambiguität und Reintroduction ab. `tests/StabilityAudit.spec.lua` führt Repair → Index → Pet → FindPet → Sort → Acknowledge → Reintroduction aus und prüft genau ein Ergebnis sowie stored-only Quarantäne. Echte Bestandsdaten und Roblox-Visuals bleiben UNVERIFIED.

### F-07 – Marker-Wachstum ist bounded, neue Rewards fail-closed

- **Code:** `src/shared/PetIndexConfig.lua:2-3`; `src/shared/PetIndexMath.lua:128-163`, Normalisierung/Zähler und Quarantäne; `:275-310`, Duplikatprüfung, Retention-Guard und Marker.
- **Szenario:** 4096 vorhandene Marker plus neuer Reward; Retry einer bereits verarbeiteten UID; Legacy-Bestand über der Grenze.
- **Nachweis vorher:** Jeder neue Reward erzeugte dauerhaft einen weiteren Marker ohne Grenze oder Retention-Policy.
- **Ursache:** Permanente Deduplizierung und begrenzter Speicher wurden ohne ausdrückliche Restrisiko-Policy kombiniert.
- **Fix:** `processedRewardCount` wird bei jeder Normalisierung aus den tatsächlichen Markern abgeleitet. Nach Duplikatprüfung blockiert `RewardRetentionLimit` neue Marker ab 4096, bevor Index oder XP mutiert werden. Der Reward bleibt in `pendingRewards`; kein Marker wird gelöscht. Ein größerer Altbestand bleibt vollständig erhalten und blockiert neue Marker.
- **Nebenwirkungen:** Ab der Grenze stoppen neue Hatch-Grants und Rebirth wird durch Pending-Rewards gesperrt. Pending-Rewards können weiter wachsen; die Grenze ist daher ein Notfall-Stop, keine dauerhafte Economy-/Retention-Lösung. Eine Owner-Migration ist erforderlich, bevor produktive Bestände diese Grenze erreichen.
- **Tests:** Die reale 4096-Grenze, eine kleine konfigurierbare Grenze und ein übergroßer Legacy-Bestand werden getestet. Alle alten Marker und der neue Pending-Eintrag bleiben erhalten; ein verarbeiteter Retry ist weiterhin erlaubt.

### F-04/F-05/F-06 – Read-only, Saves und Release verwenden eine serielle Session-State-Machine

- **Code:** `src/shared/SessionActionMath.lua:1-98`; `src/server/DataManager.lua:153-232`, Save/FIFO; `:283-350`, Load/Read-only; `:360-389`, Mutations Guards; `:391-432`, Reward-/Offline-Pfade; `:434-560`, Save/Release/Orphan/Reward; `src/server/HatchPoolService.lua:716-718`, gemeinsamer Reward-Eintritt, und `:1292-1342`, Join/Leave.
- **Szenarien:** Read-only Load mit anschließendem Mutations-/Save-Versuch; zwei Saves mit neuer Mutation während des ersten `UpdateAsync`; Reward vor und nach Leave/Release; finaler Save oder Lock-Release schlägt fehl; Rejoin während Orphan-Retry.
- **Code-Nachweis vorher:** Read-only gab in `saveSession` `true` zurück, `updatePlayer` mutierte unverändert, und jeder Save kopierte vor seinem yieldenden `UpdateAsync` unabhängig. `handleLeave` setzte `connected=false` und release, während `finishHatch` noch belohnen konnte.
- **Ursache:** Es gab keine pro-Spieler-Ausführungsreihenfolge und keinen Releaseszustand. Ein Memory-Fallback konnte produktiv ebenfalls wie ein erfolgreicher Save wirken.
- **Fix:** `SessionActionMath` bildet `readOnly`, `releasing`, `orphaned`, Revision und eine FIFO ab. `DataManager` verarbeitet Save-, Reward- und Release-Actions mit genau einem Worker pro Session. Pendende Save-Requests werden über `findPending` koalesziert; Reward- und Release-Actions bleiben einzeln und FIFO-geordnet. Der Save-Snapshot entsteht erst bei der Action-Verarbeitung; nur bei unveränderter Revision wird `dirty` gelöscht. `releasing` wird schon beim Einreihen gesetzt. Reward-Actions vor Release mutieren noch in der autorisierten FIFO vor dem finalen Snapshot; Actions nach erfolgreichem Release sehen die entfernte Session und schreiben offline. Offline-Schreibzugriffe lehnen einen aktiven fremden Session-Lock ab. Read-only blockiert Mutationen und Save mit `false`, trennt vor Attach englisch und verbraucht Offline-Rewards nicht. Fehlgeschlagener Save/Lock-Release hält die Session; `orphaned` pausiert periodische Saves, ein Rejoin bricht den Retry ab, sonst erfolgt der erste Retry nach `SaveInterval` und weitere nach `SessionTimeout`; Rejoin setzt den Retry-Zähler zurück.
- **Nebenwirkungen:** Gameplay-Mutationen während Release werden mit `SessionReleasing` abgelehnt; der spielende Spieler verlässt die Session ohnehin. Orphan-Sessions bleiben bis zu successful Release oder Rejoin im Speicher, damit kein ungespeicherter Stand verworfen wird. Der produktive Memory-Fallback meldet `false` und bleibt server-lokal; verteilte Offline-Zustellung über Servergrenzen ist nicht dadurch gelöst.
- **Tests:** `tests/SessionActionMath.spec.lua` prüft sechs Fälle: Read-only/Releasing, FIFO mit genau einem Worker und neuestem Snapshot, Reward vor/nach Release, fehlgeschlagenen Release mit späterem Reward, Save-Koaleszierung ohne Reward-Koaleszierung und Action-Fehler ohne Queue-Blockade. `scripts/validate_stability_followup.py` sichert die echte DataManager-Verdrahtung und Tracer-Reihenfolge. Echte DataStore-Nebenläufigkeit, Retry-Timing, Session Locks, BindToClose und Multi-Server-Verhalten sind **UNVERIFIED**.

### F-08 – Weakspot-Darstellung und API verwenden das akzeptierte Ergebnis

- **Code:** `src/shared/WeakspotMath.lua:37-51`; `src/server/CannonService.lua:174-204`; `src/server/HatchPoolService.lua:941-1015`.
- **Szenario:** Zweiter Weakspot-Treffer nach `expiresAt`; zusätzlich `recordHit` ohne `now`.
- **Nachweis vorher:** Der Tracer wurde vor `recordShot` mit dem Kandidatenflag erzeugt; `recordHit(state, 2)` ergab ohne Zeitquelle `hits=2`, `shouldRespawn=true`.
- **Ursache:** Präsentation und Test-API konnten den späteren Akzeptanz-/Timeout-Beschluss umgehen.
- **Fix:** `canRecordHit` verlangt eine finite Zeitquelle. `CannonService` speichert `acceptedWeakspot = weakspotAccepted == true` und erzeugt Telemetry und Tracer erst danach mit diesem Wert. Armor und abgelaufene Weakspots verwenden damit den normalen Tracer-Pfad.
- **Nebenwirkungen:** Alte Tests ohne explizite Zeit werden abgelehnt statt still andere Zeit anzunehmen. Die tatsächliche Frame-/Tracer-Darstellung in Roblox bleibt UNVERIFIED.
- **Tests:** Fehlende Zeitquelle, 107,999/108/108,001 s, zweiter Treffer gegen Timeout/Respawn und statische Reihenfolge `recordShot` vor Tracer sind abgedeckt.

## 5. Bewusst offene Befunde und Restrisiken

1. **F-03 numerischer Grenzfall – CONFIRMED BUG / Low / offen:** `{ version = 7, totalHatches = 1e308, xp = nil }` migriert weiterhin zu `xp=0`, weil die Multiplikation überläuft. Es wurde keine Level-80-Kappung, Sättigung oder String-Migration eingeführt. Eine fail-safe Ablehnung oder Precision-Policy braucht eine separate Owner-Entscheidung.
2. **Notfall-Retention – DESIGN DECISION / Owner-Nacharbeit:** Ab 4096 Marker wachsen Pending-Rewards weiter, und bereits größere Altbestände werden nicht verkürzt. Vor produktivem Betrieb sind Bestandsgröße und eine Migrations-/Archivierungsstrategie für diesen Notfall zu messen und freizugeben.
3. **Scoped Atomarität – POTENTIAL RISK / Medium:** Nur Reward-/Pet-/Acknowledge-Pfade verwenden `updatePlayerAtomic`. Andere Mutationen wurden nicht pauschal umgebaut; ihr Fehlerverhalten bleibt gesondert zu prüfen, wenn ein konkreter Fehler reproduziert wird.
4. **Verteilte Offline-Fallbacks – POTENTIAL RISK / High / extern:** Server-lokale `offlineRewards` überleben keinen Serververlust und sind nicht zwischen Servern geteilt. Produktive Fallbacks melden `false`; eine verteilte durable Queue ist nicht Teil dieses Fixes.
5. **Balancing – DESIGN DECISION:** Die analytische Baseline behält 192 Szenarien, 4 gemischte Lobbys und 20 Join/Leave-Zeilen. Sie ändert sich nur in `configVersion = 9`; keine Formel, kein Faktor und keine Schwelle wurde zur Bestätigung der externen Analyse verändert.

## 6. Verifikation und Aussagegrenze

Bereits nach den Codeänderungen vor dem finalen Dokumentationslauf gemessen:

```text
363 Standalone-Tests bestanden
Luau-LSP analyze Exit 0
Selene: 0 errors / 3050 warnings / 0 parse errors
```

Der vollständige lokale Lauf ergab:

```text
363 Standalone-Tests bestanden
7 Release-Gate-Unit-Tests bestanden
LUAU_SYNTAX_OK=147
ANALYZE_EXIT=0
Selene: 0 errors / 3050 warnings / 0 parse errors
STYLUA_EXIT=0
REQUIRES_OK total=538 script_relative=299 shared=239 client_init=21 missing=0
REMOTE_WIRING_OK registry=40 incoming=24 guards=24 outgoing=16 client=24
SOURCE_VALIDATORS_OK=20
BUILT_VALIDATORS_OK=19
BALANCE_BASELINE_OK scenarios=192 mixed=4 joinLeave=20 reproducible=True
PLACE_BYTES=12024416
SHA256=7e226630dbd1d86debc0c3cb3ee66d767c256eda08f8a196d271060cfba06458
ARTIFACT_REPRO_OK runtime=14 store_png=2
PLACE_REPRO_OK
RELEASE_GATE_SUMMARY ready=false blocked=7
RELEASE_GATE_EXIT=1
```

Die Blocker sind unverändert `store_ids_unconfigured`, `live_group_test`, `store_products_and_prices`, `audio_assets_and_mix`, `asset_rights`, `studio_and_device_qa` und `store_presence_upload`. Zusätzlich ist [CI-Lauf 52993781145](https://github.com/MSale11/CrackTheEgg/actions/runs/52993781145) für Code-Head `71d0cc86f1e997c89c2caf64d9754674fa0d2b4e` einschließlich 363 Tests, Rojo-Build und beider Follow-up-Validatoren als `completed/success` beobachtet. Der aktuelle Delivery-Head und sein CI-Status stehen im PR-Body. Keine dieser lokalen oder CI-Prüfungen ersetzt die externe Abnahme.

**UNVERIFIED:** Roblox Studio, physische Geräte, echte Cannon-/Pet-Races, Weakspot-Tracer und Pet-Visuals, produktive DataStores und Bestandsdaten, v8→v9-Migration, Session Locks, Save-/Release-Timing, BindToClose, Rejoin/Disconnect, verteilte Offline-Rewards, 1/2/4/8-Spieler-Lobbys, tatsächliche Balance/FPS/Speicher, Store-Käufe/Refunds, Audio- und Asset-Rechte. Release-Bereitschaft wird nicht behauptet; der PR bleibt Draft und wird nicht gemergt.

## 7. Priorisierte nächste Owner-Schritte

1. **P0 – Echte v9-Migrations- und DataStore-Abnahme:** Testkopie mit eindeutigen, kollidierenden und mehrdeutigen Legacy-Rewards; Fault Injection an allen Grant-Grenzen; Save-/Lock-/Release-/Rejoin-Races; Read-only und Offline-Reward-Erhalt.
2. **P0 – Retention-Notfallplan:** Vor Erreichen von 4096 Markern reale DataStore-Größe messen und eine ausdrückliche Migration für Pending- und Altmarker festlegen. Kein LRU ohne neue Restrisiko-Entscheidung.
3. **P0 – F-03 Precision-Policy:** Fail-safe Ablehnung, dokumentierte Sättigung oder versionsänderndes Precision-Schema entscheiden; keine stille XP-Kappung.
4. **P1 – Erst danach Balancing-Sprint:** Die unveränderte analytische Baseline und danach echte Messreihen für DPS, Clear Time, Armor, Last Hit, Reward-Tiers, XP/Onboarding, Auto-Turret und Shard-Senken verwenden. Keine dieser Designoptionen wurde in diesem Stability-Lauf implementiert.

# Colossus Hatch – Technical- und Stability-Audit 2026-12-31

## 1. Auftrag, Baseline und Aussagegrenze

Dieser Audit prüft den tatsächlichen Luau-Code, reproduziert Stability-Fehler vor einer Änderung und erstellt eine reproduzierbare Baseline für spätere Balancing-Entscheidungen. Er ist **kein Balancing-Redesign**, keine Retention-Implementierung und keine Release-Freigabe.

| Punkt | Wert |
| --- | --- |
| Repository | `MSale11/CrackTheEgg` |
| Taskbranch | `vibe/technical-stability-audit-288d65` |
| Alte Referenz-Baseline | `fe2c4918239a048ae11bb141e614bb146c10bed6` – `feat: add level-based boss progression` |
| Neue ausgewählte Baseline | `fe2c4918239a048ae11bb141e614bb146c10bed6` |
| Baseline-Änderung | **Keine.** Die Referenz war bei Arbeitsbeginn bereits der jüngste Remote-Branch. |
| Geplante PR-Basis | `vibe/main-station-layout-288d65` |
| Audit-Datum | 2026-12-31, UTC |
| Ausgangsverifikation | 336 Standalone-Tests und 7 Release-Gate-Unit-Tests vor den ersten Edits grün |

Die Remote-Spitzen wurden zu Arbeitsbeginn mit `git fetch origin --prune` und Tip-Zeit verglichen:

```text
origin/vibe/main-station-layout-288d65  fe2c4918239a048ae11bb141e614bb146c10bed6  2026-12-31T13:53:46Z
origin/vibe/design-layout-288d65       344ba56314d26fd7f4d4b17ed1c5ec4a6fcfedb1  2026-12-30T02:23:49Z
origin/vibe/ui-shell-288d65            990246d71385ac33dd9f5c555b0679b5a3263ddc  2026-12-30T01:31:16Z
origin/main                            ccbd82cdd03ea4bfd89b261e1973e616c6c4899a  2026-12-29T19:28:23+01:00
```

`main` wurde nicht als Ersatz-Basis verwendet. Store-Angebote, Preise und `StoreId = 0` bleiben unverändert. Ebenso unverändert bleiben Armor-Regeln, Pet-HP-Formel, Safety-/Recovery-Schwellen, XP-Kurve, Reward-Tiers, Auto-Turret-Preise, Fusionsregeln, Rebirth-Anforderungen, Map und Save-Version v8.

### Verbindliche UNVERIFIED-Grenze

In der Linux-Sandbox waren **Roblox Studio, physische Geräte und produktive DataStores nicht verfügbar**. Nicht als bestanden dargestellt werden:

- echte Cannon-/Pet-Nebenläufigkeit, Frame-Timing und Weakspot-Respawns in Roblox,
- echte DataStore-Migration, Session Locks, Save-Reihenfolge, Refunds, Rejoin und Disconnect,
- 1/2/4/8-Spieler-Lobbys, tatsächliche Aim-Qualität, Armor-Blockraten und Last-Hit-Verteilung,
- tatsächliche Clear-Zeiten, Safety-Rerolls, Recovery-Folgen und Reward-Verteilungen im Live-Spiel,
- Darstellung, FPS, Speicher, Audio, Store-Käufe und produktive Veröffentlichung.

Die JSON-Baseline ist ein **analytisches Modell der aktuellen Formeln**, keine dieser Live-Messungen.

## 2. Ergebnisübersicht

| Ergebnis | Anzahl | Bedeutung |
| --- | ---: | --- |
| CONFIRMED BUG, reproduziert und behoben | 2 | Reward-UID nach Acknowledge; Weakspot-Treffer nach Timeout |
| CONFIRMED BUG, reproduziert und bewusst offen | 2 | Extreme Legacy-`totalHatches` sowie Legacy-Rewards ohne `petUid`; Save-/Migrations-Policy nötig |
| POTENTIAL RISK | 7 | DataStore-Timing, nominale DPS, Pet-Wechsel, Lobby-Armor und Cannon-Guards |
| DESIGN DECISION | 8 | Join-Skalierung, Last Hit, Reward-Tiers, Safety/Recovery, Economy, Fusion, Progression und Retention |
| EXTERNAL BLOCKER | separat | Roblox-/DataStore-/Mehrspieler-/Store-/Rechte-Abnahme |

**Keine Release-Bereitschaft wird abgeleitet.** Zwei UID-/Timeout-Fehler sind mit Regressionstests behoben; die offenen Legacy-/Overflow-Fälle und die externen Risiken bleiben sichtbar.

## 3. Bestätigte und behobene Stability-Fehler

### F-01 – Reward-UID wurde nach Acknowledge wieder vergebbar

- **Klasse / Schweregrad:** CONFIRMED BUG / **High**.
- **Code:** `src/shared/HatchRewardMath.lua:53-73`, `enqueue` und `acknowledge`; `src/shared/PetIndexMath.lua:256-297`, `recordHatch`; `src/server/PetIndexService.lua:31-51`, `recordHatch`; `src/server/DataManager.lua:276-370`, Offline-/Online-Enqueue; `src/server/HatchPoolService.lua:575-653`, `grantReward` und `claimPendingRewards`.
- **Reproduzierbares Szenario:** Reward mit UID `reward-duplicate` granten, erfolgreich acknowledge, dieselbe UID erneut enqueuen und granten.
- **Nachweis vor dem Fix:** Der Acknowledge-Pfad löschte `processedRewards[reward.petUid]`. Die Reproduktion ergab anschließend `secondDuplicate=false`, `pets=1`, `totalHatches=2`, `xp=20`, `indexHatches=2` und zusätzlichen Questfortschritt. Nur `TeamService.addPet` verhinderte ein zweites Inventar-Pet.
- **Ursache:** Der Marker schützte nur offene Outbox-Einträge, nicht die bereits abgeschlossene Reward-Identität.
- **Fix:** `acknowledge` entfernt weiterhin nur den Pending-Eintrag; der UID-Marker bleibt erhalten. `enqueue` nimmt eine bereits verarbeitete UID nicht erneut in die Outbox auf. `PetIndexMath.recordHatch` erkennt jede spätere gleiche UID als `duplicate=true`. Ein bereits pending Retry wird nicht erneut eingereiht und kann daher einen Abbruch vor dem Pet-Grant weiterhin heilen.
- **Geltungsbereich:** Dieser Fix gilt für Rewards mit stabiler `petUid`. Legacy-Rewards ohne UID sind der separate offene Befund F-03B.
- **Nebenwirkungen / offene Folge:** `processedRewards` wächst jetzt pro vergebener Reward-UID mit. DataStore-Größe und eine spätere, verlustfreie Retention-Strategie müssen extern geprüft werden. Marker bereits acknowledged älterer Rewards und bereits inkonsistente Legacy-Outboxen können nicht rekonstruiert werden; es findet keine rückwirkende Datenreparatur statt.
- **Tests:** `tests/HatchRewardMath.spec.lua` erwartet den erhaltenen Marker und die Enqueue-Sperre. `tests/StabilityAudit.spec.lua` deckt doppelte UID nach Acknowledge einschließlich simuliertem Recycling sowie Abbruch vor/nach dem Pet-Grant ab und vergleicht Pets, Index, Hatches, XP, Shards, Pity und Quests. Nach dem Fix lautet das Testergebnis für die erneute UID `enqueue=false`; nach simuliertem Recycling bleiben `pets=0`, `totalHatches=1` und `xp=10`. Temporäre Reproduktionsskripte sind nicht Teil der Delivery.

### F-02 – Weakspot akzeptierte Treffer nach `expiresAt` vor dem Heartbeat

- **Klasse / Schweregrad:** CONFIRMED BUG / **Medium**.
- **Code:** `src/server/HatchPoolService.lua:335-362`, `getTargetInfo`; `:928-978`, `hideWeakspotForRespawn` und `registerWeakspotHit`; `:976-1042`, `recordShot`; `src/shared/WeakspotMath.lua:37-50`, `canRecordHit` und `recordHit`; `src/server/CannonService.lua:190-195`, Telemetry.
- **Reproduzierbares Szenario:** Weakspot mit Start 100 s und Lifetime 8 s, bereits ein Hit; zweiter Treffer bei 108,001 s vor dem nächsten `rotateBoss`-Heartbeat.
- **Nachweis vor dem Fix:** `isExpired=true`, aber das aktive Attribut und die alte Hit-Registrierung akzeptierten `hits=2` und `shouldRespawn=true`. Combo und Crit wurden vor beziehungsweise unabhängig vom Registrierungsergebnis berechnet.
- **Ursache:** Timeout wurde nur im Heartbeat, nicht bei Target-Erzeugung und Hit-Registrierung geprüft.
- **Fix:** Abgelaufene States werden aus `weakspotTargets` ausgeschlossen; `recordHit` prüft `canRecordHit(state, now)` erneut. `recordShot` verwendet Combo/Crit nur nach akzeptierter Registrierung. Ein abgelaufener Treffer kann höchstens noch normaler Layer-Schaden sein. `hideWeakspotForRespawn` bleibt durch `active == false` gegen doppelten Respawn gesperrt. Die Cannon-Telemetry verwendet den tatsächlich akzeptierten Weakspot-Status.
- **Nebenwirkungen:** Ein Schuss kurz nach Ablauf verliert Weakspot-Combo und Crit; die 8-Sekunden-Regel wird dadurch verbindlich. Die tatsächliche Frame-Grenze in Roblox bleibt UNVERIFIED.
- **Tests:** `tests/WeakspotMath.spec.lua` prüft 107,999/108/108,001 s sowie zweiter Treffer gegen Timeout und doppelten Respawn. `scripts/validate_stability_audit.py` sichert die Server-Verwendung. Reproduktion vorher `acceptedHits=2/shouldRespawn=true`, nachher `acceptedHits=0/shouldRespawn=false`.

## 4. Bestätigte, aber nicht ohne Owner-Policy geänderte Grenzfälle

### F-03 – Extrem große Legacy-Hatch-Zahl kann auf 0 XP migrieren

- **Klasse / Schweregrad:** CONFIRMED BUG / **Low**, weil nur ekstreme oder korrupte Save-Werte betroffen sind; **offen**.
- **Code:** `src/shared/PlayerDataMath.lua:26-36`, `migrateV8`; `normalizeCount` in derselben Datei.
- **Reproduktion:** `{ version = 7, totalHatches = 1e308, xp = nil }` ergibt nach `migrateV8` `xp = 0` und Level 1. Derselbe Lauf bestätigt den Normalfall `1.000.000 × 10 = 10.000.000 XP`, Level 80, ohne XP-Kappung.
- **Code-Ursache:** Die endliche Eingabe wird akzeptiert, `totalHatches × 10` läuft zu `math.huge` über; die anschließende Normalisierung verwirft nicht finite Werte zu 0.
- **Warum kein stiller Fix:** Das mathematisch exakte Ergebnis ist in einer Luau-Zahl nicht darstellbar. Eine Sättigung würde einen neuen Precision-/Save-Policy-Punkt einführen; eine Kappung auf Level-80-XP wäre ausdrücklich falsch. Auch ein neues String-Schema wäre eine ungenehmigte Save-Änderung.
- **Optionsvorlage:** (a) nicht darstellbare Legacy-Werte fail-safe ablehnen und vorhandene XP nicht überschreiben; (b) eine ausdrücklich dokumentierte numerische Sättigungsgrenze mit Precision-Verlust und Sättigungstests; (c) ein versionsänderndes Precision-Schema. Option (a) ist die kleinste fail-safe Richtung, verlangt aber eine Owner-Entscheidung für betroffene Bestandsdaten.
- **Nebenwirkungen / Tests:** Jede Option betrifft nur extreme Legacy-Werte und benötigt eine eigene Migration-/Regressionstest-policy. Der neue Stability-Test sichert derzeit fehlende/vorhandene XP, Legacy-History, negative Werte und 1.000.000 Hatches **ohne** Level-80-Kappung; das Overflow-Verhalten ist bewusst nicht als erwünscht festgeschrieben.

### F-03B – Legacy-Rewards ohne `petUid` sind nicht dauerhaft dedupliziert

- **Klasse / Schweregrad:** CONFIRMED BUG / **Medium**, **offen**.
- **Code:** `src/shared/HatchRewardMath.lua:15-38`, Fallback-Identität; `:53-73`, `enqueue`/`acknowledge`; `src/shared/PetIndexMath.lua:264-291`, fehlender UID-Marker; `src/server/TeamService.lua:958-985`, `addPet`.
- **Reproduktion:** Legacy-Reward `{ petId = "Frog", cycleId = 3, acquiredAt = 50 }` ohne `petUid`: erster Enqueue `true`, Acknowledge `true`, zweiter Enqueue ebenfalls `true`; zwei `recordHatch`-Aufrufe ohne UID ergeben `hatchCount=2` und `roundHatches=2`.
- **Ursache:** Die Fallback-Identität vergleicht nur Einträge innerhalb der aktuellen Queue. Es gibt keinen permanenten processed-Marker, und die neue Enqueue-Sperre greift nur bei `hasRewardUid(reward)`.
- **Warum kein stiller Fix:** Eine deterministische UID für Bestandsdaten, das Ablehnen alter Pending-Rewards oder eine manuelle Reparatur verändert das Save-/Migrationsverhalten und kann legitime Retry-Fälle von echten Duplikaten unterscheiden müssen. Das ist nicht ohne Owner-Policy umzusetzen.
- **Optionsvorlage:** (a) explizite Migration fehlender UIDs mit kollisionsgeprüfter Legacy-Identität; (b) Legacy-Pending-Rewards fail-safe unter Quarantäne stellen statt doppelt zu vergeben; (c) eine einmalige, dokumentierte Bestandsdatenreparatur. Dabei müssen Abbruch vor/nach Pet-Grant und bereits fehlende Inventar-UIDs mitgetestet werden.
- **Nebenwirkungen / Testlage:** `legacyRewardsUseStableFallbackIdentity` prüft nur die Queue-Identität, nicht die permanente Deduplizierung. Ein End-to-End-Legacy-Migrationstest und echte Bestandsdaten-Abnahme fehlen.

## 5. POTENTIAL RISK – nicht als behobene Bugs dargestellt

### F-04 – Read-only-Fallback nach Load- oder Session-Lock-Fehler

- **Schweregrad / Code:** **High**; `src/server/DataManager.lua:150-156`, `saveSession`; `:235-291`, `loadPlayer`; `:300-305`, `updatePlayer`.
- **Szenario / Nachweis:** DataStore nicht verfügbar oder fremder aktiver Session Lock: `loadPlayer` setzt `readOnly=true` und liefert dennoch Daten; Gameplay-Mutationen laufen weiter, `saveSession` gibt für read-only `true` zurück.
- **Risiko / Ursache:** Fortschritt kann nur im Speicher landen; bei einem Session Lock können zwei Server unterschiedliche In-Memory-Stände verändern. Ob der Fallback absichtlich ist, ist nicht aus den Tests ableitbar.
- **Lösungsrichtung:** Fail-closed Load/Kick oder ein ausdrücklich owner-freigegebener Offline-Modus mit sichtbarer Nicht-Persistenz; keine heimliche Änderung in diesem Audit.
- **Nebenwirkungen / Testlage:** Fail-closed kann Spieler bei transienten Fehlern aussperren. Echte DataStore-/Lock-Tests fehlen und sind UNVERIFIED.

### F-05 – Überlappende Saves können älteres `outgoing` zuletzt schreiben

- **Schweregrad / Code:** **High**; `src/server/DataManager.lua:159-180`, `saveSession`; `:204-217`, periodische und BindToClose-Saves; `:308-342`, `savePlayer`/`releasePlayer`; zahlreiche `task.spawn(DataManager.savePlayer, ...)`-Aufrufe.
- **Szenario / Nachweis:** Zwei Saves kopieren verschiedene Stände und ihre `UpdateAsync`-Aufrufe überlappen. Gleiche Session-ID verhindert nicht, dass ein älterer Snapshot nach einem neueren zurückgeschrieben wird.
- **Risiko / Ursache:** Verlorene neuere Mutationen bei ungünstiger DataStore-Reihenfolge; die tatsächliche Reihenfolge ist extern.
- **Lösungsrichtung:** Pro User serialisierte Save-Queue mit Revision/dirty-Neusendung statt paralleler Snapshots.
- **Nebenwirkungen / Testlage:** Höhere Save-Latenz und BindToClose-Komplexität. Ein deterministischer Mock-DataStore-Test und ein echter Roblox-Test fehlen.

### F-06 – Leave, Offline-Reward und Release können sich überlappen

- **Schweregrad / Code:** **High**; `src/server/HatchPoolService.lua:651-731`, `finishHatch`; `:1319-1341`, `handleLeave`; `src/server/DataManager.lua:317-370`, `releasePlayer` und `queueReward`.
- **Szenario / Nachweis:** `handleLeave` markiert den Eintrag disconnected und wartet in `releasePlayer`; `finishHatch` kann währenddessen `queueReward` aufrufen. Solange `sessions[userId]` noch existiert, nimmt `queueReward` den Online-Save-Pfad.
- **Risiko / Ursache:** Reward-Save, finaler Session-Save und Lock-Release können sich überschneiden; Verlust oder doppelte Verarbeitung ist vom Timing abhängig.
- **Lösungsrichtung:** `releasing`-Zustand vor dem ersten Yield und serialisierte Reward-/Release-Queue.
- **Nebenwirkungen / Testlage:** Rejoin während Release muss definiert bleiben. Echter Leave/Hatch/Rejoin-Test fehlt; UNVERIFIED.

### F-07 – Equip-Wechsel verändert effektive Pet-DPS bei eingefrorener Spawn-HP

- **Schweregrad / Code:** **Medium**; `src/server/HatchPoolService.lua:1186-1257`, `startCycle`; `:1040-1070`, `recordPetShot`; `src/server/TeamService.lua:988-1057`, `equipPet`/`unequipPet`; `src/server/PetCombatService.lua:107-142`, `firePlayerPets`.
- **Szenario / Nachweis:** HP, Pet-Anzahl, Lobby-DPS und Level werden beim Spawn gespeichert. Ein neu ausgerüstetes starkes Pet feuert nach seinem Intervall und wird beim Impact gegen aktuelle Stats validiert; HP wird nicht neu berechnet. Ein entfernt ausgerüstetes Pet scheitert dagegen an `isPetEquipped` und verursacht keinen weiteren Impact-Schaden.
- **Risiko / Ursache:** Nominale Spawn-Skalierung und tatsächlicher Schaden können auseinanderlaufen. Dies ist auch eine mögliche Designentscheidung, kein nachgewiesener Duplikatfehler.
- **Lösungsrichtung:** Entweder Equipment für den Zyklus snapshoten oder eine ausdrücklich zu balancierende HP-Neuberechnung; die Pet-HP-Formel wurde nicht geändert.
- **Nebenwirkungen / Testlage:** Snapshot kann frisch erhaltene Pets bis zum nächsten Zyklus nutzlos machen. Shared-Equipment-Tests und Baseline existieren; echte Projektile/Timing sind UNVERIFIED.

### F-08 – Nominale Lobby-DPS ist nicht die effektive DPS

- **Schweregrad / Code:** **High**; `src/server/HatchPoolService.lua:427-461`, `getNominalDps`/`getLobbyDps`; `:1186-1217`, Safety im `startCycle`; `src/shared/CannonConfig.lua`, Auto-Fire-Funktionen.
- **Szenario / Nachweis:** Safety verwendet volle manuelle `CannonConfig.getDps` plus Pet-DPS. Sitzstatus, Auto-/AFK-Modus, Fehlschüsse, Rotation, Armor, Inaktivität, Weakspot-Combos und situative Boni sind nicht dasselbe Messmodell.
- **Baseline-Nachweis:** Solo/AFK ohne Pets hat nominell 25 DPS, aber 0 effektive DPS und keinen Clear. Level-6-Auto erreicht 16 DPS gegen 25 manuelle Basis-DPS. Starke Pets können den Cannon-Unterschied dagegen überdecken.
- **Lösungsrichtung:** Erst reale Hit-/Aktivitätsraten messen; danach Auto-Statistiken und effektive DPS gemeinsam mit Safety bewerten. Kein willkürlicher Faktor wie 0,75 wurde eingeführt.
- **Nebenwirkungen / Testlage:** Eine effektive Schätzung kann Safety zu streng oder zu lasch machen. Analytische Matrix vorhanden, echte Messserie fehlt.

### F-09 – Lobby-Combo verändert globale Armor und Rotation

- **Schweregrad / Code:** **Medium**; `src/server/HatchPoolService.lua:1145-1188`, `rotateBoss`; `:794-825`, `recordArmorBlock`; `src/shared/ComboMath.lua:50-58`, `:75-88`.
- **Szenario / Nachweis:** Die höchste aktive Lobby-Combo erhöht global `min(3 + Combo, 8)` Armor-Platten und das Spin-Ziel. Armor hat im Cannon-Pfad Vorrang und löscht die persönliche Combo. `recordArmorBlock` erhält kein `automatic`-Flag; ob automatische Schüsse eine manuelle Combo resetten sollen, ist eine offene Designfrage.
- **Risiko / Ursache:** Ein einzelner hoher Combo kann die Trefferbedingungen für alle verändern. Der Mechanismus ist bestätigt, tatsächliches Griefing und Blockraten sind nicht gemessen.
- **Lösungsrichtung:** Optionen in Abschnitt 8.A; keine Armor- oder Combo-Regel wurde geändert.
- **Nebenwirkungen / Testlage:** Combo-/Armor-Mathematik und Priorität sind getestet; spielerspezifische Armor-Darstellung wäre eine architektonische Änderung. Live-Griefing ist UNVERIFIED.

### F-10 – Cannon-Cycle-/Layer-Guard und bereits broken Layer

- **Schweregrad / Code:** **Low**; `src/server/CannonService.lua:102-203`, `fire`; `src/server/HatchPoolService.lua:733-785`, `handleLayerBreak`; `:976-1042`, `recordShot`; `:1040-1132`, `recordPetShot`; `src/shared/BossMath.lua:265-270`, `damageLayer`.
- **Szenario / Nachweis:** Pet-Impacts prüfen `cycleId`, `layerIndex`, Slot und Equipment erneut. Der Cannon-Payload enthält keine Cycle-/Layer-ID; `fire` holt jedoch ein frisches Target und bis `recordShot` wurde kein Yield gefunden. `damageLayer(0, amount)` meldet weiterhin `broken=true`, aber ein erreichbarer doppelter Reward-Pfad wurde daraus nicht reproduziert. Die Layer-Mutation verwendet keine asynchronen DataStore-Aufrufe.
- **Risiko / Ursache:** Veraltete Client-Aims und echte Event-Nebenläufigkeit sind ohne Roblox nicht abschließend beurteilbar; keine Doppelbelohnung wird behauptet.
- **Lösungsrichtung:** Erst ein Roblox-Repro mit Cycle-/Layer-Logging; falls bestätigt, Cycle-/Layer-ID in `FireCannon` und expected-Layer-Guard in `handleLayerBreak` ergänzen.
- **Nebenwirkungen / Testlage:** Neuer Guard-Test erlaubt genau eine Belohnung pro Layer und trennt den gültigen nächsten Layer. Echte gleichzeitige Cannon-Events bleiben UNVERIFIED.

## 6. DESIGN DECISION – bewusst unveränderte Spielregeln

### F-11 – Join während des Zyklus skaliert Spawn-Werte nicht nach

- **Klasse / Schweregrad / Code:** DESIGN DECISION / **Medium**; `src/server/HatchPoolService.lua:1186-1257`, `startCycle`; `:1286-1321`, `handleJoin`; `:651-731`, `finishHatch`.
- **Szenario / Nachweis:** Ein neuer Teilnehmer wird in `boss.participants` eingefügt, ohne HP, Pet-Anzahl, Lobby-DPS oder Level neu zu berechnen. Leave erhält Eintrag und bisherigen Schaden für mögliche Offline-Rewards; Rejoin verwendet denselben Pool-Eintrag statt einer Doppelteilnahme.
- **Entscheidung / Ursache:** Späte Joiner können bei unveränderter HP sofort Schaden und Reward-Anteil erhalten. Ob das gewollt ist, ist eine Spielregel.
- **Lösungsrichtung:** Join nur ab nächster Runde, dynamische HP oder ausdrückliche Bestätigung des aktuellen Modells; keine Änderung ohne Owner.
- **Nebenwirkungen / Testlage:** Join/Leave-Analyse in Abschnitt 7.4; echte Rejoin-/Offline-Abnahme fehlt.

### F-12 – Last-Hit-Layer-Belohnungen gegen Damage-Share-Hatch-Rewards

- **Schweregrad / Code:** **Medium**; `src/server/HatchPoolService.lua:733-757`, `handleLayerBreak`; `:651-717`, `finishHatch`; `src/shared/BossEggMath.lua:271-295`, `getRewardTier`.
- **Nachweis:** Coins, allgemeine Shards, `totalLayerBreaks` und Layer-Questfortschritt gehen an den Spieler des breaking blow. Der Hatch-Reward nutzt dagegen den persönlichen Damage-Share. Das ist ein konsistentes, dokumentiertes Regelmodell, kein doppelt vergebener Reward.
- **Entscheidung / Lösung:** Last-Hit-Bonus beibehalten oder Basisbeteiligung plus Last-Hit-Bonus einführen. Die letzte Variante würde Competition reduzieren, aber Quest-/Counter-Semantik und Economy verändern.
- **Nebenwirkungen / Testlage:** Tatsächlicher Last-Hit-Anteil ist UNVERIFIED; Damage-Share und Reward-Tiers sind in JSON und Unit-Tests abgedeckt.

### F-13 – Reward-Tier-Schwellen bei unterschiedlichen DPS

- **Schweregrad / Code:** **Medium**; `src/shared/BossEggConfig.lua:24-29`; `src/shared/BossEggMath.lua:271-295`.
- **Nachweis:** Ab 10 %Damage-Share voller Boss-Tier, ab 5 % −1, ab 1 % −2, darüber hinaus bei positivem Schaden −3; 0 Schaden gibt keinen Reward, Minimum Tier 1.
- **Baseline-Nachweis:** Im gemischten Level-10-Szenario mit vier manuellen und vier Auto-6-Spielern liegt Auto bei 9,9776 % pro Spieler und damit knapp unter der 10-%-Schwelle; die manuelle Gruppe liegt bei 15,0224 %. Die resultierenden Verteilungen sind in der JSON sichtbar.
- **Entscheidung / Lösung:** Schwellen, Mindestbeteiligung oder weichere Staffel erst nach Live-Verteilung ändern. Fairness-Kritik allein ist kein Stability-Bug.
- **Nebenwirkungen / Testlage:** Änderungen können Reward-Inflation oder Benachteiligung neuer Spieler verstärken. Grenztests vorhanden, echte Verteilung offen.

### F-14 – Safety 180 s und Recovery nach zwei Runden über 240 s

- **Schweregrad / Code:** **Medium**; `src/shared/BossEggConfig.lua:3-6`; `src/shared/BossEggMath.lua:203-269`; `src/server/HatchPoolService.lua:651-667`, `:1186-1222`.
- **Negativbefund:** Der Zähler erhöht sich nur bei abgeschlossenem Hatch über 240 s, eine normale Runde setzt ihn zurück; ab zwei langsamen Runden wird der nächste Spawn um eine Stufe gesenkt und der Zähler zurückgesetzt. Ein Logikfehler wurde nicht gefunden.
- **Entscheidung / Lösung:** Ziel-Clear-Time, Safety-Budget und Recovery gemeinsam statt isoliert balancieren. Bei 0 effektiver DPS endet keine Runde; die JSON setzt Slow/Recovery deshalb auf `null`, nicht auf eine erfundene Häufigkeit.
- **Nebenwirkungen / Testlage:** Recovery-Unit-Tests und Markov-Baseline vorhanden; echte Häufigkeit und mögliche Tier-1-Oszillation sind UNVERIFIED.

### F-15 – Allgemeine Shards, Gems und Economy

- **Schweregrad / Code:** **Medium**; `src/server/HatchPoolService.lua:733-757`; `src/server/PetIndexService.lua:31-49`; `src/shared/PetItemMath.lua:85-209`; `src/shared/PetIndexMath.lua:300-340`.
- **Nachweis:** Allgemeine `data.shards` werden durch Layer, Compensation, Quests und Index-Meilensteine ergänzt; im geprüften Code wurde keine allgemeine Shard-Ausgabe gefunden. `rarityShards` sind davon getrennt und werden beim Recycling/Rarity-Upgrade verwendet. Gems besitzen bereits Senken für Trait-Extraktion und -Anwendung.
- **Entscheidung / Lösung:** Einen allgemeinen Shard-Sink und die Gem-Versorgung separat balancieren. Die früher notierte Option „Common 1:1“ ist nicht implementiert und bleibt Owner-Scope.
- **Nebenwirkungen / Testlage:** Neue Senken benötigen Save-/Migrations- und Inflationsprüfung. Baseline enthält Coins/Shards pro Clear und Cycle; echte Spielerstände fehlen.

### F-16 – XP, Auto-Turret, Fusion, Rebirth und Onboarding

- **Schweregrad / Code:** **Medium**; `src/shared/BossEggMath.lua:38-80`; `src/shared/CannonConfig.lua`; `src/shared/FusionMath.lua:10-231`; `src/shared/RebirthMath.lua:19-107`; `src/shared/GameConfig.lua`, Slots.
- **Nachweis:** Level 80 benötigt 34.760 XP/3.476 Hatches; XP wird nicht auf diesen Wert gekappt. Auto-Stufen kosten kumuliert bis 12.500 Coins und erreichen ohne Mastery 16 Basis-DPS. Fusion benötigt 3/3/3 Übereinstimmungen bei Pet-ID und Variante, also rechnerisch 9 Base-Pets pro Diamond und 27 pro Rainbow. Rebirth verlangt aktuell `10 + 10 × Rebirths` lebenslange Hatches und `500 + 500 × Rebirths` Coins.
- **Entscheidung / Lösung:** Kosten/Nutzen, Rebirth-Schwellen und Onboarding anhand der Matrix entscheiden; keine Formel geändert.
- **Nebenwirkungen / Testlage:** Statische Sockel-2-Referenz: 250 Coins, 120 Tier-1-Coins pro Clear, drei unveränderte Solo-Clears und 294 s inklusive zwei Celebrations. Das ist **keine Progressionsprognose**, weil Pets nach dem ersten Hatch HP und DPS ändern; echte Onboarding-Zeit ist UNVERIFIED.

### F-17 – Fusion-Auto-Fill und mögliche Bulk-Optionen

- **Schweregrad / Code:** **Low / DESIGN DECISION**; `src/shared/FusionMath.lua:148-231`, `findAutoFillUids`; `tests/FusionMath.spec.lua`, Auto-Fill-Tests.
- **Nachweis:** Auto-Fill wählt die erste vollständige Gruppe in Inventarreihenfolge, überspringt ausgerüstete Pets und erlaubt nachweislich gemischte Traits/Raritäten. Das Ergebnis behält einen Trait nur bei Einstimmigkeit und verwendet die niedrigste Rarity; höchster Tier wird übernommen. Der konstante Gruppenschlüssel ist daher nicht allein ein Bug.
- **Entscheidung / Lösung:** Spätere Checkbox-/Bulk-Optionen müssen diese Regeln entweder ausdrücklich übernehmen oder separat ändern. Der Owner-Wunsch nach weniger Klicks ist kein Stability-Fix.
- **Nebenwirkungen / Testlage:** Bestehende Tests decken gemischte Traits, Raritäten, Varianten, Equip und Duplikate ab. Bulk-Selektion und UI sind nicht implementiert.

### F-18 – Multiplayer-Anreize und spätere Retention

- **Schweregrad / Code:** **Medium / DESIGN DECISION**; gemeinsamer Boss in `startCycle`, Damage-Share in `finishHatch`, Last Hit in `handleLayerBreak`, Leaderboard in `src/server/LeaderboardService.lua`.
- **Nachweis:** Es gibt bereits gemeinsame HP, Weakspot-Mark für Pets und Damage-Share-Rewards; Last Hit und persönliche Rankings erzeugen zugleich kompetitive Anreize. Ob daraus genügend Kooperation oder Competition entsteht, ist eine Designfrage.
- **Entscheidung / Lösung:** Erst messen, dann kooperative Ziele, kosmetische Team-Erfolge oder Boss-Varianten bewerten. Keine Spielerzahlen, Rankings oder Marktdaten wurden erfunden.
- **Nebenwirkungen / Testlage:** Nur konzeptuelle Priorisierung in Abschnitt 8.D; keine Retention-Features implementiert.

## 7. Reproduzierbare Balancing-Baseline

### 7.1 Dateien und Reproduktion

- Generator: `scripts/balance_baseline.lua`
- Maschinenlesbare Ausgabe: `docs/audits/balance_baseline_2026-12-31.json`
- Validator: `scripts/validate_balance_baseline.py`
- Umfasst **192** einheitliche Szenarien, **4** gemischte Active/AFK-Lobbys und **20** Join/Leave-Tierzeilen.

```bash
cd /workspace/github__MSale11__CrackTheEgg
luau scripts/balance_baseline.lua > docs/audits/balance_baseline_2026-12-31.json
python3 scripts/validate_balance_baseline.py --check-generated
```

Lokal wurde die Umgebungsvariable `LUAU` für den Validator auf die vorhandene Luau-Binary gesetzt. Der Validator führt den Generator erneut aus, prüft JSON und numerische Invarianten und vergleicht die Ausgabe bytegenau.

**Modellannahmen:** keine Rebirths, Traits, Monetarisierung, Luck, Shell Breaker, Armor Crack oder Elementboni. `manual0` trifft jeden Schuss; `manual20` unterstellt zusätzlich jeden Schuss als Weakspot-Treffer bei maximaler Combo. `auto0` ist AFK ohne Automatic Cannon; `auto6` nutzt Damage und Speed Stufe 6. Pet-Schaden wird als kontinuierliche berechnete DPS modelliert. Projektile, Rotation, Fehlschüsse und Armor werden nicht simuliert. `null` bei 0 effektiver DPS bedeutet: kein endlicher Clear und keine abgeschlossenen Slow-/Recovery-Zyklen.

### 7.2 Messgrößen und Herkunft

| Messgröße | Herkunft / Status |
| --- | --- |
| Nominale und effektive Lobby-DPS | Aus aktuellen Cannon-/Pet-Funktionen abgeleitet; effektive Werte nur unter den genannten Modellannahmen |
| Erwartete / simulierte Clear-Time | Wahrscheinlichkeitsgewichtete analytische Werte, **keine Engine-Messung** |
| Safety-Reroll | Exakte Enumeration der aktuellen Tier-Wahrscheinlichkeiten und Safe-Renormalisierung |
| Recovery | Long-run Markov-Modell über Zählerzustände 0/1/2; keine Live-Häufigkeit |
| Armor-Blockrate pro Spieler | **UNVERIFIED**; keine erfundene Trefferquote |
| Last-Hit-Anteil | Regel: 100 % der Layer-Belohnung an den Breaking Player; tatsächlicher Spieler-Anteil **UNVERIFIED** |
| Reward-Tier-Verteilung | Aus Damage-Share und aktuellen Schwellen abgeleitet; Live-Verteilung **UNVERIFIED** |
| XP / Hatches pro Level | Exakt aus der aktuellen XP-Kurve |
| Coins / Shards pro Zeiteinheit | Basistier-Werte pro Clear-Sekunde und pro Cycle inklusive konfigurierter 3-s-Celebration; ohne Multiplikatoren |
| Aktiv gegen passiv | Aus manueller, Auto- und Pet-DPS der Szenarien abgeleitet |
| Auto-Turret-Kosten / Nutzen | Exakte Upgrade-Kosten und `getAutoFireStats`; inkrementelle Coins pro zusätzlicher Basis-DPS |

### 7.3 Representative Szenarien

Werte gerundet; die JSON enthält die vollen Werte und alle weiteren Kombinationen aus 1/2/4/8 Spielern, Level 1/80, 0/1/10 Pets pro Spieler, schwach/stark, manuell Combo 0/20, Auto 0/6.

| Szenario | Nominale DPS | Effektive DPS | Erwartete HP | Clear s | Safety-Reroll | Slow / Recovery |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| 1 Spieler, L1, 0 Pets, manual0 | 25 | 25 | 2.400 | 96,000 | 10 % | 0 / 0 |
| 1 Spieler, L1, 0 Pets, manual20 | 25 | 175 | 2.400 | 13,714 | 10 % | 0 / 0 |
| 1 Spieler, L1, 0 Pets, auto6 | 25 | 16 | 2.400 | 150,000 | 10 % | 0 / 0 |
| 1 Spieler, L1, 0 Pets, auto0 | 25 | 0 | 2.400 | `null` | 10 % | `null` / `null` |
| 1 Spieler, L1, 1 schwacher Pet, manual0 | 26,8 | 26,8 | 2.640 | 98,507 | 10 % | 0 / 0 |
| 2 Spieler, L1, 0 Pets, manual0 | 50 | 50 | 3.178,776 | 63,576 | 2 % | 0 / 0 |
| 4 Spieler, L1, 0 Pets, manual0 | 100 | 100 | 4.148,571 | 41,486 | 2 % | 0 / 0 |
| 8 Spieler, L1, 0 Pets, manual0 | 200 | 200 | 6.644,400 | 33,222 | 0 % | 0 / 0 |
| 8 Spieler, L80, 0 Pets, manual0 | 200 | 200 | 24.567,529 | 122,838 | 83 % | 0 / 0 |
| 8 Spieler, L80, 10 starke Pets, manual0 | 180.600 | 180.600 | 3.597.088,320 | 19,917 | 0 % | 0 / 0 |
| 8 Spieler, L80, 10 starke Pets, auto0 | 180.600 | 180.400 | 3.597.088,320 | 19,940 | 0 % | 0 / 0 |

Der Vergleich 0 gegen 1 schwachen Pet ist ein Messpunkt, keine neue Regel: Ein Hamster mit 1,8 Basis-DPS erhöht die Tier-1-HP um 10 %; die modellierte Clear-Time steigt von 96,000 auf 98,507 s. Ob das im echten Spiel als zu starker Soft Cap wirkt, erfordert die Owner-Balancing-Entscheidung.

**Currency-Beispiel Solo/L1/0 Pets/manual0:** 120 Coins pro Clear ergeben 1,250 Coins/Clear-Sekunde und 1,212121 Coins/Cycle-Sekunde bei 99 s inklusive Celebration. Manual20 ergibt unter seinen Perfect-Weakspot-Annahmen 13,714 s Clear und 16,714 s Cycle; das ist keine realistische Aim-Prognose.

### 7.4 Join und Leave an der ersten Layer-Grenze

HP und nominale DPS bleiben wie im Code auf die Spawn-Teilnehmer eingefroren. Der Ereigniszeitpunkt ist die echte erste Layer-Grenze, kein willkürlicher Zeitfaktor.

| Modell | Gewichtete Clear s | Initialer Damage-Share | Andere Spieler Share | Slow-Wahrscheinlichkeit |
| --- | ---: | ---: | ---: | ---: |
| Join 1 → 8, L1, 0 Pets | 26,000 | 27,0833 % | je 10,4167 % | 0 % |
| Leave 8 → 1, L1, 0 Pets | 231,921 | 86,0583 % | je 1,9917 % | 10 % |
| Join 1 → 8, L80, 10 starke Pets | 2,235 | 15,7315 % | je 12,0384 % | 0 % |
| Leave 8 → 1, L80, 10 starke Pets | 156,527 | 96,7686 % | je 0,4616 % | 28 % |

Beim Leave-Beispiel behalten Austretende ihren bisherigen Schaden für die Reward-Berechnung. Beim Level-1-Beispiel erhalten sie je nach Tier einen reduzierten Reward-Tier; die genauen Tierzeilen stehen in der JSON. Reale Disconnect-/Offline-Verarbeitung bleibt UNVERIFIED.

### 7.5 Auto-Turret-Kosten gegen zusätzlichen Nutzen

Basis: Caliber 1/Fire Rate 1, keine Mastery. Speed Stufe 1 ist im ersten Damage-Kauf enthalten; spätere Stufen enthalten Damage- und Speed-Kosten.

| Stufe | Kumulative Coins | Auto-DPS | Inkrementelle Coins je zusätzlicher DPS |
| ---: | ---: | ---: | ---: |
| 0 | 0 | 0,00 | `null` |
| 1 | 100 | 6,25 | 16,00 |
| 2 | 500 | 7,84 | 251,57 |
| 3 | 1.300 | 9,61 | 451,98 |
| 4 | 2.900 | 11,56 | 820,51 |
| 5 | 6.100 | 13,69 | 1.502,35 |
| 6 | 12.500 | 16,00 | 2.770,56 |

gegenüber 25 manuellen Basis-DPS. Das ist eine Kosten-/Nutzen-Baseline, keine automatische Preisänderung.

### 7.6 XP, Rebirth, Fusion und Onboarding

| Messpunkt | Aktueller Wert |
| --- | --- |
| Level 2 | 50 XP / 5 Hatches |
| Level 10 | 810 XP / 81 Hatches |
| Level 80 | 34.760 XP / 3.476 Hatches; weitere XP werden nicht gekappt |
| Rebirth 0 → 1 | 10 lebenslange Hatches + 500 Coins |
| Rebirth 1 → 2 | 20 lebenslange Hatches + 1.000 Coins |
| Rebirth 9 → 10 | 100 lebenslange Hatches + 5.000 Coins |
| Fusion | 3 Base→Gold, 3 Gold→Diamond, 3 Diamond→Rainbow; rechnerisch 9/27 Base-Pets |
| Erster Hatch, Solo/L1/0 Pets/manual0 | analytisch 96 s; echtes Onboarding UNVERIFIED |
| Sockel 2 | 250 Coins; konstante Referenz 3 Clears/294 s, keine Prognose mit wechselnden Pets |

## 8. Priorisierte Owner-Entscheidungsliste für den nächsten Balancing-Sprint

### P0 – Vor produktiven DataStores klären

1. **F-03 Overflow-Policy:** fail-safe Ablehnung, dokumentierte Sättigung oder versionsänderndes Precision-Schema auswählen.
2. **F-04 bis F-06 DataStore-Verhalten:** Read-only-Fallback, Save-Serialisierung und Leave/Reward/Release-Reihenfolge festlegen und mit echten DataStores testen.
3. **Marker-Wachstum aus F-01:** DataStore-Größe messen; erst danach eine Retention-Strategie für `processedRewards` entscheiden. Keine Still-Löschung wie im Fehlerfall.
4. **F-03B Legacy-UIDs:** Migrations- oder Quarantäne-Policy für Rewards ohne `petUid` festlegen und mit echten Bestandsdaten sowie beiden Abbruchpositionen testen.

### P1 – Messserie vor Formeländerungen

In Studio eine aggregierte Pro-Zyklus-Messserie ohne Roh-Remote-Payloads und ohne unnötige personenbezogene Daten erfassen: nominale/effektive DPS, manuelle/auto/pet Shares, Hits/Fehlschüsse, Armor-Blocks pro Spieler, Weakspot-Treffer, Last Hit, Damage-Share, Clear-Time, Safety-Reroll, Recovery, Join/Leave. Die vorhandene Telemetry enthält nicht alle diese Messgrößen; eine Erweiterung ist separater Scope und wurde nicht implementiert.

### 8.A Armor-Optionen

| Option | Erwartete Wirkung | Formeln / Save-Daten | Erfolgsmessung | Risiken |
| --- | --- | --- | --- | --- |
| Lobby-Einfluss begrenzen | Weniger globale Auswirkungen einzelner Combos | `ComboMath.getArmorPlateCount`, `rotateBoss`; keine Save-Änderung | Blockraten- und Clear-Time-Unterschied nach Lobby-Combo | Combo-Belohnung und Team-Dynamik können abgeschwächt werden |
| Persönliche statt globale Konsequenz | Einzelner Fehler trifft nicht die ganze Lobby | Target(State), `recordArmorBlock`, Client-Darstellung; keine Save-Regel, aber Architekturänderung | Griefing-Fälle und persönliche Blockrate | Pro-Player-Targets erhöhen Network-/Render-Komplexität |
| Graze-Schaden | Armor bestraft weniger hart, aktives Aiming bleibt belohnt | `CannonService.fire`, `recordArmorBlock`, Damage-Formel | Aktive/AFK-DPS und Clear-Time | Armor kann ihre Schutzfunktion verlieren |
| Combo-Halbierung statt Reset | Weniger abrupte Bestrafung | `recordArmorBlock`, `ComboMath` | Combo-Erhalt und anschließendes Lobby-Armor | Dauerhaft hohe Lobby-Combos/Armor möglich |

### 8.B Boss-Skalierung

| Option | Erwartete Wirkung | Formeln / Save-Daten | Erfolgsmessung | Risiken |
| --- | --- | --- | --- | --- |
| Pet-Anzahl gegen Pet-DPS | Schwache und starke Pets skalieren unterschiedliche | `BossMath.scaleHPWithPets`, `countCyclePets`, `getNominalDps`; keine Save-Änderung | Clear-Time nach Pet-Stärke statt nur Anzahl | Starke-Pet-Snowballing und nominale/reale DPS-Lücke |
| Abflachende HP-Skalierung | Weniger harte Sprünge bei 1/2/4/8 Spielern | `BossMath.scaleHP`, Config; keine Save-Änderung | Clear-Time-Verhältnis über Spielerzahlen | Solo zu schwer oder große Lobby zu leicht |
| Aktivitätsabhängige Teilnehmer | AFK erhöht HP weniger | `buildEntries`, `startCycle`, Join/Leave; ggf. neue Telemetry | AFK-Anteil und Clear-Time | Join/Leave-Exploits und unfaire Reward-Teilnahme |
| Nominale gegen effektive DPS | Safety näher an tatsächlichem Clear | `getNominalDps`, Auto-Stats, gemessene Hit-Raten | Reroll gegen echte Clear-Time | Schätzfehler; keine Faktorwahl ohne Messdaten |
| Safety + Recovery gemeinsam | Weniger isolierte Schwellenwirkungen | `BossEggConfig`, `BossEggMath`, `finishHatch` | Reroll-, Slow- und Recovery-Frequenz gemeinsam | Tier-1-Oszillation oder zu starke Glättung |

### 8.C Rewards und Economy

| Option | Erwartete Wirkung | Formeln / Save-Daten | Erfolgsmessung | Risiken |
| --- | --- | --- | --- | --- |
| Last-Hit-Bonus gegen Damage-Share | Mehr Kooperation, weniger reine Last-Hit-Jagd | `handleLayerBreak`, `finishHatch`; Quest-/Counter-Semantik prüfen | Coin-Shares gegen Damage-Shares | Wirtschaft und bisherige Questfortschritte ändern sich |
| Reward-Tier-Schwellen | Weniger harte 10-%-Kante oder gezieltere Beteiligung | `BossEggConfig.RewardDamageTiers` | Reward-Verteilung nach DPS-Gruppe | Reward-Inflation oder weiterhin Benachteiligung |
| Allgemeine Shard-Senken | Vorhandene Währung erhält Verwendung | Neuer Sink, `data.shards`; Migration nötig | Shard-Bestand und Sink-Rate | Inflation/Entwertung; kosmetische Senken zuerst prüfen |
| Auto-Turret-Kosten/Nutzen | Besseres Verhältnis von Investition und AFK-Nutzen | `CannonConfig`; Bestandslevel/Migration klären | Inkrementelle Kosten/DPS und Active/AFK-Clear | AFK-Dominanz oder entwertete Bestandsupgrades |
| Onboarding bis Hatch/Sockel 2 | Kürzerer erster Erfolgspfad | Slots, Starterwerte, FTUE-Telemetry; New-player-Migration prüfen | Zeit bis erster Hatch/Sockel 2 | Progression wird zu trivial |
| Rebirth-Anforderungen | Besserer Umgang mit Soft Cap und Tier-Fortschritt | `RebirthConfig`; lebenslange Zähler bleiben erhalten | Rebirth-Zeitpunkt und Pet-Tiers danach | Grind oder zu schneller Machtzuwachs |

### 8.D Spätere Retention – nur Konzept

1. **Skill-Masteries und kosmetische Belohnungen:** erst nach stabiler Basis; kein Pay-only-Power und gleichwertiger kostenloser Weg.
2. **Boss-Varianten:** telegraphed Mechanics statt unbegrenzter Schadensmultiplikatoren; separate Balance-Matrix.
3. **Gallery-Showcases:** kosmetischer Sammlungswert ohne Stat-Vorteil.
4. **Community-Events:** gemeinsame, messbare Ziele mit Anti-AFK-Messung und ohne erfundene Markt-/Spielerzahlen.

Priorität bleibt: **Stability/DataStore → Messserie → Armor/Skalierung → Rewards/Economy → kosmetische Retention.** Store-Monetarisierung ist ein separater, pausierter Owner-Backlog und wurde nicht vorweggenommen.

## 9. Geprüfte Negativbefunde und Server-Autorität

| Prüfpunkt | Ergebnis |
| --- | --- |
| Armor gegen Weakspot | Cannon prüft Armor zuerst (`CannonService.lua:146-190`); `recordArmorBlock` validiert erneut. Kein Prioritätsbug gefunden. |
| Manuell gegen automatisch | `ComboMath.canBuildCombo` und `canBenefitFromDamage` schließen Auto aus; bestehende Combo-Tests grün. Auto-Armor-Reset bleibt Designfrage F-09. |
| Pet-Cycle-/Layer-/Equipment | `recordPetShot` prüft Cycle, Layer, verbundenen Teilnehmer, Slot, Unlock und aktuelle Equipment-UID. Entfernte Pets Schaden nicht mehr. |
| Doppelte Pet-UIDs/Slots | `seen`-Guard beim Feuern, `calculateEquippedDps`/`countEquippedPets` und `normalizeEquipment` deduplizieren; Tests vorhanden. |
| Reward-Outbox vor Acknowledge | Neuer Integrationstest zeigt genau ein Pet/Index/Hatch/XP/Quest-Ergebnis nach Retry. |
| v7→v8 normal | Fehlende XP wird additiv aus `totalHatches × 10` abgeleitet; vorhandene XP und Legacy-History bleiben erhalten. F-03 Overflow und F-03B Legacy-UIDs bleiben offen. |
| Rebirth gegen aktive Hatches/Pending | `CycleActive` und `RewardsPending` verhindern Mutation; XP, Marker und Legacy-History bleiben erhalten. |
| Recovery-Zähler | Nur abgeschlossene Runden über 240 s zählen; eine normale Runde setzt den Zähler zurück; zwei langsame Runden senken den nächsten Spawn. |
| Payload und Besitz | `RemoteValidation`/`SchemaValidate` lehnen unbekannte Felder und nicht finite Zahlen ab; Fusion, Recycling, Pet-Items, Index, Rebirth und Upgrades behalten Stationsnähe und serverseitige Mutationen. |
| In-Flight-/Atomarität | Index, Rebirth und Receipts besitzen In-Flight-Sperren; `DataManager.updatePlayer` mutiert synchron. Fusion/Recycle haben keine eigene Sperre, aber kein Yield in der kritischen Mutation gefunden. Echtes Remote-Scheduling bleibt UNVERIFIED. |
| Näheprüfungen | Keine Prüfung wurde wegen Latenzbeschwerden entfernt. |

## 10. Regressionstest-Matrix

| Gefordert | Abdeckung | Status |
| --- | --- | --- |
| Mehrere Layer-Break-Versuche → eine Belohnung | `StabilityAudit.layerGuardsAllowExactlyOneRewardPerLayer`; Pet-Guard statisch verdrahtet | Modell grün; echte Cannon-Race **UNVERIFIED** |
| Doppelte Reward-UID | `duplicateUidAfterAcknowledgeHasNoAdditionalEffect` | Grün |
| Weakspot zweiter Treffer gegen Timeout/Respawn | Zwei neue `WeakspotMath`-Tests plus Server-Validator | Shared grün; Engine-Timing **UNVERIFIED** |
| Armor gegen Weakspot | Cannon-Pfad plus bestehende BossMath-/Combo-Tests | Grün/statisch; echte Geometrie **UNVERIFIED** |
| Manuell gegen automatisch | `onlyManualWeakspotsBuildCombo`, `onlyManualCannonShotsReceiveComboDamage` | Grün |
| Equip/Unequip und Join/Leave | PetCombatMath-Tests plus Join/Leave-Baseline | Shared/Modell grün; Roblox **UNVERIFIED** |
| v7→v8 fehlend/vorhanden/Legacy-History | `PlayerDataMath` und neue `StabilityAudit`-Tests | Grün; F-03 und F-03B separat offen |
| Rebirth gegen aktive Hatches/Pending | `RebirthMath` und neuer Stability-Test | Grün |
| Outbox-Abbruch vor Acknowledge | `interruptionBeforeAcknowledgeRetriesExactlyOnce` | Grün; echter DataStore-Abbruch **UNVERIFIED** |
| Legacy-Reward ohne `petUid` | Queue-Fallback-test und separate Reproduktion | **OFFEN F-03B**, keine Save-Migration ohne Owner |

## 11. Verifikation und Delivery-Hinweise

### 11.1 Tatsächlich ausgeführter Endlauf

Die projektbezogenen Befehle wurden aus `/workspace/github__MSale11__CrackTheEgg` mit den in der Sandbox vorhandenen Luau-/Rojo-/Analyse-Binaries ausgeführt. `PYTHONDONTWRITEBYTECODE=1` wurde für Python gesetzt und `__pycache__` vor Rojo entfernt.

| Check | Ergebnis |
| --- | --- |
| `luau scripts/standalone-tests.lua` | **343 tests passed**, Exit 0 |
| `python3 -m unittest tests/test_release_gate.py -v` | **7 Tests**, OK |
| `luau-compile` über alle `src/tests/scripts`-Lua-Dateien | **LUAU_SYNTAX_OK=145** |
| Luau-LSP `analyze` mit Rojo-Sourcemap und Roblox-Definitionen | **ANALYZE_EXIT=0** |
| Selene | **0 errors / 3040 warnings / 0 parse errors** |
| StyLua `--check src` | **STYLUA_EXIT=0** |
| Require-Auflösung | **total=531 / script_relative=296 / shared=235 / client_init=21 / missing=0** |
| Remote-Wiring | **registry=40 / incoming=24 / guards=24 / outgoing=16 / client=24** |
| Source-Validatoren | **19/19**, Exit 0 |
| Built-Place-Validatoren | **18/18**, Exit 0 |
| `validate_stability_audit.py`, Source und Built | **STABILITY_AUDIT_VALIDATOR_OK** |
| `validate_balance_baseline.py --check-generated` | **192 Szenarien / 4 gemischt / 20 Join-Leave / reproducible=True** |
| Rojo-Build | **11.980.278 Bytes**, SHA-256 `08d7bf6b227329c63ff816dd9840a35d1be34e303f2405254bad5ef910b173f7` |
| Runtime-/Store-Generatoren | **14 Runtime-Dateien + 2 Store-PNGs byteidentisch**, kein Diff |
| Zweiter Rojo-Build | **PLACE_REPRO_OK**, byteidentisch |
| Release-Gate | erwartungsgemäß **Exit 1**, `ready=false blocked=7` |

Die sieben unveränderten externen Gate-Blocker lauten `store_ids_unconfigured`, `live_group_test`, `store_products_and_prices`, `audio_assets_and_mix`, `asset_rights`, `studio_and_device_qa` und `store_presence_upload`. Der Audit macht keinen dieser Punkte grün.

### 11.2 Delivery-Grenzen

Ein grüner CI-Lauf für den neuen Head wird nicht behauptet, bevor er tatsächlich beobachtet wurde. Commit, normaler Push ohne Force und ein neuer Draft-PR gegen `vibe/main-station-layout-288d65` sind vorgesehen; kein Merge und keine produktive Veröffentlichung. Die Delivery-Vorprüfung ergibt `FULL_DIFF_ALLOWLIST_OK files=21`, `STAGED_COUNT=21`, `UNSTAGED_COUNT=0`, `UNTRACKED_COUNT=0`, `RUNTIME_DIFF_COUNT=0`, `GDD_PREV_DIFF_COUNT=0`, erfolgreiche Working-/Cached-`git diff --check`-Läufe sowie `SECRET_SCAN_OK` für Working und Staged mit jeweils `findings=0`.

## 12. Nicht Bestandteil dieses Audits

Nicht implementiert wurden Store-Finalisierung oder neue Asset-IDs, Roblox MCP, Map-Redesign, ein neues Gem-Feature, Bulk-Fusion-UI, IndexWall-Näheänderung, Leaderboard-Schriftgröße, neue Rebirth-Schwellen, Shard-Sink, Ei-Inventar, Vorbereitungsphasen, Gallery-, Mastery-, Boss-Varianten- oder Event-Systeme. Diese Owner-Punkte bleiben separat entschieden.

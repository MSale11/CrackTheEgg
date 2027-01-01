# Release-Entscheidungen und Rechteprüfung – 2027-01-01

## 1. Ausgangslage und Scope

Geprüft wurde Draft-PR **#17**, Branch `vibe/live-qa-fixes-288d65`, Ausgangs-Head `d7ee80de90be66bc57102888a57420697527398f`. Der Owner hat diesen früheren Stand abgenommen und Lighting, Precision und Retention delegiert. Die neuen Änderungen sind **noch nicht vom Owner abgenommen** und benötigen eigene CI sowie Roblox-/Geräte-QA.

Dieser Audit ändert weder DataStore v9 noch die freigegebene `DeferredPlayer_`-Architektur. `MaxProcessedRewards = 4096` bleibt unverändert. Es gab keine produktiven DataStore-Zugriffe, keine Deployments und keine echten Testkopien. Reale Roblox-, Lighting-, Audio-, DataStore-, Migrations-, Lock-, Rejoin-, Multiplayer- und Geräteprüfungen bleiben **UNVERIFIED**.

## 2. Getroffene technische Entscheidungen

### Lighting: Voxel explizit

`default.project.json` setzt `Lighting.Technology` reproduzierbar auf `Voxel`. Der Rojo-Build serialisiert das Enum als `<token name="Technology">1</token>`; die [offizielle Roblox-Enum-Dokumentation](https://create.roblox.com/docs/reference/engine/enums/Technology) definiert `Voxel = 1`. Andere Lighting-Eigenschaften werden nicht pauschal überschrieben. Die visuelle Wirkung in Studio und auf Geräten ist weiterhin offen.

### Precision: Fail-safe statt stiller XP-Migration

Bei einem v7-/Legacy-Bestand ohne `xp` wird weiterhin nur für die Ableitung `totalHatches × 10` gerechnet. Ist `totalHatches` selbst nicht endlich oder das Ableitungsergebnis nicht endlich, wirft `PlayerDataMath.migrateV8` vor der Zuweisung `InvalidLegacyXpOverflow`. Es gibt keine Sättigung, Level-80-Kappung und kein neues Precision-Schema.

`DataManager` migriert eine Deep Copy. Der UpdateAsync-Fehler führt zu `readOnly`; der durable Legacy-Bestand wird nicht überschrieben. Der Production-Test belegt `version = 7`, `totalHatches = 1e308`, `xp = nil`, `coins = 123`, keine Session und erhaltene Legacy-History. Endliche Bestandswerte und das bisherige negative-Legacy-Verhalten bleiben unverändert. Eine echte Migration einer Testkopie ist weiterhin erforderlich.

### Retention: R2 nur als Zielkandidat

Die Owner-Auswahl „Messen + kompakt“ wird nicht vorzeitig als Kapazitätsfreigabe interpretiert. **R2 ist ein Zielkandidat, aber derzeit weder implementiert noch mit einer neuen Kapazität freigegeben.** Vor einer Entscheidung werden echte Testkopien für UID-Mix, serialisierte Bytegrößen und synthetische beziehungsweise Luau-Kosten benötigt. Bei überwiegend Legacy-UIDs spart R2 lokal praktisch nichts; dann ist ein Full-UID-Array mit Runtime-Index zu prüfen. Eine spätere Erhöhung auf 5120 Marker käme nur mit ausreichender Sicherheitsmarge und ausdrücklicher Owner-Freigabe infrage. Bis dahin gilt **4096**, ohne Eviction, Legacy-Truncation, neue Keys oder XP-Kappung.

### Audio und Musik: Fail-closed

Die vier neu gelieferten Audio-IDs werden nicht in `src` oder den Built-Place integriert. Die vorhandenen DistroKid-Tracks `129345637953330` und `86098854099019` bleiben dokumentiert, aber `GameConfig.Music.Enabled = false` und der Client-Guard verhindern ihre Wiedergabe, bis eine Rechtekette nachgewiesen ist. `IsPublicDomain = true` allein ist kein Rechte- oder Rechtsfreigabe-Nachweis.

## 3. Rechteprüfung der gelieferten Assets

Öffentliche Roblox-Metadaten und verlinkte Quellen wurden am 2027-01-01 geprüft. Metadaten können sich ändern; die Prüfung ist keine Rechtsberatung und ersetzt keine schriftliche Rechtekette.

| Zweck | Roblox-Asset / Uploader | Öffentlicher Befund | Entscheidung |
|---|---|---|---|
| Schalen-Aufprall | `131554175554758`, `daon2000` | Audio, `IsPublicDomain = true`, Description `Audio`. Namensgleiche Quelle: [ZapSplat – Bullet impact concrete brick 3](https://www.zapsplat.com/music/bullet-impact-concrete-brick-3/) mit Standard License. Dateiidentität und Upload-Rechtekette nicht bewiesen. | **Nicht freigegeben, nicht integriert.** |
| Kristall-Ping | `5226834046`, `Unryzen` | Description nennt ausdrücklich einen Sound aus **Terraria**: „20 robux wasted on another sound effect from Terraria. The Mana Crystal sound effect when consumed.“ | **Ablehnen.** |
| Weakspot-Chime | `76843646912123`, `gamerkudbu` | Description `teleport crystal`. Namensgleiche Quelle: [Envato – Crystal Chime Whoosh](https://elements.envato.com/crystal-chime-whoosh-DFA59G4). Lizenz- und Upload-Kette nicht bewiesen. | **Nicht freigegeben, nicht integriert.** |
| Hatch-Fanfare | `79394794551747`, `Azuritten` | Description ausdrücklich **„straight from the files“**; Herkunft als Game-File-Rip/unklar. | **Ablehnen.** |

Die Economy-Nachweise sind über `https://economy.roblox.com/v2/assets/<id>/details` abrufbar. Für die beiden Musiktracks nennt die öffentliche Metadatenabfrage Creator **DistrokidOfficial** (`7135127272`), `AssetTypeId = 3`, `IsPublicDomain = true` und eine leere Description. Auch hier fehlt ein Rechtenachweis; beide Tracks sind deshalb deaktiviert.

### Animals Pack und vorhandene Pakete

Das [Animals Pack `115938450122568`](https://create.roblox.com/store/asset/115938450122568/) stammt von `proswk9` (`7608041327`), ist als Model mit `IsPublicDomain = true` gelistet; die Store-Description enthält nur `Animals`. Der Owner-Export `assets/studio-import/ANimals.rbxm` enthält keine auffindbare eindeutige kommerzielle Lizenz für das Pack oder abgeleitete Templates. Die schriftliche Rechteklärung bleibt ein Release-Blocker. Die bereits dokumentierten Lizenzen anderer Pakete erlauben deren Spielverwendung, aber keine eigenständige Weitergabe als Stock-Pack; daran ändert dieser Audit nichts.

### Empfohlener Ersatzweg

Die [Mixkit Sound Effects Free License](https://mixkit.co/license/modal/sfxFree/) erlaubt kommerzielle und nichtkommerzielle Projekte einschließlich Videospielen und Endprodukten, verbietet aber die eigenständige Weitergabe als Stock/Tool/Template/mit Quelldateien sowie die Registrierung bei Rights-Management-Diensten. Geeignete Kategorien sind:

- Impact: <https://mixkit.co/free-sound-effects/impact/> und <https://mixkit.co/free-sound-effects/hit/>
- Kristall/Weakspot: <https://mixkit.co/free-sound-effects/chimes/>, <https://mixkit.co/free-sound-effects/magic/> und <https://mixkit.co/free-sound-effects/ding/>
- Fanfare: <https://mixkit.co/free-sound-effects/win/> und <https://mixkit.co/free-sound-effects/game/>

Der Owner muss die Originaldateien selbst herunterladen, die jeweilige Lizenz zum Downloadzeitpunkt sichern, in seinem eigenen Roblox-Account hochladen und neue IDs sowie Quellen-/Lizenznachweise liefern. Ein Account-Upload durch den Agenten ist nicht möglich. Erst danach erfolgen Verdrahtung, Hör-QA und eine neue Freigabe.

## 4. Rot-/Grün-Nachweis der neuen Regressionen

Vor den Produktionsfixes blieben alle Produktivquellen auf Baseline; nur Tests/Validatoren wurden hinzugefügt.

- `/tmp/release-decisions-baseline-standalone.log`: **2/382 Standalone-Tests rot** – `MusicMath.unverifiedMusicIsDisabledPendingRightsProof` und `PlayerDataMath.v8RejectsXpOverflowWithoutMutatingLegacyData`.
- Final gültiger Production-Baseline-Lauf `/tmp/release-decisions-baseline-production-2.log`: **57 Fälle, 1 rot**. `ServerStabilityProduction.actualLoadRejectsXpOverflowWithoutOverwritingLegacyData` erwartete `true`, erhielt `false`; alle 56 bisherigen Fälle blieben grün.
- `/tmp/release-decisions-baseline-validator.log` und `/tmp/release-decisions-baseline-music.log` schlugen ebenfalls erwartungsgemäß auf den fehlenden Verträgen an.

Nach den Fixes:

- `/tmp/release-decisions-green-standalone-1.log`: **382 tests passed**.
- `/tmp/release-decisions-green-production-1.log`: **SERVER_STABILITY_TESTS total=57 failures=0**.
- `/tmp/release-decisions-build-1.log`: Rojo-Build erfolgreich; Built-Lighting enthält `Technology = 1` (Voxel).

Die abschließende lokale Gesamtverifikation steht in Abschnitt 6; CI wird erst für den tatsächlich ausgelieferten Head ausgewiesen.

## 5. Owner-Modell „Geschlossener Test zuerst“

Der geschlossene Test ist ein **zusätzlicher** Schritt vor dem öffentlichen Release. Er ersetzt weder Owner-Punkt 5 (vollständige Studio-/Geräte-QA) noch das öffentliche Release-Gate.

**Eintrittsbedingungen:**

1. Rechte für alle verteilten Assets/Audio/Musik sind schriftlich geklärt oder die Assets wurden durch nachweisbar lizenzierte Originale ersetzt.
2. CI ist für den exakten Test-Head grün; das exakte Head-Artefakt wird verwendet.
3. Voxel-Visual-Smoke-Test sowie Precision-Migration auf einer ausdrücklich freigegebenen Testkopie sind bestanden.
4. Minimale DataStore-Save/Load/Rejoin- und Zwei-Spieler-Reward-Smoke-Tests sind bestanden.
5. Shop ist deaktiviert, es gibt keine echten Käufe; Tester, Feedback-Kanal und Rollback-Plan sind benannt.

**Während des Tests:** Feedback wird als `Schritt / Soll / Ist / Gerät / Place-Version / Output` erfasst. Fixes laufen über normale Branches/PRs und neue CI; der Test wird nicht als Abnahme späterer, ungeprüfter Commits verkauft.

**Öffentlicher Release erst nach:** vollständiger Owner-Checkliste, Gruppen-/Store-Punkten kurz vor Release, übriger Studio-/Geräte- und Deferred-Abnahme, finaler Retention-Entscheidung, **`ready=true blocked=0`** und ausdrücklicher Owner-Freigabe. Bis dahin darf das Gate weiterhin `ready=false blocked=7` melden.

## 6. Finaler lokaler Verifikationsstand vor Delivery

- **382 Standalone-Tests**, **57/57 Server-Stability-Fälle** in fünf aufeinanderfolgenden Läufen, **7 Release-Gate-Unit-Tests** und **6 Retention-Unit-Tests** bestanden.
- **154 Luau-Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.058 Warnungen / 0 Parse Errors**, StyLua Exit `0`.
- **23/23 Source-Validatoren** und **20/20 Built-Validatoren** bestanden. Remote-Wiring bleibt **40 Remotes: 24 incoming / 24 Guards / 16 outgoing / 24 Client**; der statische Require-Scan fand **562 Aufrufe ohne fehlendes Ziel**.
- `BALANCE_BASELINE_OK scenarios=192 mixed=4 joinLeave=20 reproducible=True`; `REWARD_RETENTION_OK selfTests=OK markerCases=9 combinedCases=9 maxProcessedRewards=4096 proposed=5120 reproducible=True`.
- **14 Runtime-Dateien**, **2 Store-PNGs** und die Animal-Konfiguration sind reproduzierbar; letztere entspricht nach dem repository-eigenen StyLua-Lauf byteidentisch dem Checked-in-Stand.
- Zwei Rojo-Builds sind byteidentisch: **12.146.048 Bytes**, SHA-256 **`94be848ca2419fcc0ed0ac9078344340805f2c164d07e8aebd75fc8a6b3304b0`**. Der Built-Place enthält Voxel als `Technology = 1`, `Music.Enabled = false`, den MusicClient-Guard und `InvalidLegacyXpOverflow`; keine der vier gesperrten Audio-IDs ist enthalten.
- Fünf synthetische Healthy-Cycle-Läufe messen **min 0,025865 s / Median 0,030186 s / max 0,031278 s**, jeweils `markers=4095 calculation_calls=5 snapshot_calls=0`. Das sind lokale Wall-Clock-Werte, **keine Luau-/Roblox- oder Geräte-Performance-Messung**.
- `scripts/release_gate.py --place /tmp/ColossusHatch.rbxlx` endet erwartungsgemäß mit Exit `1` und **`RELEASE_GATE_SUMMARY ready=false blocked=7`**: `store_ids_unconfigured`, `live_group_test`, `store_products_and_prices`, `audio_assets_and_mix`, `asset_rights`, `studio_and_device_qa`, `store_presence_upload`.

CI und das hochgeladene Artefakt werden erst nach Push für den exakten neuen Commit geprüft. Reale Roblox-, Lighting-, Audio-, DataStore-, Migrations-, Lock-, Rejoin-, Multiplayer- und Geräteprüfungen bleiben **UNVERIFIED**.

## 7. Nachtrag – offizieller Audio-Ersatz und Animals-Ersatzrecherche

### 7.1 Audio-Rot/Grün und Umsetzung

Auf unverändertem Production-Stand `7957458028e07a6854e11c6d86aa0482923135c4` wurden zunächst nur Tests und der Audio-Mock geändert. `/tmp/audio-baseline-standalone.log` zeigt **4/384 rot**: die beiden erwarteten APM-Musikfälle, die fehlende Hit-Sound-Zuordnung und die fehlende Audio-Konfiguration. `/tmp/audio-baseline-production.log` zeigt **5/63 rot**: Impact, Cryo, Weakspot-Exklusivität, Pet-Impact und Hatch-Fanfare; der neue Negativfall für einen abgelehnten Schuss blieb grün.

Nach der Implementierung melden `/tmp/audio-green-standalone-1.log` **384 tests passed** und `/tmp/audio-green-production-1.log` **SERVER_STABILITY_TESTS total=63 failures=0**. `AudioService` bündelt vier getrennte Pools mit Caps 6/4/4/1 und 250 Studs. Bestätigter positiver Shell-Schaden löst genau einen Hit-Sound aus; Weakspot hat Vorrang, Cryo wählt Crystal, und `finishHatch` löst über die einmalige Celebration genau eine Fanfare aus. Combo- und Turret-Pfade wurden nicht geändert.

Die Musik verwendet jetzt `Music.Enabled = true` mit APMOfficial `1840485563` und `1843403987`. Die vier Effekte verwenden ProSoundEffects `9118628948`, `9126073011`, `9126072433` und APMOfficial `1836370118`. Die offiziellen Roblox-Katalogquellen und die plattformspezifische APM-Lizenz sind in `THIRD_PARTY_NOTICES.md` verlinkt. Keine weltweite Freigabe wird behauptet; zwei ProSoundEffects-Metadatensätze beruhen nur auf Store-Such-Snippets. Reale Wiedergabe bleibt UNVERIFIED.

### 7.2 Animals: Owner-Wahl und noch offene konkrete Freigabe

Der Owner wählte am **2027-01-01** einen **lizenzklaren visuellen Ersatz** für `115938450122568`. Die Recherche kann keine Rechtekette des alten Uploaders bestätigen und behauptet umgekehrt keine Urheberrechtsverletzung. Ähnlichkeiten mit Baseplate, WildMesh, Fab oder BuiltByBit sind kein Identitätsbeweis.

Geeignete Kandidatenquellen sind offizielles Quaternius-CC0 und einzeln lizenzierte Poly-Pizza-Modelle. Die [64er-Animals-Liste](https://poly.pizza/bundle/Animals-ULEaWm7bsY) enthält CC0- und CC-BY-3.0-Einträge; letztere erfordern titelgenaue Credits, Quelllinks und Änderungsvermerke. Die offizielle [Poly-Pizza-API](https://poly.pizza/docs/api/v1.1) kann Download- und Attribution-Texte liefern, benötigt aber einen eigenen kostenlosen API-Key. Es wurde kein Secret angefragt und keine Zugriffssperre umgangen.

Noch nicht freigegeben sind die endgültige 42-Art-Zuordnung, Original-GLB-Prüfung, eigene Anpassungen, Roblox-Uploads und eine Migration. Ziel bleibt der Erhalt der 42 Pet-IDs, Stats, UIDs und DataStore v9. Bis dahin bleiben alte Templates, `MaxProcessedRewards = 4096` und `DeferredPlayer_` unverändert. Die lokalen Messwerte stehen in Abschnitt 7.3. CI und der Artefaktvergleich werden erst für den tatsächlichen Push-Head ausgewiesen und nicht vorab als grün dargestellt.

### 7.3 Finaler lokaler Verifikationsstand des Audio-Nachtrags

- **384 Standalone-Tests** und **63/63 Server-Stability-Fälle**, jeweils fünf aufeinanderfolgende Läufe grün; **7 Release-Gate-Unit-Tests** und **6 Retention-Unit-Tests** bestanden.
- **155 Luau-Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.068 Warnungen / 0 Parse Errors**, StyLua Exit `0`.
- **24/24 Source-Validatoren** und **21/21 Built-Validatoren** bestanden. Require-Scan **567 Aufrufe, 0 fehlend**; Remote-Wiring unverändert **40 Registry / 24 incoming / 24 Guards / 16 outgoing / 24 Client**.
- `BALANCE_BASELINE_OK scenarios=192 mixed=4 joinLeave=20 reproducible=True`; `REWARD_RETENTION_OK selfTests=OK markerCases=9 combinedCases=9 maxProcessedRewards=4096 proposed=5120 reproducible=True`. Der Generator-Diff für `assets/runtime` und die beiden Store-PNGs ist leer.
- Zwei Rojo-Builds sind byteidentisch: **12.152.706 Bytes**, SHA-256 **`4e2de388f40e6bbdc0fb68c9f4fcefbe6ed99c28d7900431693dea5214460c68`**. Alle sechs neuen Audio-IDs sind enthalten; die vier abgelehnten Effekt-IDs und beide alten DistroKid-IDs fehlen im Place.
- `scripts/release_gate.py --place /tmp/ColossusHatch.rbxlx` endet erwartungsgemäß mit Exit `1` und **`RELEASE_GATE_SUMMARY ready=false blocked=7`**: `store_ids_unconfigured`, `live_group_test`, `store_products_and_prices`, `audio_assets_and_mix`, `asset_rights`, `studio_and_device_qa`, `store_presence_upload`.

CI und der hochgeladene Artefaktvergleich werden erst nach Push für den exakten neuen Commit geprüft. Reale Roblox-, Audio-, Lighting-, DataStore-, Migrations-, Lock-, Rejoin-, Multiplayer-, Animals- und Geräteprüfungen bleiben **UNVERIFIED**.

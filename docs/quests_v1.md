# Quests v1

## Owner-freigegebener Umfang

Die Quests sind ein eigenständiges, serverseitiges System mit **je drei Daily-, Weekly- und Normal-Quests**. Belohnungen verwenden ausschließlich die vorhandenen Währungen **Coins, Shards und Gems**. Es wird keine zusätzliche Quest-Währung eingeführt. Daily und Weekly resetten um **00:00 UTC**, Weekly jeweils am Montag. Normal-Quests und ihre Claims bleiben persistent.

## Questkatalog

| Gruppe | ID | Aufgabe | Metrik / Ziel | Belohnung |
| --- | --- | --- | --- | --- |
| Daily | `DailyHatch3` | Frühstarter: heute 3 Eier schlüpfen | `hatch` / 3 | 150 Coins |
| Daily | `DailyLayers5` | Schalenbrecher: heute 5 Schichten zerbrechen | `layer` / 5 | 3 Shards |
| Daily | `DailyDiscovery2` | Neue Arten: heute 2 neue Tierarten entdecken | `discovery` / 2 | 250 Coins |
| Weekly | `WeeklyHatch15` | Wochen-Hatch: diese Woche 15 Eier schlüpfen | `hatch` / 15 | 750 Coins |
| Weekly | `WeeklyFusion3` | Fusionslabor: diese Woche 3-mal fusionieren | `fusion` / 3 | 4 Gems |
| Weekly | `WeeklyRebirth1` | Neuer Anfang: diese Woche 1 Rebirth | `rebirth` / 1 | 1500 Coins + 5 Shards |
| Normal | `NormalHatch25` | Hatch-Sammlung: insgesamt 25 Eier schlüpfen | `hatch` / 25 | 500 Coins |
| Normal | `NormalLayers100` | Koloss-Zerstörer: insgesamt 100 Schichten zerbrechen | `layer` / 100 | 12 Shards |
| Normal | `NormalDiscovery15` | Index-Entdecker: insgesamt 15 Tierarten entdecken | `discovery` / 15 | 8 Gems |

Die Werte stehen zentral in `src/shared/QuestConfig.lua`. Daily-/Weekly-Claims werden mit der neuen Periode wieder verfügbar; Normal-Claims sind einmalig.

## Fortschritts-Hooks

| Metrik | Autoritative Quelle |
| --- | --- |
| `hatch` | `PetIndexService.recordHatch` nach einem gültigen Hatch-Reward, einschließlich später abgeholter Pending-Rewards |
| `discovery` | Derselbe Pfad, aber nur bei `newCollectionEntry = true`; Duplikate zählen nicht |
| `layer` | `HatchPoolService.handleLayerBreak` in derselben Mutation wie Layer-Coins und Shards |
| `fusion` | `FusionService` erst nach erfolgreicher `FusionMath.applyFusion` |
| `rebirth` | `RebirthService` erst nach erfolgreicher `RebirthMath.applyRebirth` |

`QuestMath.addProgress` aktualisiert Daily, Weekly und Normal innerhalb der jeweiligen `DataManager.updatePlayer`-Mutation. Clients liefern keine Fortschrittswerte und können sich keine Belohnungen selbst gutschreiben. Nach tatsächlichem Fortschritt sendet `QuestService.notifyChanged` einen frischen `QuestChanged`-Snapshot: Hatch/Discovery über `HatchPoolService.grantReward`, Layer über `handleLayerBreak`, Fusion über `FusionService` und Rebirth über `RebirthService`. Claims senden weiterhin direkt nach erfolgreicher Mutation.

## Perioden und Migration

- Der Periodenschlüssel für Daily ist das UTC-Datum `YYYY-MM-DD`.
- Der Weekly-Schlüssel ist das UTC-Datum des Montags der aktuellen Woche.
- Ein Periodenwechsel ersetzt nur die betroffene Daily- oder Weekly-Gruppe mit `progress = {}` und `claimed = {}`.
- `quests` wurde in **v3** eingeführt; `GameConfig.Version` ist aktuell **9**. `DataManager` ergänzt alle Felder additiv und migriert auch den In-Memory-Fallback über `migrateData(nil)`.
- Beim ersten Anlegen der Normal-Gruppe werden vorhandene `totalHatches`, die Anzahl `petIndex.discovered` und `rebirths` als Startfortschritt übernommen.
- Nicht rekonstruierbare historische Layer- und Fusionszahlen starten bei `0`. `totalLayerBreaks` übernimmt vorhandene Normal-Layerwerte soweit möglich; `totalQuestClaims` übernimmt vorhandene gültige Claims und wird bei jedem späteren erfolgreichen Claim genau einmal erhöht.
- Daily und Weekly starten ohne rückwirkende Periode bei `0`.
- Ein Rebirth löscht `quests` und `totalQuestClaims` nicht. Normale Fortschritte und Claims, der lebenslange Claim-Zähler sowie noch nicht abgelaufene Daily-/Weekly-Perioden bleiben erhalten.

## Remotes und Claims

- `RequestQuests {}` liefert Gruppen, Questtexte, Roh- und Anzeigefortschritt, Ziel, Claim-Status, Belohnungstext, Perioden, Reset-Zeitstempel und aktuelle Währungsstände.
- `ClaimQuestReward { questId = string }` prüft Payload, Quest-ID, aktuelle Periode, Ziel und bisherigen Claim erneut **innerhalb von `DataManager.updatePlayer`**. Eine pro Spieler gesetzte In-Flight-Sperre verhindert parallele Claims.
- Erst nach erfolgreicher Prüfung werden `claimed[questId] = true`, `totalQuestClaims += 1` und die Coins-/Shards-/Gems-Gutschrift in derselben Mutation geschrieben. `AlreadyClaimed`, `Incomplete`, `UnknownQuest` und `InvalidRewards` zahlen nichts aus und erhöhen den Zähler nicht.
- Erfolg sendet `QuestChanged` mit frischem Snapshot, aktualisiert Währungen über den vorhandenen State-/Inventory-Pfad und protokolliert eine Notice. `DataManager.savePlayer` wird anschließend gestartet.

## UI

- Die linken Buttons heißen **BAG**, **INDEX**, **QUESTS** und **SHOP**. Interne Bezeichner wie `Navigation_Backpack` und `RequestPetIndex` bleiben aus Kompatibilitätsgründen unverändert.
- Die Navigation verwendet vier **76 × 76 Pixel** große Buttons mit **10 Pixeln** Abstand, **16 Pixeln** Außenabstand, 70 % Icon-Höhe und 30 % Label-Höhe.
- `QuestClient` besitzt aktive Daily-/Weekly-/Normal-Tabs, Questbeschreibungen, Fortschrittsbalken, Belohnungstexte und Claim-Buttons. Abgeholt, in Arbeit, ladebereit und Claim-in-Flight haben eigene Zustände. Der vierte Tab **REBIRTH** ist keine vierte Quest-Gruppe, sondern zeigt die aktuellen PetIndex-Meilensteine über `RequestPetIndex`, `PetIndexChanged` und `ClaimPetIndexReward` mit unveränderten Server-Guards.
- Das Fenster verwendet weiterhin `MenuInputClient`, DisplayOrder 58 sowie **Esc / B / X** zum Schließen. Beim Öffnen lädt `RequestQuests` einmal den aktuellen Stand; danach aktualisieren serverseitige `QuestChanged`-Pushes nur bei tatsächlichem Fortschritt. Generisches `StateChanged`-Polling und die dadurch verursachten wiederholten Listen-Rebuilds sind entfernt.
- `UIStyleClient.fitPanelToViewport` begrenzt das Fenster auf den Viewport mit 16 Pixel seitlicher sowie 40/20 Pixel oberer/unterer Reserve und misst sichtbare Fenster zusätzlich pro `RenderStepped` nach. Tabs und Claims verwenden dauerhaft weiße Schrift ohne aktive Textkontur und mit `TextScaled`; Label-Konturen werden nicht doppelt angewendet. Der Gamepad-Fokus nutzt einen separaten `SelectionFocusStroke` und verändert keine Theme-Rahmen.
- Die Anzeige unter Coins heißt jetzt **GEMS** und zeigt den echten Serverwert aus `RequestState`, `InventoryChanged` oder Quest-Snapshots. Sie ist kein deaktivierter Platzhalter mehr.

## Verifikation

> **Historischer Messstand vor dem Live-QA-Fix-Paket:** Die globalen Gesamtwerte in dieser Aufzählung bleiben unverändert als Verlauf erhalten. Aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md); themenspezifische Contract-Beschreibungen bleiben erhalten.

- Damals: **336 Standalone-Tests** einschließlich Quest-Katalog, UTC-Grenzen, Migration, Fortschritte, Resets, Belohnungen, ungültige Eingaben, Doppelclaims, lebenslangem `totalQuestClaims`, Viewport-Clamps und Combo-Rotation.
- Damals grün: Luau-LSP Exit `0`, Selene **0 Errors** bei 3.040 erlaubten Warnungen, StyLua, Remote-Wiring **40/24/24/16/24**, **517 Requires ohne fehlende Referenz** und Rojo-Build mit **11.967.835 Bytes**. Reference-UI-, English-, GDD-Completion-, Combo-Rotation-, Boss-Visuals- und weitere Validatoren prüfen Source und Built-Place; der Reference-Validator sichert zusätzlich die Quest-Push-Verdrahtung ohne generisches State-Polling.
- Aktuell verbindliche Gesamtwerte und externe Release-Blocker stehen in [`gdd_completion_v1.md`](gdd_completion_v1.md).

## Offene Abnahme

Gezielte Studio-QA über MCP ist teilweise erfolgt; die vollständige Studio-Abnahme ist noch nicht abgeschlossen. Die folgenden Punkte beschreiben den Umfang dieser Gesamtabnahme. Statische Prüfungen ersetzen keine visuelle oder Performance-Abnahme. Physische Geräte, echte DataStore-Tests und echte 1/2/4/8-Spieler-Läufe bleiben offen.

1. Visuelle Prüfung der Navigation, Quest-Tabs, Fortschrittsbalken, Claim-Zustände, Gems-Anzeige und vollständigen Fensterränder auf Desktop, Mobile und Gamepad; insbesondere Rahmenstabilität während Boss-Schaden und tatsächlicher Quest-Pushes.
2. Echter DataStore-Test für die Migrationskette bis **v9**, Rejoin, UTC-Tages-/Wochenwechsel, erhaltene Normal-Claims, lebenslangen Claim-Zähler und genau einmalig vergebene Hatch-XP.
3. Doppelklick-/Remote-Spam-Test sowie gleichzeitige Claims und Belohnungsereignisse.
4. Echte 1/2/4/8-Spieler-Läufe für Co-op-Hatches, Layer-Fortschritt, Fusion, Rebirth, Performance und Speicherverbrauch.

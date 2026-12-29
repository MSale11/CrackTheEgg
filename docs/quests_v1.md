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

`QuestMath.addProgress` aktualisiert Daily, Weekly und Normal innerhalb der jeweiligen `DataManager.updatePlayer`-Mutation. Clients liefern keine Fortschrittswerte und können sich keine Belohnungen selbst gutschreiben.

## Perioden und Migration

- Der Periodenschlüssel für Daily ist das UTC-Datum `YYYY-MM-DD`.
- Der Weekly-Schlüssel ist das UTC-Datum des Montags der aktuellen Woche.
- Ein Periodenwechsel ersetzt nur die betroffene Daily- oder Weekly-Gruppe mit `progress = {}` und `claimed = {}`.
- `quests` wurde in **v3** eingeführt; `GameConfig.Version` ist aktuell **6**. `DataManager` ergänzt alle Felder additiv und migriert auch den In-Memory-Fallback über `migrateData(nil)`.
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
- Die Navigation ist auf maximal **140 Pixeln** begrenzt und hält **16 Pixel** Außenabstand. Buttons verwenden 48 Pixel Höhe, 2 Pixel Inset, 8 Pixel Abstand, 34 Pixel Icons und zentrierten, bei Bedarf skalierten Text von 9–13 Pixel.
- `QuestClient` besitzt aktive Daily-/Weekly-/Normal-Tabs, Questbeschreibungen, Fortschrittsbalken, Belohnungstexte und Claim-Buttons. Abgeholt, in Arbeit, ladebereit und Claim-in-Flight haben eigene Zustände.
- Das Fenster verwendet weiterhin `MenuInputClient`, DisplayOrder 58 sowie **Esc / B / X** zum Schließen. Offene Snapshots werden durch Hatch-, Layer-, Inventory-, State- und PetIndex-Events aktualisiert.
- Die Anzeige unter Coins heißt jetzt **GEMS** und zeigt den echten Serverwert aus `RequestState`, `InventoryChanged` oder Quest-Snapshots. Sie ist kein deaktivierter Platzhalter mehr.

## Verifikation

- **239 Standalone-Tests** einschließlich Quest-Katalog, UTC-Grenzen, Migration, Fortschritte, Resets, Belohnungen, ungültige Eingaben, Doppelclaims und lebenslangem `totalQuestClaims`.
- Luau-LSP, Selene, StyLua, Remote-Wiring, Require-Auflösung und Rojo-Build sind grün; der neue GDD-Completion-Validator prüft die v6-Verträge und den Built-Place.
- Aktuelle Gesamtwerte und externe Release-Blocker stehen in [`gdd_completion_v1.md`](gdd_completion_v1.md).

## Offene Abnahme

1. Visuelle Prüfung der schmaleren Navigation, Quest-Tabs, Fortschrittsbalken, Claim-Zustände und Gems-Anzeige auf Desktop, Mobile und Gamepad.
2. Echter DataStore-Test für die Migrationskette bis v5 → v6, Rejoin, UTC-Tages-/Wochenwechsel, erhaltene Normal-Claims und lebenslangen Claim-Zähler.
3. Doppelklick-/Remote-Spam-Test sowie gleichzeitige Claims und Belohnungsereignisse.
4. Echte 1/2/4/8-Spieler-Läufe für Co-op-Hatches, Layer-Fortschritt, Fusion, Rebirth, Performance und Speicherverbrauch.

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
- `GameConfig.Version` ist jetzt **3**. `DataManager` ergänzt `quests` additiv und migriert auch den In-Memory-Fallback über `migrateData(nil)`.
- Beim ersten Anlegen der Normal-Gruppe werden vorhandene `totalHatches`, die Anzahl `petIndex.discovered` und `rebirths` als Startfortschritt übernommen.
- Historische Layer- und Fusionszahlen sind nicht rekonstruierbar und starten bei `0`; ab der Einführung zählt jeder autoritative Vorgang.
- Daily und Weekly starten ohne rückwirkende Periode bei `0`.
- Ein Rebirth löscht `quests` nicht. Normale Fortschritte und Claims sowie noch nicht abgelaufene Daily-/Weekly-Perioden bleiben erhalten.

## Remotes und Claims

- `RequestQuests {}` liefert Gruppen, Questtexte, Roh- und Anzeigefortschritt, Ziel, Claim-Status, Belohnungstext, Perioden, Reset-Zeitstempel und aktuelle Währungsstände.
- `ClaimQuestReward { questId = string }` prüft Payload, Quest-ID, aktuelle Periode, Ziel und bisherigen Claim erneut **innerhalb von `DataManager.updatePlayer`**. Eine pro Spieler gesetzte In-Flight-Sperre verhindert parallele Claims.
- Erst nach erfolgreicher Prüfung werden `claimed[questId] = true` und die Coins-/Shards-/Gems-Gutschrift in derselben Mutation geschrieben. `AlreadyClaimed`, `Incomplete`, `UnknownQuest` und `InvalidRewards` zahlen nichts aus.
- Erfolg sendet `QuestChanged` mit frischem Snapshot, aktualisiert Währungen über den vorhandenen State-/Inventory-Pfad und protokolliert eine Notice. `DataManager.savePlayer` wird anschließend gestartet.

## UI

- Die linken Buttons heißen **BAG**, **INDEX**, **QUESTS** und **SHOP**. Interne Bezeichner wie `Navigation_Backpack` und `RequestPetIndex` bleiben aus Kompatibilitätsgründen unverändert.
- Die Navigation ist auf maximal **140 Pixeln** begrenzt und hält **16 Pixel** Außenabstand. Buttons verwenden 48 Pixel Höhe, 2 Pixel Inset, 8 Pixel Abstand, 34 Pixel Icons und zentrierten, bei Bedarf skalierten Text von 9–13 Pixel.
- `QuestClient` besitzt aktive Daily-/Weekly-/Normal-Tabs, Questbeschreibungen, Fortschrittsbalken, Belohnungstexte und Claim-Buttons. Abgeholt, in Arbeit, ladebereit und Claim-in-Flight haben eigene Zustände.
- Das Fenster verwendet weiterhin `MenuInputClient`, DisplayOrder 58 sowie **Esc / B / X** zum Schließen. Offene Snapshots werden durch Hatch-, Layer-, Inventory-, State- und PetIndex-Events aktualisiert.
- Die Anzeige unter Coins heißt jetzt **GEMS** und zeigt den echten Serverwert aus `RequestState`, `InventoryChanged` oder Quest-Snapshots. Sie ist kein deaktivierter Platzhalter mehr.

## Verifikation

- **188 Standalone-Tests**, davon 10 `QuestMath`-Tests für Katalog, UTC-Grenzen, Migration, Fortschritte, Resets, Belohnungen, ungültige Eingaben und Doppelclaims.
- **101 Luau-Dateien** kompilieren fehlerfrei; gezielter Analyzer Exit `0` für die gemeinsamen Layout-, UI- und Quest-Module/Specs.
- **362 Requires**: 196 script-relativ, 166 Shared, 14 Client-Init, **0 fehlend**.
- Statische Quest-Prüfung: neun Quests, Schema v3, fünf Fortschritts-Hooks, drei Remotes, eine Navigation von maximal 140 Pixeln und echte Gems-Anzeige.
- Rojo 7.8.1: Build erfolgreich mit **2.320.211 Bytes**. QuestClient, QuestService, QuestConfig und QuestMath sind im Built-Place enthalten; alte Quest-Platzhaltertexte fehlen.
- Bestehende Ring-, Nature-, Static-World- und UI-Validierung bleibt bestanden.

## Offene Abnahme

1. Visuelle Prüfung der schmaleren Navigation, Quest-Tabs, Fortschrittsbalken, Claim-Zustände und Gems-Anzeige auf Desktop, Mobile und Gamepad.
2. Echter DataStore-Test für v2 → v3, Rejoin, UTC-Tages-/Wochenwechsel und erhaltene Normal-Claims.
3. Doppelklick-/Remote-Spam-Test sowie gleichzeitige Claims und Belohnungsereignisse.
4. Echte 1/2/4/8-Spieler-Läufe für Co-op-Hatches, Layer-Fortschritt, Fusion, Rebirth, Performance und Speicherverbrauch.

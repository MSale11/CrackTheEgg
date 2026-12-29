# Quests

Owner-Auswahl: **Daily/Weekly/Normal** mit je drei echten Quests, vorhandenen Coins/Shards/Gems als Belohnungen, serverseitigem Daily/Weekly-Reset und persistenten Normal-Quests. Zusätzlich sollen die sichtbaren Buttons **BAG** und **INDEX** heißen, **QUESTS · BALD** entfallen und die Navigation schmaler werden.

## Implementiert

- [x] `QuestConfig.lua` mit neun eindeutigen Quests und zentralen Zielen/Belohnungen.
- [x] `QuestMath.lua` mit UTC-Tagesgrenze, Montag-Wochengrenze, Normal-Migration, Fortschritten, Snapshots und atomaren Claims.
- [x] DataStore **v3** mit additiver `quests`-Migration; Normal übernimmt vorhandene Hatches, Discoveries und Rebirths, nicht rekonstruierbare Layer/Fusionen starten bei null.
- [x] Autoritative Hooks für Hatch, Discovery, Layer, Fusion und Rebirth in denselben `DataManager.updatePlayer`-Mutationen wie die Spielaktion.
- [x] `QuestService.lua` mit `RequestQuests`, `ClaimQuestReward`, `QuestChanged`, In-Flight-Schutz, Währungs-Refresh, Notice und Save.
- [x] `QuestClient.lua` mit aktiven Tabs, Beschreibungen, Fortschrittsbalken, Belohnungstexten und Claim-Zuständen über `MenuInputClient`.
- [x] Sichtbare Navigation **BAG / INDEX / QUESTS / SHOP**, Breite von 196 auf **156 Pixel** reduziert; Inventar- und Index-Titel angepasst.
- [x] Echte **GEMS**-Anzeige unter Coins aus State, Inventory und Quest-Snapshots statt `QUEST-WÄHRUNG · BALD` und `—`.
- [x] Rebirth erhält Questdaten; ein Test sichert normale Fortschritte und Claims.
- [x] **187 Tests**, **101 Luau-Dateien**, Analyzer Exit `0`, **361 Requires** ohne fehlende Referenz.
- [x] Statische Quest-Prüfung und bestehende Ring-/Nature-/UI-Validierung bestanden; Rojo-Build mit **2.317.753 Bytes**.

## Offene Abnahme

- [ ] Roblox Studio: schmale Navigation, Quest-Layout, Texte, Icons, Fortschrittsbalken und Claim-Zustände auf Desktop/Mobile/Gamepad prüfen.
- [ ] Echter DataStore-Test für v2 → v3, Rejoin, Daily-/Weekly-Reset und persistente Normal-Claims.
- [ ] Doppelklick, Remote-Spam und gleichzeitige Claims/Belohnungsereignisse testen.
- [ ] Echte 1/2/4/8-Spieler-Läufe für Co-op-Fortschritte, Performance und Speicherverbrauch.

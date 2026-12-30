# Pet-Index v1 — Owner-Regeln, Historie und Beispiel-Balancing
# Pet-Index, Belohnungen & Rebirth-Historie

Dieses Dokument ergänzt `docs/GDD.md` um die für CH-024 vorgegebenen Regeln und den aktuellen DataStore-v7-Stand. Die Meilensteine und Belohnungen sind ausdrücklich **Beispielwerte für den Slice** und liegen zentral in `src/shared/PetIndexConfig.lua`.

## Erfassung, Outbox und Duplikate

- Ein Pet wird erst beim erfolgreichen Hatch nach der Zerstörung des Boss-Eies in den Index aufgenommen. Equip, Ansehen und Fusionieren erfassen nichts. Seit v7 erhalten nur Teilnehmer mit mehr als 0 Schaden einen Reward; der persönliche Reward-Tier folgt der dokumentierten Schadensstaffel.
- Online-, Offline- und Rejoin-Rewards verwenden denselben `grantReward`-Pfad und dieselbe `pendingRewards`-Outbox. Ein Pending-Eintrag wird erst nach erfolgreicher Verarbeitung entfernt.
- `petIndex.processedRewards` dedupliziert die Reward-UID. Nach einem Abbruch werden Index, `totalHatches` und Questfortschritt nicht erneut gezählt; `TeamService.addPet` dedupliziert zusätzlich die Pet-UID.
- Offline verarbeitete Rewards setzen `skipReveal = true` und lösen keine nachträgliche Celebration aus. `acquiredAt` bleibt der ursprüngliche Hatch-Zeitpunkt.
- Fusionen erzeugen keinen Index-Eintrag. Duplikate bleiben mit eigener UID bis zum Rebirth im Inventar und können fusioniert werden.
- Jede Pet-Art besitzt einen persistenten Hatch-Zähler. Ein Duplikat erhöht diesen Zähler und `roundHatches`, aber nicht die Anzahl verschiedener Pets für den aktuellen Rebirth-Fortschritt.

## Sammlung, aktueller Fortschritt und Historie

1. **Persistente Sammlung:** Alle jemals entdeckten Pet-IDs mit `firstAcquiredAt` und `hatchCount`; bleibt bei Rebirth erhalten.
2. **Aktueller Rebirth-Fortschritt:** Verschiedene aktive Animal-IDs seit dem letzten Rebirth plus die bereits beanspruchten Meilensteine; wird nach der Archivierung geleert.
3. **Archivierte Runden:** `petIndex.history` speichert vor jedem neuen Reset die dann aktuelle Gesamtsammlung, Rundenfunde, Claims, `roundHatches` und `completedAt`. Maximal zehn Runden werden gemäß `PetIndexConfig.MaxHistory` gespeichert.

Die elf Legacy-Pets bleiben in der persistenten Sammlung und im Index-Menü sichtbar, zählen aber nicht für den aktiven Fortschritt über 42 Animals. Archive sind idempotent und unveränderlich gegenüber späteren Hatches. Runden vor v6 ohne rekonstruierbare Daten werden im Client als **nicht aufgezeichnet** angezeigt; es werden keine Funde erfunden.

## Beispiel-Meilensteine und Belohnungen

| Meilenstein | Verschiedene aktive Animals | Beispiel-Belohnung |
| --- | ---: | --- |
| First Discovery | 1 | 100 Coins |
| Small Swarm | 3 | 90 Coins |
| Growing Collection | 5 | 250 Coins + 100 Shards |
| Rare Round | 8 | 180 Coins + 2 Gems |
| Complete Tier Collection | 42 | 860 Coins + 250 Shards + 5 Gems |

Die ehemaligen Water-/Ice-/Fire-Ei-Belohnungen wurden mit ihren früheren pauschalen Layer-Werten in 90/180/360 Coins umgewandelt. Die Belohnungen werden im vierten Tab **REBIRTH** unter **QUESTS** abgeholt; die bestehende Näheprüfung zum Index-Buch und die atomare Serverprüfung bleiben bestehen. Bereits abgelohte Meilensteine werden nicht nachträglich vergütet. `ClaimPetIndexReward` prüft Payload, Stationsnähe und In-Flight-Sperre. Fortschritt und Claim werden erneut innerhalb von `DataManager.updatePlayer` validiert; Claim-Markierung und sämtliche Belohnungen werden in derselben Mutation geschrieben. Historische Meilensteine sind nur lesend und besitzen `canClaim = false`.

## Persistenz ab DataStore v7

```lua
petIndex = {
    discovered = {
        [petId] = { firstAcquiredAt = number, hatchCount = number },
    },
    progress = { [petId] = true },
    claimed = { [milestoneId] = true },
    roundHatches = number,
    processedRewards = { [rewardUid] = true },
    history = {
        [rebirthNumber] = {
            rebirth = number,
            completedAt = number,
            roundHatches = number,
            discovered = { [petId] = { firstAcquiredAt = number, hatchCount = number } },
            progress = { [petId] = true },
            claimed = { [milestoneId] = true },
        },
    },
}
```

`DataManager` migriert fehlende Felder additiv auf v7 und löscht dabei die alten Ei-Bestände ausdrücklich. `PetIndexMath.ensureData` normalisiert unbekannte Pet-IDs, Meilensteine, verwaiste Fortschrittseinträge, Reward-Marker und Archive. `RebirthService` archiviert vor `RebirthMath.applyRebirth`; ein Archive-Fehler liefert `ArchiveFailed` ohne Reset.

## IndexWall und Client

- Das aus Kompatibilität weiterhin `IndexWall` genannte native Modell bei `GameConfig.PetIndexStation.Position = { X = -50, Y = 0, Z = 136 }` ist ein aufgeschlagenes Buch mit Hologramm; der Sektor zum Ei bleibt frei.
- `PetIndexPrompt` an `IndexWallConsole` unterstützt **E**, **Gamepad X** und Touch mit 8 Studs Reichweite.
- Es gibt keine `IndexPetSocket`-, `IndexPetAnchor`- oder `IndexWallProgress`-Instanzen mehr. Das Buch öffnet ausschließlich das vorhandene Menü; Sammlung und Archive werden nicht als physische Pet-Wand gerendert.
- `PetIndexUI` verwendet **DisplayOrder 57** und den zentralen `MenuInputClient`. Die verbindliche Reihenfolge ist **PETS → R1–R10**: **PETS** rendert ausschließlich die aktuelle Sammlung. Ab Tab 2 rendern **R1–R10** archivierte Runden lesend oder ausdrücklich fehlende alte Aufzeichnungen als **NOT RECORDED**.
- Die aktuellen und nach jedem Rebirth erneut abholbaren Meilensteine liegen im vierten Tab **REBIRTH** des `ColossusHatchQuests`-Fensters. `QuestClient` verwendet dort denselben Snapshot und denselben Claim-Remote wie zuvor; die IndexWall-Näheprüfung bleibt serverseitig unverändert.
- `RequestPetIndex` und `PetIndexChanged` verwenden dasselbe typisierte Snapshot-Schema einschließlich `roundHatches` und `history`; es gibt keinen separaten Historie-Remote.
- **E**, **Esc**, Gamepad **B** und X schließen das Fenster und stellen den vorherigen Maus-/Kamera-Zustand wieder her.

## Verifikation und offener Playtest

`tests/PetIndexMath.spec.lua` enthält **14 Tests** für Katalog, Erst-/Duplikat-Hatches, Reward-UID-Idempotenz, Snapshots, Belohnungen, Claims, Migration, unveränderliche Archive und Rebirth-Reset. `tests/HatchRewardMath.spec.lua` enthält fünf Outbox-Tests; `tests/RebirthMath.spec.lua` sichert zusätzlich den Archive-Fehlerpfad.

Offen bleiben der echte Roblox-Studio-Test für Hatch-Erfassung, Duplikate, Fusion, Buch und Prompt, Menüanzeige, Claims, Maus/Kamera/WASD, Gamepad/Touch, Rebirth-Wiederholung und Rejoin-Persistenz sowie echte DataStore-/Co-op-Tests, Remote-Spam und Balancing-Feedback zu den Beispielwerten.

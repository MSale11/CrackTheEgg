# Pet-Index v1 — Owner-Regeln, aktuelle Sammlung und Beispiel-Balancing

Dieses Dokument ergänzt `docs/GDD.md` um die für CH-024 vorgegebenen Regeln und den aktuellen DataStore-v9-Stand. Die Meilensteine und Belohnungen sind ausdrücklich **Beispielwerte für den Slice** und liegen zentral in `src/shared/PetIndexConfig.lua`.

## Erfassung, Outbox und Duplikate

- Ein Pet wird erst beim erfolgreichen Hatch nach der Zerstörung des Boss-Eies in den Index aufgenommen. Equip, Ansehen und Fusionieren erfassen nichts. Seit v7 erhalten nur Teilnehmer mit mehr als 0 Schaden einen Reward; der persönliche Reward-Tier folgt der dokumentierten Schadensstaffel.
- Online-, Offline- und Rejoin-Rewards verwenden denselben `grantReward`-Pfad und dieselbe `pendingRewards`-Outbox. Ein Pending-Eintrag wird erst nach erfolgreicher Verarbeitung entfernt.
- `petIndex.processedRewards` dedupliziert die Reward-UID auch nach Acknowledge und simuliertem Recycling. `DataManager.updatePlayerAtomic` rollt bei einem Fehler die gesamte kritische Index-/XP-/Quest-Mutation zurück; Pet-Grant und Acknowledge besitzen eigene atomare Grenzen. Ein Pending-Retry heilt fehlende Effekte, ohne Pets, Index, `totalHatches`, Quests oder XP doppelt zu erzeugen. `TeamService.validatePetGrant` weist UID-Kollisionen bereits vor der Index-Mutation zurück.
- **Owner-Policy „Reparatur + Fail-closed“:** Fehlende Legacy-UIDs werden deterministisch und kollisionsgeprüft repariert. Unklare oder mehrdeutige Bestände werden vollständig in stored-only `quarantinedPets`/`quarantinedRewards` verschoben, nicht gelöscht. Ab `MaxProcessedRewards = 4096` bleiben neue Rewards mit `RewardRetentionLimit` pending; alte Marker werden nie evikt und verarbeitete Retry-UIDs dürfen weiterhin heilen. Ein bereits größerer Bestand wird nicht abgeschnitten. Pending-Wachstum im blockierten Notfallzustand erfordert eine spätere Owner-Migration.
- Jeder neue berechtigte Reward gibt weiterhin 10 XP in derselben atomaren Mutation. Offline-Rewards und Rejoin-Rewards durchlaufen vor dem Grant dieselbe Legacy-Migration und dieselbe serielle `SessionActionMath`-Queue wie Online-Rewards.
- Offline verarbeitete Rewards setzen `skipReveal = true` und lösen keine nachträgliche Celebration aus. `acquiredAt` bleibt der ursprüngliche Hatch-Zeitpunkt.
- Fusionen erzeugen keinen Index-Eintrag. Duplikate bleiben mit eigener UID bis zum Rebirth im Inventar und können fusioniert werden.
- Jede Pet-Art besitzt einen persistenten Hatch-Zähler. Ein Duplikat erhöht diesen Zähler und `roundHatches`, aber nicht die Anzahl verschiedener Pets für den aktuellen Rebirth-Fortschritt.

## Sammlung, aktueller Fortschritt und Legacy-Rohdaten

1. **Persistente Sammlung:** Alle jemals entdeckten Pet-IDs mit `firstAcquiredAt` und `hatchCount`; bleibt bei Rebirth erhalten.
2. **Aktueller Rebirth-Fortschritt:** Verschiedene aktive Animal-IDs seit dem letzten Rebirth plus die bereits beanspruchten Meilensteine; `progress`, `claimed` und `roundHatches` werden bei Rebirth geleert.
3. **Dormante Legacy-Rohdaten:** Eine bereits vorhandene `petIndex.history`-Tabelle bleibt wertgleich einschließlich unbekannter Felder im Save erhalten. Sie wird nicht normalisiert, repliziert, angezeigt oder neu beschrieben. Es entstehen keine neuen Archive.

Die elf Legacy-Pets bleiben in der persistenten Sammlung und im Index-Menü sichtbar, zählen aber nicht für den aktiven Fortschritt über 42 Animals. Die frühere R1–R10-Archivfunktion ist vollständig entfernt. Alte Runden werden weder als **NOT RECORDED** noch in einer anderen History-Ansicht dargestellt; es werden keine historischen Daten erfunden oder gelöscht. DataStore **v9** erhält diese Rohdaten weiterhin wertgleich; die v8-Migration ergänzte XP additiv, v9 repariert oder quarantänisiert Legacy-Reward-UIDs und löscht keine Index-Daten.

## Beispiel-Meilensteine und Belohnungen

| Meilenstein | Verschiedene aktive Animals | Beispiel-Belohnung |
| --- | ---: | --- |
| First Discovery | 1 | 100 Coins |
| Small Swarm | 3 | 90 Coins |
| Growing Collection | 5 | 250 Coins + 100 Shards |
| Rare Round | 8 | 180 Coins + 2 Gems |
| Complete Tier Collection | 42 | 860 Coins + 250 Shards + 5 Gems |

Die ehemaligen Water-/Ice-/Fire-Ei-Belohnungen wurden mit ihren früheren pauschalen Layer-Werten in 90/180/360 Coins umgewandelt. Die Belohnungen werden im vierten Tab **REBIRTH** unter **QUESTS** abgeholt; die bestehende Näheprüfung zum Index-Buch und die atomare Serverprüfung bleiben bestehen. Bereits abgelohte Meilensteine werden nicht nachträglich vergütet. `ClaimPetIndexReward` prüft Payload, Stationsnähe und In-Flight-Sperre. Fortschritt und Claim werden erneut innerhalb von `DataManager.updatePlayer` validiert; Claim-Markierung und sämtliche Belohnungen werden in derselben Mutation geschrieben.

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
    processedRewardCount = number,
    quarantinedRewards = {},
    quarantinedPets = {},
    history = {
        [legacyKey] = {
            legacyField = "wertgleich erhalten",
        },
    },
}
```

`history` ist nur ein optionaler, dormanter Legacy-Bestand und kein aktives Schema-Feature. `defaultData()` erzeugt dieses Feld nicht neu. `DataManager` migrierte fehlende Felder additiv auf v7 und löschte dabei ausschließlich die ausdrücklich entfernten alten Ei- und Product-Felder; v8 ergänzte davon getrennt `xp`, v9 ergänzt Reward-Reparatur, Quarantäne und den abgeleiteten `processedRewardCount`. Die generischen Funktionen `deepCopy` und `fillMissing` sowie der Save-Pfad lassen vorhandene Legacy-Rohdaten erhalten. `PetIndexMath.ensureData` normalisiert bekannte Pet-IDs, Meilensteine, verwaiste Fortschrittseinträge und Reward-Marker, übernimmt `history` sowie beide Quarantänen aber unverändert. `RebirthMath.applyRebirth` besitzt keinen Archiv-Callback mehr und verändert diese Rohdaten nicht.

`PetIndexMath.getSnapshot` lässt `history`, `quarantinedRewards`, `quarantinedPets` und den abgeleiteten `processedRewardCount` vollständig aus. Auch `RequestPetIndex`, `PetIndexChanged` und das typisierte `RemoteSchemas`-Snapshot enthalten diese stored-only Felder nicht; das Schema lehnt mitgesendete unbekannte Felder ab. Damit bleiben Legacy-Rohdaten und Quarantäne ausschließlich serverseitig im Save, ohne Replikation oder Client-Darstellung.

## IndexWall und Client

- Das aus Kompatibilität weiterhin `IndexWall` genannte native Modell bei `GameConfig.PetIndexStation.Position = { X = -50, Y = 0, Z = 136 }` ist ein aufgeschlagenes Buch mit Hologramm; der Sektor zum Ei bleibt frei.
- `PetIndexPrompt` an `IndexWallConsole` unterstützt **E**, **Gamepad X** und Touch mit 8 Studs Reichweite.
- Es gibt keine `IndexPetSocket`-, `IndexPetAnchor`- oder `IndexWallProgress`-Instanzen mehr. Das Buch öffnet ausschließlich das vorhandene Menü; die Sammlung wird nicht als physische Pet-Wand gerendert.
- `PetIndexUI` verwendet **DisplayOrder 57** und den zentralen `MenuInputClient`. Es zeigt ausschließlich die aktuelle persistente Sammlung und den aktuellen Rebirth-Fortschritt. History-Tabs, History-Renderer und die ehemalige **PETS → R1–R10**-Leiste sind entfernt; die Liste nutzt den freigewordenen Bereich direkt.
- Die aktuellen und nach jedem Rebirth erneut abholbaren Meilensteine liegen im vierten Tab **REBIRTH** des `ColossusHatchQuests`-Fensters. `QuestClient` verwendet dort denselben Snapshot und denselben Claim-Remote wie zuvor; die IndexWall-Näheprüfung bleibt serverseitig unverändert.
- `RequestPetIndex` und `PetIndexChanged` verwenden dasselbe typisierte Snapshot-Schema einschließlich `roundHatches`, aber ohne `history`. Es gibt keinen Historie-Remote und keine Archivfunktion.
- **E**, **Esc**, Gamepad **B** und X schließen das Fenster und stellen den vorherigen Maus-/Kamera-Zustand wieder her.

## Verifikation und offener Playtest

`tests/PetIndexMath.spec.lua` enthält **17 Tests** für Katalog, Erst-/Duplikat-Hatches, Reward-UID-Idempotenz, Snapshots, Belohnungen, Claims, Migration, entfernte Archiv-APIs, unveränderte Legacy-Rohdaten und Rebirth-Reset. `tests/RebirthMath.spec.lua` enthält acht Tests einschließlich Rebirth ohne Archiv-Callback und mit erhaltener Legacy-History. `tests/RemoteSchemas.spec.lua` prüft zusätzlich, dass `history` im PetIndex-Snapshot fehlt und als unbekanntes Feld abgelehnt wird. `tests/HatchRewardMath.spec.lua` enthält neun Outbox-/Migrationstests mit nach dem Acknowledge erhaltenen UID-Markern, deterministischer Legacy-Reparatur und Quarantäne. `tests/StabilityAudit.spec.lua` enthält neun zusätzliche Tests für doppelte UIDs nach Acknowledge, Abbruch vor Acknowledge, v7→v8, Rebirth-Guards und genau eine Layer-Belohnung pro Guard-Stufe.

Die erste Reproduktion und der UID-Fix sind in [`audits/technical_stability_audit_2026-12-31.md`](audits/technical_stability_audit_2026-12-31.md) dokumentiert. Atomarität, Legacy-Vollpfad, Retention, Save-/Release-FIFO und Tracer-Nacharbeit stehen im [`audits/stability_followup_2026-12-31.md`](audits/stability_followup_2026-12-31.md). `tests/SessionActionMath.spec.lua` ergänzt sechs Queue-State-Tests; `tests/PlayerDataMath.spec.lua` zwei Rollback-Tests.

Offen bleiben der echte Roblox-Studio-Test für Hatch-Erfassung, Duplikate, Fusion, Buch und Prompt, Menüanzeige ohne History-Tabs, Claims, Maus/Kamera/WASD, Gamepad/Touch, Rebirth-Wiederholung und Rejoin-Persistenz sowie echte DataStore-/Co-op-Tests, Remote-Spam und Balancing-Feedback zu den Beispielwerten. In einem echten DataStore-Test ist zusätzlich zu bestätigen, dass vorhandene Legacy-Rohdaten nach v9-Migration, Rebirth, Save und Rejoin wertgleich erhalten bleiben, nicht repliziert werden und keine neue Runde hinzufügen; Hatch-XP darf dabei nur einmalig vergeben werden. Ebenso extern zu prüfen sind echte Legacy-Bestandsdaten, Kollisions-Quarantäne, die 4096-Marker-Grenze, Save-/Lock-Reihenfolge und Leave/Reward/Release-Races.

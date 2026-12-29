# Pet-Index v1 — Owner-Regeln und Beispiel-Balancing

Dieses Dokument ergänzt `docs/GDD.md` um die für CH-024 vom Owner vorgegebenen Regeln. Die Meilensteine und Belohnungen sind ausdrücklich **Beispielwerte für den Slice**, keine nachträglich in das Master-GDD hineingelesenen Festlegungen. Sie liegen zentral in `src/shared/PetIndexConfig.lua` und können dort ausgetauscht werden.

## Erfassung und Duplikate

- Ein Pet wird erst beim erfolgreichen Hatch nach der Zerstörung des Boss-Eies in den Index aufgenommen. Dafür ist ein berechtigter Hatch-Reward erforderlich; das bloße Equip, Ansehen oder Fusionieren erfasst nichts.
- Online und offline nachgereichte Hatch-Rewards verwenden denselben `grantReward`-Pfad. Offline wird der Index beim Join genau einmal aktualisiert; `acquiredAt` bleibt der ursprüngliche Hatch-Zeitpunkt.
- Fusionen erzeugen keinen Index-Eintrag und verbrauchen weiterhin ihre validierten Eingangspets.
- Duplikate bleiben mit eigener UID im Inventar und können für Fusionen verwendet werden. Der Index verändert `data.pets` nicht.
- Jede Pet-Art besitzt einen persistenten Hatch-Zähler. Ein Duplikat erhöht diesen Zähler, aber nicht die Anzahl verschiedener Pets für den aktuellen Rebirth-Fortschritt.
- Der bereits freigegebene Rebirth löscht weiterhin alle aktiven Pets. „Duplikate bleiben im Inventar“ gilt daher bis zu diesem Reset.

## Sammlung und Rebirth-Fortschritt

Es gibt zwei bewusst getrennte Werte:

1. **Persistente Sammlung:** Alle jemals entdeckten Pet-IDs mit `firstAcquiredAt` und `hatchCount`. Sie bleibt bei Rebirth erhalten.
2. **Rebirth-Fortschritt:** Die verschiedenen aktiven Animal-IDs, die seit dem letzten Rebirth durch Hatches entdeckt wurden, plus die in dieser Runde bereits beanspruchten Meilensteine. Beides wird bei Rebirth geleert. Die elf Legacy-Pets bleiben in der persistenten Sammlung und an der IndexWall sichtbar, zählen aber nicht für diesen aktiven Fortschritt.

Dadurch können Meilensteine und ihre Belohnungen nach einem Rebirth erneut erspielt werden. Eine bereits bekannte aktive Art zählt nach dem Reset wieder für den Fortschritt, ihr persistenter Hatch-Zähler läuft jedoch weiter. Die prozentuale Gesamtsammlung über 53 Einträge bleibt sichtbar, während der separate Rebirth-Prozentsatz über 42 aktive Animals bei 0 % startet. Ein Legacy-Hatch aus einem alten pending Reward darf weiterhin die Sammlung ergänzen, erzeugt aber keinen neuen Active-Pool-Fortschritt.

## Beispiel-Meilensteine und Belohnungen

Gezählt werden verschiedene aktive Animal-IDs im aktuellen Rebirth-Fortschritt, nicht die Inventarmenge, Legacy-Pets und nicht Duplikate.

| Meilenstein | Verschiedene aktive Animals | Beispiel-Belohnung |
| --- | ---: | --- |
| Erster Fund | 1 | 100 Coins |
| Kleiner Schwarm | 3 | 1 WaterEgg (Rare) |
| Wachsende Sammlung | 5 | 250 Coins + 100 Shards |
| Seltene Runde | 8 | 1 IceEgg (Glace) + 2 Gems |
| Vollständige Tier-Sammlung | 42 | 500 Coins + 250 Shards + 5 Gems + 1 FireEgg (Epique) |

Die Belohnungen werden manuell an der IndexWall abgeholt. `ClaimPetIndexReward` prüft Payload, Stationsnähe und eine In-Flight-Sperre. Fortschritt, unbekannt/gesperrter Meilenstein und bereits erfolgter Claim werden **erneut innerhalb von `DataManager.updatePlayer`** validiert; Claim-Markierung und sämtliche Coins, Shards, Gems und Eier werden in derselben Mutation geschrieben. Ein doppelter Request zahlt daher nichts zweimal aus. Erfolg löst zusätzlich `StateChanged`, `InventoryChanged` und `PetIndexChanged` aus, damit HUD, Inventar und Index dieselben aktuellen Werte anzeigen.

Ablehnungsgründe sind `InvalidPayload`, `InvalidData`, `InvalidReward`, `Unavailable`, `UnknownMilestone`, `AlreadyClaimed`, `MilestoneLocked`, `TooFar` und `ClaimInFlight`.

## Persistenz

`petIndex` wurde als abwärtskompatible optionale Erweiterung in Schema v2 eingeführt und ist jetzt Bestandteil von **v3**; ältere v1-/v2-Daten werden beim Laden migriert:

```lua
petIndex = {
    discovered = {
        [petId] = {
            firstAcquiredAt = number,
            hatchCount = number,
        },
    },
    progress = { [petId] = true },
    claimed = { [milestoneId] = true },
}
```

`DataManager` ergänzt fehlende Felder beim Laden und normalisiert unbekannte Pet-IDs, Meilensteine und verwaiste Fortschrittseinträge. Hatch-, Claim- und Rebirth-Änderungen verwenden den vorhandenen Save-Prozess.

## IndexWall und Client

- Native `IndexWall` bei `GameConfig.PetIndexStation.Position = { X = -63.64, Y = 0, Z = -43.64 }` am linken vorderen Ende des 3/4-Service-Kreises; der Sektor zum Ei bleibt frei.
- `PetIndexPrompt` an `IndexWallConsole` unterstützt **E**, **Gamepad X** und Touch über `ClickablePrompt`, mit 8 Studs Reichweite.
- 53 native `IndexPetSocket_01` bis `IndexPetSocket_53` besitzen ein `PetId`-Attribut und zugehörige `IndexPetAnchor_01` bis `IndexPetAnchor_53`. Der erweiterte Katalog wird in höchstens drei zentrierten Reihen mit je maximal 18 kompakten Sockeln auf dem vorhandenen Panel dargestellt.
- Jeder Client aktualisiert aus seinem eigenen Server-Snapshot lokal die Sockelfarben und `IndexWallProgress`. Dadurch sieht jeder Spieler seinen eigenen Sammlungsstand an derselben physischen Wand.
- `PetIndexUI` verwendet **DisplayOrder 57**, ein aktives Panel und den zentralen `MenuInputClient`. Es zeigt „???“ für unentdeckte Arten, Details für entdeckte Arten, beide Fortschrittswerte und alle Claim-Buttons.
- **E**, **Esc**, Gamepad **B** und der X-Button schließen das Fenster und stellen den vorherigen Maus-/Kamera-Zustand wieder her.

## Verifikation und offener Playtest

`tests/PetIndexMath.spec.lua` enthält elf Tests für Konfiguration, Erst- und Duplikat-Hatches, Snapshot-Zustände, alle Belohnungsarten, doppelte/gesperrte/unbekannte Claims, unbekannte Pets, Migration und den echten Rebirth-Reset. Die bestehenden Rebirth-Tests prüfen die neuen Reset-Felder ebenfalls.

Offen bleiben der echte Roblox-Studio-Test für Hatch-Erfassung, Duplikate und Fusion, Wandanzeige, Claims, Maus/Kamera/WASD, Gamepad/Touch, Rebirth-Wiederholung und Persistenz nach Rejoin sowie ein echter DataStore-/Co-op-Test und ein Balancing-Feedback zu den Beispielwerten.

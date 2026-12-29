# Rebirth v1 — owner-freigegebener Slice-Stand

Dieses Dokument ergänzt `docs/GDD.md` um das für CH-023 ausdrücklich freigegebene Regelpaket. Es beschreibt die implementierten Slice-Regeln und ist nicht als nachträgliches Zitat aus dem Master-GDD zu lesen. Das DataStore-Schema ist aktuell **v5**; der Bonus wird aus dem vorhandenen Feld `rebirths` abgeleitet und ältere Daten werden additiv migriert.

## Voraussetzung und Kosten

Für den nächsten Rebirth bei aktuell `r` abgeschlossenen Rebirths gilt:

- `requiredHatches = 10 × (r + 1)`
- `coinCost = 500 × (r + 1)`
- Maximal **10 Rebirths**.
- `totalHatches` ist lebenslang und wird nicht zurückgesetzt. Die Anforderung bezieht sich daher auf diesen lebenslangen Gesamtwert, nicht auf Hatches seit dem letzten Rebirth.

| Aktueller Stand | Nächster Rebirth | Lebenslange Hatches | Coin-Kosten |
| --- | ---: | ---: | ---: |
| 0 | 1 | 10 | 500 |
| 1 | 2 | 20 | 1.000 |
| 2 | 3 | 30 | 1.500 |
| 9 | 10 | 100 | 5.000 |
| 10 | – | Maximum erreicht | – |

## Reset

Bei einem erfolgreichen Rebirth setzt der Server ausschließlich folgende Werte zurück:

- `coins = 0`.
- Alle Pets einschließlich Varianten und Traits sowie alle `traitItems` werden gelöscht.
- Alle Equipment-Zuordnungen in `slots.equipped` werden geleert.
- Kanone: `caliber = 1`, `fireRate = 1`, `shellBreaker = 1`, `autoFire = 0`.
- Eier: genau `3 Commun Eggs` (`BasicEgg`) aus `GameConfig.StartingEggs`; andere Ei-Bestände werden entfernt.
- `submittedEggId = GameConfig.StarterEggId`.
- `autoRefill = true`.
- Pet-Index: `petIndex.progress` und `petIndex.claimed` werden geleert, damit Meilensteine und Beispiel-Belohnungen erneut erspielt werden können.

## Bewusst erhalten

- Bereits freigeschaltete Pet-Sockel über `slots.unlocked`.
- Shards und Gems einschließlich aller sechs `rarityShards`-Bestände.
- `totalHatches` und `highestEggTier`.
- Pity und Consumables.
- `serverLuckUntil`, `starterPackClaimed` und `starterLuckUntil`.
- `monetization.passes` und `monetization.passStoreIds` sowie `tierShield` und `pityCharm`.
- `processedReceipts`.
- Die persistente Pet-Index-Sammlung `petIndex.discovered` einschließlich `firstAcquiredAt` und `hatchCount`.
- `quests` einschließlich normaler Fortschritte/Claims und noch gültiger Daily-/Weekly-Perioden; der erfolgreiche Rebirth wird anschließend als Questfortschritt gezählt.

Details zur wiederholbaren Index-Progression stehen in `docs/pet_index_v1.md`.

Offene `pendingRewards` verhindern den Rebirth, statt still gelöscht zu werden.

## Permanenter Bonus

Mit `b = min(rebirths, 10)` gilt nach dem Reset:

- Kanonen- und Pet-Schaden: `1 + 0.10 × b`, maximal **2.0× / +100 %**.
- Layer-Coins: `1 + 0.05 × b`, maximal **1.5× / +50 %**.

Der Bonus wird multiplikativ mit den vorhandenen Trait- und verifizierten Monetarisierungs-Effekten verrechnet. Greed, Rebirth und DoubleCoins werden bei Layer-Coins gemeinsam angewendet und erst nach allen Multiplikatoren einmal gerundet. DoubleDamage multipliziert normale Kanonen-/Pet-Schäden zusätzlich. Receipt-Schaden erhält weder Shatter, Rebirth- noch DoubleDamage-Boni; die normale Layer-Coin-Formel bleibt davon unberührt. Details stehen in `docs/monetization_v1.md`.

## Zyklus- und Request-Schutz

- Ein aktiver Boss-Zyklus und die synchrone Reward-Mutation sperren den Rebirth mit `CycleActive`.
- Die Celebration **nach abgeschlossener Reward-Verteilung** zählt als Zwischenphase. Da der nächste Zyklus nach `GameConfig.Boss.HatchCelebrationDuration = 3` Sekunden automatisch startet, ist dies das bedienbare Rebirth-Fenster.
- Das Fenster kann bereits während des Zyklus geöffnet werden. Der Status aktualisiert sich fortlaufend; der Bestätigungs-Button wird erst in der Zwischenphase aktiv.
- Offene `pendingRewards` werden mit `RewardsPending` abgelehnt.
- `RebirthService` prüft Payload und Stationsnähe, sperrt doppelte Requests pro UserId mit einer In-Flight-Sperre und wertet sämtliche Voraussetzungen **erneut innerhalb von `DataManager.updatePlayer`** aus, bevor `RebirthMath.applyRebirth` mutiert.
- Nach Erfolg werden Pool-Eintrag, eigene Pet-Visuals, Inventar und State aktualisiert und der vorhandene DataManager-Save-Prozess gestartet.

Ablehnungsgründe sind `InvalidData`, `InvalidPayload`, `Unavailable`, `MaxRebirth`, `CycleActive`, `RewardsPending`, `HatchesRequired`, `NotEnoughCoins`, `TooFar` und `RebirthInFlight`.

## Slot-Freischaltungen

- Slots **4–6** akzeptieren jetzt eine echte Alternative: ihr bisheriger Hatch-Meilenstein **10 / 35 / 75** **oder Rebirth 1**.
- Slots **7/8** bleiben bei Rebirth 2, Slots **9/10** bei Rebirth 4/6.
- Für den Gratisweg darf weiterhin nur `unlocked + 1` freigeschaltet werden. Der Marktplatz zeigt alle Sockel 2–10 und dieselbe serverseitig verwendete Bedingung.
- Ein verifizierter TeamSlots-Pass ergänzt 9/10 in `availableSlots`, ohne `slots.unlocked` oder die Rebirth-Anforderungen des Gratiswegs zu verändern.
- Alternative Layer-Break-, Gruppen- und Quest-Wege bleiben offen; der Pass-Weg ist in `docs/monetization_v1.md` dokumentiert.

## Station und Bestätigungsfenster

- Native `RebirthStation` bei `GameConfig.RebirthStation.Position = { X = -55.43, Y = 0, Z = 47.96 }`, symmetrisch zum Fusionslab auf dem 3/4-Service-Kreis.
- `RebirthPrompt` an `RebirthConsole` unterstützt **E**, **Gamepad X** und Touch über `ClickablePrompt`, mit 8 Studs Reichweite.
- `RebirthStationUI` verwendet **DisplayOrder 56**, ein aktives Panel und den zentralen `MenuInputClient`. Maus, Kamera und Turret-Suspendierung folgen damit dem bestätigten Modal-System.
- Das Fenster zeigt Anforderungen, aktuelle/nächste Boni sowie Reset- und Behalten-Listen. Ein erster Klick schärft die Bestätigung, erst ein zweiter sendet `Rebirth`.
- **E**, **Esc**, Gamepad **B** und der X-Button schließen das Fenster und stellen den vorherigen Eingabezustand wieder her.

## Verifikation und offener Playtest

`tests/RebirthMath.spec.lua` deckt Anforderungen, Cap, Multiplikatoren, Ablehnungsgründe, Reset-/Behalten-Umfang, doppelte Requests, aktive Zyklen und ungültige Daten ab. Ein zusätzlicher Slot-Test sichert beide Freischaltwege für Slots 4–6; der Reset-Test bestätigt außerdem erhaltene Questdaten. Statische Prüfungen kontrollieren Server-Verdrahtung, Bonus-Ausnahmen, Zyklus-Schutz, Station, UI und Layout.

Offen bleiben der echte Roblox-Studio-Test für Prompt, Zwei-Klick-Bestätigung, Maus/Kamera/WASD, Gamepad/Touch, den kurzen Zwischenzyklus, Sichtbarkeit der Reset-Folgen und Persistenz nach Rejoin sowie ein echter DataStore-/Co-op-Test.

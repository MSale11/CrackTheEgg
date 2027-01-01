# Rebirth v1 — owner-freigegebener Slice-Stand

Dieses Dokument ergänzt `docs/GDD.md` um das für CH-023 ausdrücklich freigegebene Regelpaket. Es beschreibt die implementierten Slice-Regeln und ist nicht als nachträgliches Zitat aus dem Master-GDD zu lesen. Das DataStore-Schema ist aktuell **v9**; der Bonus wird aus dem vorhandenen Feld `rebirths` abgeleitet und ältere Daten werden additiv migriert. XP wird seit v8 persistent gespeichert, das Level aus XP abgeleitet; v9 erhält XP, Marker, Legacy-Rohdaten und Quarantäne bei Rebirth.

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
- Kanone: `caliber = 1`, `fireRate = 1`, `shellBreaker = 1`, `autoFire = 0`, `autoFireSpeed = 0`.
- Ei-Felder bleiben entfernt; es werden keine Eier erzeugt oder in ein Inventar gelegt. Die nächste Boss-Runde startet weiterhin automatisch mit einem zufälligen Ei.
- Pet-Index: `petIndex.progress`, `petIndex.claimed` und `roundHatches` werden geleert, damit Meilensteine und Beispiel-Belohnungen erneut erspielt werden können. Es gibt keinen Archiv-Callback und keinen `ArchiveFailed`-Pfad mehr. Vorhandene `petIndex.history`-Legacy-Rohdaten bleiben unverändert erhalten, aber es werden keine neuen Archive erzeugt.

## Bewusst erhalten

- Bereits freigeschaltete Pet-Sockel über `slots.unlocked`.
- Shards und Gems einschließlich aller sechs `rarityShards`-Bestände.
- `totalHatches`, `totalLayerBreaks`, `totalQuestClaims` und `highestEggTier`.
- `xp` und das daraus abgeleitete Level einschließlich des Fortschritts zum nächsten Level.
- Pity.
- `monetization.passes`, `monetization.passStoreIds` und `monetization.teamSlotsPurchased`.
- `monetization.serverLuck` und `monetization.rarityLuck` einschließlich `expiresAt` und `stacks`.
- `processedReceipts`.
- Die persistente Pet-Index-Sammlung `petIndex.discovered` einschließlich `firstAcquiredAt` und `hatchCount` sowie vorhandene `petIndex.history`-Legacy-Rohdaten einschließlich unbekannter Felder; letztere bleiben stored-only und werden nicht repliziert oder neu beschrieben.
- `quests` einschließlich normaler Fortschritte/Claims und noch gültiger Daily-/Weekly-Perioden; der erfolgreiche Rebirth wird anschließend als Questfortschritt gezählt.

Details zur wiederholbaren Index-Progression stehen in `docs/pet_index_v1.md`.

Offene `pendingRewards` verhindern den Rebirth, statt still gelöscht zu werden.

## Permanenter Bonus

Mit `b = min(rebirths, 10)` gilt nach dem Reset:

- Kanonen- und Pet-Schaden: `1 + 0.10 × b`, maximal **2.0× / +100 %**.
- Layer-Coins: `1 + 0.05 × b`, maximal **1.5× / +50 %**.

Der Bonus wird multiplikativ mit den vorhandenen Trait- und verifizierten Monetarisierungs-Effekten verrechnet. Greed, Rebirth und höchstens ein +50-%-Coin-Effekt aus `CoinBoost` oder `CombatBundle` werden bei Layer-Coins gemeinsam angewendet und erst nach allen Multiplikatoren einmal gerundet. Für normalen Kanonen-/Pet-Schaden zählt höchstens ein +50-%-Effekt aus `DamageBoost` oder `CombatBundle`; Bundle und Einzel-Pass stapeln nicht. Details stehen in `docs/monetization_v1.md`.

## Zyklus- und Request-Schutz

- Ein aktiver Boss-Zyklus und die synchrone Reward-Mutation sperren den Rebirth mit `CycleActive`.
- Die Celebration **nach abgeschlossener Reward-Verteilung** zählt als Zwischenphase. Da der nächste Zyklus nach `GameConfig.Boss.HatchCelebrationDuration = 3` Sekunden automatisch startet, ist dies das bedienbare Rebirth-Fenster.
- Das Fenster kann bereits während des Zyklus geöffnet werden. Der Status aktualisiert sich fortlaufend; der Bestätigungs-Button wird erst in der Zwischenphase aktiv.
- Offene `pendingRewards` werden mit `RewardsPending` abgelehnt.
- `RebirthService` prüft Payload und Stationsnähe, sperrt doppelte Requests pro UserId mit einer In-Flight-Sperre und wertet sämtliche Voraussetzungen **erneut innerhalb von `DataManager.updatePlayer`** aus, bevor `RebirthMath.applyRebirth` mutiert.
- Nach Erfolg werden Pool-Eintrag, eigene Pet-Visuals, Inventar und State aktualisiert und der vorhandene DataManager-Save-Prozess gestartet.

Ablehnungsgründe sind `InvalidData`, `InvalidPayload`, `Unavailable`, `MaxRebirth`, `CycleActive`, `RewardsPending`, `HatchesRequired`, `NotEnoughCoins`, `TooFar` und `RebirthInFlight`. `ArchiveFailed` ist mit der Archivfunktion entfernt.

## Slot-Freischaltungen

- Slots **2/3** akzeptieren ausschließlich **250/750 Coins**; Slots **4–6** ihre Hatch-Meilensteine **10/35/75 oder Rebirth 1**. Layer-Breaks schalten Sockel 2/3 nicht mehr frei.
- Slot **7** akzeptiert Rebirth 2, **1 Quest-Claim oder eine serverseitig verifizierte Gruppe**; Slot **8** Rebirth 2, **3 Quest-Claims oder Gruppe**. Slots **9/10** bleiben bei Rebirth 4/6.
- `totalLayerBreaks` und `totalQuestClaims` sind lebenslang und bleiben bei Rebirth erhalten. `totalLayerBreaks` dient weiter Belohnungen und Quests, aber nicht mehr den Sockeln 2/3. Bei den übrigen Sockeln ersetzt eine erfüllte Gratisalternative die Coin-Zahlung.
- Für jeden Fortschrittsweg darf nur `unlocked + 1` freigeschaltet werden. `UnlockSlot` prüft Marketplace-Nähe oder die Nähe zum ausgewählten eigenen Sockel sowie Reihenfolge und alle Bedingungen erneut in der Servermutation. `GroupId = 153704805` aktiviert die Gruppenalternative für die bestätigte Community **CrackTheEgg**; der echte Mitgliedschaftstest bleibt als Live-QA offen.
- `TeamSlotI` und `TeamSlotII` ergänzen nur noch gesperrte Sockel von 9/10 in `availableSlots`, ohne `slots.unlocked` zu verändern. Bereits durch Rebirth freie Sockel werden übersprungen; die Produktdetails stehen in `docs/monetization_v1.md`.

## Station und Bestätigungsfenster

- Native `RebirthStation` bei `GameConfig.RebirthStation.Position = { X = 130, Y = 0, Z = 60 }` mit `RotationY = 90` als Steinportal mit Flügeln, Cyan-/Violett-Core, Kristallen und Treppen; Konsole und Front zeigen zur Mittelachse.
- `RebirthPrompt` an `RebirthConsole` unterstützt **E**, **Gamepad X** und Touch über `ClickablePrompt`, mit 8 Studs Reichweite.
- `RebirthStationUI` verwendet **DisplayOrder 56**, ein aktives Panel und den zentralen `MenuInputClient`. Maus, Kamera und Turret-Suspendierung folgen damit dem bestätigten Modal-System.
- Das Fenster zeigt Anforderungen, aktuelle/nächste Boni sowie Reset- und Behalten-Listen. Ein erster Klick schärft die Bestätigung, erst ein zweiter sendet `Rebirth`.
- **E**, **Esc**, Gamepad **B** und der X-Button schließen das Fenster und stellen den vorherigen Eingabezustand wieder her.

## Verifikation und offener Playtest

`tests/RebirthMath.spec.lua` enthält acht Tests für Anforderungen, Cap, Multiplikatoren, Ablehnungsgründe, Reset-/Behalten-Umfang, doppelte Requests, aktive Zyklen, ungültige Daten und Rebirth ohne Archiv-Callback bei erhaltenen Legacy-Rohdaten. `tests/PetIndexMath.spec.lua` prüft die entfernte Archiv-API, ausbleibende Snapshot-History und unveränderte Legacy-Rohdaten; `tests/PetCombatMath.spec.lua` alle Slot-Alternativen. Der aktuelle Gesamtstand und die externen Release-Blocker stehen in [`gdd_completion_v1.md`](gdd_completion_v1.md).

Offen bleiben der echte Roblox-Studio-Test für Prompt, Zwei-Klick-Bestätigung, Maus/Kamera/WASD, Gamepad/Touch, den kurzen Zwischenzyklus, Sichtbarkeit der Reset-Folgen einschließlich erhaltener Level-/XP-Anzeige und Persistenz nach Rejoin sowie ein echter DataStore-/Co-op-Test.

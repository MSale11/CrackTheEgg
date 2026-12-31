# Monetarisierung, automatische Boss-Eier & Receipts v2

Status: **Config-first mit DataStore v9**. Die Mechanik ist serverseitig implementiert, aber nicht als produktiver Store-Verkauf freigegeben. Alle acht `StoreId`-Werte in `src/shared/MonetizationConfig.lua` sind **0** und liefern `NotConfigured`. Robux-Preise sind bewusst nicht eingetragen. Für `TeamSlotII` muss der tatsächliche Roblox-Store-Preis höher als für `TeamSlotI` sein; `PriceOrder = 2 > 1` sichert diese Anforderung in Config und statischem Validator.

## Store-Angebote

| Offer | Typ | Implementierter Effekt |
| --- | --- | --- |
| `CombatBundle` | Game Pass | +50 % Layer-Break-Coins und +50 % eigener Kanonen-/Pet-Schaden. |
| `CoinBoost` | Game Pass | +50 % Layer-Break-Coins. |
| `DamageBoost` | Game Pass | +50 % eigener Kanonen- und Pet-Schaden. |
| `TeamSlotI` | Developer Product, einmalig | Erster Kaufstufe für den ersten noch gesperrten Zusatz-Sockel von 9/10. |
| `TeamSlotII` | Developer Product, einmalig | Zweite Kaufstufe nach `TeamSlotI`; höherer Store-Preis. |
| `AutoTurretMastery` | Game Pass | Automatische Schüsse mit 100 % Schaden statt der stufigen 50–80 %; der separate Speed-Pfad bleibt unverändert. |
| `ServerLuckBoost` | Developer Product | Pro Kauf +1 Boss-Ei-Luck und +15 Minuten; aktive Lobby-Stacks bis +4. |
| `RarityLuckBoost` | Developer Product | Pro Kauf +1 persönliches Rarity-Luck und +15 Minuten; eigene aktive Stacks bis +4. |

Die alten Offers `StarterPack`, `TeamSlots`, `AutoHatch`, `SuperCannon`, `DoubleCoins`, `DoubleDamage`, `TierShield`, `PityCharm` und `InstantCoreCrack` sind entfernt. Ihre Receipt-Zweige existieren nicht mehr.

### Keine doppelten Pass-Effekte

Pro Kategorie zählt maximal ein +50-%-Effekt. `CombatBundle` und der passende Einzel-Pass stapeln sich nicht additiv und nicht multiplikativ. Ist das Bundle aktiv, wird der Einzel-Pass mit `IncludedInBundle` abgelehnt. Sind beide Einzel-Pässe aktiv, wird das Bundle mit `BundleRedundant` abgelehnt. Nach nur einem Einzel-Pass darf das Bundle weiterhin gekauft werden, weil es den fehlenden zweiten Effekt freischaltet; eine Kategorie wird dennoch nie doppelt berechnet.

### TeamSlots und Gratisfortschritt

- Slots 9/10 bleiben über **Rebirth 4/6** kostenlos erspielbar.
- `monetization.teamSlotsPurchased` zählt die beiden Produktkäufe von 0 bis 2.
- Käufe füllen nur noch gesperrte Zusatz-Sockel. Ist Slot 9 bereits durch Rebirth frei, schaltet bereits `TeamSlotI` Slot 10 frei, statt einen doppelten Slot 9 zu verkaufen.
- Sind beide Sockel bereits frei, wird mit `NoLockedTeamSlot` abgelehnt. Vor dem ersten normalen Sockel lautet der Grund `SlotProgressRequired`, vor der zweiten Produktstufe `TeamSlotSequence`.
- `slots.unlocked` bleibt ausschließlich der gratis Fortschritt. `availableSlots` enthält normale und gekaufte verfügbare Slots und kann nicht zusammenhängend sein, beispielsweise `{ 1, 9, 10 }`.

## Automatischer Boss-Ei-Spawn

Es gibt kein Ei-Inventar, kein `SubmitEgg`, kein manuelles Einlegen und kein Auto-Refill mehr. Bei jeder neuen Runde wählt der Server automatisch genau ein gemeinsames Boss-Ei. Alle verbundenen Spieler können daran teilnehmen; nach der Celebration startet die nächste zufällige Runde.

Die Gewichte in `src/shared/BossEggConfig.lua` stammen jetzt aus `PlayerLevel.Rows` und werden aus dem getrimmten Lobby-Level linear interpoliert. Level 1 verwendet **90/8/2 %** für Tier 1–3, Level 80 **2/5/10/15/20/20/18/10 %** für Tier 1–8. Die vollständige Tabelle und XP-Kurve steht in [`egg_tiers_v1.md`](egg_tiers_v1.md).

### ServerLuckBoost und Lobby-Kombination

Jeder Kauf erhöht den persönlichen persistenten Eintrag `monetization.serverLuck` um eine Stufe und addiert 900 Sekunden an die aktuelle Restdauer. Beim Spawn berechnet der Server:

```text
L = min(4, Summe der aktiven serverLuck.stacks aller verbundenen Spieler)
Gewicht Tier 1 = interpoliertes Level-Gewicht
Gewicht Tier i = interpoliertes Level-Gewicht_i × (1 + L), für i = 2…8
Wahrscheinlichkeit_i = Gewicht_i / Summe aller Gewichte
```

Der Level-Roll erfolgt in `HatchPoolService.startCycle`. Käufe, Joins oder Leaves während eines laufenden Bosses verändern dessen Tier nicht rückwirkend, sondern erst den nächsten Spawn.

`ServerLuckBoost` beeinflusst ausschließlich diese Boss-Ei-Verteilung, nicht die Pet-Rarity. Nach dem Roll gilt der **Safety-Reroll**: Liegen die skalierten HP über `Lobby-DPS × 180 s`, werden unsichere Tiers aus der Gewichtung entfernt und neu gerollt; Tier 1 bleibt Fallback. Luck kann dadurch keine unspielbaren Eier erzwingen, aber starke Lobbys werden nicht mehr durch den früheren harten 60-Sekunden-Cap begrenzt. Details stehen in [`egg_tiers_v1.md`](egg_tiers_v1.md).

## Schadensabhängige Reward-Tiers

Nach dem Bruch der letzten Schicht wird der tatsächlich am Boss verursachte Schaden jedes Teilnehmers durch den Gesamtschaden aller Teilnehmer geteilt. Nur Spieler mit mehr als 0 Schaden erhalten einen Reward. Der persönliche Reward-Tier wird aus dem zufälligen Boss-Tier abgeleitet und auf mindestens Tier 1 begrenzt:

| Persönlicher Schadensanteil | Tier-Abzug |
| ---: | ---: |
| mindestens 10 % | 0 |
| 5 % bis unter 10 % | −1 |
| 1 % bis unter 5 % | −2 |
| über 0 % bis unter 1 % | −3 |
| 0 % | kein Reward |

Bei Boss Tier 8 und 0,1 % Schadensanteil ist das Ergebnis beispielsweise Tier 5. Das Pet wird aus dem Lootpool des persönlichen Reward-Tiers gezogen. `HatchResult` enthält `bossTier`, `tier`, `damageShare` und `tierPenalty`; `RequestState`/`StateChanged` zeigen dieselbe Prognose während des Kampfes.

Der frühere Co-op-Pool, Down-Average-Ausgleich, Tier-Shield und Pity-Charm sind nicht mehr Teil der Reward-Berechnung. Bereits persistierte alte `pendingRewards` bleiben lesbar und werden über die bestehende Outbox genau einmal verarbeitet.

## RarityLuckBoost und Pity

`RarityLuckBoost` ist ein persönliches Developer Product. Jeder Kauf addiert eine Stufe und 900 Sekunden an `monetization.rarityLuck`; aktiv zählen höchstens vier eigene Stacks. Nur dieser Wert wird in `HatchMath.rollRarity` als `luckBonus` verwendet. Die Basis-Rarity-Verteilung bleibt **Common 60 / Rare 25 / Epic 10 / Legendary 4 / Mythic 0,9 / Godly 0,1**. Nicht-Common-Gewichte erhalten denselben Luck-Multiplikator, Common bleibt unverändert und anschließend wird normalisiert. Soft Pity und Hard Pity bleiben wie zuvor aktiv.

Beim Disconnect werden Pity und der aktuelle persönliche Rarity-Luck am Pool-Eintrag gesichert, damit ein bereits verdientes Offline-Reward den gekauften Effekt nicht verliert.

## Auto-Turret

Im Turret-Tab des Marktplatzes stehen **Auto-Turret Damage auf Platz 1** und **Auto-Turret Speed auf Platz 2**, gefolgt von **Caliber**, **Fire Rate** und **Shell Breaker**. Diese Anzeigereihenfolge ändert keine Kaufregeln. Auto-Turret besitzt zwei getrennte Coin-Pfade mit je sechs Stufen. **Auto-Turret Damage** kostet **100 / 200 / 400 / 800 / 1.600 / 3.200 Coins** und verwendet total **50 / 56 / 62 / 68 / 74 / 80 %** des Grundschadens. Der erste Damage-Kauf schaltet die Automatik frei und enthält **Auto-Turret Speed Stufe 1 mit 50 % der normalen Turret-Geschwindigkeit kostenlos**. Speed-Stufen 2–6 kosten **200 / 400 / 800 / 1.600 / 3.200 Coins** und steigern den totalen Speed-Multiplikator auf **56 / 62 / 68 / 74 / 80 %**; es gibt keinen additiven Geschwindigkeitsbonus. Direkte Speed-Käufe ohne Damage-Freischaltung werden serverseitig mit `AutoFireRequired` abgelehnt. `CannonConfig.migrateData` überführt bestehende `autoFire = 1`-Saves auf Damage/Speed-Stufe 1; Rebirth setzt beide Pfade auf 0.

Mit verifiziertem `AutoTurretMastery` verwendet `CannonService` für den automatischen Schaden 100 % des manuellen Werts; die gekaufte Speed-Stufe bleibt unverändert. Das Sitzen auf dem Turret pausiert die Automatik weiterhin; manuelle Schüsse und Weakspot-Regeln bleiben unverändert. `StateChanged.autoFireMultiplier`, `autoFireSpeedMultiplier` und das HUD zeigen die tatsächlich aktiven totalen Werte.

## Server-Autorität und Receipts

- Der Client sendet beim Kauf nur `offerId`. Der Server prüft Schema, Cooldown, In-Flight-Sperre, Offer, Store-ID, Ownership, Bundle-Redundanz und TeamSlot-Sequenz.
- Pässe werden über `UserOwnsGamePassAsync` und `PromptGamePassPurchaseFinished` serverseitig aktualisiert. Effekte verlangen konfigurierte ID und Übereinstimmung mit `passStoreIds`.
- Products laufen ausschließlich über `MarketplaceService.ProcessReceipt` und die vier bekannten Product-IDs. Unbekannte oder entfernte Products werden mit `UnknownProduct` abgelehnt.
- TeamSlot-Kauf, Luck-Stack und `processedReceipts[receiptId]` werden in derselben `DataManager.updatePlayer`-Mutation geschrieben und gemeinsam gespeichert.
- Save-Fehler rollen Receipt-Marker, TeamSlot-Käufe und beide Luck-Einträge zurück und liefern `NotProcessedYet`/`SaveFailed`.
- Bereits persistierte Receipts liefern `PurchaseGranted`/`AlreadyProcessed` ohne erneuten Grant. Receipt-IDs werden nicht protokolliert.
- Ein geöffneter Prompt ist keine Kaufbestätigung und gewährt nichts.

## DataStore v9

```lua
monetization = {
    passes = { [offerId] = boolean },
    passStoreIds = { [offerId] = number },
    teamSlotsPurchased = number, -- 0…2
    serverLuck = { expiresAt = number, stacks = number },
    rarityLuck = { expiresAt = number, stacks = number },
}
```

`PlayerDataMath.migrateV7` löscht `eggs`, `submittedEggId`, `autoRefill` sowie die Felder der entfernten Produkte ausdrücklich. `PlayerDataMath.migrateV8` ergänzt fehlende XP beim v7→v8-Wechsel aus `totalHatches × 10`; vorhandene XP bleibt erhalten. Pets, Slots, Coins, Shards, Gems, Quests, Index-Daten, `processedReceipts` und `pendingRewards` bleiben erhalten. `MonetizationMath.ensureData` normalisiert die neuen Felder, entfernt alte Pass-IDs und migriert einen vorhandenen Legacy-`TeamSlots`-Eintrag auf zwei gekaufte Stufen. Rebirth erzeugt keine Eier mehr und löscht die neuen Monetarisierungsfelder nicht. Die v9-Stability-Migration verändert keine Offers, Store-IDs, Preise, Ownership- oder Receipt-Regeln; die pausierte Store-Scope-Entscheidung bleibt unverändert offen.

Die drei ehemaligen Index-Ei-Belohnungen wurden in bestehende Währung umgewandelt: **WaterEgg → 90 Coins, IceEgg → 180 Coins, FireEgg → 360 Coins**. Bereits abgelohte Meilensteine werden nicht nachträglich vergütet.

## Verifikation und offene Abnahme

`tests/BossEggMath.spec.lua` prüft Level-Tabelle und Interpolation, Roll-Grenzen, Luck-Cap, Safety-Reroll, Recovery und sämtliche Damage-Schwellen. `tests/MonetizationMath.spec.lua` prüft Offer-Liste, +50 % ohne Stapelung, Luck-Dauer/Caps, Legacy-Migration, Bundle-Redundanz und TeamSlot-Sequenzen einschließlich bereits freier Rebirth-Slots. `tests/PlayerDataMath.spec.lua` sichert die Ei-Löschung und den Erhalt von Pets/Pending-Rewards. `tests/CannonConfig.spec.lua` prüft zusätzlich alle sechs Damage-/Speed-Stufen, exakte Kosten, totale Speed-Multiplikatoren, die Damage-Voraussetzung und die Migration auf die enthaltene Speed-Stufe 1. `scripts/validate_inventory_auto_turret.py` sichert diese Verträge sowie Podest-Kontext, Portraits und Button-Kontrast in Source und Built-Place; `scripts/validate_boss_egg_v7.py` prüft die Config numerisch und nach dem Build auch den Place-Inhalt.

Offen bleiben echte Roblox-Store-IDs und Preise, Marketplace-/Receipt-Tests, Trial-/Refund-Regeln, echte DataStore-Migration bis v9, Studio- und Geräte-Tests sowie 1/2/4/8-Spieler-Läufe mit Disconnect/Rejoin, FPS, Speicher und Instance Count.

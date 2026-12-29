# Monetarisierung & Receipts v1

Status: **Config-first Implementierungsstand für Sprint 7**. Die Mechanik und die serverseitigen Prüfpfade sind vorhanden. Alle Product- und Pass-`StoreId`-Werte in `src/shared/MonetizationConfig.lua` sind aktuell **0**. Dadurch ist kein Angebot kaufbar; ein Prompt-Versuch wird mit `NotConfigured` abgelehnt. Echte Roblox-Store-IDs, weitere Preise und Marketplace-Sandbox-Abnahmen sind bewusst offen.

`docs/GDD.md` bleibt unverändert die Single Source of Truth. Dieses Supplement dokumentiert die owner-freigegebene Config-first-Umsetzung und erfindet keine Store-IDs, Assets, Credentials oder externen Schemas.

## Offers und Effekte

| Offer | Typ | Kontext | Implementierter Effekt |
| --- | --- | --- | --- |
| `StarterPack` | Product | immer | Einmalig: procedural Starter-Skin, 900 s persönliches 2× Luck und ein `StarterPup` (Common, Tier 1, Normal). GDD-Preis: 39 Robux. |
| `TeamSlots` | Pass | `SlotContext` | Zusätzliche verfügbare Sockel 9 und 10; der gratis erspielbare `slots.unlocked`-Fortschritt bleibt unverändert. |
| `AutoHatch` | Pass | immer | Vorhandene Eier werden auch bei `autoRefill = false` automatisch nachgelegt; persönliche Juice-Reveals werden übersprungen. |
| `SuperCannon` | Pass | immer | Procedural Super-Cannon-Skin, Weakspot-Radius ×1,5 und ShellBreaker-Wirkung ×1,2. |
| `DoubleCoins` | Pass | immer | Vorhandene Layer-Break-Coins ×2 vor der einzigen gemeinsamen Rundung. |
| `DoubleDamage` | Pass | `TierWarning` | Eigener normaler Kanonen- und Pet-Schaden ×2, einschließlich Auto-Turret; Receipt-Schaden bleibt ausgenommen. |
| `TierShield` | Product | immer | Bei Down-Average wird eine Ladung verbraucht und der eingereichte Tier für den persönlichen Reward erhalten. |
| `PityCharm` | Product | immer | Ohne Tier-Shield wird bei Down-Average eine Ladung für +25 Pity vor dem Roll verbraucht. |
| `ServerLuckBoost` | Product | immer | 900 s 2× Luck für die aktuelle Server-Session und ein generisches Dankes-Banner. |
| `InstantCoreCrack` | Product | `TierWarning` | 1.000.000 Receipt-Schaden auf die aktive Schale; aktiver Boss und Tier-Warning werden erneut geprüft. |

Es gibt im aktuellen Slice keinen separaten Kill-Coin Reward-Pfad. `DoubleCoins` verdoppelt daher die vorhandenen Layer-Break-Coins; ein neuer Kill-Reward oder ein neuer Preis wird nicht erfunden.

## Server-Autorität und Prompt-Ablauf

### RemoteFunctions

```lua
RequestMonetizationCatalog { }
PromptMonetizationPurchase { offerId = string }
RefreshMonetization { }
```

Der Client sendet beim Kauf nur `offerId`. Der separate **SHOP** öffnet den Katalog ortsunabhängig über `MarketplaceClient.toggleShop`. Der Server prüft Payload, Cooldown (1 s), In-Flight-Sperre, Offer, konfigurierte Store-ID, Kontext und vorhandenen Ownership-Status; eine Marktplatz-Distanz wird für Store-Prompts nicht mehr verlangt. Bei `StoreId = 0` lautet der Grund `NotConfigured`.

Nach erfolgreicher Prüfung sendet der Server das RemoteEvent:

```lua
MonetizationPrompt {
    offerId = string,
    kind = "Product" | "Pass",
    storeId = number,
}
```

Nur der Client öffnet damit `MarketplaceService:PromptProductPurchase` beziehungsweise `PromptGamePassPurchase` für den lokalen Spieler. Die RemoteFunction-Antwort `{ ok = true, prompted = true }` bedeutet ausschließlich, dass der geprüfte Dialog dispatched wurde. Sie ist **keine Kaufbestätigung und granted nichts**. Auch ein geöffneter oder abgebrochener Dialog granted nichts.

### Passes

- Beim Join und über `RefreshMonetization` prüft der Server konfigurierte Pässe mit `MarketplaceService:UserOwnsGamePassAsync`.
- `PromptGamePassPurchaseFinished` löst bei einem passenden konfigurierten Pass eine sofortige serverseitige Ownership-Aktualisierung aus.
- `data.monetization.passes[offerId]` und `data.monetization.passStoreIds[offerId]` werden gemeinsam gespeichert. Effekte verlangen eine konfigurierte ID und eine Übereinstimmung mit dieser ID.
- API-Fehler schlagen fail-closed fehl. Der normale Ownership-Cache beträgt 30 s; ein erzwungener Client-Refresh ist auf 1 s entprellt. Der Purchase-Finished-Pfad darf diese Sperre für die sofortige Prüfung umgehen.
- Free-Trial-, Refund- und `GetPassOwnershipAsync`-Regeln sind nicht konfiguriert und müssen vor einem Live-Gang ausdrücklich entschieden und getestet werden.

### Products und Idempotenz

`ReceiptHandler` registriert `MarketplaceService.ProcessReceipt`. Vor einer Mutation prüft er:

1. gültige Receipt-/Player-/Product-Angaben und online verfügbarer Spieler,
2. bekannte, konfigurierte Product-ID aus `MonetizationConfig`,
3. noch nicht vorhandenes `processedReceipts[receiptId]`,
4. bei `InstantCoreCrack` aktiven Boss, Tier-Warning und verbundenen Teilnehmer.

Die Mutation und `processedReceipts` werden gemeinsam gespeichert. Bei einem Save-Fehler werden die Receipt-Markierung und die erfassten Produktfelder zurückgerollt; die Entscheidung lautet `NotProcessedYet` mit `SaveFailed`. Ein bereits persistierter Receipt wird mit `PurchaseGranted` und `AlreadyProcessed` beantwortet, ohne die Belohnung erneut zu vergeben. `InstantCoreCrack` wird nach dem Speichern erneut validiert; ist der Kontext inzwischen ungültig, wird die Receipt-Markierung nach bestem Datenstand zurückgerollt. Receipt-IDs werden niemals in Logs ausgegeben.

`StarterPack` ist zusätzlich über `starterPackClaimed` und die Pet-UID gegen Duplikate abgesichert. Ein bereits eingelöstes Pack erzeugt weder ein zweites Pet noch einen zweiten Luck-Zeitraum. `ServerLuckBoost` aktiviert den session-weiten Luck erst nach erfolgreichem Speichern.

## Gameplay-Regeln

### Team-Slots

`PetCombatMath` ist die kanonische Verfügbarkeitslogik. Verfügbar sind die normalen Fortschritts-Slots und bei verifiziertem TeamSlots-Pass zusätzlich 9/10, sobald mindestens Slot 1 freigeschaltet ist. Die Menge kann daher nicht zusammenhängend sein, beispielsweise `{ 1, 9, 10 }`.

- `slots.unlocked` bleibt der gratis erspielbare Fortschrittswert und wird nicht künstlich auf 10 gesetzt.
- Inventar, 3D-Visuals, Equip/Unequip, Auto-Equip, Pet-Feuer, Trait-Zählung, Greed, Shatter und Boss-Pet-Skalierung verwenden dieselbe `availableSlots`-Logik.
- Die normalen Coins-, Layer-, Hatch-, Quest-, Gruppen- und Rebirth-Alternativen für den Fortschrittsweg bleiben bestehen. Ein bereits durch den Pass verfügbarer nächster Slot wird nicht noch einmal mit Coins belastet; `UnlockSlot` und `UpgradeCannon` prüfen zusätzlich Marktplatznähe und alle Werte in der Servermutation.
- State- und Inventory-Snapshots enthalten `availableSlots`; der Client darf keine eigene Ownership-Entscheidung treffen.

### Auto-Hatch

`MonetizationMath.shouldAutoRefill` akzeptiert den bisherigen `data.autoRefill`-Pfad oder den verifizierten Pass. Es werden nur vorhandene Eier nachgelegt; der Pass erzeugt keine kostenlosen Eier. Beim Online-Hatch bleiben Pet Index, Telemetrie, Reward und `HatchResult` bestehen. Nur `JuiceService.playPetReveal` wird für diesen Spieler übersprungen. Offline-Rewards erzeugen weiterhin keine nachträglichen Reveals oder Hatch-Funnel-Events.

### Super Cannon und Damage/Coins

- Basis-Weakspot-Radius 5 → 7,5 Studs mit Super Cannon. `CannonService` und der replizierte Client-State verwenden denselben effektiven Radius.
- ShellBreaker wird mit 1,2 multipliziert. Die Caliber-Evolution bleibt unverändert; der Super-Cannon-Skin hat Priorität über dem Starter-Skin.
- DoubleDamage multipliziert normalen Kanonen- und Pet-Schaden vor den vorhandenen Element-/Trait-Berechnungen. `applyReceiptDamage` benutzt weiterhin genau `recordShot(player, amount, 1, false, false)` und erhält weder Rebirth-, Shatter- noch DoubleDamage-Boni.
- DoubleCoins wird in `handleLayerBreak` vor der einzigen `math.floor(... + 0.5)`-Rundung angewendet.

### Luck

`LuckBonus = 1` bedeutet in der vorhandenen `HatchMath.rollRarity`-Formel einen Faktor 2 auf Nicht-Common-Gewichte. Starter-Luck, Legacy-`serverLuckUntil` und session-weites Server-Luck werden **nicht additiv gestapelt**; aktive Quellen liefern gemeinsam höchstens denselben Bonus. Starter-Luck dauert 900 s pro Spieler, Server-Luck 900 s pro Server-Session.

### Down-Average und Instant Core-Crack

Die Pool-Berechnung und Boss-HP bleiben unverändert. Die Protection wird pro berechtigtem Online-Teilnehmer behandelt:

- Tier-Shield hat Priorität, erhält `rewardTier = submittedTier` und verbraucht genau eine Ladung.
- Ohne Shield verbraucht Pity-Charm genau eine Ladung und addiert 25 Pity vor dem Rarity-Roll.
- Die Verfügbarkeit wird innerhalb der Reward-Mutation erneut gegen den aktuellen Datenstand geprüft. Fehlt die Ladung, fällt der Reward auf den effektiven Pool-Tier ohne Consumption zurück.
- Offline-Rewards werden nicht nachträglich mit einer online verbrauchten Ladung verrechnet.
- Instant Core-Crack ist nur bei aktivem Boss mit `tier >= 4` zulässig und verwendet den bestehenden Receipt-Schadenpfad ohne Team-/Rebirth-/Monetization-Schadenboni.

## Client und Daten

Der Marktplatz besitzt nur noch die Tabs **TURRET** und **PET-SOCKEL**. Der linke **SHOP**-Button öffnet **ROBUX & PASSES** als eigenen Modus desselben modalen Fensters und zeigt den Server-Katalog, Luck-Restzeiten, Consumable-Bestand und einen manuellen Status-Refresh. Kontextangebote werden nur bei passendem Anlass eingeblendet und zusätzlich serverseitig geprüft. Nicht konfigurierte Offers haben deaktivierte Buttons mit **ID FEHLT** und `NotConfigured`. Kontextangebote werden vom Server auch dann abgelehnt, wenn ein manipulierter Client sie anfragt.

Die v1-Daten werden abwärtskompatibel ergänzt:

```lua
starterPackClaimed = boolean,
starterLuckUntil = number,
monetization = {
    passes = { [offerId] = boolean },
    passStoreIds = { [offerId] = number },
},
processedReceipts = { [receiptId] = true },
```

`tierShield`, `pityCharm` und das Legacy-`serverLuckUntil` bleiben erhalten. Rebirth löscht diese Monetarisierungsfelder nicht. Fehlende oder falsch typisierte Monetarisierungs-Subtabellen werden beim Laden migriert.

## Verifikation und offene Abnahme

Automatisiert geprüft werden deaktivierte IDs, Multiplikatoren, nicht stapelnde Luck-Quellen, Auto-Refill, Starter-Pack-Einmaligkeit und UID-Duplikate, Down-Average-Priorität und Consumption, Kontextstatus sowie normale/nicht zusammenhängende Pass-Slots inklusive Normalisierung und Auto-Equip. Der finale Kandidat-Lauf umfasst **131 Tests**, **81 fehlerfrei kompilierte Luau-Dateien**, **240 auflösbare Requires** (davon 107 skriptrelativ), **14 Client-Module**, einen erfolgreichen Shared-Luau-Analyzer-Lauf, **14 grüne statische Validatoren** und einen Rojo-Build mit **645.968 Bytes**.

Weiterhin offen und nicht als bestanden auszugeben:

- echte Product-/Pass-IDs, Store-Preise und Marketplace-Sandbox-Käufe,
- echte `ProcessReceipt`-Zustellung, Retry über Servergrenzen, Refund-/Trial-Fälle und DataStore-Idempotenz,
- Studio-Prüfung der Prompt-Dialoge aus verschiedenen Spielerpositionen, Skins, Reveals, Tooltips und Menü-/Maus-Rückgabe,
- physische Desktop-/Mobile-/Gamepad-Tests, Multiplayer, Rejoin, Speicher-, Memory- und FPS-Messungen.

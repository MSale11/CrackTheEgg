# Remotes und DataStore-Schema v9

Status: **verbindlicher Ist-Zustand**. Authoritative Definitionen stehen in `src/shared/RemoteSchemas.lua`; dieser Vertrag, die Server-Handler und die Clients müssen synchron bleiben. `GameConfig.Version = 9`, `MonetizationConfig.Version = 2`.

## Validierung und Fehlerverhalten

- Es gibt **40 Remotes: 24 Client→Server, 16 Server→Client**. `SubmitEgg` und das Ei-Inventar sind vollständig entfernt.
- Jeder eingehende Call wird vor Spiellogik mit `SchemaValidate.validate` geprüft. Unbekannte Felder, falsche Typen, nicht endliche Zahlen, ungültige Enum-Werte sowie verletzte Min-/Max-/Array-Grenzen werden verworfen.
- Bei ungültigem Payload protokolliert der Server Player, Remote-Namen und Fehlerliste als Warnung. Es gibt kein Kick und keinen Error-Throw im Hot Path.
- Leere Payloads sind `{}`. Optionale Felder dürfen fehlen; Pflichtfelder nicht. `Vector3` wird serverseitig über einen Adapter geprüft.
- Remote-Funktionen liefern strukturierte `{ ok, reason?, ... }`-Antworten. Events haben keine Rückgabe. Ein `prompted = true` ist kein Kauf und gewährt nichts.
- Die Server-Guards für Besitz, Distanz, Zyklus, Cooldowns, In-Flight-Sperren, Store-ID, Ownership und Receipts bleiben zusätzlich zur Schema-Prüfung bestehen.

## Client → Server: 24 Remotes

| Remote | Kind | Payload | Rückgabe / Zweck |
| --- | --- | --- | --- |
| `FireCannon` | Event | `{ aimPosition: Vector3, clientShotId?: string }` | kein Return; serverseitige Trefferprüfung |
| `UpgradeCannon` | Function | `{ upgrade: "Caliber"\|"FireRate"\|"ShellBreaker"\|"AutoFire"\|"AutoFireSpeed" }` | `{ ok, reason?, level?, cost? }`; `AutoFireRequired` sperrt Speed ohne Damage-Freischaltung |
| `ToggleTurretSeat` | Function | `{}` | `{ ok, seated?, reason? }` |
| `EquipPet` | Function | `{ petUid: string, slotIndex?: integer >= 1 }` | `{ ok, slotIndex?, reason? }` |
| `UnequipPet` | Function | `{ petUid: string }` | `{ ok, reason? }` |
| `AutoEquipBest` | Function | `{}` | `{ ok, equippedCount?, targetElement?, reason? }` |
| `UnlockSlot` | Function | `{ slotIndex: integer >= 1 }` | `{ ok, slotIndex?, cost?, coinCost?, passUnlocked?, requirementType?, requirements?, reason?, required?, rebirthRequired? }`; `cost` ist die tatsächliche Zahlung, `coinCost` der konfigurierte Coin-Preis; Nähe zum Marketplace **oder zum ausgewählten eigenen Pet-Sockel** ist erforderlich. Sockel 2/3 akzeptieren ausschließlich **250/750 Coins**, dort gilt `cost = coinCost` und kein Layer-Break- oder 0-Coin-Gratisweg |
| `RequestInventory` | Function | `{}` | `{ ok, inventory?: InventorySnapshot, reason? }` |
| `RequestState` | Function | `{}` | `StateSnapshot` |
| `RequestRebirthStatus` | Function | `{}` | Status mit Rebirths, Hatches, Coins, Kosten, Multiplikatoren und Zyklus-/Pending-Flags |
| `Rebirth` | Function | `{}` | `{ ok, applied?, rebirths?, damageMultiplier?, coinMultiplier?, requiredHatches?, coinCost?, reason? }` |
| `RequestPetIndex` | Function | `{}` | `PetIndexSnapshot` |
| `RequestLeaderboards` | Function | `{}` | `LeaderboardSnapshot` |
| `ClaimPetIndexReward` | Function | `{ milestoneId: string }` | `{ ok, milestoneId?, rewardText?, coins?, shards?, gems?, progressCount?, requiredUnique?, snapshot?, reason? }`; keine Ei-Belohnung mehr |
| `RequestQuests` | Function | `{}` | `QuestSnapshot` |
| `ClaimQuestReward` | Function | `{ questId: string }` | Claim-Status, optionale Rewards/Währungen und aktueller Snapshot |
| `FusePets` | Function | `{ petUids: string[3] }` | `{ ok, result?: FusionResult, reason? }` |
| `ExtractTrait` | Function | `{ petUid: string }` | `{ ok, petUid?, traitId?, cost?, reason? }` |
| `ApplyTrait` | Function | `{ petUid: string, traitId: string }` | `{ ok, petUid?, traitId?, cost?, reason? }` |
| `UpgradeRarity` | Function | `{ petUid: string }` | `{ ok, petUid?, currentRarity?, rarity?, cost?, reason? }` |
| `RecyclePet` | Function | `{ petUid: string }` | `{ ok, petUid?, rarity?, yield?, reason? }` |
| `RequestMonetizationCatalog` | Function | `{}` | `MonetizationCatalog` |
| `PromptMonetizationPurchase` | Function | `{ offerId: string }` | `{ ok, prompted?, offerId?, kind?, reason? }` |
| `RefreshMonetization` | Function | `{}` | `MonetizationCatalog` |

## Server → Client: 16 Remotes

| Remote | Kind | Payload |
| --- | --- | --- |
| `RecycleStationOpened` | Event | `{}` |
| `MarketplaceOpened` | Event | `{}` |
| `MonetizationChanged` | Event | `{}` |
| `MonetizationPrompt` | Event | `{ offerId: string, kind: "Product"\|"Pass", storeId: integer >= 0 }` |
| `FusionStationOpened` | Event | `{}` |
| `RebirthStationOpened` | Event | `{}` |
| `PetIndexStationOpened` | Event | `{}` |
| `PetIndexChanged` | Event | `PetIndexSnapshot` |
| `QuestChanged` | Event | `QuestSnapshot` |
| `LeaderboardChanged` | Event | `LeaderboardSnapshot` |
| `PetStationOpened` | Event | `{ slotIndex: integer >= 1 }` |
| `InventoryChanged` | Event | `InventorySnapshot` |
| `StateChanged` | Event | `StateSnapshot` |
| `LayerBroken` | Event | `{ cycleId: number, layer: number, nextLayer?: number, coinsAwarded: number }` |
| `HatchResult` | Event | `HatchResult` |
| `Notice` | Event | `{ code: string, message: string }` |

## Snapshot-Verträge

### `InventorySnapshot`

```lua
{
  pets = {{
    uid = string, petId = string, displayName = string, element = string,
    rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Godly",
    tier = number,
    variant = "Base" | "Gold" | "Diamond" | "Rainbow",
    trait = string?, acquiredAt = number, slotIndex = number?,
    dps = number, damage = number, attackInterval = number,
  }},
  unlockedSlots = number,
  availableSlots = { number },
  maxSlots = number,
  equippedCount = number,
  inventoryCount = number,
  coins = number,
  shards = number,
  gems = number,
  traitItems = {{ traitId = string, displayName = string, description = string, count = number }},
  rarityShards = { Common = number, Rare = number, Epic = number, Legendary = number, Mythic = number, Godly = number },
  teamSlotsPurchased = number,
  totalHatches = number,
  totalLayerBreaks = number,
  totalQuestClaims = number,
  rebirths = number,
  groupConfigured = boolean,
  groupMember = boolean,
}
```

Es gibt **kein `eggs`-Feld und keinen EGGs-Tab**. BAG enthält nur **PETS** und **ITEMS**.

### `StateSnapshot`

```lua
{
  cycleId = number, active = boolean,
  eggId = string, eggName = string, tier = number,
  layer = number, layerCount = number,
  hp = number, maxHP = number, totalHP = number, petCount = number,
  dps = number, lobbyDps = number, lobbyLevel = number,
  level = number, xp = number, levelXp = number, nextLevelXp = number, levelMaxReached = boolean,
  safetyTierCap = number, safetyTargetSeconds = number, rolledTier = number,
  safetyRerolled = boolean, recoveryApplied = boolean,
  bossLuck = number, bossLuckCap = number,
  damageShare = number, rewardTier = number?, rewardTierPenalty = number,
  aimPosition = Vector3?, layerSize = Vector3?, weakspotPosition = Vector3?,
  weakspotPositions = Vector3[0..5]?,
  weakspotTimesRemaining = number[5]? (je 0..8),
  coins = number, shards = number, gems = number, pity = number,
  totalHatches = number, totalLayerBreaks = number, totalQuestClaims = number,
  rebirths = number, groupConfigured = boolean, groupMember = boolean,
  rebirthDamageMultiplier = number, rebirthCoinMultiplier = number,
  unlockedSlots = number, availableSlots = { number },
  weakspotRadius = number, caliber = number, fireRate = number,
  shellBreaker = number, autoFire = number, autoFireMultiplier = number,
  autoFireSpeed = number, autoFireSpeedMultiplier = number,
  teamSlotsPurchased = number, seated = boolean,
  armorCrackActive = boolean, weakspotMarkActive = boolean,
  combo = number, lobbyCombo = number,
  comboDamageMultiplier = number, comboSpinMultiplier = number,
  comboTimeRemaining = number,
}
```

`autoFire` und `autoFireSpeed` sind getrennte Level von 0 bis 6. `autoFireMultiplier` ist der totale automatische Schadensmultiplikator **0,50 / 0,56 / 0,62 / 0,68 / 0,74 / 0,80**; `autoFireSpeedMultiplier` ist der totale Turret-Speed-Multiplikator in derselben Staffel und kein additiver Bonus. Der Kauf von `AutoFire`-Stufe 1 für **100 Coins** schaltet die Automatik frei und setzt `autoFireSpeed = 1` mit **50 % Turret-Speed** kostenlos. Damage-Stufen 2–6 kosten **200 / 400 / 800 / 1.600 / 3.200 Coins**. Speed-Stufen 2–6 kosten dieselben Beträge; ein direkter Speed-Kauf ohne Damage-Stufe 1 wird mit `AutoFireRequired` abgelehnt. `CannonConfig.migrateData` übernimmt alte `autoFire = 1`-Saves auf Damage/Speed-Stufe 1 und erzwingt bei Damage 0 auch Speed 0. `AutoTurretMastery` überschreibt weiterhin nur den automatischen Schaden auf 100 %; die gekaufte Speed-Stufe bleibt davon unberührt.

`bossLuck` ist der beim Spawn eingefrorene Lobby-Bonus. `dps` ist die persönliche nominale DPS aus manueller Turret und eindeutig ausgerüsteten Pets inklusive permanenter Rebirth-/Damage-Boosts, ohne situative Weakspot-, Element-, Armor-Crack- oder Team-Boni. `lobbyDps` ist die beim Spawn eingefrorene Summe dieser Werte aller Teilnehmer. `level`, `xp`, `levelXp`, `nextLevelXp` und `levelMaxReached` beschreiben den persistenten persönlichen Level-Fortschritt; `lobbyLevel` ist der getrimmte Lobby-Durchschnitt beim Spawn. `rolledTier` ist der ursprüngliche Level-Roll, `safetyTierCap` der höchste Tier im 180-Sekunden-Safety-Budget und `safetyTargetSeconds = 180`. `safetyRerolled` markiert einen verworfenen unsicheren Roll, `recoveryApplied` die Senkung nach zwei Runden über 240 Sekunden. `damageShare`, `rewardTier` und `rewardTierPenalty` beschreiben die persönliche Reward-Prognose; sie ersetzen keinen serverseitigen Reward-Roll.

`weakspotPosition` bleibt die erste aktive Position für ältere Clients. `weakspotPositions` enthält **0–5 aktive** endliche `Vector3`-Positionen. Ein Weakspot wird nach dem zweiten Treffer **oder nach seiner 8-Sekunden-Lebensdauer** für **0,65 Sekunden** ausgeblendet und anschließend per echtem Oberflächen-Raycast an einer freien Äquator-Richtung neu positioniert. Weakspot-Zentren liegen ausschließlich bei **25–75 % der lokalen Ei-Höhe**; verwendet werden `RaycastResult.Position` und `RaycastResult.Normal` mit 0,05 Welt-Studs Lift. Das Positions-Schema erzwingt `MinItems = 0` und `MaxItems = 5`. `weakspotRadius` ist **Layer-skaliert** nach `WeakspotNativeRadius × LayerScale` mit `WeakspotNativeRadius = 0.4` und wird serverseitig sowie clientseitig für Crosshair und Touch-Assist verwendet. Acht Armor-Platten sind vorbereitet, aktiviert sind **min(3 + höchste aktive Lobby-Combo, 8)**; nur aktive Platten sind sichtbar und treffbar und behalten die separate Sperre der oberen und unteren 10 %. Armor-Geometrie wird nicht als Client-Trefferauthorität akzeptiert: `CannonService` und `HatchPoolService.recordArmorBlock` prüfen Position, Größe und CFrame erneut serverseitig und verhängen 0 Schaden plus persönlichen Combo-Reset.

`weakspotTimesRemaining` enthält fest fünf endliche Zahlen in Weakspot-Indexreihenfolge. Jeder Wert liegt zwischen **0 und 8 Sekunden**; **0** markiert einen inaktiven oder gerade respawnenden Weakspot. Der Server setzt die Restzeit bei Initialplacement, Layer-Aktivierung und erfolgreichem Respawn auf **8** zurück und lässt nur den aktiven Layer herunterlaufen. Der Client interpoliert zwischen den ohnehin alle 0,1 Sekunden aktualisierten Snapshots, ohne eine eigene Treffer- oder Respawn-Autorität zu erhalten.

`combo` und `comboTimeRemaining` beschreiben die persönliche aktive Manual-Weakspot-Combo und ihre verbleibende Zeit bis zum 3-Sekunden-Reset. `comboDamageMultiplier` gilt ausschließlich für manuelle Cannon-Schüsse desselben Spielers; Auto- und Pet-Schüsse erhalten diesen Bonus nicht. `lobbyCombo` ist die höchste aktive Combo aller verbundenen Spieler und steuert zusammen mit dem geglätteten `comboSpinMultiplier` die gemeinsame Ei-Rotation. `comboSpinMultiplier` ist der aktuelle Ist-Wert, nicht nur das Ziel; derselbe Wert wird als `EggBoss.ComboSpeedMult`-Attribut repliziert. `ComboHudClient` zeigt die lokale ComboBar nur bei `combo > 0` und `comboTimeRemaining > 0` sowie sitzend aktiv ohne Interface-Protection; bei Combo oder Restzeit 0 blendet sie aus. Die öffentliche `updateCombo(combo, dmgMult, spinMult, timeLeft, maxTime)`-API ist reine Client-Darstellung und erzeugt keine Server-Autorität. `ComboBar` verwendet wieder `AnchorPoint = (0.5, 1)` und `Position = (0.5, 0, 1, -28)`; die Breite bleibt 46 % des ScreenGui mit Limits 340–640 Pixel. Die späteren Absolute-Fit-/`GetInsetArea`-Erweiterungen und `Fit*`-Diagnoseattribute sind entfernt. Der Owner-Befund zeigte, dass der angedockte Studio **Asset Manager** die Leiste überdeckte; nach dem Schließen war sie vollständig sichtbar. Für Studio-QA müssen untere angedockte Fenster geschlossen oder seitlich verschoben werden.

### `MonetizationCatalog`

```lua
{
  ok = boolean,
  reason = string?,
  offers = {{
    id = string,
    kind = "Product" | "Pass",
    name = string,
    description = string,
    priceRobux = number?,
    configured = boolean,
    owned = boolean,
    visible = boolean,
    available = boolean,
    reason = string?,
    context = string?,
    count = number?,
  }},
  context = table?,
  serverLuckRemaining = number?,
  serverLuckStacks = number?,
  serverLuckCap = number?,
  rarityLuckRemaining = number?,
  rarityLuckStacks = number?,
  rarityLuckCap = number?,
}
```

Genau acht Offers, in `OfferOrder`: `CombatBundle`, `CoinBoost`, `DamageBoost`, `TeamSlotI`, `TeamSlotII`, `AutoTurretMastery`, `ServerLuckBoost`, `RarityLuckBoost`. Alle `StoreId`-Werte sind vorerst **0**; `priceRobux` bleibt unset. `TeamSlotII` muss bei späterer Preisvergabe teurer als `TeamSlotI` sein.

### `HatchResult`

Pflichtfelder: `ok`, `cycleId`, `petId`, `rarity`, `tier`, `variant`, `acquiredAt`, `pityAfter`. Optional: `petUid`, `bossTier`, `damageShare`, `tierPenalty`, `skipReveal`, `slot`, `trait`, `levelUp`, `index`, `revealPosition`. Der optionale `index`-Block enthält `ok`, `petId`, `newCollectionEntry`, `newProgressEntry`, `hatchCount`, `collectionCount`, `progressCount`, `collectionTotal`, `progressTotal` sowie optional `duplicate`.

Für die Lesbarkeit bereits persistierter alter Outbox-Einträge bleiben `submittedTier`, `effectiveTier`, `downAverageProtected`, `protectionPity`, `compensationShards` und `compensationPity` **ausschließlich optional** im Schema. Neue Runden erzeugen diese Down-Average-Felder nicht; es gibt keinen Pool-Ausgleich mehr.

### Weitere Snapshots

- `LeaderboardSnapshot`: optionale `ok`/`reason`-Flags sowie Arrays `sessionDamage`, `totalHatches`, `highestEggTier` aus `{ rank, userId, displayName, value }`.
- `PetIndexSnapshot`: Collection-/Progress-Zähler, `rebirths`, `roundHatches`, `pets` und `milestones`; das frühere `history`-Feld und `petIndexHistoryEntry` sind entfernt. Milestone-Antworten enthalten nur noch Coins/Shards/Gems.
- `QuestSnapshot`: Server-/Reset-Zeit, Perioden, Währungen, `groupOrder` und Quest-Groups mit Rewards als String→Number-Map.
- `FusionResult`: neue UID, `petId`, niedrigste Input-`rarity`, höchstes `tier`, nächste `variant` (`Gold`/`Diamond`/`Rainbow`), optional unanimous `trait`, `acquiredAt`.

## Automatisches Boss-Ei und Rewards

- Jede Runde spawnt serverseitig genau ein gemeinsames zufälliges Ei. Es gibt kein manuelles Einlegen, keinen Ei-Verbrauch, kein Auto-Refill und keinen Co-op-Pool.
- Jeder berechtigte Hatch gibt **10 XP** innerhalb derselben deduplizierten Reward-Mutation wie `totalHatches` und Questfortschritt. Das nächste Level kostet `50 + 10 × (aktuelles Level − 1)` XP; Maximum ist Level 80. Beim v7→v8-Wechsel wird fehlende XP aus lebenslangen Hatches abgeleitet; vorhandene XP bleibt erhalten.
- Die Tier-Wahrscheinlichkeiten werden aus dem Lobby-Level interpoliert:

| Level | T1 | T2 | T3 | T4 | T5 | T6 | T7 | T8 |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 90 | 8 | 2 | 0 | 0 | 0 | 0 | 0 |
| 5 | 70 | 20 | 8 | 2 | 0 | 0 | 0 | 0 |
| 10 | 50 | 25 | 15 | 7 | 3 | 0 | 0 | 0 |
| 20 | 25 | 25 | 20 | 15 | 10 | 5 | 0 | 0 |
| 40 | 10 | 15 | 20 | 20 | 15 | 10 | 6 | 4 |
| 60 | 5 | 10 | 15 | 20 | 20 | 15 | 10 | 5 |
| 80 | 2 | 5 | 10 | 15 | 20 | 20 | 18 | 10 |

- Für das Lobby-Level werden bei 1–2 Spielern alle Level gemittelt, bei 3 der Median verwendet und ab 4 je ein niedrigster und höchster Wert entfernt. `L = min(4, Summe aktiver serverLuck.stacks aller verbundenen Spieler)` multipliziert anschließend die Gewichte der Tiers 2–8 mit `(1 + L)`; Tier 1 bleibt unverändert. Änderungen während eines laufenden Bosses gelten erst beim nächsten Spawn.
- **Safety-Reroll:** Ein Tier ist sicher, wenn seine tatsächlich skalierte Gesamt-HP höchstens `lobbyDps × 180 s` betragen. Wird ein unsicherer Tier gerollt, entfernt der Server unsichere Tiers aus der Gewichtung, normiert die verbleibenden Wahrscheinlichkeiten und rollt erneut. Tier 1 bleibt immer als Fallback erhalten. Die Startkanone besitzt **25 nominale DPS**, jedes ausgerüstete Pet erhöht die Boss-HP um **10 %**.
- **Recovery:** Nach zwei aufeinanderfolgenden gehatchten Runden über **240 Sekunden** wird der nächste Spawn um eine Tier-Stufe gesenkt, mindestens Tier 1. Es gibt keinen starren Spawn-Timer.
- Reward-Tier nach tatsächlichem Schaden: **≥10 %**: +0; **≥5 %**: −1; **≥1 %**: −2; **>0 %**: −3; **0 %**: kein Reward. Minimum Tier 1.
- Nur `RarityLuckBoost` beeinflusst die persönliche Pet-Rarity, maximal +4 aktive eigene Stacks. `ServerLuckBoost` beeinflusst ausschließlich den Boss-Ei-Tier.

## DataStore v9

`defaultData()` enthält `version`, `coins`, `shards`, `gems`, `xp`, `cannon { caliber, fireRate, shellBreaker, autoFire, autoFireSpeed }`, `pets`, `slots { unlocked, equipped }`, `pity`, `totalHatches`, `totalLayerBreaks`, `totalQuestClaims`, `highestEggTier`, `rebirths`, `processedReceipts`, `petIndex`, `quests`, `traitItems`, `rarityShards` und `pendingRewards`.

```lua
monetization = {
  passes = {},
  passStoreIds = {},
  teamSlotsPurchased = 0,
  serverLuck = { expiresAt = 0, stacks = 0 },
  rarityLuck = { expiresAt = 0, stacks = 0 },
}
```

- `MonetizationMath.ensureData` ergänzt und normalisiert die Monetarisierungsfelder, entfernt nicht mehr existierende Pass-IDs und migriert Legacy `passes.TeamSlots = true` auf `teamSlotsPurchased = 2`.
- `PlayerDataMath.migrateV7` löscht ausdrücklich `eggs`, `submittedEggId`, `autoRefill`, `tierShield`, `pityCharm`, `serverLuckUntil`, `starterPackClaimed` und `starterLuckUntil`.
- `PlayerDataMath.migrateV8` ergänzt `xp` additiv. Beim ersten Wechsel von v7 wird fehlende XP aus `totalHatches × 10` abgeleitet; vorhandene XP und alle übrigen Werte bleiben erhalten. Ist `totalHatches` oder diese Legacy-Ableitung nicht endlich, wirft die Migration vor der Zuweisung `InvalidLegacyXpOverflow`; es gibt keine Sättigung auf `xp = 0` und kein neues Precision-Schema. DataManager migriert eine Deep Copy, so dass der UpdateAsync-Fehler zu `readOnly` führt, ohne den durable Originalbestand zu überschreiben. Jeder später berechtigte Hatch erhöht XP um 10 innerhalb derselben deduplizierten Reward-Mutation. Level wird aus XP abgeleitet und bei Rebirth nicht zurückgesetzt. Reale Migration mit Bestandsdaten bleibt UNVERIFIED.
- **v9 Reward-Mutationen und Retry-State-Machine:** `DataManager.updatePlayerAtomic` verwendet `PlayerDataMath.updateAtomic` mit Deep-Copy-Rollback nur für die kritischen Reward-, Index-, Pet-Grant- und Acknowledge-Pfade. Ein Fehler verwirft alle Teilmutationen dieser Mutation. Über die einzelnen Mutationen hinweg läuft der Claim als idempotente State Machine: initialer Pending-/Recovery-Save, Grant-Save bei weiterhin Pending, Acknowledge-Save und erst danach Presentation/externe Events. `finishHatch` claimt nur bei `queueReward == true`. Das ist keine verteilte Transaktion; UID-Deduplizierung verhindert doppelte Spielerdaten-Effekte beim Retry, aber Visuals, Telemetry und Remote-Events können nach einem Abbruch ausgelassen werden und sind nicht exactly-once. `TeamService.validatePetGrant` prüft UID und Pet-Identität bereits vor der Index-Mutation.
- **v9 Legacy-Reparatur + Fail-closed:** `HatchRewardMath.migrateLegacyData` leitet fehlende Pet-/Reward-UIDs deterministisch aus `petId`, `acquiredAt`, Rarity, Tier, Variant und Trait ab. Kollisionen, ungültige Identitäten und mehrdeutige Legacy-Rewards werden vollständig in `petIndex.quarantinedPets` beziehungsweise `petIndex.quarantinedRewards` verschoben, niemals still gelöscht. Beide Quarantänen und `petIndex.history` bleiben stored-only und werden nicht repliziert. `processedRewardCount` wird aus den vorhandenen Markern abgeleitet.
- **Gameplay-Mutationsgrenzen:** `HatchPoolService` prüft `DataManager.assertMutable` vor Layer-Break, Armor-Block, `recordShot` und `recordPetShot`. Nach `saveFailed`/`lockLost` dürfen weder Cannon-/Pet-Schaden noch Weakspot-Hits, Combos, HP oder Damage mutieren; der Pet-Heartbeat erhält über die zentrale `getData`-Sperre keinen neuen Impact-Auftrag. Gesunde Schüsse bleiben unverändert.
- **Calculation-Reads mit Owner-Snapshot-Policy:** `SessionActionMath.canUseLocalSnapshot` erlaubt lokale Daten nur in gesunden Sessions und bei `saveFailed`; `lockLost`, `readOnly` und `releasing` werden auch bei zusätzlich gesetztem `saveFailed` abgelehnt. `DataManager.getCalculationData` gibt im gesunden Fall den lokalen Live-Stand ohne Deep Copy zurück, bei `saveFailed` eine Kopie und in den übrigen Sperrfällen einen Fehler. `DataManager.getDataSnapshot` bleibt eine ebenfalls gesperrte explizite Deep-Copy-API. Lobby-DPS, Level, Pet-Anzahl, DamageBoost, Server-Luck, Shatter und `finishHatch` verwenden `getCalculationData`. Bei `saveFailed` bleibt das bisherige Mixed-Lobby-Verhalten erhalten; nach `lockLost`/`readOnly`/`releasing` werden alte lokale Werte nicht mehr für Skalierung oder Reward-Rolls verwendet. Das ist keine Mutationsfreigabe: `getData`, `assertMutable`, Updates und Receipts bleiben fail-closed.
- **Deferred Reward Entitlement v1 und Lock-Handoff:** Kann `finishHatch` keinen erlaubten Calculation-Stand lesen oder ist der Teilnehmer nicht mehr verbunden, wird kein Reward aus Pool-Caches oder alten Snapshots gerollt. Stattdessen schreibt `DataManager.deferReward` ein noch ungerolltes Entitlement mit `version = 1`, `entitlementId`, `cycleId`, `bossTier`, `tier`, optional `damageShare`/`tierPenalty`, `acquiredAt` und `skipReveal = true` unter `DeferredPlayer_<userId>`; `GameConfig.DataStore.DeferredVersion = 1`. Der Hauptspielstand bleibt **DataStore v9**, `pendingRewards` und `HatchResult` bleiben unverändert. Beim Load unter dem autoritativen Haupt-Lock liest der Handoff den Envelope, sortiert nach `acquiredAt` und ID, rollt fehlende UIDs aus dem durable Hauptstand und einer regressionsfreien `pityCursor`-Kette, speichert sie in `pendingRewards` und entfernt die Entitlements erst nach erfolgreichem Haupt-Save. Bereits pending/verarbeitete/vorhandene UIDs werden nicht erneut gerollt. Ein Fehler vor dem Haupt-Save lässt das Entitlement bestehen; nach einem Abbruch zwischen Haupt-Save und Bestätigung verhindert die UID-Deduplizierung einen Doppel-Grant. Zwei Keys sind **keine atomare verteilte Transaktion**; dies ist eine idempotente Retry-State-Machine, nicht exactly-once für Visuals, Telemetry oder Remote-Events. Ungültige Entitlements bleiben mit Warnung erhalten. Schreib-/Bestätigungsfehler behalten server-lokale Kopien für Retry; diese Kopien und der Studio-Memory-Modus sind keine verteilte durable Queue. Die Architektur **Variante A – separate Warteliste über `DeferredPlayer_`** wurde erst am **2026-12-31T19:56:20Z** freigegeben, nicht rückwirkend; Implementierung und Owner-QA bleiben offen. Die Freigabe umfasst keinen Merge und keine produktive Migration. Echte Lock-Fencing-, Rejoin-, Absturz- und Multiplayer-Timings bleiben **UNVERIFIED**.
- **In-flight-Rolls und Pending-Pity-Cursor:** Beginnt ein Roll healthy und tritt vor oder während des Reward-Saves `lockLost`, `readOnly` oder `releasing` ein, wandelt `DataManager.queueReward` den Roll über `RewardRollMath.fromReward` in ein ungerolltes Entitlement mit derselben UID um. Matching lokale Pending-/Offline-Kopien werden nur bei identischer UID, `cycleId` und `acquiredAt` verworfen; es entsteht kein fertiger Offline-Reward. Das erlaubte `saveFailed`-Verhalten bleibt unverändert. Vor jedem Deferred-Roll migriert der Handoff vorhandene Pending-Rewards und normalisiert Equipment/Index. Der `pityCursor` folgt dann dem letzten Pending-Reward in FIFO-/Claim-Reihenfolge: Bei durable Pity 17 und Pending `pityAfter = 18` wird der nächste Common-Reward mit Pity 18 gerollt und erhält `pityAfter = 19`. Ohne endlichen Pending-Wert gilt der durable Pity-Stand; mehrere Entitlements und Retries verwenden dieselbe UID-Kette ohne Duplikate. After-write-Tests mit einem neueren fremden DataStore-Stand verwenden diesen Fremdstand autoritativ; mehrdeutige After-Write-Ergebnisse ohne neueren Fremdstand bleiben **UNVERIFIED**.
- **Retention-Policy „Messen + kompakt“ gewählt, konkrete Zahl offen:** `PetIndexConfig.MaxProcessedRewards = 4096` sperrt weiterhin neue Reward-Marker ab Erreichen der Grenze mit `RewardRetentionLimit`; der neue Reward bleibt pending und bereits verarbeitete Retry-UIDs können weiterhin heilen. Es wird kein alter Marker evikt und kein größerer Legacy-Bestand abgeschnitten. Pending-, Quarantäne-, Deferred-Entitlements und server-lokale Offline-Daten können weiter wachsen. Das [Messprotokoll](../docs/audits/reward_retention_2026-12-31.md) und die [R2-Owner-Vorlage](../docs/audits/reward_retention_proposal_2026-12-31.md) vergleichen die aktuelle Full-UID-Map lokal mit einem Full-UID-Array und einer reversiblen 128-Bit-Base64URL-Darstellung samt Full-UID-Fallback. Alle Werte sind lokale JSON-Schätzwerte, keine Roblox-Messungen. Die bedingten 5120 Marker und R2 sind **weder freigegeben noch implementiert**; finale Zahl und Migration brauchen eine ausdrückliche Owner-Freigabe sowie echte Testkopien. DataStore v9 und `DeferredPlayer_` bleiben unverändert, es gibt keine neuen Keys, Eviction, Legacy-Truncation oder XP-Kappung. Bis zur konkreten Zahl, Umsetzung und QA bleibt Retention ein **Merge-Blocker**; reale Bytegrößen und Quotas sind UNVERIFIED.
- **Serielle, revisionssichere Sessions:** `SessionActionMath` serialisiert Saves, Reward-Enqueues und Release pro Spieler in einer FIFO. Jeder Save-Auftrag erfasst seine `targetRevision` beim Aufruf; `findPending` koalesziert nur mit einem Auftrag, der diese Revision abdeckt. Snapshots entstehen erst bei der Verarbeitung und enthalten `session.revision`; `savePlayer` bestätigt erst bei `persistedRevision >= targetRevision`. Eine neuere Mutation erzeugt einen abgedeckten Folgesave, ohne Reward-/Release-FIFO zu verändern. Fehlende Sessions melden `false`; jeder produktive Save verlangt exakte Lock-Ownership über `session.id`. `saveFailed` sperrt produktive Mutationen bis zum Recovery-Save, `lockLost` zusätzlich Saves und Rollback; `releasing` sperrt neue Mutationen. `getData` und `assertMutable` verwenden dieselbe Sperre, damit auch lesende Normalize-Pfade keinen gesperrten Stand verändern. Eine ältere, noch nicht gestartete Reward-Action darf `SessionReleasing` nur dann umgehen, wenn die Release-Action nachweislich hinter ihr in derselben FIFO steht; sie wird vor dem finalen Snapshot durable. Spätere Rewards bleiben hinter dem Release und laufen nach einem erfolgreichen Release offline. Read-only-Loads blockieren Mutation und Save und trennen vor dem Attach mit einer englischen Meldung. Ein fehlgeschlagener finaler Save oder Lock-Release hält die Session als `orphaned` für Retry und meldet `false`; Rejoin stellt den Save wieder her und bricht den Retry ab. Lock-Verlust erzeugt keine endlose automatische Release-Retry-Schleife.
- **Pets, Slots, Währungen, Quests, Index-Daten, Trait-Items, Rarity-Shards, Receipts und bestehende `pendingRewards` bleiben erhalten.** Vorhandene `petIndex.history`-Legacy-Rohdaten bleiben ebenfalls wertgleich einschließlich unbekannter Felder als dormanter stored-only Bestand erhalten; sie werden nicht repliziert, angezeigt, normalisiert oder neu geschrieben. Bereits claimed Index-Meilensteine werden nicht nachträglich vergütet.
- Offline-Rewards werden nach dem Load-Migrate in `pendingRewards` eingefügt; danach laufen Variantennormalisierung, Legacy-Reparatur, Equipment-Normalisierung und beim späteren Grant erneut die Reward-Prüfungen. Offline-Writes entfernen abgelaufene Locks vor dem Enqueue. Die server-lokale Recovery-Kopie wird erst nach einem Save ihrer Merge-Revision entfernt, nicht bereits beim lokalen Merge. Nur die übernommenen Einträge werden gelöscht; neue Kopien bleiben erhalten. Dieselbe FIFO entscheidet zwischen Online-Session und Offline-Datenbankpfad. Die Kopie ist keine verteilte durable Queue und kann bei einem Prozessabsturz verloren gehen. Echte DataStore-Locks, Fehler und Rejoin-Races bleiben **UNVERIFIED**.
- Bereits ausgerollte Offline-Rewards verwenden weiterhin die bestehende Pending-/Offline-Recovery. Nicht mehr verbundene oder nach `lockLost`/`readOnly`/`releasing` gesperrte Teilnehmer erhalten stattdessen ein ungerolltes Deferred-Entitlement; Pool-Caches für Pity oder Rarity-Luck werden nicht als autoritativer Roll-Ersatz verwendet. Server-Luck wird nicht als persönlicher Rarity-Bonus übernommen.
- Rebirth erzeugt keine Eier mehr und löscht die neuen Monetarisierungsfelder nicht.

- **Retention-Entscheidung 2027-01-01:** R2 ist ausschließlich ein Zielkandidat. Vor echten, ausdrücklich freigegebenen Testkopien gibt es keine R2-Implementierung und keine Kapazitätserhöhung; `MaxProcessedRewards = 4096`, DataStore v9 und `DeferredPlayer_` bleiben unverändert. Gemessen werden müssen UID-Mix, serialisierte Bytegrößen und Luau-/synthetische Kosten. Bei Legacy-lastigem Bestand ist ein Full-UID-Array mit Runtime-Index zu prüfen. Keine Eviction, Legacy-Truncation, XP-Kappung oder neuen Keys.

## Laufzeit- und Release-Entscheidungen 2027-01-01

- `default.project.json` setzt `Lighting.Technology` ausdrücklich auf `Voxel`; der Built-Place serialisiert das Enum als `1`. Andere Lighting-Werte und die visuelle Abnahme bleiben unverändert beziehungsweise offen.
- **Gameplay-Audio 2027-01-01:** `AudioService` spielt Impact `9118628948`, Kristall `9126073011`, Weakspot `9126072433` und Hatch `1836370118` über getrennte Pools mit den Caps **6/4/4/1**, den Owner-Volumes **0,35/0,45/0,55/0,70** und 250 Studs Reichweite. `presentHitEffect` bleibt hinter der Prüfung auf akzeptierten positiven Schaden; **Weakspot hat Vorrang**, andernfalls ersetzt `Cryo` den Impact durch den Kristall-Ping. Cannon- und Pet-Pfade verwenden denselben einen Hit-Aufruf; die Fanfare ertönt über `presentHatchCelebration` **genau einmal pro abgeschlossenem Boss-Zyklus**, nicht pro Spieler-Reward. Abgelehnte oder gesperrte Schüsse erzeugen keinen Sound. Das Pool-Reset stoppt descendant `Sound`-Instanzen vor dem Unparenting; `Ended` gibt Einträge generation-sicher frei. Presentation-Fehler werden getrennt abgefangen und verändern keine HP-, Reward- oder Save-Regeln. Es gibt kein neues Remote und keine DataStore-Änderung; `GameplayAudio_…` gehört clientseitig zum SFX-Kanal. Combo- und Turret-Audio bleiben unverändert. Reale Wiedergabe und Geräte-QA bleiben **UNVERIFIED**.
- `GameConfig.Music.Enabled = true` aktiviert die offiziellen APMOfficial-Tracks **Simply Marimba `1840485563`** und **Happy Song `1843403987`** in dieser Reihenfolge bei Volume 0,35. `MusicClient.init` behält den ausdrücklichen `Enabled ~= true`-Guard, erzeugt clientseitig genau einen Sound pro Track und sequenziert über natürliche `Ended`-Events ohne Looped-Sounds oder neue Remotes. Die Roblox-APM-Lizenz ist royalty-free für die Nutzung auf der **Roblox-Plattform**, einschließlich der dort genannten Track-Grenze und Nutzungsbeschränkungen; sie ist keine Freigabe für separate Downloads oder Nutzung außerhalb Roblox. Die früheren DistroKid-IDs und die vier abgelehnten Effekt-IDs sind nicht mehr konfiguriert. Reale Asset-Verfügbarkeit, Wiedergabe und Geräte-QA bleiben **UNVERIFIED**.
- Der Owner wählt **„Geschlossener Test zuerst“**: Nach Rechtenachweisen, grüner CI für den exakten Head und minimalen kritischen Smoke-Tests darf ein privater Test mit deaktiviertem Shop, benannten Testern, Feedback-Kanal und Rollback-Plan laufen. Er ersetzt nicht die vollständige Studio-/Geräte-QA. Öffentlicher Release erst nach vollständiger Checkliste, restlicher QA, Retention-/Deferred-Abnahme, `ready=true blocked=0` und ausdrücklicher Owner-Freigabe.

## Store-Wirkungen v2

| Offer | Typ | Wirkung |
| --- | --- | --- |
| `CombatBundle` | Pass | +50 % Layer-Break-Coins und +50 % eigener Kanonen-/Pet-Schaden |
| `CoinBoost` | Pass | +50 % Layer-Break-Coins |
| `DamageBoost` | Pass | +50 % eigener Kanonen-/Pet-Schaden |
| `TeamSlotI` | Product | erster noch gesperrter Zusatz-Sockel von 9/10 |
| `TeamSlotII` | Product | zweiter noch gesperrter Zusatz-Sockel; sequenziell und später teurer |
| `AutoTurretMastery` | Pass | Auto-Schaden und Feuerrate von 80 % auf 100 % |
| `ServerLuckBoost` | Product | +1 Boss-Ei-Luck und +15 Minuten pro Kauf |
| `RarityLuckBoost` | Product | +1 persönliche Rarity-Luck und +15 Minuten pro Kauf |

Bundle und Einzel-Pässe stapeln nicht pro Kategorie. Redundante Pass-Käufe werden serverseitig abgelehnt. Gratis-Sockel 9/10 über Rebirth 4/6 bleiben erhalten; gekaufte Stufen füllen nur noch gesperrte Sockel. Alte Offers und ihre Receipt-Zweige sind entfernt.

## Synchronisationsprüfung

`tests/RemoteSchemas.spec.lua` prüft Validator und vollständige Registry. `tests/RemoteWiringManifest.lua`, `scripts/validate_remote_wiring.py` und `scripts/validate_boss_egg_v7.py` gleichen Registry, Server-Guards, Clients, Store und Built-Place ab. Bei jeder Remote- oder Payload-Änderung müssen dieses Dokument, `RemoteSchemas.lua`, beide Client-/Server-Seiten und die Tests gemeinsam aktualisiert werden.

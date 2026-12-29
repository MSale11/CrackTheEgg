# Egg-Tiers, automatische Boss-Runden & Studio-Assets

Status: **acht echte Ei-Meshes, 42 Tierarten und automatische Zufalls-Runden mit DataStore v7**. Es gibt seit v7 kein Ei-Inventar und kein manuelles Einlegen mehr. `docs/GDD.md` definiert die aktuelle Runde; `docs/GDD.prev.md` bleibt als historische Fassung unverändert.

## Quellen und Scope

Die Eier stammen aus [`assets/studio-import/EGG.rbxm`](../assets/studio-import/EGG.rbxm), exportiert aus dem Owner-verlinkten [Cute Low Poly Egg Pack](https://create.roblox.com/store/asset/107198006651710/Cute-Low-Poly-Egg-Pack-8-Pet-Simulator-Hatchable). Die Tiere stammen aus [`assets/studio-import/ANimals.rbxm`](../assets/studio-import/ANimals.rbxm) und dem [Animals Pack 100+](https://create.roblox.com/store/asset/115938450122568/Animals-Pack-100).

Mesh- und Textur-IDs wurden aus den Exporten ausgelesen, nicht erfunden. Zur Laufzeit werden keine Pack-URLs über `InsertService` geladen. **Boss-Ei-Tier und Pet-Rarity bleiben getrennte Systeme:** Der zufällige Boss-Tier bestimmt Egg-Optik, Boss-HP, Layer und den Ausgangswert für persönliche Rewards; Common/Rare/Epic/Legendary/Mythic/Godly wird pro Hatch über die separate Rarity-Formel ausgewürfelt.

## Verbindliche Tier-Zuordnung

| Tier | Stabile `EggId` | Anzeigename | Exportmodell | Mesh-ID | Textur-ID | Basis-HP | Layer | Coins gesamt | Shards gesamt |
| ---: | --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | `BasicEgg` | Common | `Oeuf_Commun` | 73698679735087 | 72214809550748 | 240 | 3 | 120 | 0 |
| 2 | `WaterEgg` | Rare | `Oeuf_Rare` | 81102829400200 | 111811475711276 | 600 | 4 | 270 | 3 |
| 3 | `IceEgg` | Ice | `Oeuf_Glace` | 96263780884503 | 84178398369471 | 1.500 | 5 | 720 | 8 |
| 4 | `FireEgg` | Fire | `Oeuf_Epique` | 108172811148597 | 83363892111996 | 3.600 | 6 | 1.800 | 20 |
| 5 | `MagmaEgg` | Magma | `Oeuf_Lave` | 106178745427951 | 105625012352465 | 8.000 | 8 | 3.750 | 40 |
| 6 | `HeartEgg` | Legendary | `Oeuf_Legendaire` | 117902134351148 | 101508288070761 | 16.000 | 9 | 7.500 | 80 |
| 7 | `StarEgg` | Mythic | `Oeuf_Mythique` | 128538734094841 | 110941875621754 | 32.000 | 10 | 15.000 | 160 |
| 8 | `GalaxyEgg` | Galaxy | `Oeuf_Galaxie` | 89281756813895 | 124760326483215 | 64.000 | 11 | 30.000 | 320 |

Die sichtbaren Anzeigenamen folgen der englischen UI-Regel; `Style` und `ModelName` bleiben die unveränderten Export-IDs aus `src/shared/EggTiers.lua`. Alle exportierten Eier haben nahezu dieselbe native Größe von rund **2,56 × 3,30 × 2,56**. `GameConfig.Coop.MaxTier = 8` und `BossEggConfig.MaxTier = 8` begrenzen die Tier-Werte.

### HP- und Layer-Reward-Staffel

Bei `n` Layern lautet das HP-Gewicht der Schicht `i`: **`i / (n × (n + 1) / 2)`**. Die Gewichte steigen linear und summieren sich auf 1. `BaseHP`, die tatsächlichen Gesamt-HP inklusive Spieler-/Pet-Skalierung und damit der DPS-Cap bleiben unverändert; nur die Verteilung auf mehr Schichten ändert sich.

Die Coin-Werte steigen je Tier streng an. Shards sind nicht fallend und erhalten bei jedem Tier mit Shard-Budget einen zusätzlichen Bonus auf der letzten Schicht. Die bisherigen **Coin- und Shard-Gesamtsummen pro Ei bleiben erhalten**. Greed, Rebirth und Monetarisierung multiplizieren die Coins weiterhin pro Layer-Break wie bisher.

| Tier | Coins pro Layer (1 → letzte) | Shards pro Layer (1 → letzte) |
| ---: | --- | --- |
| 1 | 20 / 40 / 60 | 0 / 0 / 0 |
| 2 | 27 / 54 / 81 / 108 | 0 / 0 / 1 / 2 |
| 3 | 48 / 96 / 144 / 192 / 240 | 0 / 1 / 2 / 2 / 3 |
| 4 | 86 / 171 / 257 / 343 / 429 / 514 | 1 / 2 / 3 / 4 / 4 / 6 |
| 5 | 104 / 208 / 313 / 417 / 521 / 625 / 729 / 833 | 1 / 2 / 3 / 4 / 6 / 7 / 8 / 9 |
| 6 | 167 / 333 / 500 / 667 / 833 / 1.000 / 1.167 / 1.333 / 1.500 | 2 / 4 / 5 / 7 / 9 / 11 / 12 / 14 / 16 |
| 7 | 273 / 545 / 818 / 1.091 / 1.364 / 1.636 / 1.909 / 2.182 / 2.455 / 2.727 | 3 / 6 / 9 / 12 / 15 / 17 / 20 / 23 / 26 / 29 |
| 8 | 455 / 909 / 1.364 / 1.818 / 2.273 / 2.727 / 3.182 / 3.636 / 4.091 / 4.545 / 5.000 | 5 / 10 / 15 / 19 / 24 / 29 / 34 / 39 / 44 / 48 / 53 |

**Tier-1-Beispiel:** Solo entstehen weiterhin 2.400 Gesamt-HP, jetzt als **400 / 800 / 1.200 HP**. Die Belohnung lautet exakt **20 / 40 / 60 Coins** bei weiterhin insgesamt 120 Coins und 0 Shards.

## Automatische Zufalls-Runde

`HatchPoolService.startCycle` rollt bei jeder neuen Runde genau ein gemeinsames Ei über `BossEggMath.rollTier`. Es gibt keinen `SubmitEgg`-Remote, keine Ei-Bestände, kein `submittedEggId`, kein Auto-Refill und keinen Co-op-Pool-Durchschnitt mehr.

Die Basisverteilung beträgt **80 % Tier 1** und **20 % für Tier 2–8**, darin linear absteigend:

```text
Tier 1 = 80 %
Tier 2 = 5 %
Tier 3 = 4,285714 %
Tier 4 = 3,571429 %
Tier 5 = 2,857143 %
Tier 6 = 2,142857 %
Tier 7 = 1,428571 %
Tier 8 = 0,714286 %
```

`ServerLuckBoost` erhöht beim Spawn die Gewichte der Tiers 2–8 mit `1 + L`, während Tier 1 unverändert bleibt. `L` ist die Summe der aktiven Server-Luck-Stacks aller verbundenen Spieler, maximal **+4**. Das laufende Ei ändert sich nicht nachträglich; neue Werte gelten ab der nächsten Runde. Details und Beispiele stehen in [`monetization_v1.md`](monetization_v1.md).

### Verbindlicher DPS-Cap

Nach dem Luck-Roll begrenzt `HatchPoolService.startCycle` das Ei anhand der aktuellen nominalen DPS. Pro Spieler berechnet der Server **manuelle Turret-DPS = Kaliber-Schaden / FireRate-Cooldown** plus die DPS aller gültigen, freigeschalteten und eindeutig ausgerüsteten Pets. Tier, Rarity, Variante und Overclock fließen über `PetCombatMath.calculateStats` ein; permanente Rebirth- und Damage-Boosts multiplizieren beide Anteile. Weakspot-, Element-, Armor-Crack-, Shatter- und sonstige situative oder Team-Boni sind nicht enthalten. Die HUD zeigt diesen persönlichen Wert als grüne **`/sec`**-Anzeige direkt unter GEMS.

Für den Cap werden die persönlichen Werte aller Teilnehmer **summiert**, nicht gemittelt. Für jeden Tier berechnet `BossMath.getTotalHP` dieselbe gerundete Gesamt-HP wie die anschließende Layer-Erzeugung, einschließlich Spielerzahl und ausgerüsteter Pet-Anzahl. Es gilt:

```text
Budget = Lobby-DPS × BossEggConfig.DpsTargetSeconds (60)
dpsTierCap = höchster Tier mit skalierter Gesamt-HP <= Budget
spawnTier = min(Luck-Roll, dpsTierCap), mindestens Tier 1
```

Tier 1 bleibt auch bei einem zu kleinen Budget erlaubt. Der Cap wird beim Spawn eingefroren; Equip-, Pass-, Rebirth- und Luck-Änderungen während des laufenden Bosses verändern weder sein Tier noch seine HP und gelten erst für die nächste Runde. `StateChanged` repliziert `dps`, `lobbyDps`, `dpsTierCap` und `dpsTargetSeconds` über den vorhandenen State-Vertrag.

## Persönliche Reward-Tiers

Nur Teilnehmer mit tatsächlichem Schaden erhalten ein Pet. Bei mindestens 10 % Schadensanteil bleibt der Boss-Tier erhalten; bei 5–<10 % gilt −1 Tier, bei 1–<5 % −2 und bei >0–<1 % −3. Der Reward-Tier wird auf mindestens 1 begrenzt. Die Pet-Art kommt aus dem Lootpool dieses persönlichen Reward-Tiers. Die Rarity wird davon getrennt über Pity und höchstens vier persönliche `RarityLuckBoost`-Stacks bestimmt; Server-Luck wirkt nicht auf Rarity.

## DataStore-Migration v6 → v7

`GameConfig.Version` ist **7**. `DataManager` führt die vorhandenen Slot-, Equipment-, Varianten-, Item-, Index- und Quest-Migrationen weiter aus und ergänzt:

- `MonetizationMath.ensureData` für Pass-IDs, zwei TeamSlot-Kaufstufen sowie persistente Server-/Rarity-Luck-Einträge mit `expiresAt` und `stacks`.
- `PlayerDataMath.migrateV7` löscht ausdrücklich `eggs`, `submittedEggId`, `autoRefill`, `tierShield`, `pityCharm`, `serverLuckUntil`, `starterPackClaimed` und `starterLuckUntil`.
- Alte Ei-IDs und Bestände werden **nicht** mehr auf neue Ei-Bestände migriert, weil das Ei-Inventar vollständig entfallen ist.
- Pets, Slots, Coins, Cannon-Upgrades, Quests, Index-Daten, Receipts und bereits offene `pendingRewards` bleiben erhalten.
- Die Variantenmigration Base/Gold/Diamond/Rainbow umfasst weiterhin Inventar und Pending-Rewards und läuft nach dem Einfügen von Offline-Rewards erneut.

Die echte Migration mit vorhandenen Produktivdaten und Rejoin bleibt eine separate Abnahme.

## Ei-Visual-Vertrag

`AssetFactory.createEggShell(layer, scale, egg)` erzeugt für konfigurierte Eier über `AssetService:CreateMeshPartAsync` ein echtes `MeshPart` und setzt die zur Laufzeit änderbare `TextureContent`. Pro aktivem Boss-Layer wird genau ein Ei-Mesh erzeugt. Mesh-Templates werden lazy gecacht und geclont; ein prozeduraler Fallback bleibt für Ladefehler erhalten.

`BossMath.getLayerScale` erhält die bisherigen Schritte bis zu fünf Layern und reduziert den Schritt bei höheren Layer-Anzahlen nur so weit, dass die innerste Schicht mindestens **0.8** beträgt; Layer 11 bleibt damit positiv skalierbar. `EggBoss` und die Layer-Modelle replizieren `EggId`, `EggTier`, `EggName`, `EggStyle`, `EggModel` und `AssetStatus`. `ShellLayer_1`–`ShellLayer_11`, `PrimaryPart`, `Boss_WeakspotAnchor`, `Boss_CorePetAnchor` und die serverseitige Layer-Sichtbarkeit bleiben verbindlich. `StateChanged` enthält zusätzlich `bossLuck`, `bossLuckCap`, `dps`, `lobbyDps`, `dpsTierCap`, `dpsTargetSeconds`, `damageShare`, `rewardTier` und `rewardTierPenalty`. Es gibt keinen Debug-Button zum Einlegen mehr.

## Animal-Lootpols und Darstellung

Die 42 Tierarten sind anhand ihres exportierten Bounding-Volumes aufsteigend sortiert. Tier 1–7 enthält je fünf Arten, Tier 8 sieben. Die Pools sind disjunkt; neue Hatches verwenden ausschließlich diese Animal-IDs. Die elf Pup-Pets bleiben nur als Legacy-Bestand lesbar.

Pro sichtbarem Animal-Pet clont `AssetFactory.createPet` das Template der persistenten Variante Base/Gold/Diamond/Rainbow. Die sechs Rarities bestimmen Drops und Stats, nicht die Modellvariante. Hamster und Crab erhalten fehlende Stufen prozedural; Snail stoppt bei Diamond. Die Idle-Bewegung ist ausdrücklich prozedural, weil der Export keine Animation-Tracks enthält. Details stehen in [`animal_variants_v1.md`](animal_variants_v1.md) und [`animal_catalog_v1.md`](animal_catalog_v1.md).

## Verifikation und offene Abnahme

`tests/EggTiers.spec.lua` prüft die acht Asset-Zuordnungen, Layer-Summen, HP-/Reward-Werte und Legacy-Pets. `tests/BossEggMath.spec.lua` prüft die Verteilung, Luck-Cap, Roll-Grenzen, 60-Sekunden-DPS-Cap und Damage-Reward-Staffeln. `tests/BossMath.spec.lua` sichert identische Cap-/Layer-HP, `tests/PetCombatMath.spec.lua` die gültig ausgerüstete Pet-DPS und `tests/CannonConfig.spec.lua` die DPS-erhaltende Turret-Kurve. `tests/PlayerDataMath.spec.lua` prüft die v7-Löschung und den Erhalt von Pets/Pending-Rewards. `scripts/validate_boss_egg_v7.py` validiert zusätzlich die 3–11-Layer-Staffel, lineare HP-Gewichte, streng steigende Coins, Final-Shard-Boni und unveränderte Budgets numerisch sowie DPS-Cap-, State- und HUD-Verdrahtung statisch und nach dem Rojo-Build im Place.

Offen bleiben die Sichtprüfung aller Eier, Tierarten, Varianten und VFX in Roblox Studio, echte DataStore-Migration v6 → v7 und Rejoin, Mesh-/Textur-Darstellung auf Desktop und Mobile sowie Instance Count, Speicher und FPS mit 1/2/4/8 Spielern.

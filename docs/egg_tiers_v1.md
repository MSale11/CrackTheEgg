# Egg-Tiers, automatische Boss-Runden & Studio-Assets

Status: **acht echte Ei-Meshes, 42 Tierarten und levelbasierte Boss-Runden mit DataStore v9**. Es gibt seit v7 kein Ei-Inventar und kein manuelles Einlegen mehr. `docs/GDD.md` definiert die aktuelle Runde; `docs/GDD.prev.md` bleibt als historische Fassung unverändert.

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

Bei `n` Layern lautet das HP-Gewicht der Schicht `i`: **`i / (n × (n + 1) / 2)`**. Die Gewichte steigen linear und summieren sich auf 1. `BaseHP` und die Verteilung auf mehr Schichten ändern sich nicht; die tatsächlichen Gesamt-HP inklusive Spieler-/Pet-Skalierung bilden weiterhin die Grundlage des Safety-Budgets. Seit v8 erhöht jedes ausgerüstete Pet die HP um **10 %** statt zuvor 25 %.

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

## Levelbasierte Boss-Runde

`HatchPoolService.startCycle` rollt bei jeder neuen Runde genau ein gemeinsames Ei. Es gibt keinen `SubmitEgg`-Remote, keine Ei-Bestände, kein `submittedEggId`, kein Auto-Refill und keinen Co-op-Pool-Durchschnitt mehr.

Jeder berechtigte Hatch vergibt **10 XP** in derselben deduplizierten Mutation wie `totalHatches` und Questfortschritt. Für das nächste Level werden `50 + 10 × (aktuelles Level − 1)` XP benötigt; das Maximum ist **Level 80**. Beim ersten v7→v8-Load wird fehlende XP aus `totalHatches × 10` abgeleitet, damit Bestandsspieler ihren Fortschritt behalten; vorhandene XP wird nicht überschrieben. XP und Level bleiben bei Rebirth erhalten.

Die Wahrscheinlichkeiten für Tier 1–8 werden aus dem Lobby-Level linear interpoliert:

| Level | T1 | T2 | T3 | T4 | T5 | T6 | T7 | T8 |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 90 | 8 | 2 | 0 | 0 | 0 | 0 | 0 |
| 5 | 70 | 20 | 8 | 2 | 0 | 0 | 0 | 0 |
| 10 | 50 | 25 | 15 | 7 | 3 | 0 | 0 | 0 |
| 20 | 25 | 25 | 20 | 15 | 10 | 5 | 0 | 0 |
| 40 | 10 | 15 | 20 | 20 | 15 | 10 | 6 | 4 |
| 60 | 5 | 10 | 15 | 20 | 20 | 15 | 10 | 5 |
| 80 | 2 | 5 | 10 | 15 | 20 | 20 | 18 | 10 |

Für den Lobby-Durchschnitt werden bei 1–2 Spielern alle Level gemittelt, bei 3 der Median verwendet und ab 4 je ein niedrigster und höchster Wert entfernt. `ServerLuckBoost` multipliziert danach die Gewichte der Tiers 2–8 mit `1 + L`, maximal **+4**; Tier 1 bleibt unverändert. Details stehen in [`monetization_v1.md`](monetization_v1.md).

### Safety-Reroll und Recovery

Pro Spieler berechnet der Server weiterhin die nominale DPS aus manueller Turret und gültig ausgerüsteten Pets inklusive permanenter Boosts, ohne situative Boni. Die Startkanone hat jetzt **25 DPS**. Die persönlichen Werte aller Teilnehmer werden für das Safety-Budget summiert.

Ein gerollter Tier ist sicher, wenn seine mit Spielern und Pets skalierte Gesamt-HP höchstens **`Lobby-DPS × 180 Sekunden`** betragen. Bei einem unsicheren Roll entfernt der Server unsichere Tiers aus der Gewichtung, normiert die übrigen Wahrscheinlichkeiten und rollt erneut. Tier 1 bleibt immer als Fallback möglich. Der frühere harte `min(Roll, DPS-Cap)` ist damit ersetzt; starke Lobbys werden nicht mehr allein durch denselben Cap auf niedrige Tiers begrenzt.

Nach **zwei aufeinanderfolgenden Runden über 240 Sekunden** wird der nächste Spawn um eine Tier-Stufe gesenkt, mindestens Tier 1. Es gibt keinen starren Spawn-Timer. Spawn- und Clear-Zeiten werden über die lokale Telemetry als `cycle_started` und `cycle_finished` protokolliert. Equip-, Pass-, Rebirth- und Luck-Änderungen während eines laufenden Bosses gelten weiterhin erst für die nächste Runde.

Die HUD zeigt persönliche DPS und darunter **Level samt XP-Fortschritt**. `StateChanged` repliziert außerdem Lobby-Level, ursprünglichen Roll, Safety-Cap und Recovery-Status; F3 enthält dieselben Diagnosewerte.

## Persönliche Reward-Tiers

Nur Teilnehmer mit tatsächlichem Schaden erhalten ein Pet. Bei mindestens 10 % Schadensanteil bleibt der Boss-Tier erhalten; bei 5–<10 % gilt −1 Tier, bei 1–<5 % −2 und bei >0–<1 % −3. Der Reward-Tier wird auf mindestens 1 begrenzt. Die Pet-Art kommt aus dem Lootpool dieses persönlichen Reward-Tiers. Die Rarity wird davon getrennt über Pity und höchstens vier persönliche `RarityLuckBoost`-Stacks bestimmt; Server-Luck wirkt nicht auf Rarity.

## DataStore-Migrationen

### Bestand v6 → v7

Für die ältere Migration galt `GameConfig.Version = 7`. `DataManager` führt die vorhandenen Slot-, Equipment-, Varianten-, Item-, Index- und Quest-Migrationen weiter aus und ergänzte:

- `MonetizationMath.ensureData` für Pass-IDs, zwei TeamSlot-Kaufstufen sowie persistente Server-/Rarity-Luck-Einträge mit `expiresAt` und `stacks`.
- `PlayerDataMath.migrateV7` löscht ausdrücklich `eggs`, `submittedEggId`, `autoRefill`, `tierShield`, `pityCharm`, `serverLuckUntil`, `starterPackClaimed` und `starterLuckUntil`.
- Alte Ei-IDs und Bestände werden **nicht** mehr auf neue Ei-Bestände migriert, weil das Ei-Inventar vollständig entfallen ist.
- Pets, Slots, Coins, Cannon-Upgrades, Quests, Index-Daten, Receipts und bereits offene `pendingRewards` bleiben erhalten.
- Die Variantenmigration Base/Gold/Diamond/Rainbow umfasst weiterhin Inventar und Pending-Rewards und läuft nach dem Einfügen von Offline-Rewards erneut.

Die echte Migration mit vorhandenen Produktivdaten und Rejoin bleibt eine separate Abnahme.

### Migration v7 → v8 und aktueller Stand v9

`GameConfig.Version` ist jetzt **9**. `PlayerDataMath.migrateV8` ergänzte `xp` additiv und leitete fehlende XP beim ersten Wechsel aus `totalHatches × 10` ab; vorhandene XP wird nicht überschrieben. v9 ergänzt atomare Reward-Mutationen, kollisionsgeprüfte Legacy-UID-Reparatur/Quarantäne, Fail-closed-Retention und serielle Save-/Release-Verarbeitung. Pets, Slots, Coins, Shards, Gems, Cannon-Upgrades, Quests, Index-Daten einschließlich dormanter Legacy-Rohdaten, Receipts und Pending-Rewards bleiben erhalten. Jeder später berechtigte Hatch erhöht XP um 10 in derselben atomaren Reward-Mutation; Rebirth setzt XP nicht zurück. Die echte Migration bis v9 und Rejoin bleiben externe Abnahme.

## Ei-Visual-Vertrag

`AssetFactory.createEggShell(layer, scale, egg)` erzeugt für konfigurierte Eier über `AssetService:CreateMeshPartAsync` ein echtes `MeshPart` und setzt die zur Laufzeit änderbare `TextureContent`. Pro aktivem Boss-Layer wird genau ein Ei-Mesh erzeugt. Mesh-Templates werden lazy gecacht und geclont; ein prozeduraler Fallback bleibt für Ladefehler erhalten.

`BossMath.getLayerScale` folgt dem Matroschka-Prinzip mit `BaseLayerCount = 3`, `BaseLayerScale = 2.5`, `LayerScaleStep = 0.1` und `MinLayerScale = 2.3`. Tier 1 verwendet **2,5 / 2,4 / 2,3**; sein Layer 3 bleibt das unverändert kleinste Innen-Ei aller Tiers. Jeder höhere Tier besitzt genau eine zusätzliche äußere Schale, während alle bisherigen Größen um einen Index nach innen wandern und innen weiterhin bei **2,3** enden. `EggBoss` und die Layer-Modelle replizieren `EggId`, `EggTier`, `EggName`, `EggStyle`, `EggModel` und `AssetStatus`. `ShellLayer_1`–`ShellLayer_10`, `PrimaryPart`, `Boss_WeakspotAnchor`, `Boss_CorePetAnchor` und die serverseitige Layer-Sichtbarkeit bleiben verbindlich. Der Core-Anker folgt beim Layer-Wechsel der jeweils sichtbaren Schale. `StateChanged` enthält zusätzlich `bossLuck`, `bossLuckCap`, `dps`, `lobbyDps`, `lobbyLevel`, `level`, `xp`, `levelXp`, `nextLevelXp`, `levelMaxReached`, `safetyTierCap`, `safetyTargetSeconds`, `rolledTier`, `safetyRerolled`, `recoveryApplied`, `damageShare`, `rewardTier` und `rewardTierPenalty`. Es gibt keinen Debug-Button zum Einlegen mehr.

## Animal-Lootpols und Darstellung

Die 42 Tierarten sind anhand ihres exportierten Bounding-Volumes aufsteigend sortiert. Tier 1–7 enthält je fünf Arten, Tier 8 sieben. Die Pools sind disjunkt; neue Hatches verwenden ausschließlich diese Animal-IDs. Die elf Pup-Pets bleiben nur als Legacy-Bestand lesbar.

Pro sichtbarem Animal-Pet clont `AssetFactory.createPet` das Template der persistenten Variante Base/Gold/Diamond/Rainbow. Die sechs Rarities bestimmen Drops und Stats, nicht die Modellvariante. Hamster und Crab erhalten fehlende Stufen prozedural; Snail stoppt bei Diamond. Die Idle-Bewegung ist ausdrücklich prozedural, weil der Export keine Animation-Tracks enthält. Details stehen in [`animal_variants_v1.md`](animal_variants_v1.md) und [`animal_catalog_v1.md`](animal_catalog_v1.md).

## Verifikation und offene Abnahme

`tests/EggTiers.spec.lua` prüft die acht Asset-Zuordnungen, Layer-Summen, HP-/Reward-Werte und Legacy-Pets. `tests/BossEggMath.spec.lua` prüft XP-Kurve, Level-Interpolation, Roll-Grenzen, Trimmed Mean, Luck-Cap, 180-Sekunden-Safety, Renormalisierung, Recovery und Damage-Reward-Staffeln. `tests/BossMath.spec.lua` sichert identische Safety-/Layer-HP mit der neuen Pet-Skalierung, `tests/CannonConfig.spec.lua` die verdoppelte Start-DPS. `tests/PlayerDataMath.spec.lua` prüft die v7-Löschung, v8-XP-Ableitung und den Erhalt von Pets, Pending-Rewards, Währungen und Legacy-Rohdaten. `scripts/validate_boss_egg_v7.py` behält seinen Dateinamen aus CI-Kompatibilität, validiert aber den v9-Vertrag einschließlich Level-Tabelle, Safety-, Recovery-, State- und HUD-Verdrahtung statisch und nach dem Rojo-Build im Place.

Offen bleiben die Sichtprüfung aller Eier, Tierarten, Varianten und VFX in Roblox Studio, echte DataStore-Migration bis v9 und Rejoin, tatsächliche Level-/XP-Darstellung, Mesh-/Textur-Darstellung auf Desktop und Mobile sowie Instance Count, Speicher und FPS mit 1/2/4/8 Spielern. Die tatsächliche Balance der Level-Wahrscheinlichkeiten und des 180-Sekunden-Safety-Budgets muss im Playtest gemessen werden.

# Egg-Tiers & Asset-Pack Phase 1

Status: **Owner-freigegebene Umsetzung mit acht Egg-Tiers und prozeduralen Platzhaltern**. Die vorherige GDD-Fassung ist unter `docs/GDD.prev.md` gesichert. `docs/GDD.md` definiert jetzt Tier 1–8.

## Quelle und Scope

Die Namens- und Stilvorlage stammt aus dem Owner-verlinkten [Cute Low Poly Egg Pack – 8 Pet Simulator Hatchable](https://create.roblox.com/store/asset/107198006651710/Cute-Low-Poly-Egg-Pack-8-Pet-Simulator-Hatchable). Die Store-Seite nennt acht MeshParts, 31.744 Dreiecke und 17.144 Vertices.

Phase 1 ändert **nicht** die elf vorhandenen Pets, ihre Stats oder die sechs Pet-Rarities. **Egg-Tier und Pet-Rarity sind getrennte Systeme:** Der Egg-Tier bestimmt Boss-HP, Layer, Rewards und Drop-Tabelle; Common/Rare/Epic/Legendary/Mythic/Godly wird weiterhin pro Hatch-Instanz auswürfelt.

Die Pack-URL ist eine Quellenreferenz, keine einzelne Mesh-ID. Es werden keine Asset-IDs erfunden und zur Laufzeit keine externen Modelle nachgeladen.

## Verbindliche Tier-Zuordnung

| Tier | `EggId` | Anzeigename | Platzhalter | Basis-HP | Layer-Gewichte | Coins/Layer | Shards/Layer |
| ---: | --- | --- | --- | ---: | --- | ---: | ---: |
| 1 | `BasicEgg` | Basic / Spotted Egg | Spots | 240 | 0.25 / 0.35 / 0.40 | 40 | 0 |
| 2 | `WaterEgg` | Water / Wave Egg | Waves | 600 | 0.20 / 0.30 / 0.50 | 90 | 1 |
| 3 | `IceEgg` | Ice / Snow Egg | Crystals | 1.500 | 0.20 / 0.25 / 0.25 / 0.30 | 180 | 2 |
| 4 | `FireEgg` | Fire / Flame Egg | Flames | 3.600 | 0.15 / 0.20 / 0.25 / 0.20 / 0.20 | 360 | 4 |
| 5 | `MagmaEgg` | Magma / Lava Egg | Lava | 8.000 | 0.15 / 0.20 / 0.20 / 0.20 / 0.25 | 750 | 8 |
| 6 | `HeartEgg` | Heart Egg | Hearts | 16.000 | 0.12 / 0.18 / 0.20 / 0.22 / 0.28 | 1.500 | 16 |
| 7 | `StarEgg` | Star Egg | Stars | 32.000 | 0.10 / 0.16 / 0.20 / 0.24 / 0.30 | 3.000 | 32 |
| 8 | `GalaxyEgg` | Galaxy / Space Egg | Galaxy | 64.000 | 0.08 / 0.14 / 0.20 / 0.26 / 0.32 | 6.000 | 64 |

Die Werte für Tier 1–5 bleiben unverändert. Tier 6–8 verdoppeln die bisherigen HP-, Coin- und Shard-Werte. Jede Gewichtsreihe summiert sich auf exakt 1,0. `GameConfig.Coop.MaxTier = 8` klemmt auch manipulierte oder ungültige Tier-Werte auf den Bereich 1–8.

`BasicEgg` ist der neue Starter- und Free-Fallback. Der effektive Co-op-Tier bestimmt wie bisher die aktive Loot-Tabelle und jetzt zusätzlich `boss.eggId`, die Boss-Optik und den im HUD angezeigten Ei-Namen.

## DataStore v2 und Migration

`GameConfig.Version` ist jetzt **2**. `DataManager` ruft `EggTiers.migrateSaveData` beim Laden auf. Die Migration ist idempotent und führt alte und bereits neue Bestände zusammen, statt sie zu überschreiben:

| Alter ID | Neue ID |
| --- | --- |
| `CommonEgg` | `BasicEgg` |
| `RareEgg` | `WaterEgg` |
| `EpicEgg` | `IceEgg` |
| `LegendaryEgg` | `FireEgg` |
| `MythicEgg` | `MagmaEgg` |

- Vorhandene alte und neue Bestände werden addiert; negative oder ungültige Anzahlwerte werden auf 0 normalisiert.
- `submittedEggId` wird mit demselben Mapping migriert.
- Eine unbekannte oder fehlende `submittedEggId` fällt auf `BasicEgg` zurück.
- Alte IDs sind nach der Migration keine aktiven `EggTiers.Eggs`-Einträge mehr und bleiben ausschließlich in `LegacyEggIds` für die Migration erhalten.
- Pets, Slots, Coins, Cannon-Upgrades, Receipts und übrige Save-Felder werden durch diese Migration nicht verändert.

Die echte DataStore-Migration mit vorhandenen Produktivdaten ist weiterhin eine separate Abnahme; die Sandbox kann keinen robloxseitigen DataStore-Lauf ersetzen.

## Prozeduraler Visual-Vertrag

`AssetFactory.createEggShell(layer, scale, egg)` erhält die Ei-Config aus `HatchPoolService`. Die acht Stile unterscheiden Shell-, Accent-, Core- und Pattern-Farben sowie die Muster **Spots, Waves, Crystals, Flames, Lava, Hearts, Stars und Galaxy**. Pattern-Teile sind nicht kollidierend und nicht abfragbar; die bestehenden `ShellLayer_1`–`ShellLayer_5`, `Boss_WeakspotAnchor` und `Boss_CorePetAnchor` bleiben verbindlich.

`EggBoss` und jedes Layer-Modell replizieren bei konfigurierten Eiern:

```lua
EggId = string,
EggTier = number,
EggName = string,
EggStyle = string,
AssetStatus = "ProceduralPlaceholder",
```

`StateChanged` enthält zusätzlich `eggId` und `eggName`; `GameHudClient` zeigt den Namen zusammen mit Tier und Schicht an. Der Debug-Button verwendet `BasicEgg` statt des migrierten `CommonEgg`.

Für die echten Pack-Modelle müssen nach dem Studio-Import die einzelnen Modellreferenzen und Namen bereitgestellt werden. Sie müssen dieselben Anker, die PrimaryPart-/Skalierungsregeln und die serverseitige Layer-Sichtbarkeit übernehmen. Erst dann wird `AssetStatus` von `ProceduralPlaceholder` auf einen geprüften Import-Status umgestellt.

## Phase 2 – Animals Pack

Der Owner-verlinkte [Animals Pack 100+](https://create.roblox.com/store/asset/115938450122568/Animals-Pack-100) ist **noch nicht integriert**. Die Store-Seite nennt 161 MeshParts, 243.796 Dreiecke und 428.335 Vertices. Vor der Umsetzung werden die tatsächlichen Modellnamen und Referenzen aus dem Studio-Import benötigt.

Pro Tierart sind mindestens `petId`, Anzeigename, Element, BaseDPS, AttackInterval, MinTier, Drop-Tabelle/Gewicht, Rarity-Regel und Modellreferenz festzulegen. Dabei muss ausdrücklich entschieden werden, ob die bisherige Rarity-pro-Instanz erhalten bleibt oder eine Tierart eine feste Rarity erhält. IndexWall, Inventar, Fusion und Projektile dürfen nicht alle 100+ Modelle ungeprüft gleichzeitig laden; Speicher, Instance Count und FPS sind mit 1/2/4/8 Spielern abzunehmen.

## Verifikation und offene Abnahme

`tests/EggTiers.spec.lua` prüft die acht Zuordnungen, Layer-Summen, HP-/Reward-Werte, Drop-Tabellen, Legacy-Migration, Idempotenz, Fallback und den unveränderten Pet-Katalog. `tests/HatchMath.spec.lua` prüft Solo-Tiers 1–8 sowie Clamping unter 1 und über 8. Der finale Kandidat-Lauf umfasst **61 Tests**, **35 fehlerfrei kompilierte Luau-Dateien**, **111 auflösbare Requires** (davon 41 skriptrelativ), **7 Client-Module**, einen erfolgreichen Shared-Analyzer-Lauf, den neuen Egg-Tier-Static-Check und einen Rojo-Build mit **376.885 Bytes**.

Offen bleiben der Rojo-/Studio-Sichttest aller acht Stile, echte DataStore-Migration, die Import-Zuordnung der Pack-Modelle und Performance-Messungen. Die Tiere aus Phase 2 sind nicht Bestandteil dieses Codestands.

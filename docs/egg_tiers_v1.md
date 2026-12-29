# Egg-Tiers & Studio-Asset-Integration

Status: **acht echte Ei-Meshes aus dem Studio-Export und 42 Tierarten in größenbasierten Egg-Lootpols**. Die vorherige GDD-Fassung bleibt unter `docs/GDD.prev.md` gesichert. `docs/GDD.md` definiert Tier 1–8.

## Quellen und Scope

Die Eier stammen aus [`assets/studio-import/EGG.rbxm`](../assets/studio-import/EGG.rbxm), exportiert aus dem Owner-verlinkten [Cute Low Poly Egg Pack](https://create.roblox.com/store/asset/107198006651710/Cute-Low-Poly-Egg-Pack-8-Pet-Simulator-Hatchable). Der tatsächliche Export enthält acht Modelle mit je einem MeshPart. Die zuvor aus der Store-Seite abgeleiteten Water-/Fire-/Heart-/Star-Namen wurden deshalb durch die Owner-freigegebene Zuordnung zu den echten Exportnamen ersetzt.

Die Tiere stammen aus [`assets/studio-import/ANimals.rbxm`](../assets/studio-import/ANimals.rbxm) und dem [Animals Pack 100+](https://create.roblox.com/store/asset/115938450122568/Animals-Pack-100). Details zu allen 42 Arten, Stats, Varianten und Lootpols stehen in [`animal_catalog_v1.md`](animal_catalog_v1.md).

Die Mesh- und Textur-IDs wurden aus den Exporten ausgelesen, nicht erfunden. Zur Laufzeit werden keine Pack-URLs über `InsertService` geladen. **Egg-Tier und Pet-Rarity bleiben getrennte Systeme:** Der Egg-Tier bestimmt Boss-HP, Layer, Rewards und Tier-Pool; Common/Rare/Epic/Legendary/Mythic/Godly wird weiterhin pro Hatch-Instanz ausgewürfelt.

## Verbindliche Tier-Zuordnung

Die internen Save-IDs bleiben aus Migrationsgründen stabil. Anzeigename, `Style` und `ModelName` folgen jetzt dem tatsächlichen Export.

| Tier | Stabile `EggId` | Anzeigename | Exportmodell | Mesh-ID | Textur-ID | Basis-HP | Layer | Coins/Layer | Shards/Layer |
| ---: | --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | `BasicEgg` | Commun | `Oeuf_Commun` | 73698679735087 | 72214809550748 | 240 | 3 | 40 | 0 |
| 2 | `WaterEgg` | Rare | `Oeuf_Rare` | 81102829400200 | 111811475711276 | 600 | 3 | 90 | 1 |
| 3 | `IceEgg` | Glace | `Oeuf_Glace` | 96263780884503 | 84178398369471 | 1.500 | 4 | 180 | 2 |
| 4 | `FireEgg` | Epique | `Oeuf_Epique` | 108172811148597 | 83363892111996 | 3.600 | 5 | 360 | 4 |
| 5 | `MagmaEgg` | Lave | `Oeuf_Lave` | 106178745427951 | 105625012352465 | 8.000 | 5 | 750 | 8 |
| 6 | `HeartEgg` | Legendaire | `Oeuf_Legendaire` | 117902134351148 | 101508288070761 | 16.000 | 5 | 1.500 | 16 |
| 7 | `StarEgg` | Mythique | `Oeuf_Mythique` | 128538734094841 | 110941875621754 | 32.000 | 5 | 3.000 | 32 |
| 8 | `GalaxyEgg` | Galaxie | `Oeuf_Galaxie` | 89281756813895 | 124760326483215 | 64.000 | 5 | 6.000 | 64 |

Alle exportierten Eier haben nahezu dieselbe native Größe von rund **2,56 × 3,30 × 2,56**. Die exakten Float-Werte einschließlich der minimalen Abweichungen bei Legendaire und Mythique stehen als `ShellSize` in jeder Egg-Config. HP, Layer-Gewichte und Rewards wurden durch die Umbenennung nicht verändert. `GameConfig.Coop.MaxTier = 8` klemmt ungültige Tier-Werte weiterhin auf 1–8.

`BasicEgg` bleibt der technische Starter- und Free-Fallback und zeigt jetzt **Commun** an. Der effektive Co-op-Tier bestimmt Lootpool, `boss.eggId`, Boss-Optik und HUD-Namen.

## Egg-Migration im DataStore v3

Die persistenten Egg-IDs bleiben unverändert. `GameConfig.Version` ist durch das spätere Questsystem jetzt **3**; `DataManager` ruft weiterhin `EggTiers.migrateSaveData` und anschließend die additive `QuestMath.ensureData`-Migration beim Laden auf:

| Alter ID | Stabile aktuelle ID | Angezeigter Name |
| --- | --- | --- |
| `CommonEgg` | `BasicEgg` | Commun |
| `RareEgg` | `WaterEgg` | Rare |
| `EpicEgg` | `IceEgg` | Glace |
| `LegendaryEgg` | `FireEgg` | Epique |
| `MythicEgg` | `MagmaEgg` | Lave |

- Alte und bereits neue Bestände werden addiert; negative oder ungültige Anzahlen werden auf 0 normalisiert.
- `submittedEggId` folgt demselben Mapping; unbekannt oder fehlend fällt auf `BasicEgg` zurück.
- Die Migration ist idempotent.
- Pets, Slots, Coins, Cannon-Upgrades, Receipts und übrige Save-Felder werden durch die Egg-Migration nicht verändert. Quests werden separat durch `QuestMath.ensureData` migriert.
- Die 42 Animal-IDs benötigen kein neues Save-Feld. Die elf alten Pup-Pets bleiben als `Legacy = true` in `EggTiers.Pets` lesbar und spielbar, sind aber in keinem aktiven Drop-Pool mehr enthalten.
- Die Optikvariante Base/Gold/Diamond/Rainbow wird aus der bereits persistierten Rarity abgeleitet und nicht zusätzlich gespeichert.

Die echte DataStore-Migration mit vorhandenen Produktivdaten und Rejoin bleibt eine separate Abnahme.

## Ei-Visual-Vertrag

`AssetFactory.createEggShell(layer, scale, egg)` erzeugt für konfigurierte Eier über `AssetService:CreateMeshPartAsync` ein echtes `MeshPart` und setzt die zur Laufzeit änderbare `TextureContent`. Pro aktivem Boss-Layer wird genau ein Ei-Mesh erzeugt; die prozeduralen Muster werden bei `AssetStatus = "ImportedMesh"` nicht zusätzlich über das Modell gelegt. Mesh-Templates werden lazy gecacht und geclont. Ein prozeduraler Fallback bleibt für unvollständige Konfigurationen und Ladefehler erhalten; der Boss-`AssetStatus` wird aus dem tatsächlich erzeugten ersten Layer übernommen.

`EggBoss` und die Layer-Modelle replizieren:

```lua
EggId = string,
EggTier = number,
EggName = string,
EggStyle = string,
EggModel = string,
AssetStatus = "ImportedMesh",
```

`ShellLayer_1`–`ShellLayer_5`, `PrimaryPart`, `Boss_WeakspotAnchor`, `Boss_CorePetAnchor` und die serverseitige Layer-Sichtbarkeit bleiben verbindlich. Die Layer-Unterkante wird mit `ShellSize[2] / 2 × scale` statt mit der alten Platzhalterhöhe auf der Bossbühne ausgerichtet. `StateChanged` enthält `eggId` und `eggName`; der Debug-Button heißt **Submit Commun Egg**, verwendet intern aber weiterhin `BasicEgg`.

## Animal-Lootpols und Darstellung

Die 42 Tierarten sind anhand ihres exportierten Bounding-Volumes aufsteigend sortiert. Tier 1–7 enthält je fünf Arten, Tier 8 sieben. Die Pools sind disjunkt; jede Art kommt genau einmal vor. Neue Hatches verwenden ausschließlich diese Animal-IDs.

Pro sichtbarem Animal-Pet erzeugt `AssetFactory.createPet` über die offiziellen AssetService-APIs ein gecachtes `MeshPart` mit `SurfaceAppearance` und bei Bedarf einen `TextureContent`-Fallback. Die 161 Exportmodelle werden nicht vollständig instanziiert: Bones, AnimationController, ParticleEmitter, PointLights und Textures aus dem Editor-Rig bleiben ungenutzt. Die Tiere sind zunächst statische Meshes ohne Rig-Animation. Rare/Epic bevorzugen Gold, Legendary Diamond, Mythic/Godly Rainbow und Common Base; fehlende Varianten fallen auf eine vorhandene Optik zurück.

Die native Größe wird für die Sockel normalisiert, damit kleine und große Arten erkennbar bleiben, ohne die Formation zu überdecken. Details und die vollständige Tabelle stehen in [`animal_catalog_v1.md`](animal_catalog_v1.md).

## Verifikation und offene Abnahme

`tests/EggTiers.spec.lua` prüft die acht echten Ei-Zuordnungen, Layer-Summen, HP-/Reward-Werte, Migration, Legacy-Bestand und die aus `ShellHeight` abgeleitete Boss-Mitte. `tests/AnimalCatalog.spec.lua` prüft 42 Arten, disjunkte Lootpols, Größenreihenfolge, Stats, Varianten-Fallbacks und Asset-Referenzen. `tests/PetIndexMath.spec.lua` trennt die 42 aktiven Animals von den elf Legacy-Sammlungseinträgen; `tests/TurretMath.spec.lua` sichert die serverseitige Toleranz für beide Roblox-Sitzindikatoren. Aktuell bestehen **148 Standalone-Tests**. Der gemergte Kandidat kompiliert **83 Luau-Dateien**, besteht den gezielten Analyzer für die geänderten Logikmodule und löst **291 Requires** ohne fehlende Ziele auf. Die Exportdateien und der Egg-Katalog sind gegenüber dem bereits statisch geprüften Pre-Merge-Stand unverändert; bestätigt werden acht Eier, 42 Arten, 161 Exportmodelle und disjunkte Pools `5/5/5/5/5/5/5/7`. Der Rojo-Build ist mit **703.110 Bytes** erfolgreich. `TurretClient.lua` entspricht dabei exakt dem neueren Main-Stand; das eigentliche Sitz-, Aim-, Feuer- und Absteigverhalten bleibt eine offene Studio-Abnahme.

Offen bleiben die Sichtprüfung aller acht Eier und Tierarten in Roblox Studio, echte DataStore-Migration/Rejoin, Mesh-/Textur-Darstellung auf Desktop und Mobile sowie Instance Count, Speicher und FPS mit 1/2/4/8 Spielern. Rig-Animationen der Animals sind nicht Teil dieses Integrationsstands.

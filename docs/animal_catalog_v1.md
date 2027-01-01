# Animal Catalog & Egg-Lootpols

Status: **42 echte Tierarten aus dem Studio-Export, auf acht größenbasierte Egg-Lootpols verteilt**. Die elf bisherigen Pup-Pets bleiben als `Legacy = true` für vorhandene Inventare erhalten und droppen nicht mehr.

## Quelle und Laufzeitmodell

Quelle ist [`assets/studio-import/ANimals.rbxm`](../assets/studio-import/ANimals.rbxm) aus dem Owner-verlinkten [Animals Pack 100+](https://create.roblox.com/store/asset/115938450122568/Animals-Pack-100). Der Export enthält 161 Modelle in `BaseAnimals` (40), `GoldAnimals` (40), `DiamondAnimals` (42) und `RainbowAnimals` (39), aber nur 42 unterschiedliche Tiernamen.

Zur Laufzeit clont `AssetFactory.createPet` das schlanke Original-Template der persistenten Fusionsvariante aus `ReplicatedStorage.AssetPacks.AnimalTemplates`. Jedes Template enthält ein `MeshPart` mit `SurfaceAppearance` sowie die zum Export gehörenden ParticleEmitter, PointLights, VFX-Parts und Attachments. Bones, alte Texture-Instanzen, leere Animationscontroller und Editor-/Physics-Metadaten werden vom Generator entfernt. Der AssetService-Pfad bleibt als Fallback erhalten. Details zu 161 Modellen, 771 ParticleEmittern, 117 PointLights, prozeduralen Ergänzungen und Idle-Bewegung stehen in [`animal_variants_v1.md`](animal_variants_v1.md).

Hamster und Crab besitzen real nur Diamond; ihre fehlenden Base-/Gold-/Rainbow-Stufen werden prozedural aus Diamond mit Frog- beziehungsweise Goldfish-Farbdonoren ergänzt. Snail besitzt real Base/Gold/Diamond und stoppt bei Diamond. Die Optik wird nicht mehr aus der Rarity abgeleitet.

## Größenregel und Lootpols

Die Zuordnung verwendet das exportierte Bounding-Volume `Size.X × Size.Y × Size.Z` der Base- beziehungsweise einzigen Diamond-Version. Sortiert aufsteigend entstehen fünf Arten pro Tier 1–7 und sieben Arten in Tier 8. Die Lootpols sind disjunkt: Jede der 42 Arten kommt in genau einem Egg-Pool vor.

| Tier | Art | Size X × Y × Z | Volumen | Element | BaseDPS | Intervall | Varianten |
| ---: | --- | --- | ---: | --- | ---: | ---: | --- |
| 1 | Hamster | 1.354 × 2.122 × 1.233 | 3.543 | Neutral | 1.8 | 0.65s | Base*, Gold*, Diamond, Rainbow* |
| 1 | Frog | 1.427 × 1.784 × 1.724 | 4.390 | Volt | 1.9 | 0.65s | Base, Gold, Diamond, Rainbow |
| 1 | Owl | 1.728 × 2.768 × 1.624 | 7.771 | Volt | 2.0 | 0.65s | Base, Gold, Diamond, Rainbow |
| 1 | Crab | 2.927 × 1.356 × 2.533 | 10.056 | Neutral | 2.1 | 0.65s | Base*, Gold*, Diamond, Rainbow* |
| 1 | Goldfish | 2.036 × 2.041 × 2.628 | 10.918 | Cryo | 2.2 | 0.65s | Base, Gold, Diamond, Rainbow |
| 2 | Koala | 1.842 × 3.128 × 2.331 | 13.437 | Neutral | 3.6 | 0.70s | Base, Gold, Diamond, Rainbow |
| 2 | Chicken | 1.862 × 2.656 × 2.737 | 13.538 | Volt | 3.8 | 0.70s | Base, Gold, Diamond, Rainbow |
| 2 | Pigeon | 1.493 × 2.427 × 3.779 | 13.690 | Volt | 4.0 | 0.70s | Base, Gold, Diamond, Rainbow |
| 2 | Snail | 1.423 × 2.832 × 4.009 | 16.156 | Neutral | 4.2 | 0.70s | Base, Gold, Diamond |
| 2 | Turtle | 2.187 × 2.313 × 3.351 | 16.952 | Neutral | 4.4 | 0.70s | Base, Gold, Diamond, Rainbow |
| 3 | Jellyfish | 1.871 × 5.072 × 1.959 | 18.597 | Cryo | 6.3 | 0.75s | Base, Gold, Diamond, Rainbow |
| 3 | Bat | 4.746 × 3.233 × 1.218 | 18.692 | Void | 6.7 | 0.75s | Base, Gold, Diamond, Rainbow |
| 3 | Cat | 1.434 × 3.189 × 4.195 | 19.186 | Neutral | 7.0 | 0.75s | Base, Gold, Diamond, Rainbow |
| 3 | Parrot | 1.749 × 2.783 × 4.340 | 21.127 | Volt | 7.4 | 0.75s | Base, Gold, Diamond, Rainbow |
| 3 | Bunny | 1.749 × 3.876 × 3.150 | 21.353 | Neutral | 7.7 | 0.75s | Base, Gold, Diamond, Rainbow |
| 4 | Ostrich | 1.795 × 4.569 × 3.407 | 27.947 | Volt | 10.8 | 0.85s | Base, Gold, Diamond, Rainbow |
| 4 | Capybara | 2.069 × 3.566 × 3.942 | 29.074 | Neutral | 11.4 | 0.85s | Base, Gold, Diamond, Rainbow |
| 4 | GuineaPig | 2.466 × 3.200 × 3.744 | 29.542 | Neutral | 12.0 | 0.85s | Base, Gold, Diamond, Rainbow |
| 4 | Goat | 1.816 × 4.022 × 5.437 | 39.702 | Neutral | 12.6 | 0.85s | Base, Gold, Diamond, Rainbow |
| 4 | Wolf | 1.984 × 3.960 × 5.785 | 45.453 | Void | 13.2 | 0.85s | Base, Gold, Diamond, Rainbow |
| 5 | Llama | 1.777 × 5.447 × 5.285 | 51.168 | Neutral | 18.0 | 0.95s | Base, Gold, Diamond, Rainbow |
| 5 | Dog | 2.856 × 4.204 × 5.612 | 67.390 | Neutral | 19.0 | 0.95s | Base, Gold, Diamond, Rainbow |
| 5 | Horse | 2.204 × 5.219 × 6.493 | 74.677 | Volt | 20.0 | 0.95s | Base, Gold, Diamond, Rainbow |
| 5 | Pony | 2.233 × 5.323 × 6.931 | 82.405 | Volt | 21.0 | 0.95s | Base, Gold, Diamond, Rainbow |
| 5 | Unicorn | 2.255 × 5.902 × 6.804 | 90.533 | Void | 22.0 | 0.95s | Base, Gold, Diamond, Rainbow |
| 6 | Seal | 3.947 × 2.895 × 8.815 | 100.722 | Cryo | 28.8 | 1.05s | Base, Gold, Diamond, Rainbow |
| 6 | Cow | 2.900 × 5.178 × 6.836 | 102.641 | Neutral | 30.4 | 1.05s | Base, Gold, Diamond, Rainbow |
| 6 | Kangaroo | 3.391 × 5.737 × 5.552 | 108.013 | Volt | 32.0 | 1.05s | Base, Gold, Diamond, Rainbow |
| 6 | Zebra | 2.435 × 6.532 × 7.350 | 116.908 | Volt | 33.6 | 1.05s | Base, Gold, Diamond, Rainbow |
| 6 | Bull | 2.992 × 5.747 × 8.277 | 142.302 | Pyro | 35.2 | 1.05s | Base, Gold, Diamond, Rainbow |
| 7 | Crocodile | 3.538 × 3.283 × 13.124 | 152.429 | Pyro | 45.0 | 1.20s | Base, Gold, Diamond, Rainbow |
| 7 | Sphinx | 3.402 × 5.450 × 9.166 | 169.950 | Void | 47.5 | 1.20s | Base, Gold, Diamond, Rainbow |
| 7 | Kitsune | 5.797 × 5.369 × 8.897 | 276.941 | Pyro | 50.0 | 1.20s | Base, Gold, Diamond, Rainbow |
| 7 | Gorilla | 5.328 × 7.080 × 8.108 | 305.843 | Pyro | 52.5 | 1.20s | Base, Gold, Diamond, Rainbow |
| 7 | Lion | 4.986 × 6.193 × 10.168 | 313.999 | Pyro | 55.0 | 1.20s | Base, Gold, Diamond, Rainbow |
| 8 | Giraffe | 4.323 × 13.096 × 5.713 | 323.438 | Neutral | 72.0 | 1.35s | Base, Gold, Diamond, Rainbow |
| 8 | PolarBear | 5.430 × 7.241 × 9.231 | 362.928 | Cryo | 74.7 | 1.35s | Base, Gold, Diamond, Rainbow |
| 8 | Bear | 5.462 × 7.284 × 9.285 | 369.412 | Neutral | 77.3 | 1.35s | Base, Gold, Diamond, Rainbow |
| 8 | Mammoth | 7.115 × 7.295 × 10.848 | 563.026 | Cryo | 80.0 | 1.35s | Base, Gold, Diamond, Rainbow |
| 8 | Whale | 7.801 × 6.712 × 12.094 | 633.229 | Cryo | 82.7 | 1.35s | Base, Gold, Diamond, Rainbow |
| 8 | Elephant | 8.094 × 7.048 × 11.634 | 663.636 | Neutral | 85.3 | 1.35s | Base, Gold, Diamond, Rainbow |
| 8 | Triceratops | 7.729 × 8.619 × 14.107 | 939.746 | Pyro | 88.0 | 1.35s | Base, Gold, Diamond, Rainbow |

## Stats und Rarities

Die Tier-Basis-DPS lauten `2 / 4 / 7 / 12 / 20 / 32 / 50 / 80`. Innerhalb eines Tiers skaliert die größere Art linear von 90 % bis 110 % dieses Werts; das Ergebnis ist auf eine Nachkommastelle gerundet. Die Basis-Angriffsintervalle lauten `0.65 / 0.70 / 0.75 / 0.85 / 0.95 / 1.05 / 1.20 / 1.35` Sekunden. Elementzuordnungen sind Slice-Defaults und zentral in `EggTiers.Pets` änderbar.

Die sechs vorhandenen Rarities und ihre Wurfwahrscheinlichkeiten bleiben unverändert. Sie steuern weiterhin ihren eigenen Stats-Multiplikator, aber **nicht mehr die Optik**. Die sichtbare Variante kommt ausschließlich aus der persistenten Fusionsstufe:

| Variante | Rezept | Stats-Multiplikator |
| --- | --- | ---: |
| Base | neuer Hatch | ×1 |
| Gold | 3 × Base | ×1.6 |
| Diamond | 3 × Gold | ×2.8 |
| Rainbow | 3 × Diamond | ×5 |

`*` kennzeichnet bei Hamster und Crab eine prozedural ergänzte Variante. Snail endet bei Diamond. Legacy-Werte Normal/Shiny/Void werden in DataStore v4 zu Base/Gold/Diamond migriert; Inventar und Pending-Rewards sind eingeschlossen. Details stehen in [`animal_variants_v1.md`](animal_variants_v1.md).

## Sichtbare Skalierung

Die sehr unterschiedlichen Exportgrößen werden für die Sockel normalisiert. Die größte native Achse wird auf `1.6 + 0.18 × (MinTier − 1)` vor dem vorhandenen Slot-Faktor skaliert. Dadurch bleiben kleine und große Tierarten erkennbar, ohne dass ein Triceratops die Formation überdeckt. Die Positionierung verwendet die tatsächliche Bounding-Box, damit das Modell auf dem Sockel steht.

## Rechte- und Ersatzrecherche 2027-01-01 – noch keine Migration

Die oben dokumentierten 42 Arten, 161 Modelle, Varianten, Stats und Skalierungswerte bleiben der unveränderte Ist-Bestand. Neu ist nur die Owner-Entscheidung für einen **lizenzklaren visuellen Ersatz** des Packs `115938450122568`. Dessen kommerzielle Rechtekette ist weiterhin nicht nachgewiesen; das ist weder eine Freigabe noch eine behauptete Urheberrechtsverletzung.

Als Kandidaten sind [Quaternius](https://quaternius.com/packs/ultimateanimatedanimals.html) mit offiziell **CC0** und die einzeln lizenzierten Modelle auf [Poly Pizza](https://poly.pizza/bundle/Animals-ULEaWm7bsY) gefunden. Das Quaternius-Animated-Pack enthält zwölf Arten, das Farm-Pack sieben; die 64er-Animals-Liste enthält zusätzlich viele Poly-by-Google-/jeremy-Modelle unter **CC-BY 3.0**. Diese Quellen decken zusammen viele, aber nicht automatisch alle 42 aktuellen IDs in gleicher Stil-, Rig- und Animationsqualität ab.

Vor einer Umsetzung sind noch erforderlich:

1. Original-GLB-ZIPs der ausgewählten Pakete bereitstellen und je Modell Titel, Creator, Quell-URL, Lizenz, Dreiecke, Meshes, Bones/Rig, Animationen, Texturen und Dateihash erfassen.
2. Eine vollständige 42-Zeilen-Zuordnung freigeben. Direkte Entsprechungen sind von Varianten oder eigenen Anpassungen zu unterscheiden; insbesondere Pony/PolarBear sowie Mammoth/Sphinx/Kitsune/GuineaPig dürfen nicht still durch andere Arten ersetzt werden.
3. Für CC-BY eine sichtbare Credits-Liste mit Titel, Creator, Link, Lizenz und Änderungsvermerk einplanen. CC0 erfordert keine Nennung, wird aber zur Herkunftsdokumentation ebenfalls erfasst.
4. Benötigte Roblox-Mesh-Uploads durch den Owner und anschließende visuelle/Performance-QA festlegen. Erst danach Generator, Runtime-Templates, Manifest und Validatoren ändern.

Bis zu dieser konkreten Freigabe bleiben `SourceAssetId = 115938450122568`, alle vorhandenen Templates, **DataStore v9**, die 42 Pet-IDs/Stats/UIDs und `MaxProcessedRewards = 4096` unverändert. Es wurden keine produktiven DataStores verwendet und keine neue Tiermigration durchgeführt.

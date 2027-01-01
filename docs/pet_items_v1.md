# Trait-Items, Rarity-Shards und Recycling

Status: **Owner-Preset „Ausgewogen“ implementiert**. Alle neuen Aktionen sind serverseitig autoritativ und mutieren innerhalb `DataManager.updatePlayer`.

## Verbindliche Economy

| Aktion | Kosten / Ertrag |
| --- | --- |
| Trait abziehen / anlegen | **25 / 40 Gems** |
| Common/Rare/Epic recyclen | **10/20/40 Shards der gleichen Rarity** |
| Legendary/Mythic/Godly recyclen | **80/160/320 Shards der gleichen Rarity** |
| Common → Rare | **25 Common-Shards** |
| Rare → Epic | **50 Rare-Shards** |
| Epic → Legendary | **75 Epic-Shards** |
| Legendary → Mythic | **100 Legendary-Shards** |
| Mythic → Godly | **150 Mythic-Shards** |

`rarityShards` sind eigene Bestände je Rarity. Die bisherigen allgemeinen `shards` aus Layer-Breaks bleiben separat. Alle Werte stehen in `src/shared/PetItemConfig.lua`.

## Fusion

- Das Ergebnis erhält die **niedrigste Input-Rarity**, nicht mehr die höchste.
- Unterschiedliche Traits blockieren nicht. Der Trait wird nur vererbt, wenn alle drei Pets denselben Wert einschließlich „kein Trait“ besitzen; sonst bleibt das Ergebnis ohne Trait. Ungültige Trait-IDs werden weiterhin abgelehnt.
- Die Auto-Auswahl gruppiert nicht mehr nach Trait. Gleiche `petId`/Variante, nicht ausgerüstet, gültige Rarity und verfügbare nächste Variante bleiben Pflicht.
- Höchstes Tier, Variantenkette, Snail-Diamond-Cap, neue Server-UID, `acquiredAt` und kostenlose Fusion bleiben unverändert.

## Fusionslab-Tabs

Die Tab-Leiste enthält **FUSION / TRAIT ABZIEHEN / TRAIT ANLEGEN / RARITY**. Das statische Schild und der Runtime-Fallback zeigen `BASE → GOLD → DIAMOND → RAINBOW` sowie `TRAITS & RARITY` statt Normal/Shiny/Void.

- **Trait abziehen:** Ein nicht ausgerüstetes Pet mit gültigem Trait per Klick wählen. Für 25 Gems entfernt der Server den Trait, lässt das Pet mit derselben UID erhalten und erhöht das Trait-Item um eins.
- **Trait anlegen:** Links ein nicht ausgerüstetes Pet ohne Trait und rechts ein Trait-Item wählen. Für 40 Gems plus ein Item setzt der Server den Trait. Belege Slots, fehlende Items und zu wenig Gems werden abgelehnt.
- **Rarity:** Ein nicht ausgerüstetes Pet steigt mit den Shards seiner aktuellen Rarity genau eine Stufe auf. UID, Tier, Variante, Trait und `acquiredAt` bleiben erhalten. Godly ist das Maximum.

## Recycling-Station im Hauptinsel-Layout

`RecycleStation` liegt als statisches Modell bei **X = 50 / Y = 0 / Z = 136** mit `RotationY = 0` im vorderen Stationsbereich zwischen Pet Index und Leaderboard; ihre Front bei **Z = 114** liegt direkt an der mittleren Querstraße. Der alte Service-Ring und `ServiceAngles` existieren nicht mehr; der Sektor zum Ei bleibt frei. Sie enthält `RecycleStationBase`, `RecycleMachineBody`, `RecycleHopperBase`, `RecycleConveyor`, `RecycleGear_1` bis `RecycleGear_3`, `RecycleBin`, `RecycleConsole`, `RecycleConsoleScreen`, `RecycleCore`, `RecycleSign`, `RecycleSignText`, `RecycleStationAnchor` und `RecyclePrompt`. Basis und Full-Footprint messen **36 × 0,6 × 30** beziehungsweise **36 × 42 Studs**. Die orientierte Layout-Prüfung ergibt durchgehend positive Clearance; die globalen Minima betragen **41,524774 Studs** zwischen Service und Spielerformationen sowie **2,950000 Studs** zwischen Service und Nature-Deko.

Das Panel **RECYCLING STATION** öffnet ausschließlich über den E-/Gamepad-X-Prompt des Recyclers. Der Marktplatz enthält nur noch **TURRET** und **PET-SOCKEL**; sein früherer Recycling-Tab und der serverseitige Marktplatz-Distanz-Fallback sind entfernt. `RecyclePet` akzeptiert höchstens 8 Studs zur RecycleStation. Ein nicht ausgerüstetes Pet wird endgültig aus `data.pets` entfernt und die Shards seiner Rarity gutgeschrieben. Die Pet-Index-Sammlung bleibt erhalten.

## Items, Snapshots und DataStore v9

**BAG → ITEMS** zeigt echte Trait-Item-Stapel mit Beschreibung/Anzahl sowie Gems und alle sechs Rarity-Shard-Bestände. `RequestInventory` und `InventoryChanged` enthalten:

```lua
traitItems = {
    { traitId = string, displayName = string, description = string, count = number },
}
rarityShards = {
    Common = number, Rare = number, Epic = number,
    Legendary = number, Mythic = number, Godly = number,
}
```

`GameConfig.Version` ist **9**; `xp` wurde in v8 additiv migriert und wird von den Item-Systemen und der v9-Reward-Stability-Migration nicht verändert. `PetItemMath.ensureData` ergänzt `traitItems` und `rarityShards` additiv, normalisiert Anzahlen auf nichtnegative ganze Zahlen und entfernt unbekannte Trait-Item-IDs. Beim Rebirth werden Pets und Trait-Items geleert; XP/Level, Gems, allgemeine Shards, Rarity-Shards, `totalLayerBreaks` und `totalQuestClaims` bleiben erhalten. Dieselben Snapshots enthalten außerdem die neuen Fortschritts- und Gruppenfelder für die Slot-Anzeige.

Neue Remotes:

- `ExtractTrait { petUid }`
- `ApplyTrait { petUid, traitId }`
- `UpgradeRarity { petUid }`
- `RecyclePet { petUid }`
- `RecycleStationOpened` als Client-Event

Trait-/Rarity-Aktionen prüfen die Fusionslab-Nähe erneut. Alle Kosten, Besitze, Ausrüstungszustände, Items, Rarities und Shard-Bestände werden innerhalb der Servermutation erneut evaluated, bevor Apply-Daten verändert. Erfolge lösen Inventory-/Currency-Refresh und Save aus.

## Verifikation und offene Abnahme

`tests/PetItemMath.spec.lua` deckt Preset, Extraktion, Anlegung, fehlende Gems/Items/Shards, ausgerüstete Pets, UID-Erhalt, alle Recycling-Werte, Maximum und Normalisierung ab. `tests/FusionMath.spec.lua` prüft niedrigste Rarity, gemischte Traits und unanimous Vererbung. `tests/RebirthMath.spec.lua` prüft Reset und Erhalt. `scripts/validate_main_layout.py` prüft Remotes-unabhängige Modellmerkmale, Schilder, Prompt-Anzahl, PrimaryParts und Layout-Abstände in Source und Built-Place; die bestehenden Remote- und UI-Validatoren bleiben ebenfalls grün. Die CI führt alle drei Runtime-Generatoren aus und verlangt byte-identische Runtime-Dateien vor dem Rojo-Build.

> **Historischer Messstand vor dem Live-QA-Fix-Paket:** Die folgenden globalen Gesamtwerte bleiben unverändert als Verlauf erhalten. Aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md).

Damals verifiziert: **336 Tests**, **143 Syntaxdateien**, Analyzer Exit `0`, Selene **0 Errors**, StyLua und **517 Requires**. Alle **17 Source-/16 Built-Validatoren** waren grün; der Build mit **11.967.835 Bytes** war erfolgreich.

Gezielte Studio-QA über MCP ist teilweise erfolgt; statische Prüfungen ersetzen die vollständige visuelle und Bedienabnahme nicht. Diese umfasst Roblox-Studio-Bedienung auf Desktop/Mobile/Gamepad, Drag-and-drop im bestehenden Fusionsfenster, Lesbarkeit auf kleinen Viewports und die visuelle Stationsposition. Physische Geräte bleiben offen. Ebenso offen bleiben echte DataStore-Migration bis v9 einschließlich erhaltener XP, Legacy-Reward-Reparatur und Rejoin, Remote-Spam/Doppelklicks, echte Mehrspieler-Läufe und Live-Economy-Balancing.

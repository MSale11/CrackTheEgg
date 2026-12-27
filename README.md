# COLOSSUS HATCH

Server-autoritärer Roblox-Vertical-Slice in Luau auf Basis des Master-GDD v1.0. Der Slice umfasst den 0-Pet-Start, eine debug steuerbare Kanone, ein Common Egg mit drei Schalen, Solo-Hatch, Pet-Vergabe an `Slot_01`, Co-op-Pool-Mathematik und eine versionierte Datenbasis. Die Präsentation nutzt eine separate Bossbühne, einen 10× skalierten Boss und 5,5× größere Pet-Slots mit automatischen Tooltips.

## Start mit Roblox Studio

Voraussetzungen: Roblox Studio und [Rojo](https://rojo.space/) 7.

```bash
rojo serve
```

In Studio das Rojo-Plugin öffnen und mit dem laufenden Server verbinden. Alternativ eine Platzhalter-Place-Datei erzeugen:

```bash
rojo build -o build/ColossusHatch.rbxlx
```

Danach die **neu erzeugte** `build/ColossusHatch.rbxlx` in Studio öffnen und mit **F5** starten. Die runde `StarterPlatform` mit 360 Studs Durchmesser, `PlatformTop` und neutralem `StarterSpawn` sowie die separate `BossPlatform` mit 180 Studs Durchmesser bei Z = −330 liegen statisch unter `Workspace/ColossusHatch-World` und sind bereits **vor dem Start** im Explorer sichtbar. Die Hauptoberfläche liegt bei Y = 0; der Spawn bei Y = 0,5. Der Boss erscheint beim Zyklusstart auf der eigenen Bühne und verwendet den zehnfachen bisherigen Layer-Maßstab. Nach jeder Änderung am Projekt zuerst neu bauen und die neue Place-Datei öffnen; eine ältere Place-Datei enthält die Korrektur nicht. Die übrigen nativen Modelle werden beim Start erzeugt; externe Assets oder ein manueller FBX-Import sind nicht erforderlich.

## Blender-Starterpack und native Integration

Unter [`assets/generated/`](assets/generated/README.md) liegen die originalen P0-Quellen mit **14 Low-Poly-Assets**. Der Slice verwendet ihre nativen Roblox-Part-Umsetzungen aus `src/server/AssetFactory.lua` für Kanone, Ei-Schalen, Pets und Stationen. So startet das Spiel ohne manuellen FBX-Import oder aktivierte Mesh-/Image-APIs. Die FBX-/Blend-Dateien bleiben als höher aufgelöste Quellen erhalten und werden nicht automatisch geladen.

## Debug-Steuerung

`SliceDebugClient` erzeugt ein kleines Debug-Fenster:

- **Auf Turret setzen**: setzt den Charakter auf den eigenen Turret oder lässt ihn aufstehen. Alternativ **E** am `TurretSeat` verwenden.
- **Fire Weakspot / F**: feuert nur im Sitzen auf die serverseitig bekannte Weakspot-Position und richtet die Kanone vorher aus.
- **Submit Common Egg**: legt ein Common Egg für den nächsten Zyklus ein.
- **Upgrade Caliber**: kauft das nächste Caliber-Level, sofern genug Coins vorhanden sind.
- **Refresh**: fragt einen neuen State-Snapshot an.
- **Pet-Tooltip**: Ein besetztes Pet oder seinen Slot in der Bildmitte ansehen. Bis 120 Studs Entfernung erscheinen Name, Seltenheit, Tier, Variante, Element, Basis-DPS und Slot automatisch. Leere Slots und verdeckte Pets zeigen keinen Tooltip.

Die acht Stationen stehen in einem 2×4-Raster. Die zehn Slots pro Station sind 5,5× skaliert und in zwei Reihen mit fünf Slots sowie vergrößerten Abständen angeordnet; die Pet-Darstellung skaliert proportional mit.

Der Client darf weder Schaden noch Cooldowns oder Belohnungen festlegen. Ziel, Distanz, Sichtlinie, Cooldown, Schaden und Hatch-Ergebnis werden auf dem Server geprüft bzw. berechnet.

## Tests

Unter Studio starten `ServerScriptService/Tests` die Specs für `HatchMath`, `BossMath` und `TurretMath` automatisch; Ergebnisse erscheinen im Output. Mit installierter Luau-CLI laufen dieselben Specs ohne Roblox-Laufzeit:

```bash
luau scripts/standalone-tests.lua
```

## Daten und Konfiguration

- `docs/GDD.md` ist die Single Source of Truth.
- `docs/gdd_extract_v1.md` trennt verbindliche GDD-Werte von Slice-Defaults.
- `contracts/` definiert Asset-Anker, Remotes und das DataStore-Schema v1.
- `src/shared/` enthält seiteneffektfreie Konfiguration und Berechnungsmodule.
- `src/server/` enthält die server-autoritären Services.
- `src/client/` enthält ausschließlich Debug-Hooks und Präsentation.

In Studio wird standardmäßig ein flüchtiger In-Memory-DataStore verwendet. Für einen Live-Server ist `GameConfig.DataStore.EnabledInStudio` bzw. die produktive DataStore-Konfiguration zu prüfen. Vor produktiver Verwendung müssen Session-Lock, Retry-Verhalten und `BindToClose` mit echten DataStores getestet werden.

## Aktueller Scope

Nicht Teil dieses Slices: finale Pet-/Kanonen-Assets, vollständiges HUD, Fusion-Station, Traits, Rebirths, Game Passes und Produkt-IDs, Auto-Equip-Best sowie vollständiges Pet-Feuerverhalten. Diese Punkte bleiben in `tasks/sprint-1-vertical-slice.md` explizit offen.

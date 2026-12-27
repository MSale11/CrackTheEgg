# Asset-Anker-Vertrag

## Allgemein

- Alle Anker sind eindeutige Nachkommen des jeweiligen Station-/Boss-Modells.
- Engine-Code sucht Anker rekursiv über `WaitForChild`/`FindFirstChild`.
- `src/server/AssetFactory.lua` erzeugt die nativen Laufzeitmodelle aus dem Blender-P0-Pack. FBX-/Blend-Dateien bleiben Quellen und werden nicht automatisch geladen.
- `Cannon_Pivot` und `Cannon_Muzzle` sind `BasePart`-Anker mit eindeutiger Weltposition.
- Schalen und Weakspots dürfen vom Client nicht zerstört oder in ihrer Position verändert werden. Der Server ist Eigentümer aller Boss-Instanzen.
- Finale Assets müssen dieselben Namen behalten; ein Umbenennen erfordert ein Sprint-Update in `docs/GDD.md` und diesem Vertrag.

## Spieler-Station

| Name | Typ | Pflicht / Bedeutung |
| --- | --- | --- |
| `CannonPad_<userId>` | Model | Wurzel der persönlichen Spieler-Station |
| `Cannon_Pivot` | BasePart | Drehpunkt der Kanone; Server-Referenz für Ausrichtung |
| `Cannon_Muzzle` | BasePart | Server-eigener Startpunkt für Distanz- und Sichtlinienprüfung |
| `TurretSeat` | Seat | Echter Roblox-Sitz mit `ProximityPrompt`; Voraussetzung für das Feuern |
| `PetFormation` | Folder | Container der zehn Pet-Sockel |
| `Slot_01` … `Slot_10` | Model | Sockelmodelle; führende Null ist verbindlich |
| `PetAnchor` | BasePart | Equip-Position innerhalb jedes Slot-Modells |
| `HatchConsole` | Model | Brütslot-Konsole mit `SubmittedEggAnchor` |

## Boss-Arena

| Name | Typ | Pflicht / Bedeutung |
| --- | --- | --- |
| `EggBoss` | Model | Server-eigene Boss-Wurzel |
| `ShellLayer_1` … `ShellLayer_5` | BasePart | Primärteil der sichtbaren Schale; nur konfigurierte Layer werden erzeugt |
| `Boss_WeakspotAnchor` | BasePart | Server-eigene Weakspot-Position innerhalb des aktiven Layer-Modells |
| `Boss_CorePetAnchor` | BasePart | Pet-Projektion und Hatch-Reveal |
| `Boss_HPAnchor` | BasePart | Optionaler Welt-HP-Anker für späteres HUD |

## Native Slice-Modelle

`TeamService` erzeugt Plattform, CannonPad, Kanone, TurretSeat, HatchConsole und zehn Slot-Modelle. `HatchPoolService` erzeugt `EggBoss` mit den konfigurierten Ei-Layern sowie Weakspot-/Core-Ankern. `TeamService.addPet` erstellt die Pet-Modelle an den Slot-Ankern und stellt gespeicherte Pets beim Rejoin wieder her. Alle Laufzeitmodelle liegen unter `Workspace.ColossusHatch-World`.

## Weitere Welt-Anker

`FusionStation`, `IndexWall`, Damage-/Hatch-Leaderboards und weitere Arena-Deko sind im GDD vorgesehen, aber nicht Teil des Vertical Slice.

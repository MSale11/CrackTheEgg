# Asset-Anker-Vertrag

## Allgemein

- Alle Anker sind eindeutige Nachkommen des jeweiligen Station-/Boss-Modells.
- Engine-Code sucht Anker rekursiv über `WaitForChild`/`FindFirstChild`; fehlende Slice-Assets werden durch Platzhalter ersetzt.
- `Cannon_Pivot` und `Cannon_Muzzle` sind `BasePart` bzw. `Attachment`-kompatible Objekte mit eindeutiger Weltposition. Für den Slice werden `BasePart`-Anker verwendet.
- Schalen und Weakspots dürfen vom Client nicht zerstört oder in ihrer Position verändert werden. Der Server ist Eigentümer aller Boss-Instanzen.
- Finale Assets müssen dieselben Namen behalten; ein Umbenennen erfordert ein Sprint-Update in `docs/GDD.md` und diesem Vertrag.

## Spieler-Station

| Name | Typ | Pflicht / Bedeutung |
| --- | --- | --- |
| `CannonPad_<userId>` | Model | Wurzel der persönlichen Spieler-Station; finale Assets dürfen stattdessen unter `CannonPad` geführt und dem Spieler zugeordnet werden |
| `Cannon_Pivot` | BasePart | Drehpunkt der Kanone; Server-Referenz für Ausrichtung |
| `Cannon_Muzzle` | BasePart | Server-eigener Startpunkt für Distanz- und Sichtlinienprüfung |
| `PetFormation` | Model/Folder | Container der zehn Pet-Sockel |
| `Slot_01` … `Slot_10` | BasePart | Feste Equip-Anker; führende Null ist verbindlich |
| `HatchConsole` | BasePart/Model | Brütslot-Interaktion und spätere `T_avg`-/`T_eff`-Anzeige |

## Boss-Arena

| Name | Typ | Pflicht / Bedeutung |
| --- | --- | --- |
| `EggBoss` | Model | Server-eigene Boss-Wurzel |
| `ShellLayer_1` … `ShellLayer_5` | BasePart | Sichtbare Schalen; nur tatsächlich konfigurierte Layer werden erzeugt |
| `Boss_WeakspotAnchor` | BasePart | Server-eigene Weakspot-Position der aktiven Schicht |
| `Boss_CorePetAnchor` | BasePart | Pet-Projektion und Hatch-Reveal |
| `Boss_HPAnchor` | BasePart | Optionaler Welt-HP-Anker für späteres HUD |

## Weitere Welt-Anker

`FusionStation`, `IndexWall`, Damage-/Hatch-Leaderboards und die Ei-Boss-Arena sind im GDD vorgesehen, aber nicht Teil des Vertical Slice. Ihre Platzhalter dürfen erst mit dem jeweiligen Sprint verbindlich werden.

## Slice-Platzhalter

`TeamService` erzeugt `CannonPad_<userId>`, Kanonen-Anker und zehn Slots. `HatchPoolService` erzeugt `EggBoss`, drei Common-Egg-Schalen sowie Weakspot-/Core-Anker. Platzhalter sind anchored, für Projektile nicht kollidierend und eindeutig im Ordner `Workspace.ColossusHatch-World` auffindbar.

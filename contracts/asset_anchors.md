# Asset-Anker-Vertrag

## Allgemein

- Alle Anker sind eindeutige Nachkommen des jeweiligen Station-/Boss-Modells.
- Engine-Code sucht Anker rekursiv über `WaitForChild`/`FindFirstChild`.
- `src/server/AssetFactory.lua` erzeugt die nativen Laufzeitmodelle aus dem Blender-P0-Pack. FBX-/Blend-Dateien bleiben Quellen und werden nicht automatisch geladen.
- `StarterPlatform` und `BossPlatform` werden als Rojo-JSON-Modelle unter `assets/runtime/` erzeugt und sind vor dem Play-Test unter `Workspace/ColossusHatch-World` sichtbar. `TeamService.ensureWorld` erzeugt nur fehlende Modelle als Fallback.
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

Jedes Slot-Modell repliziert `SlotIndex`, `OwnerUserId` und `VisualScale`. Ein besetztes Pet-Modell heißt `PetVisual_<petUid>` und repliziert zusätzlich `PetUid`, `PetId`, `PetRarity`, `PetTier`, `PetVariant`, `SlotIndex`, `OwnerUserId`, `PetDPS`, `PetDamage` und `PetAttackInterval`. Der Client nutzt diese Attribute für sein lokales Tooltip; dafür ist kein zusätzlicher Remote erforderlich. Leere Slots haben kein `PetVisual` und lösen daher keinen Tooltip aus. Equip und Unequip erzeugen beziehungsweise entfernen das Modell serverseitig.

## Boss-Arena

| Name | Typ | Pflicht / Bedeutung |
| --- | --- | --- |
| `BossPlatform` | Model | Separate statische Bossbühne; `PlatformTop` ist anchored und kollisionsfähig |
| `EggBoss` | Model | Server-eigene Boss-Wurzel auf der Bossbühne |
| `ShellLayer_1` … `ShellLayer_5` | BasePart | Primärteil der sichtbaren Schale; nur konfigurierte Layer werden erzeugt |
| `Boss_WeakspotAnchor` | BasePart | Server-eigene Weakspot-Position innerhalb des aktiven Layer-Modells |
| `Boss_CorePetAnchor` | BasePart | Pet-Projektion und Hatch-Reveal |
| `Boss_HPAnchor` | BasePart | Optionaler Welt-HP-Anker für späteres HUD |

## Native Slice-Modelle

`TeamService` erzeugt CannonPad, Kanone, TurretSeat, HatchConsole und zehn Slot-Modelle sowie fehlende Plattform-Fallbacks. `HatchPoolService` erzeugt `EggBoss` mit den konfigurierten Ei-Layern sowie Weakspot-/Core-Ankern. Der Boss-Layer-Maßstab wird mit `GameConfig.Boss.VisualMultiplier = 10` multipliziert; jede Schicht wird mit ihrer Unterkante auf der Bossbühne ausgerichtet. Nur die aktive Schicht ist für Raycasts abfragbar; unsichtbare Schichten setzen `CanQuery = false`. `TeamService.addPet`, `equipPet` und `unequipPet` verwalten die Pet-Modelle an den Slot-Ankern und stellen gespeicherte Pets beim Rejoin wieder her. `PetCombatService` erzeugt temporäre `PetProjectile`-Parts mit `OwnerUserId`, `PetUid`, `SlotIndex`, `CycleId` und `LayerIndex`; sie sind nicht kollidierend und nicht abfragbar. Alle Weltmodelle liegen unter `Workspace.ColossusHatch-World`.

## Turret-Zielung

`TurretClient` zeigt das Fadenkreuz nur während eines gültigen Sitzes. Ein zentrierter Kamera-Raycast akzeptiert direkte Treffer auf Nachkommen des aktiven `EggBoss`; der eigene Charakter und alle `CannonPad_<userId>`-Modelle sind ausgeschlossen. Als Fallback projiziert `TurretMath.getProjectionDistance` den replizierten Schichtmittelpunkt auf denselben Strahl und prüft das Ergebnis gegen `layerSize`. Linksklick, R2, F und der mobile FEUER-Button senden denselben `FireCannon`-Trefferpunkt. Die serverseitige Ellipsoid-, Distanz- und Sichtlinienprüfung ist in `contracts/remotes_and_schemas.md` verbindlich beschrieben. Der FEUER-Button ist nicht selektierbar; die Inventar-Navigation wird beim Schließen deaktiviert und `GuiService.SelectedObject` geleert, damit WASD und Gamepad-Steuerung nicht im UI-Fokus bleiben.

## Pet-Tooltip

`PetTooltipClient` wirft höchstens alle 50 ms einen Raycast von der Kamera in Blickrichtung aus. Die Reichweite ist `GameConfig.Slots.TooltipDistance = 120`; der eigene Charakter ist ausgeschlossen. Ein Treffer wird nur akzeptiert, wenn er zu einem Pet mit `PetUid` oder zu einem Slot mit einem passenden besetzten Pet gehört. Andere Weltgeometrie verdeckt den Tooltip. Name und Element kommen aus `EggTiers.Pets`; Seltenheit, Tier, Variante, Slot und tatsächlicher DPS kommen aus den replizierten Attributen. Die Anzeige ist ausschließlich clientseitig und verändert keine Serverdaten.

## Weitere Welt-Anker

`FusionStation`, `IndexWall`, Damage-/Hatch-Leaderboards und weitere Arena-Deko sind im GDD vorgesehen, aber nicht Teil des Vertical Slice.

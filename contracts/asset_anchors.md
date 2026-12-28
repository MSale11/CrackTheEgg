# Asset-Anker-Vertrag

## Allgemein

- Alle Anker sind eindeutige Nachkommen des jeweiligen Station-/Boss-Modells.
- Engine-Code sucht Anker rekursiv über `WaitForChild`/`FindFirstChild`.
- `src/server/AssetFactory.lua` erzeugt die nativen Laufzeitmodelle. FBX-/Blend-Dateien bleiben Quellen; Eier und Animals verwenden die Mesh-/Textur-IDs aus `assets/studio-import/` und werden nicht über Pack-URLs oder `InsertService` geladen.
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
| `TurretSeat` | Seat | Echter Roblox-Sitz mit E-`ProximityPrompt` zum Aufsetzen; Voraussetzung für First-Person und Feuern |
| `PetFormation` | Folder | Container der zehn Pet-Sockel |
| `Slot_01` … `Slot_10` | Model | Sockelmodelle; führende Null ist verbindlich |
| `PetAnchor` | BasePart | Equip-Position innerhalb jedes Slot-Modells |
| `HatchConsole` | Model | Brütslot-Konsole mit `SubmittedEggAnchor` |

Jedes Slot-Modell repliziert `SlotModel = true`, `SlotIndex`, `OwnerUserId`, `VisualScale`, `Unlocked` und `UnlockText`. `Unlocked` wird aus den serverseitig gespeicherten Daten abgeleitet; `UnlockText` kommt aus derselben `GameConfig` wie die Freischaltprüfung. Ein besetztes Pet-Modell heißt `PetVisual_<petUid>` und repliziert zusätzlich `PetUid`, `PetId`, `PetRarity`, `PetTier`, `PetVariant`, `PetModelVariant`, `SlotIndex`, `OwnerUserId`, `PetDPS`, `PetDamage` und `PetAttackInterval`. Importierte Animals setzen außerdem `AssetStatus = "ImportedMesh"`; ihre Modellvariante wird aus der Rarity abgeleitet und nicht separat gespeichert. Der Client nutzt diese Attribute für sein lokales Tooltip; dafür ist kein zusätzlicher Remote erforderlich. Eigene leere Slots haben kein `PetVisual`, zeigen aber trotzdem Slotnummer, Status und Freischaltbedingung. Equip, Unequip, Hatch und Unlock aktualisieren die Slot-Attribute beziehungsweise Pet-Modelle serverseitig.

## Boss-Arena

| Name | Typ | Pflicht / Bedeutung |
| --- | --- | --- |
| `BossPlatform` | Model | Separate statische Bossbühne; `PlatformTop` ist anchored und kollisionsfähig |
| `EggBoss` | Model | Server-eigene Boss-Wurzel auf der Bossbühne |
| `ShellLayer_1` … `ShellLayer_5` | BasePart | Primärteil der sichtbaren Schale; nur konfigurierte Layer werden erzeugt |
| `Boss_WeakspotAnchor` | BasePart | Server-eigene Weakspot-Position innerhalb des aktiven Layer-Modells |
| `Boss_CorePetAnchor` | BasePart | Pet-Projektion und Hatch-Reveal |
| `Boss_HPAnchor` | BasePart | Optionaler Welt-HP-Anker für späteres HUD |

`EggBoss` und die Layer-Modelle replizieren `EggId`, `EggTier`, `EggName`, `EggStyle`, `EggModel` und `AssetStatus = "ImportedMesh"`. Die acht Zuordnungen lauten Commun (1), Rare (2), Glace (3), Epique (4), Lave (5), Legendaire (6), Mythique (7) und Galaxie (8); die internen Save-IDs bleiben stabil. `AssetFactory.createEggShell(layer, scale, egg)` erzeugt aus den exportierten Mesh-/Textur-IDs ein echtes MeshPart pro Layer. Die ei-spezifische `ShellSize` (rund 2,56 × 3,30 × 2,56, mit exakten Export-Floatwerten) steuert Skalierung und Unterkanten-Ausrichtung. PrimaryPart, Weakspot-/Core-Anker und Layer-Sichtbarkeit bleiben unverändert. Ein prozeduraler Fallback existiert für unvollständige Konfigurationen und Ladefehler; `ShellHeight` am Layer steuert dann die jeweilige tatsächliche Ausrichtung. Details stehen in `docs/egg_tiers_v1.md`.

## Native Slice-Modelle

`TeamService` erzeugt CannonPad, Kanone, TurretSeat, HatchConsole und zehn Slot-Modelle sowie fehlende Plattform-Fallbacks. `HatchPoolService` erzeugt `EggBoss` mit den konfigurierten Ei-Layern sowie Weakspot-/Core-Ankern. Der Boss-Layer-Maßstab wird mit `GameConfig.Boss.VisualMultiplier = 10` multipliziert; jede Schicht wird mit ihrer Unterkante auf der Bossbühne ausgerichtet. Nur die aktive Schicht ist für Raycasts abfragbar; unsichtbare Schichten setzen `CanQuery = false`. `TeamService.addPet`, `equipPet`, `unequipPet` und `autoEquipBest` verwalten die Pet-Modelle an den Slot-Ankern und stellen gespeicherte Pets beim Rejoin wieder her. Auto-Equip zerstört dafür nur die eigenen `PetVisual_<petUid>`-Modelle und erzeugt die neu sortierte Formation an denselben `PetAnchor`-Positionen neu; Slot-Modelle und fremde Stationen bleiben unverändert. Der Inventar-Button heißt `AutoEquipBest`. `PetCombatService` erzeugt temporäre `PetProjectile`-Parts mit `OwnerUserId`, `PetUid`, `SlotIndex`, `CycleId` und `LayerIndex`; sie sind nicht kollidierend und nicht abfragbar. Alle Weltmodelle liegen unter `Workspace.ColossusHatch-World`.

## Animal-Laufzeitmodelle

Die 42 aktiven Animal-Definitionen in `EggTiers.Pets` enthalten `MinTier`, native `Size`, `MeshId`, verfügbare `Variants` sowie Base-/Special-Texturreferenzen. Ihre Egg-Pools sind disjunkt und folgen dem aufsteigenden Bounding-Volume. Die elf mit `Legacy = true` markierten Pup-Definitionen bleiben für alte Save-Daten gültig, kommen aber in keinem Pool vor.

Pro sichtbarem Animal erzeugt `AssetFactory.createPet` genau ein `MeshPart` namens `AnimalMesh` und ein `SurfaceAppearance` über `AssetService:CreateMeshPartAsync` und `CreateSurfaceAppearanceAsync`. Templates werden lazy gecacht und geclont; bei einem SurfaceAppearance-Fehler verwenden Mesh-`TextureContent` und `Color` den Fallback. Bones, AnimationController, Animator, ParticleEmitter, PointLight und die übrigen Rig-/Editor-Instanzen aus `ANimals.rbxm` werden nicht geladen; die Darstellung ist zunächst statisch. `EggTiers.getModelVariant` mappt Common → Base, Rare/Epic → Gold, Legendary → Diamond und Mythic/Godly → Rainbow und fällt bei fehlenden Varianten auf Base/Gold/Diamond/Rainbow in dieser Reihenfolge zurück. Die größte native Achse wird auf `1.6 + 0.18 × (MinTier − 1)` vor dem Slot-Faktor normiert. `TeamService` positioniert importierte Pets anhand ihrer tatsächlichen Bounding-Box über dem `PetAnchor`.

## Turret-Zielung

`TurretClient` zeigt das Fadenkreuz nur während eines gültigen Sitzes. Ein zentrierter Kamera-Raycast akzeptiert direkte Treffer auf Nachkommen des aktiven `EggBoss`; der eigene Charakter und alle `CannonPad_<userId>`-Modelle sind ausgeschlossen. Als Fallback projiziert `TurretMath.getProjectionDistance` den replizierten Schichtmittelpunkt auf denselben Strahl und prüft das Ergebnis gegen `layerSize`. Linksklick, R2, F und der mobile FEUER-Button senden denselben `FireCannon`-Trefferpunkt. Die serverseitige Ellipsoid-, Distanz- und Sichtlinienprüfung ist in `contracts/remotes_and_schemas.md` verbindlich beschrieben. Beim Aufsetzen setzt der Client `CameraMode.LockFirstPerson`, `CameraType.Custom`, ein Humanoid/Root als `CameraSubject`, `MouseBehavior.LockCenter` und `MouseIconEnabled = false`. **E** löst den entprellten Absteig über `ToggleTurretSeat` aus; der Prompt verwendet ebenfalls E zum Aufsetzen und ist während der Sitzbelegung deaktiviert, damit kein doppelter Toggle entsteht. Vor jedem Aufsetzen speichert der Client `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` und `MouseIconEnabled` in `outsideSeatState`. Beim Absteigen werden genau diese Werte wiederhergestellt; ist das gespeicherte Subject nicht mehr gültig, dient das aktuelle Humanoid/Root als Fallback. Property-Listener auf `CameraMode` und `MouseBehavior` verwenden denselben Snapshot, damit Roblox den vorherigen Zustand nicht anschließend überschreibt. Nur ein unerwartetes `LockCenter` bei einem Snapshot ohne `LockCenter` wird korrigiert; `LockCurrentPosition` der Rechtsklick-Kamera bleibt dynamisch unverändert. Der FEUER-Button ist nicht selektierbar; die Inventar-Navigation wird beim Schließen deaktiviert und `GuiService.SelectedObject` geleert, damit WASD und Gamepad-Steuerung nicht im UI-Fokus bleiben.

## Marktplatz

`Marketplace` wird beim Serverstart als natives Modell unter `Workspace.ColossusHatch-World` erzeugt. Die Bodenposition kommt aus `GameConfig.Marketplace.Position = { X = 0, Y = 0, Z = 70 }`; das PrimaryPart `MarketplaceBase` liegt dadurch mit seiner Mitte bei Y = 0,25 auf der Hauptplattform. Pflicht-Anker sind `MarketplaceBase`, `MarketplaceCounter`, `MarketplaceCounterTop`, `MarketplaceRoof`, `MarketplaceSign`, `MarketplaceSignText` und `MarketplaceAnchor`. Am Counter liegt `MarketplacePrompt` mit **E**, `MaxActivationDistance = 8` und `RequiresLineOfSight = false`. `CannonService` sendet bei `Triggered` ausschließlich an den auslösenden Spieler `MarketplaceOpened`. `MarketplaceClient` lädt dann frische `RequestState`-Daten und teilt die Anzeige in die Tabs `Tab_Turret` (**TURRET-UPGRADES**) und `Tab_PetSlots` (**PET-SOCKEL**). Turret-Käufe laufen über `UpgradeCannon`; der Pet-Tab bietet vorerst Sockel 2 für 250 Coins und Sockel 3 für 750 Coins über `UnlockSlot` an. Beide Wege prüfen Coins und Voraussetzungen serverseitig; bei Sockeln gilt zusätzlich die Reihenfolge `unlocked + 1`. Beim Öffnen speichert `MarketplaceClient` `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` und `MouseIconEnabled`, suspendiert über `TurretClient.setInterfaceProtectionSuspended(true)` die Turret-Property-Korrektur und setzt **Classic**, **Custom**, Humanoid/Root als Subject sowie **Default** mit sichtbarem Mauszeiger. Beim Schließen wird der Snapshot wiederhergestellt und die Suspendierung über `false` beendet.

## Fusionslab

`FusionStation` wird beim Serverstart als natives Modell unter `Workspace.ColossusHatch-World` erzeugt. `GameConfig.FusionStation.Position = { X = 120, Y = 0, Z = 40 }` legt die Bodenposition auf der Hauptplattform fest; das PrimaryPart `FusionStationBase` liegt mit seiner Mitte bei Y = 0,3 und ist zur Plattformmitte ausgerichtet. Pflicht-Anker sind `FusionStationBase`, `FusionInput_1` bis `FusionInput_3`, `FusionInputAnchor_1` bis `FusionInputAnchor_3`, `FusionResult` als schwebendes Podest über `FusionResultBeam`, `FusionResultAnchor`, `FusionConsole`, `FusionConsoleScreen`, `FusionSign`, `FusionSignText` und `FusionStationAnchor`.

Am `FusionConsole` liegt `FusionPrompt` mit **E**, `MaxActivationDistance = 8` und `RequiresLineOfSight = false`. `FusionService` sendet bei `Triggered` ausschließlich an den auslösenden Spieler `FusionStationOpened` und prüft beim eigentlichen `FusePets`-Request die Distanz erneut. `FusionClient` zeigt im `FusionStationUI` (DisplayOrder 55) das serverseitige Inventar, lässt nur nicht ausgerüstete Pets mit gleicher Pet-ID und Variante auswählen und entprellt den Fusions-Button. Beim Öffnen sichert der Client `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` und `MouseIconEnabled`, suspendiert die Turret-Property-Korrektur und verwendet Classic/Custom mit Default-Maus und sichtbarem Cursor. **X**, **Esc** oder Gamepad **B** schließen das Fenster und stellen den Snapshot wieder her; **E** bleibt ausschließlich dem Welt-Prompt vorbehalten, damit Öffnen und Schließen nicht doppelt auslösen.

## Auto-Turret

`GameConfig.Turret.AutoFireStatMultiplier = 0.8` und `AutoFireTickInterval = 0.1` steuern die Automatik. `cannon.autoFire` ist persistent `0` oder `1` und wird als `autoFire` im State-Snapshot repliziert. `CannonConfig.MaxLevels.AutoFire = 1`; der einmalige Kauf über `UpgradeCannon` kostet `0` Coins. `CannonConfig.shouldAutoFire(autoFire, seated)` erlaubt Automatikschüsse nur bei freigeschaltetem Upgrade und `seated ~= true`. Sowohl `fireAutomaticPlayers` im serverseitigen `RunService.Heartbeat` als auch der eigentliche `fire`-Schussweg prüfen diese Bedingung über `TeamService.isPlayerSeated(player)`. Während der eigenen Sitzbelegung pausiert die Automatik daher vollständig und setzt nach dem Absteigen auf `target.layerPosition` wieder ein. Dabei gelten dieselben Ellipsoid-, Distanz- und Sichtlinienprüfungen wie beim manuellen Schuss. `lastAutoShots` ist vom manuellen Cooldown getrennt; Schaden wird mit `0.8` multipliziert und der Cooldown durch `0.8` geteilt. Automatikschüsse erhalten keinen Weakspot-Bonus. Manuelle Schüsse im Sitz behalten volle Stats, eigenen Cooldown und Weakspot-Treffer, ohne dass gleichzeitig Automatikschüsse hinzukommen.

## Main-HUD

`GameHudClient` erzeugt drei clientseitige ScreenGuis: `ColossusHatchMainHUD` (DisplayOrder 10), `ColossusHatchSettings` (45) und `ColossusHatchToasts` (60). Bestehende Ebenen bleiben `PetTooltip` (20), `TurretHud` (30), `PetInventory` (40), `UpgradeMarketplace` (50) und `FusionStationUI` (55). Das Main-HUD zeigt Branding, Coins, Boss-HP, Navigation und Auto-/Manuell-Vorteile; Toasts erscheinen über allen Menüs.

Coins, Boss-HP und Auto-Status kommen aus `RequestState`/`StateChanged`; `InventoryChanged` aktualisiert Coins und `MarketplaceClient.PurchaseCompleted` löst einen weiteren State-Refresh aus. `Notice`, `LayerBroken` und `HatchResult` erzeugen Toasts. Die Navigation verwendet `InventoryClient.toggle` und `MarketplaceClient.setOpen`; letzteres öffnet nur in Reichweite von `GameConfig.Marketplace.PromptDistance + 2`, sonst erscheint ein Weg-Hinweis. Der E-Prompt am Stand bleibt unverändert. Einstellungen für Animationen, Pet-Tooltips über `PetTooltipClient.setEnabled` und kompaktes HUD gelten nur für die aktuelle Client-Session.

Die HUD-Implementierung ist eigenständig und enthält keine Originaldateien oder Skripte des UIverse-Kits. Quelle und Credit sind in `docs/THIRD_PARTY_NOTICES.md` dokumentiert.

## Pet-Tooltip

`PetTooltipClient` wirft höchstens alle 50 ms einen Raycast von der Kamera in Blickrichtung aus. Die Reichweite ist `GameConfig.Slots.TooltipDistance = 120`; der eigene Charakter ist ausgeschlossen und andere Weltgeometrie verdeckt den Tooltip. Über `SlotModel` wird das eigentliche Slot-Modell erkannt; ein passendes Pet wird direkt über `PetUid` oder unter seinem `PetAnchor` gefunden. Eigene leere und gesperrte Slots zeigen Slotnummer, `Unlocked`-Status und `UnlockText`; leere freigeschaltete Slots verweisen zusätzlich auf das Inventar. Besetzte eigene Slots zeigen diese Slot-Daten sowie Name, Seltenheit, Tier, Variante, Element und tatsächlichen DPS. Fremde besetzte Pets behalten die Pet-Anzeige mit Slotnummer, fremde leere Slots bleiben ausgeblendet. Name und Element kommen aus `EggTiers.Pets`; die übrigen Pet-Werte kommen aus den replizierten Attributen. Die Panelhöhe folgt der Zeilenzahl. Die Anzeige ist ausschließlich clientseitig und verändert keine Serverdaten.

## Weitere Welt-Anker

`IndexWall`, Damage-/Hatch-Leaderboards und weitere Arena-Deko sind im GDD vorgesehen, aber noch nicht implementiert. Die `FusionStation` ist im eigenen Abschnitt oben und in `tasks/sprint-4-progression.md` spezifiziert.

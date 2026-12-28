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
| `TurretSeat` | Seat | Echter Roblox-Sitz mit E-`ProximityPrompt` zum Aufsetzen; Voraussetzung für First-Person und Feuern |
| `PetFormation` | Folder | Container der zehn Pet-Sockel |
| `Slot_01` … `Slot_10` | Model | Sockelmodelle; führende Null ist verbindlich |
| `PetAnchor` | BasePart | Equip-Position innerhalb jedes Slot-Modells |
| `PetSlotPrompt` | ProximityPrompt | E-/Gamepad-X-/Touch-Zugriff auf den eigenen Sockel; öffnet das Inventar mit Slotvorgabe |
| `HatchConsole` | Model | Brütslot-Konsole mit `SubmittedEggAnchor` |

Jedes Slot-Modell repliziert `SlotModel = true`, `SlotIndex`, `OwnerUserId`, `VisualScale`, `Unlocked` und `UnlockText`. `Unlocked` wird aus den serverseitig gespeicherten Daten abgeleitet; `UnlockText` kommt aus derselben `GameConfig` wie die Freischaltprüfung. Ein besetztes Pet-Modell heißt `PetVisual_<petUid>` und repliziert zusätzlich `PetUid`, `PetId`, `PetRarity`, `PetTier`, `PetVariant`, optional `PetTrait`, `SlotIndex`, `OwnerUserId`, `PetDPS`, `PetDamage` und `PetAttackInterval`. Der Client nutzt diese Attribute für sein lokales Tooltip; dafür ist kein zusätzlicher Remote erforderlich. Eigene leere Slots haben kein `PetVisual`, zeigen aber trotzdem Slotnummer, Status und Freischaltbedingung. Equip, Unequip, Hatch und Unlock aktualisieren die Slot-Attribute beziehungsweise Pet-Modelle serverseitig. `PetSlotPrompt` liegt an der sichtbaren Slot-Basis, verwendet **E**, Gamepad **X**, `ClickablePrompt = true` und 8 Studs Reichweite; `ActionText` wechselt zwischen „Pet einsetzen“, „Pet verwalten“ und „Sockel ansehen“. Nur die Eigentümer-UserId darf den Sockel öffnen.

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

`TeamService` erzeugt CannonPad, Kanone, TurretSeat, HatchConsole und zehn Slot-Modelle sowie fehlende Plattform-Fallbacks. `FormationMath.getSlotOffset` zentriert alle zehn Slots in einer einzigen Reihe mit gemeinsamer Z-Position; die Reihenbreite beträgt 117,02 Studs und `GameConfig.Station.ColumnSpacing = 120` lässt 2,98 Studs Abstand zwischen Nachbarstationen. Das Fusionslab ist bei X = 145 positioniert, damit seine orientierte Basis keine Slot-Reihe überschneidet und vollständig auf der Hauptplattform bleibt. `HatchPoolService` erzeugt `EggBoss` mit den konfigurierten Ei-Layern sowie Weakspot-/Core-Ankern. Der Boss-Layer-Maßstab wird mit `GameConfig.Boss.VisualMultiplier = 20` multipliziert; jede Schicht wird mit ihrer Unterkante auf der Bossbühne ausgerichtet. Die erste Schicht ist 150 Studs breit und passt auf die 180 Studs breite Bossplattform; `GameConfig.Boss.Position.Y = 123.5` entspricht ihrer berechneten Mitte. Nur die aktive Schicht ist für Raycasts abfragbar; unsichtbare Schichten setzen `CanQuery = false`. `TeamService.addPet`, `equipPet`, `unequipPet` und `autoEquipBest` verwalten die Pet-Modelle an den Slot-Ankern und stellen gespeicherte Pets beim Rejoin wieder her. Auto-Equip zerstört dafür nur die eigenen `PetVisual_<petUid>`-Modelle und erzeugt die neu sortierte Formation an denselben `PetAnchor`-Positionen neu; Slot-Modelle und fremde Stationen bleiben unverändert. Der Inventar-Button heißt `AutoEquipBest`. `PetCombatService` erzeugt temporäre `PetProjectile`-Parts mit `OwnerUserId`, `PetUid`, `SlotIndex`, `CycleId` und `LayerIndex`; sie sind nicht kollidierend und nicht abfragbar. Alle Weltmodelle liegen unter `Workspace.ColossusHatch-World`.

## Turret-Zielung

`TurretClient` zeigt das Fadenkreuz nur während eines gültigen Sitzes. Ein zentrierter Kamera-Raycast akzeptiert direkte Treffer auf Nachkommen des aktiven `EggBoss`; der eigene Charakter und alle `CannonPad_<userId>`-Modelle sind ausgeschlossen. Als Fallback projiziert `TurretMath.getProjectionDistance` den replizierten Schichtmittelpunkt auf denselben Strahl und prüft das Ergebnis gegen `layerSize`. Linksklick, R2, F und der mobile FEUER-Button senden denselben `FireCannon`-Trefferpunkt. Die serverseitige Ellipsoid-, Distanz- und Sichtlinienprüfung ist in `contracts/remotes_and_schemas.md` verbindlich beschrieben. Beim Aufsetzen setzt der Client `CameraMode.LockFirstPerson`, `CameraType.Custom`, ein Humanoid/Root als `CameraSubject`, `MouseBehavior.LockCenter` und `MouseIconEnabled = false`. **E** löst den entprellten Absteig über `ToggleTurretSeat` aus; der Prompt verwendet ebenfalls E zum Aufsetzen und ist während der Sitzbelegung deaktiviert, damit kein doppelter Toggle entsteht. Vor jedem Aufsetzen speichert der Client `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` und `MouseIconEnabled` in `outsideSeatState`. Beim Absteigen werden genau diese Werte wiederhergestellt; ist das gespeicherte Subject nicht mehr gültig, dient das aktuelle Humanoid/Root als Fallback. Property-Listener auf `CameraMode` und `MouseBehavior` verwenden denselben Snapshot, damit Roblox den vorherigen Zustand nicht anschließend überschreibt. Nur ein unerwartetes `LockCenter` bei einem Snapshot ohne `LockCenter` wird korrigiert; `LockCurrentPosition` der Rechtsklick-Kamera bleibt dynamisch unverändert. Der FEUER-Button ist nicht selektierbar; die Inventar-Navigation wird beim Schließen deaktiviert und `GuiService.SelectedObject` geleert, damit WASD und Gamepad-Steuerung nicht im UI-Fokus bleiben. Während `MenuInputClient` ein Menü offen hat, werden Sitzkamera, Fadenkreuz, Feuern und Absteigen suspendiert; `ContextActionService` konsumiert die Schließ-Tasten, damit sie keine Welt-Aktion erneut auslösen.

## Marktplatz

`Marketplace` wird beim Serverstart als natives Modell unter `Workspace.ColossusHatch-World` erzeugt. Die Bodenposition kommt aus `GameConfig.Marketplace.Position = { X = 0, Y = 0, Z = 70 }`; das PrimaryPart `MarketplaceBase` liegt dadurch mit seiner Mitte bei Y = 0,25 auf der Hauptplattform. Pflicht-Anker sind `MarketplaceBase`, `MarketplaceCounter`, `MarketplaceCounterTop`, `MarketplaceRoof`, `MarketplaceSign`, `MarketplaceSignText` und `MarketplaceAnchor`. Am Counter liegt `MarketplacePrompt` mit **E**, `MaxActivationDistance = 8` und `RequiresLineOfSight = false`. `CannonService` sendet bei `Triggered` ausschließlich an den auslösenden Spieler `MarketplaceOpened`. `MarketplaceClient` lädt dann frische `RequestState`-Daten und teilt die Anzeige in die Tabs `Tab_Turret` (**TURRET-UPGRADES**) und `Tab_PetSlots` (**PET-SOCKEL**). Turret-Käufe laufen über `UpgradeCannon`; der Pet-Tab bietet vorerst Sockel 2 für 250 Coins und Sockel 3 für 750 Coins über `UnlockSlot` an. Beide Wege prüfen Coins und Voraussetzungen serverseitig; bei Sockeln gilt zusätzlich die Reihenfolge `unlocked + 1`. Beim Öffnen sichert der zentrale `MenuInputClient` `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` und `MouseIconEnabled`, suspendiert über `TurretClient.setInterfaceProtectionSuspended(true)` die Turret-Property-Korrektur und setzt **Classic**, **Custom**, Humanoid/Root als Subject sowie **Default** mit sichtbarem Mauszeiger. **E**, **Esc**, Gamepad **B** oder X schließen das Menü; dabei wird der Snapshot wiederhergestellt und die Suspendierung beendet.

## Fusionslab

`FusionStation` wird nach erfolgreicher optionaler Fusions-Initialisierung als natives Modell unter `Workspace.ColossusHatch-World` erzeugt. `TeamService.ensureFusionStation` ist vom Core-`ensureWorld` entkoppelt; `InitGuard.runOptional` enthält Require- und Init-Fehler von Server- und Client-Fusion, damit sie HatchPool, Cannon, PetCombat, Main-HUD und Turret nicht mehr am Start hindern. Der Modulname und der ursprüngliche Fehler werden über `warn` protokolliert. `GameConfig.FusionStation.Position = { X = 145, Y = 0, Z = 40 }` legt die Bodenposition auf der Hauptplattform fest; das PrimaryPart `FusionStationBase` liegt mit seiner Mitte bei Y = 0,3 und ist zur Plattformmitte ausgerichtet. Pflicht-Anker sind `FusionStationBase`, `FusionInput_1` bis `FusionInput_3`, `FusionInputAnchor_1` bis `FusionInputAnchor_3`, `FusionResult` als schwebendes Podest über `FusionResultBeam`, `FusionResultAnchor`, `FusionConsole`, `FusionConsoleScreen`, `FusionSign`, `FusionSignText` und `FusionStationAnchor`.

Am `FusionConsole` liegt `FusionPrompt` mit **E**, **Gamepad X**, `ClickablePrompt = true`, `MaxActivationDistance = 8` und `RequiresLineOfSight = false`. Die Station wird vor `PivotTo` geparentet. `FusionService` sendet bei `Triggered` ausschließlich an den auslösenden Spieler `FusionStationOpened` und prüft beim eigentlichen `FusePets`-Request die Distanz erneut. Zusätzlich öffnet `FusionClient` bei **E** in Reichweite einer sichtbaren Station selbst; ein Duplicate-Open-Guard verhindert doppelte Snapshots durch Prompt und Fallback. `FusionStationUI` (DisplayOrder 55) zeigt links `InventoryPane` und rechts `FusionDropZone` mit `PreviewSlot_1` bis `PreviewSlot_3` sowie `ResultPreview`. Pets werden über einen eigenen `FusionDragGhost` und globale Maus-/Touch-Input-Events in die Drop-Zone gezogen; Klick und Gamepad-Auswahl bleiben als Alternative erhalten. Die Vorschau zeigt nächste Variante, Multiplikator, höchstes Tier, höchste Rarity und den gemeinsamen Trait; gemischte Traits werden bereits in der Auswahl gemeldet, während der Server weiterhin endgültig validiert. Beim Öffnen sichert der zentrale `MenuInputClient` `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` und `MouseIconEnabled`, suspendiert die Turret-Property-Korrektur und verwendet Classic/Custom mit Default-Maus und sichtbarem Cursor. **E**, **X**, **Esc** oder Gamepad **B** schließen das Fenster und stellen den Snapshot wieder her.

## Auto-Turret

`GameConfig.Turret.AutoFireStatMultiplier = 0.8` und `AutoFireTickInterval = 0.1` steuern die Automatik. `cannon.autoFire` ist persistent `0` oder `1` und wird als `autoFire` im State-Snapshot repliziert. `CannonConfig.MaxLevels.AutoFire = 1`; der einmalige Kauf über `UpgradeCannon` kostet `0` Coins. `CannonConfig.shouldAutoFire(autoFire, seated)` erlaubt Automatikschüsse nur bei freigeschaltetem Upgrade und `seated ~= true`. Sowohl `fireAutomaticPlayers` im serverseitigen `RunService.Heartbeat` als auch der eigentliche `fire`-Schussweg prüfen diese Bedingung über `TeamService.isPlayerSeated(player)`. Während der eigenen Sitzbelegung pausiert die Automatik daher vollständig und setzt nach dem Absteigen auf `target.layerPosition` wieder ein. Dabei gelten dieselben Ellipsoid-, Distanz- und Sichtlinienprüfungen wie beim manuellen Schuss. `lastAutoShots` ist vom manuellen Cooldown getrennt; Schaden wird mit `0.8` multipliziert und der Cooldown durch `0.8` geteilt. Automatikschüsse erhalten keinen Weakspot-Bonus. Manuelle Schüsse im Sitz behalten volle Stats, eigenen Cooldown und Weakspot-Treffer, ohne dass gleichzeitig Automatikschüsse hinzukommen.

## Main-HUD

`GameHudClient` erzeugt drei clientseitige ScreenGuis: `ColossusHatchMainHUD` (DisplayOrder 10), `ColossusHatchSettings` (45) und `ColossusHatchToasts` (60). Bestehende Ebenen bleiben `PetTooltip` (20), `TurretHud` (30), `PetInventory` (40), `UpgradeMarketplace` (50) und `FusionStationUI` (55). Das Main-HUD zeigt Branding, Coins, Boss-HP, Navigation und Auto-/Manuell-Vorteile; Toasts erscheinen über allen Menüs.

Coins, Boss-HP und Auto-Status kommen aus `RequestState`/`StateChanged`; `InventoryChanged` aktualisiert Coins und `MarketplaceClient.PurchaseCompleted` löst einen weiteren State-Refresh aus. `Notice`, `LayerBroken` und `HatchResult` erzeugen Toasts. Die Navigation verwendet `InventoryClient.toggle` und `MarketplaceClient.setOpen`; letzteres öffnet nur in Reichweite von `GameConfig.Marketplace.PromptDistance + 2`, sonst erscheint ein Weg-Hinweis. Der E-Prompt am Stand bleibt unverändert. Einstellungen für Animationen, Pet-Tooltips über `PetTooltipClient.setEnabled` und kompaktes HUD gelten nur für die aktuelle Client-Session.

Die HUD-Implementierung ist eigenständig und enthält keine Originaldateien oder Skripte des UIverse-Kits. Quelle und Credit sind in `docs/THIRD_PARTY_NOTICES.md` dokumentiert.

## Pet-Tooltip

`PetTooltipClient` wirft höchstens alle 50 ms einen Raycast von der Kamera in Blickrichtung aus. Die Reichweite ist `GameConfig.Slots.TooltipDistance = 120`; der eigene Charakter ist ausgeschlossen und andere Weltgeometrie verdeckt den Tooltip. Über `SlotModel` wird das eigentliche Slot-Modell erkannt; ein passendes Pet wird direkt über `PetUid` oder unter seinem `PetAnchor` gefunden. Eigene leere und gesperrte Slots zeigen Slotnummer, `Unlocked`-Status und `UnlockText`; leere freigeschaltete Slots verweisen zusätzlich auf das Inventar. Besetzte eigene Slots zeigen diese Slot-Daten sowie Name, Seltenheit, Tier, Variante, Element und tatsächlichen DPS; ein repliziertes `PetTrait` ergänzt Name und Beschreibung aus `TraitConfig`. Fremde besetzte Pets behalten die Pet-Anzeige mit Slotnummer, fremde leere Slots bleiben ausgeblendet. Name und Element kommen aus `EggTiers.Pets`; die übrigen Pet-Werte kommen aus den replizierten Attributen. Die Panelhöhe folgt der Zeilenzahl. Die Anzeige ist ausschließlich clientseitig und verändert keine Serverdaten.

## Weitere Welt-Anker

`IndexWall`, Damage-/Hatch-Leaderboards und weitere Arena-Deko sind im GDD vorgesehen, aber noch nicht implementiert. Die `FusionStation` ist im eigenen Abschnitt oben und in `tasks/sprint-4-progression.md` spezifiziert.

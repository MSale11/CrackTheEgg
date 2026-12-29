# Remotes und DataStore-Schema v6

Alle Remotes liegen unter `ReplicatedStorage.ColossusRemotes`. `src/shared/RemoteSchemas.lua` ist die autoritative, Roblox-unabhängige Datenquelle für Name, Kind, Direction, Arguments und Returns aller 41 Remotes; `src/shared/Remotes.lua` erzeugt daraus die Remote-Instanzen. `src/shared/SchemaValidate.lua` validiert number, string, boolean, table, nil und Vector3 sowie feste Wertelisten, optionale Felder, verschachtelte Fields, Arrays und Maps. Zahlen müssen endlich sein; Integer-, Min-/Max- und Items-Grenzen werden ebenfalls geprüft. `Default` ist deklarative Metainformation für den jeweiligen Handler und wird vom reinen Validator nicht in die Payload geschrieben. Unbekannte Felder und falsch typisierte Payloads werden abgelehnt.

Jeder der 25 Client→Server-Handler ruft vor seiner Spiellogik `RemoteValidation.validate` auf. Bei ungültigen Payloads protokolliert `src/server/RemoteValidation.lua` Spieler, Remote-Namen und die vollständige Fehlerliste und verwirft den Call ohne Kick oder Exception. RemoteFunctions liefern dabei ihre kontrollierte `InvalidPayload`-Antwort. Vector3 wird produktiv strikt als endlicher Roblox-Vector3 geprüft; nur die Standalone-Tests injizieren einen reinen Adapter für vektorähnliche Testdaten. `scripts/validate_remote_wiring.py` und `tests/RemoteSchemas.spec.lua` prüfen Schemas, Client-Referenzen, eingehende Handler, ausgehende Events und Guard-Abdeckung bidirektional gegen das generierte `tests/RemoteWiringManifest.lua`.

## Modale Client-Eingaben

`MenuInputClient` ist die einzige Instanz für Menü-Kamera und Maus. Beim Öffnen sichert sie `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` und `MouseIconEnabled`, suspendiert über `TurretClient.setInterfaceProtectionSuspended(true)` die Turret-Korrektur und verwendet Classic/Custom mit `MouseBehavior.Default` sowie sichtbarem Cursor. Beim Schließen stellt sie genau diesen Snapshot wieder her. Inventar, Marktplatz, Fusionslab, Rebirth, Pet-Index, Quests und Einstellungen registrieren eigene Close-Handler; ein Menüwechsel schließt den vorherigen Besitzer, bevor der neue Snapshot erfasst wird.

Solange ein Menü aktiv ist, bindet der Manager **E**, **Esc** und Gamepad **B** über `ContextActionService` und gibt `Enum.ContextActionResult.Sink` zurück. Der konsumierte Tastendruck löst daher keinen Welt-Prompt, Turret-Absteig oder Schuss aus. `TurretClient` blockiert während der Suspendierung zusätzlich Sitzkamera, Fadenkreuz, Feuern und Absteigen; ein währenddessen geänderter Sitzstatus wird beim Schließen nachgezogen. Die bereits vorhandenen Turret-Snapshots bleiben davon unberührt.

Zusätzlich erzeugt der Manager die eigene Layer `ColossusHatchModalInput` mit `DisplayOrder = 35` und einem vollflächigen, aktiven `ModalInputBlocker`. Sie liegt über Navigation (12) und Turret HUD (30), aber unter Inventar (40), Einstellungen (45), Marktplatz (50), Fusionslab (55), Rebirth (56), Pet-Index (57) und Quests (58). Property-Listener auf `MouseBehavior`, `MouseIconEnabled`, `CameraMode` und `CameraType` korrigieren externe Änderungen nur solange `activeMenu` gesetzt ist; es gibt keine RenderStepped-/Heartbeat-Schleife. Vor der Snapshot-Rückgabe werden diese Listener getrennt. `[ColossusHatch] Menu opened/closed` und `[ColossusHatch] Modal input corrected` protokollieren die tatsächlichen Werte für die Studio-Diagnose.

`MenuInputClient.init()` verfolgt außerdem `GuiService.SelectedObject` ereignisgesteuert und markiert ausgewählte `GuiButton` mit einem Cyan-`UIStroke`. Beim Wechsel oder Schließen stellt es die ursprünglichen Rahmenwerte wieder her beziehungsweise zerstört den temporären `SelectionFocusStroke`; dafür existiert keine Render-/Heartbeat-Schleife und keine Kamera-/Maus-Änderung. Die Slice-Hotkeys **1 frei, 2 Marktplatz, 3 Fusion, 4 Rebirth, 5 Pet-Index** bleiben client-lokal, verwenden die bisherigen Stations-Näheregeln und erzeugen keine neuen Remotes oder Payloads.

`GamepadNavigationClient` ergänzt außerhalb geöffneter Menüs und außerhalb des Turret-Sitzes **D-pad Up = Marktplatz, Right = Fusion, Down = Pet-Index, Left = Rebirth**. Die Handler verwenden dieselben Nähe-Regeln und vorhandenen Menüfunktionen wie die Hotkeys; Inventar bleibt auf I/Y; Taste 1 ist frei und B schließt Menüs. Die Weltbelegung läuft nur bei aktivem Gamepad, ohne `gameProcessed`, ohne aktives Menü und ohne `Humanoid.SeatPart`. Sie bindet kein `ContextActionService` und gibt kein `Sink` zurück, wodurch die `GuiService`-Navigation innerhalb der Menüs unverändert bleibt. Sticks, Kamera, Bewegung, X/Y/B und R2 erhalten keine neuen Bindungen. Auch diese Schnellzugriffe erzeugen keine Remotes, Payload- oder DataStore-Änderungen; bei fehlender Nähe abgelehnte Aktionen melden sich ausschließlich über einen clientlokalen HUD-Hinweis. Details stehen in `docs/cross_platform_v1.md`.

`JoinIntroClient` verwendet keinen Remote und verändert keine Payload- oder DataStore-Schemata. Sein 1,5-s-Intro liest ausschließlich vorhandene Welt-Anker und schreibt additiv nur `camera.CFrame` nach der Standardkamera-Priorität. Es überschreibt keine der oben gesicherten Kamera-/Maus-Properties und kein `Workspace.TimeScale`. Ein aktives Menü, ein Sitz, `JuiceClient.isEffectActive()`, eigene Eingabe oder `CharacterAdded` lösen den sofortigen Abbruch und das Unbind aus; `MenuInputClient` und `TurretClient` behalten ihre bestehende Snapshot-Autorität. Details stehen in `docs/join_intro_v1.md`.

## Client -> Server

### `FireCannon` — RemoteEvent

```lua
{
    aimPosition = Vector3, -- Pflicht; keine Damage-, Tier- oder Reward-Felder
    clientShotId = string, -- optional, nur Debug/Korrelation
}
```

Der Server ignoriert Client-Schaden vollständig. Geprüft werden Payload, endliche Vektorwerte, aktiver Turret-Sitz, aktiver Zyklus, Cooldown, maximale Distanz und eine Raycast-Sichtlinie. `aimPosition` muss innerhalb der aktiven Schicht-Ellipsoid einschließlich `AimTolerance` liegen; bei rotierendem Boss transformiert `BossMath.isAimOnLayer` Ziel und Layer-Zentrum mit `target.layerCFrame` in das lokale Koordinatensystem, dadurch zählen sichtbare Treffer auf der gesamten großen Schale und nicht nur in der Mitte. Vor dem Schuss richtet der Server die Kanone auf diesen Punkt aus. Normale Tracer verwenden die Glow-Farbe der ausschließlich aus `cannon.caliber` abgeleiteten Evolutionsstufe; Weakspot-Tracer bleiben rot. Ein Weakspot-Treffer wird ausschließlich aus der Distanz zum server-eigenen `Boss_WeakspotAnchor` bestimmt. Der Client verwendet für Maus, Gamepad, Tastatur und Touch denselben Remote. Auf Touch-Geräten darf `TurretClient` bei sichtbarem `weakspotPosition` innerhalb von `TouchWeakspotAssistRadius = 0.35` um die Bildmitte genau diese replizierte Position senden; die Normalisierung erfolgt durch die kleinere Viewport-Dimension. Außerhalb des Radius und auf anderen Geräten bleiben die bisherigen Aim-Pfade unverändert. Der Server bestimmt Weakspot-Treffer weiterhin ausschließlich selbst. Schlägt der direkte Client-Raycast fehl, projiziert `TurretMath.getProjectionDistance` den Schichtmittelpunkt auf den Kamerastrahl; das Ergebnis wird clientseitig gegen `layerSize` und erneut serverseitig gegen die Ellipsoid geprüft. Ablehnungen werden als `InvalidPayload`, `NoActiveBoss`, `InvalidAim`, `OutOfRange`, `Blocked` oder `ShotError` über `Notice` gemeldet; der normale Cooldown wird nicht als Fehler angezeigt.

### `SubmitEgg` — RemoteFunction

```lua
-- Request
{ eggId = string }
-- Response
{ ok = boolean, reason = string? }
```

Das Ei muss zum Inventar gehören oder der konfigurierte freie Common-Egg-Fallback sein. Während eines aktiven Zyklus ist ein Wechsel für den nächsten Zyklus vorgesehen; der Slice akzeptiert den Wechsel nur zwischen Zyklen.

### `UpgradeCannon` — RemoteFunction

```lua
-- Request
{ upgrade = "Caliber" | "FireRate" | "ShellBreaker" | "AutoFire" }
-- Response
{ ok = boolean, reason = string?, level = number?, cost = number? }
```

Kosten und Level werden serverseitig aus `CannonConfig` und den gespeicherten Daten berechnet. `UpgradeCannon` verlangt höchstens `Marketplace.PromptDistance + 2` Studs Abstand und liest Level, Maximalstufe, Coins und Kosten erneut innerhalb von `DataManager.updatePlayer`, bevor eine Mutation erfolgt. `AutoFire` wechselt `cannon.autoFire` einmalig von `0` auf `1` und kostet für Testzwecke `0` Coins. Danach feuert ein serverseitiger Heartbeat mit 80 % Schaden und Feuerrate auf die aktive Ei-Schicht, aber nur solange `TeamService.isPlayerSeated(player)` `false` ist. `CannonConfig.shouldAutoFire` wird im Heartbeat und im eigentlichen Schussweg geprüft; während der Sitzbelegung pausiert die Automatik und nach dem Absteigen setzt sie wieder ein. Manuelle Schüsse behalten im Sitz volle Stats, eigenen Cooldown und Weakspot-Treffer ohne gleichzeitige Automatikschüsse. Nach einem erfolgreichen **Caliber**-Kauf leitet der Server die Optik-Stufe ausschließlich aus dem neuen `cannon.caliber`-Wert ab und aktualisiert Körper, Material, Glow, Muzzle-Light und nachfolgende Tracer über `TeamService.applyCannonEvolution`; FireRate, ShellBreaker und AutoFire lösen keinen Stufenwechsel aus. Die owner-freigegebenen Slice-Schwellen Bronze 1–4, Stahl 5–9, Plasma 10–14 und Void 15 sowie die Fail-Safe-Protokollierung stehen in `docs/cannon_evolution_v1.md`. Response-Schema und DataStore bleiben unverändert.

### `ToggleTurretSeat` — RemoteFunction

```lua
-- Request: {}
-- Response
{ ok = boolean, seated = boolean?, reason = string? }
```

Der Server prüft Charakter, Distanz, fremde Belegung und den aktuellen Sitz. Das eigentliche Sitzen erfolgt über `Seat:Sit` und wird bis zu zwei Sekunden auf `SeatPart` und `Occupant` verifiziert. Beim Absteigen werden gezielt `SeatWeld`-Instanzen zerstört; erst wenn `TurretMath.isDismountComplete` sowohl `SeatPart = nil` als auch `Occupant = nil` bestätigt, werden Root-Physik, Position und Humanoid-State wiederhergestellt. Erst dann gilt der Toggle als erfolgreich. Timeouts liefern `SeatCooldown` beziehungsweise `DismountFailed`. `Humanoid.Seated` löst zusätzlich eine Statusaktualisierung aus. Der E-Prompt setzt auf den Sitz; während der Belegung ist er deaktiviert und **E** ruft denselben Remote entprellt zum Absteigen auf. Sitzend verwendet der Client `LockFirstPerson`, `LockCenter`, ausgeblendeten Mauszeiger und das Fadenkreuz. Vor dem Aufsetzen speichert er `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` und `MouseIconEnabled`; nach dem Absteigen stellt er genau diesen Snapshot wieder her. Property-Listener verwenden denselben Snapshot gegen ein späteres Überschreiben durch Roblox. Nur ein unerwartetes `LockCenter` bei einem Snapshot ohne `LockCenter` wird korrigiert, `LockCurrentPosition` bleibt für die Rechtsklick-Kamera erhalten. Die lokalen Turret-Ringe und die 3× HatchConsole ändern nur die serverseitig erzeugten Weltpositionen und CFrames; Payload, Remote-Namen, Sitzprüfung und DataStore-Schema bleiben unverändert.

### `EquipPet` — RemoteFunction

```lua
-- Request
{ petUid = string, slotIndex = number? }
-- Response
{ ok = boolean, slotIndex = number?, reason = string? }
```

Ohne `slotIndex` wählt der Server den ersten freien Eintrag aus `availableSlots`. Mit `slotIndex` ist ein Umzug von einem anderen leeren Slot möglich. Geprüft werden Pet-Besitz, bekannte Pet-ID, ganzzahliger Slot, normale oder verifizierte Pass-Freischaltung und Belegung. Ein bereits ausgerüstetes Pet ohne Zielslot bleibt unverändert.

### `UnequipPet` — RemoteFunction

```lua
-- Request
{ petUid = string }
-- Response
{ ok = boolean, reason = string? }
```

Entfernt ausschließlich die Slot-Zuordnung und das 3D-Pet-Modell. Das Pet bleibt in `data.pets` und erscheint im Inventar.

### `AutoEquipBest` — RemoteFunction

```lua
-- Request: {}
-- Response
{ ok = boolean, equippedCount = number?, targetElement = string?, reason = string? }
```

Der Client liefert keine Pets, Stats oder Ziel-Elemente. `HatchPoolService` übergibt das serverseitig aktive Layer-Element an `TeamService.autoEquipBest`; ohne aktiven Boss wird `Neutral` verwendet. `PetCombatMath.rankPetsForTarget` sortiert eigene, gültige und eindeutige Pets nach `calculateStats(...).DPS × BossMath.elementMultiplier(...)`. Tier, Rarity, Variante und Overclock sind damit enthalten; temporäre Armor-Crack- und Weakspot-Team-Buffs sind für alle Pets gleich und werden für die Rangfolge nicht berücksichtigt. Bei gleichem Ziel-DPS entscheidet die UID aufsteigend. `buildBestEquipment` belegt die Einträge aus `availableSlots` und lässt übrige Plätze leer; ohne TeamSlots-Pass sind das die normalen Slots ab 1, mit verifiziertem Pass kommen 9/10 hinzu. Die Mutation validiert den aktuellen Datenstand erneut, ersetzt nur `slots.equipped`, aktualisiert die eigenen `PetVisual`-Modelle und speichert über den vorhandenen DataManager-Prozess. `InventoryChanged` und `FormationChanged` aktualisieren Client und State. Fehlergründe sind `InvalidPayload`, `NoUnlockedSlots`, `NoPets` und `Unavailable`.

### `UnlockSlot` — RemoteFunction

```lua
-- Request
{ slotIndex = number }
-- Response
{ ok = boolean, slotIndex = number?, cost = number?, passUnlocked = boolean?, requirementType = string?, requirements = { { type = string, current = number, required = number, met = boolean, text = string } }?, reason = string?, required = number?, rebirthRequired = number? }
```

Für den Gratisweg darf nur `unlocked + 1` freigeschaltet werden; zusätzlich gelten höchstens `Marketplace.PromptDistance + 2` Studs Abstand. Die autoritative `UnlockRequirements`-Liste definiert echte Alternativen: Sockel 2 = 250 Coins **oder 1 Layer-Break**, Sockel 3 = 750 Coins **oder 3 Layer-Breaks**, Sockel 4–6 = 10/35/75 Hatches **oder Rebirth 1**, Sockel 7 = Rebirth 2 **oder 1 Quest-Claim oder Gruppe**, Sockel 8 = Rebirth 2 **oder 3 Quest-Claims oder Gruppe**, Sockel 9/10 = Rebirth 4/6. Eine erfüllte kostenlose Alternative hat Vorrang vor Coins. `totalLayerBreaks` und `totalQuestClaims` sind lebenslang und bleiben bei Rebirth erhalten. `PetCombatMath.evaluateSlotUnlock` liefert dieselbe Prüfung und alle Fortschritte für Client und Server. Die Gruppenmitgliedschaft kommt ausschließlich aus serverseitigem `Player:IsInGroup`; `GroupId = 153704805` aktiviert diese Alternative für die bestätigte Community **CrackTheEgg**; der echte Mitgliedschaftstest bleibt als Live-QA offen. Ein verifizierter TeamSlots-Pass macht 9/10 zusätzlich über `availableSlots` nutzbar, ohne `unlocked` zu verändern. `TeamService.unlockSlot` wertet Distanz, Gruppenkontext, Reihenfolge, Kosten und Fortschritt innerhalb der Datenmutation erneut aus, bevor Coins abgezogen oder der Sockel gesetzt wird.

### `FusePets` — RemoteFunction

```lua
-- Request
{ petUids = { string, string, string } }
-- Erfolg
{
    ok = true,
    result = {
        uid = string,
        petId = string,
        rarity = string,
        tier = number,
        variant = "Gold" | "Diamond" | "Rainbow",
        trait = string?,
        acquiredAt = number,
    },
}
-- Ablehnung
{ ok = false, reason = string }
```

Die Fusion verwendet die Owner-freigegebenen Rezepte `3× Base → Gold`, `3× Gold → Diamond` und `3× Diamond → Rainbow` mit Varianten-Stats ×1.6/×2.8/×5. Alle drei Eingangspets müssen dieselbe `petId` und `variant` besitzen, dem anfragenden Spieler gehören und dürfen nicht in `slots.equipped` zugeordnet sein. Unterschiedliche Traits sind kompatibel; ungültige gespeicherte Trait-IDs werden weiterhin abgelehnt. Es gibt keinen Coin-Preis. `Rainbow` ist die allgemeine Endstufe; Snail stoppt bereits bei Diamond. Der Server prüft zusätzlich die Nähe zum `FusionPrompt` und wertet Besitz, Anzahl, Eindeutigkeit, Variante, Trait, Ausrüstung, Tier und Rarity **erneut innerhalb von `DataManager.updatePlayer`** aus. Erst danach ersetzt `FusionMath.applyFusion` die drei Pets durch ein Ergebnis mit serverseitig erzeugter GUID und `os.time()`; gleichzeitige Requests können dieselben Pets daher nicht doppelt verbrauchen.

`FusionMath.findAutoFillUids` unterstützt den clientseitigen Button `AutoFillFusion`: Er wählt die erste vollständige Gruppe in Inventar-Reihenfolge und berücksichtigt Pet-ID, Variante, Ausrüstungsstatus, bekannte Katalogeinträge, Rarity und eindeutige UIDs, aber nicht mehr den Trait. Die konfigurierte Anzahl wird aus `GameConfig.Hatch.Fusion` gelesen. Ohne Gruppe sowie beim Laden und während einer laufenden Fusion ist der Button grau und über `Active = false`, `Selectable = false` und `AutoButtonColor = false` deaktiviert. Die Auto-Auswahl ersetzt nur `selectedUids`/`selectedLookup`, ruft keinen Remote und startet keine Fusion; erst der separate `FusePets`-Klick sendet die UIDs und der Server prüft sie endgültig.

Das Ergebnis erbt den `trait` nur, wenn alle drei Eingangspets denselben Wert einschließlich `nil` besitzen; bei gemischten Traits bleibt er leer. Es erhält das höchste `tier` und die **niedrigste `rarity`** nach `EggTiers.Rarities` aus den Eingangspets. Es bleibt zunächst nicht ausgerüstet im Inventar; vorhandene `slots.equipped`-Zuordnungen bleiben unverändert. Nach Erfolg werden `InventoryChanged` gesendet und die Daten über den normalen Save-Prozess persisted. Ablehnungsgründe sind `InvalidPayload`, `InvalidResult`, `InvalidPetUids`, `InvalidCount`, `DuplicatePetUid`, `UidConflict`, `UnknownPet`, `MaxVariant`, `MixedPets`, `InvalidTrait`, `PetEquipped`, `InvalidRarity`, `InvalidData`, `TooFar` und `Unavailable`.

### `ExtractTrait` — RemoteFunction

```lua
-- Request
{ petUid = string }
-- Erfolg
{ ok = true, petUid = string, traitId = string, cost = 25 }
```

Das Pet muss dem Spieler gehören, nicht ausgerüstet sein und einen gültigen Trait besitzen. Innerhalb von `DataManager.updatePlayer` werden Besitz, Ausrüstung, Trait und Gems erneut geprüft. Bei Erfolg werden 25 Gems abgezogen, `pet.trait` entfernt und `traitItems[traitId]` um eins erhöht; das Pet selbst bleibt mit derselben UID im Inventar. Gründe: `InvalidPayload`, `UnknownPet`, `PetEquipped`, `NoTrait`, `NotEnoughGems`, `TooFar`, `InvalidData` und `Unavailable`.

### `ApplyTrait` — RemoteFunction

```lua
-- Request
{ petUid = string, traitId = string }
-- Erfolg
{ ok = true, petUid = string, traitId = string, cost = 40 }
```

Das nicht ausgerüstete Ziel-Pet darf keinen Trait besitzen; das Item muss in `traitItems` mit mindestens Anzahl 1 vorhanden sein. Die Servermutation prüft alles erneut und zieht bei Erfolg 40 Gems sowie genau ein Item ab, bevor sie `pet.trait = traitId` setzt. Gründe: `InvalidPayload`, `UnknownPet`, `PetEquipped`, `InvalidTrait`, `TraitOccupied`, `ItemMissing`, `NotEnoughGems`, `TooFar`, `InvalidData` und `Unavailable`.

### `UpgradeRarity` — RemoteFunction

```lua
-- Request
{ petUid = string }
-- Erfolg
{ ok = true, petUid = string, currentRarity = string, rarity = string, cost = number }
```

Ein nicht ausgerüstetes Pet steigt genau eine Stufe auf. Die Kosten werden aus `PetItemConfig.UpgradeCosts` der **aktuellen** Rarity gelesen und aus `rarityShards[currentRarity]` bezahlt: Common→Rare 25, Rare→Epic 50, Epic→Legendary 75, Legendary→Mythic 100, Mythic→Godly 150. UID, Tier, Variante, Trait und `acquiredAt` bleiben erhalten; das Pet wird nicht ersetzt. Godly liefert `MaxRarity`. Weitere Gründe: `InvalidPayload`, `UnknownPet`, `PetEquipped`, `InvalidRarity`, `NotEnoughShards`, `TooFar`, `InvalidData` und `Unavailable`.

### `RecyclePet` — RemoteFunction und `RecycleStationOpened` — RemoteEvent

```lua
-- Request
{ petUid = string }
-- Erfolg
{ ok = true, petUid = string, rarity = string, yield = number }
```

Der Prompt der statischen `RecycleStation` bei **X = −42,43 / Z = 67,43** und **135°** auf dem Service-Ring sendet `RecycleStationOpened` nur an den auslösenden Spieler und öffnet das Panel **RECYCLING STATION**. Der Marktplatz besitzt keinen Recycling-Tab mehr. `RecyclePet` akzeptiert ausschließlich höchstens 8 Studs Abstand zur RecycleStation; der frühere Marktplatz-Fallback ist entfernt. Innerhalb der Servermutation muss das Pet vorhanden, nicht ausgerüstet und von gültiger Rarity sein. Es wird endgültig aus `data.pets` entfernt und `rarityShards[rarity]` um 10/20/40/80/160/320 für Common/Rare/Epic/Legendary/Mythic/Godly erhöht. Die Pet-Index-Sammlung bleibt erhalten. Gründe: `InvalidPayload`, `UnknownPet`, `PetEquipped`, `InvalidRarity`, `TooFar`, `InvalidData` und `Unavailable`.

Alle vier neuen Aktionen verwenden `PetItemMath.ensureData`, evaluieren und anwenden innerhalb derselben `DataManager.updatePlayer`-Mutation und lösen erst bei Erfolg Inventory-/Currency-Refresh sowie Save aus. Details und das vollständige Economy-Preset stehen in `docs/pet_items_v1.md`.

### `RequestInventory` — RemoteFunction

```lua
-- Request: {}
-- Response
{ ok = boolean, inventory = InventorySnapshot?, reason = string? }
```

Liefert ausschließlich das Inventar des anfragenden Spielers einschließlich abgeleiteter Kampfwerte, des read-only `eggs`-Arrays für den Bag-Tab, des `traitItems`-Arrays (`traitId`, `displayName`, `description`, `count`) und der sechs numerischen `rarityShards`-Bestände. `totalHatches`, `totalLayerBreaks`, `totalQuestClaims` und `rebirths` liefern den Fortschritt für die Sockel-Alternativen; `groupConfigured` und `groupMember` bilden ausschließlich den serverseitig geprüften Gruppenkontext ab. Die Ei- und Item-Zeilen werden serverseitig aus `DataManager`, `EggTiers`, `TraitConfig` und `PetItemMath` abgeleitet; der Request verändert keine Bestände, Auswahl oder Questdaten.

### `RequestState` — RemoteFunction

```lua
-- Request: {}
-- Response: StateSnapshot, siehe unten
```

### `RequestRebirthStatus` — RemoteFunction

```lua
-- Request: {}
-- Response
{
    ok = boolean,
    rebirths = number,
    totalHatches = number,
    coins = number,
    requiredHatches = number,
    coinCost = number,
    damageMultiplier = number,
    coinMultiplier = number,
    nextDamageMultiplier = number,
    nextCoinMultiplier = number,
    cycleInProgress = boolean,
    hasPendingRewards = boolean,
    maxReached = boolean,
    canRebirth = boolean,
    reason = string?,
}
```

Die Antwort wird serverseitig aus `DataManager.getData`, `RebirthConfig`, `RebirthMath.getStatus` und `HatchPoolService.isCycleInProgress` abgeleitet. Sie enthält keine fremden Spielerdaten und erlaubt keine Mutation. Das Client-Fenster aktualisiert den Status während der Öffnung fortlaufend.

### `Rebirth` — RemoteFunction

```lua
-- Request: {}
-- Erfolg
{
    ok = true,
    applied = true,
    rebirths = number,
    damageMultiplier = number,
    coinMultiplier = number,
}
-- Ablehnung
{ ok = false, reason = string, requiredHatches = number?, coinCost = number? }
```

Der Server prüft Payload und Nähe zum `RebirthPrompt`, sperrt parallele Requests pro UserId und validiert Zyklus, `pendingRewards`, Maximum, lebenslange Hatches und Coins erneut innerhalb von `DataManager.updatePlayer`. Vor dem Reset archiviert `PetIndexMath.archiveRebirth` die abgeschlossene Runde idempotent in `petIndex.history`; ein Archive-Fehler liefert `ArchiveFailed` ohne Reset. Erst danach setzt `RebirthMath.applyRebirth` genau die in `docs/rebirth_v1.md` freigegebenen Felder zurück. Erfolg aktualisiert Pool, eigene Pet-Visuals, `InventoryChanged`, `StateChanged` und `PetIndexChanged`, sendet eine `RebirthComplete`-Notice und startet den normalen Save-Prozess. Dabei bleiben `petIndex.discovered`, `history`, `totalLayerBreaks` und `totalQuestClaims` erhalten, während `petIndex.progress`, `petIndex.claimed` und `roundHatches` geleert werden. Gründe sind `InvalidPayload`, `InvalidData`, `ArchiveFailed`, `Unavailable`, `TooFar`, `RebirthInFlight`, `MaxRebirth`, `CycleActive`, `RewardsPending`, `HatchesRequired` und `NotEnoughCoins`.

### `RequestPetIndex` — RemoteFunction

```lua
-- Request: {}
-- Response
{
    ok = boolean,
    rebirths = number,
    roundHatches = number,
    history = {
        {
            rebirth = number,
            completedAt = number,
            roundHatches = number,
            collectionCount = number,
            collectionTotal = number,
            collectionPercent = number,
            progressCount = number,
            progressTotal = number,
            progressPercent = number,
            pets = PetIndexEntry[],
            milestones = PetIndexMilestone[],
        },
    },
    collectionCount = number,
    collectionTotal = number,
    collectionPercent = number,
    progressCount = number,
    progressTotal = number,
    progressPercent = number,
    pets = {
        {
            petId = string,
            displayName = string,
            element = string,
            discovered = boolean,
            firstAcquiredAt = number?,
            hatchCount = number,
            progressDiscovered = boolean,
            legacy = boolean,
        },
    },
    milestones = {
        {
            id = string,
            name = string,
            requiredUnique = number,
            rewardText = string,
            unlocked = boolean,
            claimed = boolean,
            canClaim = boolean,
        },
    },
}
```

Liefert ausschließlich den eigenen Index. `collectionCount` beschreibt die persistente Sammlung aller 53 aktiven und Legacy-Pet-IDs, `progressCount` die verschiedenen aktiven Animal-IDs seit dem letzten Rebirth; `progressTotal` ist 42. `roundHatches` zählt die Hatch-Rewards der aktuellen Runde. `history` enthält bis zu zehn abgeschlossene Runden mit denselben Pet-/Meilenstein-Eintragstypen, aber `canClaim = false`; alte Runden ohne Archive fehlen in der Liste und werden im Client ausdrücklich als nicht aufgezeichnet angezeigt. Legacy-Funde bleiben in der Sammlung sichtbar, zählen aber nicht für neue Active-Pool-Meilensteine. Unentdeckte Pets werden vom Client als „???“ dargestellt. Die Beispiel-Meilensteine und Belohnungen stehen in `docs/pet_index_v1.md`.

### `ClaimPetIndexReward` — RemoteFunction

```lua
-- Request
{ milestoneId = string }
-- Erfolg
{
    ok = true,
    milestoneId = string,
    rewardText = string,
    coins = number,
    shards = number,
    gems = number,
    eggRewards = { { Id = string, Count = number } },
    progressCount = number,
    snapshot = PetIndexSnapshot,
}
-- Ablehnung
{ ok = false, reason = string, requiredUnique = number?, progressCount = number? }
```

Der Server prüft Payload, Nähe zum `PetIndexPrompt` und eine In-Flight-Sperre. `PetIndexMath.claimReward` validiert Meilenstein, Unique-Fortschritt und bisherigen Claim erneut innerhalb von `DataManager.updatePlayer`; Claim-Markierung und alle Belohnungen werden atomar geschrieben. Erfolg löst über `TeamService.notifyCurrencyChanged` zusätzlich `StateChanged` und `InventoryChanged` sowie `PetIndexChanged`, eine Notice und den Save-Prozess aus. Gründe sind `InvalidPayload`, `InvalidData`, `InvalidReward`, `Unavailable`, `UnknownMilestone`, `AlreadyClaimed`, `MilestoneLocked`, `TooFar` und `ClaimInFlight`.

### `RequestQuests` — RemoteFunction

```lua
-- Request: {}
-- Response
{
    ok = true,
    serverTime = number,
    dailyResetAt = number,
    weeklyResetAt = number,
    periods = { Daily = string, Weekly = string },
    currencies = { coins = number, shards = number, gems = number },
    groupOrder = { "Daily", "Weekly", "Normal" },
    groups = {
        [groupId] = {
            id = string,
            label = string,
            resetLabel = string,
            quests = {
                {
                    id = string,
                    name = string,
                    description = string,
                    metric = string,
                    target = number,
                    progress = number,
                    rawProgress = number,
                    completed = boolean,
                    claimed = boolean,
                    claimable = boolean,
                    rewards = { [currency] = number },
                    rewardText = string,
                },
            },
        },
    },
}
```

Liefert ausschließlich den eigenen Queststand. Daily verwendet das UTC-Datum, Weekly den UTC-Montag der aktuellen Woche. `progress` ist für die Anzeige auf das Ziel begrenzt, `rawProgress` enthält den tatsächlichen Zähler. Der Request akzeptiert keine Client-Fortschritte.

### `ClaimQuestReward` — RemoteFunction

```lua
-- Request
{ questId = string }
-- Erfolg
{
    ok = true,
    questId = string,
    group = string,
    name = string,
    rewards = { [currency] = number },
    rewardText = string,
    currencies = { coins = number, shards = number, gems = number },
    snapshot = QuestSnapshot,
}
-- Ablehnung
{ ok = false, reason = string, progress = number?, target = number? }
```

`QuestService` prüft Payload und In-Flight-Sperre. `QuestMath.claim` validiert Quest, aktuelle Periode, Fortschritt und bisherigen Claim erneut innerhalb von `DataManager.updatePlayer`; Claim-Markierung und Coins-/Shards-/Gems-Gutschrift werden atomar geschrieben. Erfolg sendet `QuestChanged`, aktualisiert über `TeamService.notifyCurrencyChanged` State und Inventory, zeigt eine Notice und startet den Save-Prozess. Gründe sind `InvalidPayload`, `InvalidData`, `Unavailable`, `UnknownQuest`, `AlreadyClaimed`, `Incomplete`, `InvalidRewards` und `ClaimInFlight`.

### `QuestChanged` — RemoteEvent

-- Payload: QuestSnapshot wie bei `RequestQuests`

Wird nach einem erfolgreichen Claim an den jeweiligen Spieler gesendet. Der Client aktualisiert offene Quests außerdem über die vorhandenen Hatch-, Layer-, Inventory-, State- und PetIndex-Events; diese Events enthalten keine Client-Autorität für Questfortschritt.

### `RequestLeaderboards` — RemoteFunction

```lua
-- Request: {}
-- Response
{
    sessionDamage = { LeaderboardEntry },
    totalHatches = { LeaderboardEntry },
    highestEggTier = { LeaderboardEntry },
}

LeaderboardEntry = {
    rank = number,
    userId = number,
    displayName = string,
    value = number,
}
```

Liefert höchstens acht öffentlich sichtbare Rankings pro Kategorie. `sessionDamage` wird ausschließlich aus flüchtigen, serverseitig bestätigten `dealt`-Werten der aktuellen Server-Session gebildet; `totalHatches` und `highestEggTier` kommen aus den persistenten Spielerdaten. Die Sortierung und Tie-Regeln stehen in `docs/leaderboards_v1.md`. Der Remote verändert keine Daten und akzeptiert keine Damage-, Hatch- oder Tier-Werte vom Client.

## Server -> Client

### `StateChanged` — RemoteEvent

```lua
{
    cycleId = number,
    active = boolean,
    eggId = string,
    eggName = string,
    tier = number,
    layer = number,
    layerCount = number,
    hp = number,
    maxHP = number,
    totalHP = number,
    petCount = number, -- HP-skalierende Pets bei Zyklusstart
    averageTier = number,
    effectiveTier = number,
    aimPosition = Vector3?,
    layerSize = Vector3?,
    weakspotPosition = Vector3?,
    coins = number,
    shards = number,
    gems = number,
    pity = number,
    totalHatches = number,
    totalLayerBreaks = number,
    totalQuestClaims = number,
    rebirths = number,
    groupConfigured = boolean,
    groupMember = boolean,
    rebirthDamageMultiplier = number,
    rebirthCoinMultiplier = number,
    unlockedSlots = number,
    availableSlots = { number },
    weakspotRadius = number,
    caliber = number,
    fireRate = number,
    shellBreaker = number,
    autoFire = number,
    submittedEggId = string,
    seated = boolean,
    armorCrackActive = boolean,
    weakspotMarkActive = boolean,
}
```

State-Snapshots enthalten keine vollständigen Inventare und keine sicherheitsrelevanten Serversecrets. `GameHudClient` verwendet sie für Coin-Anzeige, Ei-Name, Boss-HP und Auto-Turret-Status; `MarketplaceClient` nutzt dieselben Daten für Turret-Upgrades sowie Coins, Fortschritt, `unlockedSlots` und die tatsächliche `availableSlots`-Menge im Pet-Sockel-Tab. `weakspotRadius` ist der serverseitig aus Basisradius und verifiziertem Super-Cannon-Pass abgeleitete effektive Radius; der Client berechnet keine Pass-Wirkung selbst. Für die Kaliber-Anzeige leitet es aus `caliber` und `CannonConfig.getEvolutionStage` die aktuelle Optik, Glow-Farbe und nächste Stufe ab; es besitzt keine eigene Evolutions-Autorität. Kauf- und Belohnungsänderungen bleiben serverseitig verbindlich.

### `MarketplaceOpened` — RemoteEvent

```lua
-- Keine Payload
```

Wird von `CannonService` bei `MarketplacePrompt.Triggered` ausschließlich an den auslösenden Spieler gesendet. `MarketplaceClient` öffnet daraufhin das Marktplatz-Menü mit ausschließlich den Tabs **TURRET** und **PET-SOCKEL** und lädt Coins, Kanonen-Level, Fortschritt, `unlockedSlots` und `availableSlots` frisch über `RequestState`. Das Event enthält keine Kauf- oder Coin-Daten. Turret-Buttons verwenden `UpgradeCannon`; alle Sockel 2–10 verwenden `UnlockSlot` mit den konfigurierten Coins-, Layer-, Hatch-, Quest-, Gruppen- und Rebirth-Alternativen. Beide Kaufpfade prüfen die Marktplatznähe serverseitig erneut. Der separate **SHOP**-Button lädt den Katalog über `RequestMonetizationCatalog`; Store-Prompts und Ownership bleiben in den unten definierten Monetarisierungs-Remotes gekapselt. Level, Kosten, Reihenfolge, Fortschritt, Kontext und Coin-Abzug werden serverseitig geprüft. `InventoryChanged` und `MonetizationChanged` aktualisieren die offenen Anzeigen. Das Öffnen verwendet den zentralen `MenuInputClient`-Snapshot mit Classic/Custom, freiem Cursor und suspendierter Turret-Korrektur. **E**, **Esc**, Gamepad **B** oder der X-Button schließen das Menü und stellen den Snapshot wieder her.

### `FusionStationOpened` — RemoteEvent

```lua
-- Keine Payload
```

Wird von `FusionService` bei `FusionPrompt.Triggered` ausschließlich an den auslösenden Spieler gesendet. `FusionClient` öffnet daraufhin `FusionStationUI` und lädt das Inventar über `RequestInventory`; nachfolgende `InventoryChanged`-Events aktualisieren die Auswahl. Das Event enthält keine Pet-, Fusion- oder Reward-Daten. Der eigentliche Verbrauch läuft ausschließlich über den server-autoritären `FusePets`-RemoteFunction inklusive erneuter Distanz- und Datenprüfung.

### `RebirthStationOpened` — RemoteEvent

```lua
-- Keine Payload
```

Wird von `RebirthService` bei `RebirthPrompt.Triggered` ausschließlich an den auslösenden Spieler gesendet. `RebirthClient` öffnet daraufhin `RebirthStationUI` über `MenuInputClient` und lädt den Status über `RequestRebirthStatus`; zusätzlich existiert derselbe reichweitengeprüfte E-Öffnungsweg wie am Fusionslab. Das Event enthält keine Reset- oder Bonus-Daten. Die eigentliche Mutation läuft ausschließlich über `Rebirth` mit erneuter Distanz-, In-Flight- und Datenprüfung. Das Fenster verwendet DisplayOrder 56 und eine Zwei-Klick-Bestätigung; **E**, **Esc**, Gamepad **B** oder X schließen es über den zentralen modalen Manager.

### `PetIndexStationOpened` — RemoteEvent

```lua
-- Keine Payload
```

Wird von `PetIndexService` bei `PetIndexPrompt.Triggered` ausschließlich an den auslösenden Spieler gesendet. `PetIndexClient` öffnet `PetIndexUI` über `MenuInputClient` und lädt den eigenen Snapshot über `RequestPetIndex`; ein reichweitengeprüfter E-Fallback existiert ebenfalls. Claims laufen ausschließlich über `ClaimPetIndexReward` mit erneuter Distanz- und Datenprüfung.

### `PetIndexChanged` — RemoteEvent

```lua
-- Payload: PetIndexSnapshot wie bei RequestPetIndex
```

Wird nach jedem berechtigten Hatch einschließlich offline nachgereichter Rewards, nach jedem erfolgreichen Claim und nach Rebirth ausschließlich an den jeweiligen Eigentümer gesendet. Der Client aktualisiert damit das offene Fenster sowie lokal die `IndexPetSocket`-Farben und `IndexWallProgress` an der physischen Wand. Das Event enthält keine fremden Spielerdaten und erlaubt keine Mutation.

### `LeaderboardChanged` — RemoteEvent

```lua
-- Payload: dasselbe Snapshot-Schema wie RequestLeaderboards
```

Wird an alle Clients gesendet, wenn sich Session-Schaden, verbundene Spieler oder persistente Hatch-/Tier-Werte geändert haben. `LeaderboardService` bündelt die Änderungen über eine Dirty-Flag mit `GameConfig.Leaderboards.RefreshInterval = 0.5` Sekunden. `LeaderboardClient` aktualisiert daraus ausschließlich die lokalen Textlabels `DamageBoardList`, `HatchBoardList` und `TierBoardList`; angezeigte Werte werden für die Darstellung gerundet, das Ranking verwendet weiterhin die vollen Serverwerte.

### `PetStationOpened` — RemoteEvent

```lua
{ slotIndex = number }
```

Jeder eigene `Slot_01` bis `Slot_10` besitzt einen `PetSlotPrompt` an seiner sichtbaren Basis mit **E**, Gamepad **X**, `ClickablePrompt = true`, `MaxActivationDistance = GameConfig.Slots.InteractionDistance = 8` und `RequiresLineOfSight = false`. `TeamService.connectSlotPrompt` prüft beim `Triggered` die Eigentümer-UserId; fremde Stationen erzeugen nur eine `WrongStation`-Notice. Für den Eigentümer sendet der Server `PetStationOpened` mit dem Slot. `InventoryClient` validiert den Index erneut gegen `GameConfig.Slots.MaxSlots`, öffnet das Inventar über den modalen Input-Manager und verwendet den Slot als optionales Ziel des vorhandenen `EquipPet`-Requests. Besitz, Freischaltung, Belegung und die eigentliche Equip-Mutation bleiben serverseitig verbindlich.

### `InventoryChanged` — RemoteEvent

```lua
{
    pets = {
        {
            uid = string,
            petId = string,
            displayName = string,
            element = string,
            rarity = string,
            tier = number,
            variant = "Base" | "Gold" | "Diamond" | "Rainbow",
            trait = string?,
            acquiredAt = number,
            slotIndex = number?,
            dps = number,
            damage = number,
            attackInterval = number,
        },
    },
    unlockedSlots = number,
    availableSlots = { number },
    maxSlots = number,
    equippedCount = number,
    inventoryCount = number,
    coins = number,
    shards = number,
    gems = number,
    traitItems = {
        {
            traitId = string,
            displayName = string,
            description = string,
            count = number,
        },
    },
    rarityShards = {
        Common = number,
        Rare = number,
        Epic = number,
        Legendary = number,
        Mythic = number,
        Godly = number,
    },
    eggs = {
        {
            eggId = string,
            displayName = string,
            tier = number,
            count = number,
            submitted = boolean,
        },
    },
    totalHatches = number,
    totalLayerBreaks = number,
    totalQuestClaims = number,
    rebirths = number,
    groupConfigured = boolean,
    groupMember = boolean,
}
```

Wird nur an den jeweiligen Eigentümer nach Hatch, Equip, Unequip, Slot-Freischaltung, erfolgreicher Fusion, Trait-Extraktion/-Anwendung, Rarity-Upgrades, Recycling, Rebirth und Monetarisierungs-Refresh gesendet. `damage` ist der Schaden pro Projektil vor Rebirth-, DoubleDamage-, Element-, Armor-Crack-, Team-Mark-, Splitter-/Volt- und Shatter-Multiplikatoren; `dps` und `attackInterval` enthalten Overclock. `availableSlots` enthält die tatsächliche normale plus verifizierte Pass-Verfügbarkeit, während `unlockedSlots` ausschließlich den gratis Fortschritt bezeichnet. `eggs` enthält alle acht aktiven Egg-Tiers mit nichtnegativem ganzzahligem `count` und kennzeichnet über `submitted` den aktuell eingereichten Egg. Das Feld dient der Bag-Anzeige. `coins`, `shards`, `gems`, `traitItems` und `rarityShards` sind ebenfalls enthalten und werden unter anderem für Quest-Belohnungen, Trait-Items und Rarity-Upgrades verwendet.

### `LayerBroken` — RemoteEvent

```lua
{ cycleId = number, layer = number, nextLayer = number?, coinsAwarded = number }
```

`LayerBroken` löst weiterhin HUD-Feedback aus und startet zusätzlich den 0,15-sekündigen additiven Kamera-Shake in `JuiceClient`. Der Server erstellt den Debris-Burst vor dem Schalen-Löschen und damit vor diesem Event; Coins und Schaden bleiben unverändert serverseitig.

### `HatchResult` — RemoteEvent

```lua
{
    cycleId = number,
    petUid = string?,
    petId = string,
    rarity = string,
    tier = number,
    submittedTier = number?,
    effectiveTier = number?,
    downAverageProtected = boolean?,
    protectionPity = number?,
    skipReveal = boolean?,
    slot = number?,
    variant = "Base" | "Gold" | "Diamond" | "Rainbow",
    trait = string?,
    acquiredAt = number,
    compensationShards = number,
    compensationPity = number,
    pityAfter = number,
    index = {
        ok = true,
        petId = string,
        duplicate = boolean?,
        newCollectionEntry = boolean,
        newProgressEntry = boolean,
        hatchCount = number,
        collectionCount = number,
        progressCount = number,
        collectionTotal = number,
        progressTotal = number,
    }?,
    revealPosition = Vector3?,
}
```

`revealPosition` wird nur für aktuelle Online-Hatches von `JuiceService.playPetReveal` gesetzt und von `JuiceClient` für den 0,9-sekündigen Zoom verwendet. Offline abgeholte Rewards enthalten dieses Feld nicht und lösen keine nachträgliche Projektion oder Kamera-Bewegung aus. Bei verifiziertem Auto-Hatch ist `skipReveal = true`: Pet Index, Telemetrie, Reward und `HatchResult` bleiben bestehen, aber `revealPosition` und das persönliche Juice-Reveal werden ausgelassen. `submittedTier`, `effectiveTier`, `downAverageProtected` und `protectionPity` dokumentieren eine gegebenenfalls angewendete Down-Average-Protection.

`index` wird nach dem berechtigten Hatch von `PetIndexService.recordHatch` erzeugt und vom HUD für den Fortschritts-Toast verwendet. Die Erfassung verändert `data.pets` nicht; Duplikate bleiben für Fusionen erhalten. Offline-Rewards durchlaufen beim Join denselben Pfad genau einmal.

`trait` ist optional und fehlt bei einem Pet ohne Trait. Der Server rollt pro berechtigtem Hatch mit 10 % Chance einen gleichverteilten Trait aus `TraitConfig.Order`; der Client kann weder Trait noch Reward vorgeben. Dieselbe Regel und alle Kampfwerte sind in `docs/traits_v1.md` festgelegt.

### `Notice` — RemoteEvent

```lua
{ code = string, message = string }
```

## Serverseitiges Pet-Feuer

Für Pet-Projektile existiert bewusst kein Client-Remote. `PetCombatService` liest serverseitig die gültigen Equipments aus `availableSlots`, erzeugt die sichtbaren Projektile und plant den Aufprall nach `Distanz / ProjectileSpeed`. `HatchPoolService.recordPetShot` prüft beim Aufprall erneut Zyklus, Schicht, verbundenen Spieler, Pet-Besitz, normale oder verifizierte Pass-Freischaltung und aktuelle Equip-Zuordnung. Erst danach werden Stats einschließlich Overclock, Rebirth-Schadensbonus, verifiziertem DoubleDamage, Element, Armor Crack und Weakspot-Team-Markierung angewendet. Splitter/Volt wählen über `TraitMath.getBonusTargets` Zusatzziele oder den dokumentierten Primärziel-Fallback; Shatter multipliziert Kanonen- und Pet-Schaden teamweit bis +24 %. Der Rebirth-Bonus multipliziert Kanonen- und Pet-Schaden zusätzlich mit `RebirthMath.getDamageMultiplier`; Receipt-Schaden ist von Shatter, Rebirth und DoubleDamage ausgenommen. Greed, `RebirthMath.getCoinMultiplier` und verifiziertes DoubleCoins verändern die Layer-Break-Coins multiplikativ vor einer einzigen Rundung und Gutschrift. Bei vielen Treffern werden State-Broadcasts auf 100 ms gebündelt. Trait-Werte und der Single-Boss-Fallback stehen in `docs/traits_v1.md`, Rebirth-Formeln und Reset-Regeln in `docs/rebirth_v1.md`, Monetarisierungsregeln in `docs/monetization_v1.md`.

## Object Pooling und Hit-Präsentation

`EffectPoolService` verwendet gepoolte Instanzen für `PetProjectile` (96), `CannonTracer` (64), `DebrisBurst` (8×10 Fragmente), `ImpactSpark` (32) und `DamageNumber` (24). Freigaben brechen Tweens ab und setzen `Parent = nil`; Oldest-Active-Recycling und `entry.Generation` verhindern veraltete Freigaben durch verzögerte Callbacks. Externes `Destroying` entfernt Einträge aus dem Pool. Für diese Visuals gibt es keinen `Debris:AddItem`-Destroy-Pfad mehr.

Die optionalen internen `hitPosition`-Argumente von `recordShot` und `recordPetShot` bestimmen nur den visuellen Anker und sind **keine** Remote-Felder. Impact-Sparks und Damage-Zahlen werden erst nach `BossMath.damageLayer` aus bestätigtem `dealt` beziehungsweise `totalDealt` erzeugt. Pet-Impacts werden unabhängig von visuellem Setup/Reuse geplant und revalidieren weiterhin Zyklus, Layer, Besitz und Equipment. Cannon-Tracer und Juice-Präsentation sind fail-safe gekapselt. Durch Pooling entstehen keine neuen Remotes, Payload- oder DataStore-Felder; die separaten Monetarisierungs-Schemata sind oben dokumentiert. Details stehen in `docs/pooling_v1.md`.

## Lokale Logging & Funnel-Telemetry

`TelemetryService` schreibt strukturierte JSON-Zeilen ausschließlich über `print` in die Server-Ausgabe mit **`[HatchPool]`**, **`[Cannon]`** und **`[Receipt]`**. Der typische Funnel umfasst Join, Ei bereit, ersten Cannon-Schuss, ersten Layer-Break, ersten Hatch und ersten gefüllten Pet-Slot; wiederkehrende Cycle-, Submit-, Layer-, Hatch-, Upgrade-, Receipt- und Leave-Events sind separat dokumentiert. Neue Spieler erhalten eine FTUE-Auswertung gegen **120 Sekunden**.

Die Events verwenden ausschließlich serverseitig bestätigte Übergänge und einfache sanitierte Felder. DisplayNames, Receipt-IDs, Roh-Payloads, Tokens, Cookies und Secrets werden nicht protokolliert. First-Events werden erst nach erfolgreicher Ausgabe markiert; JSON-Encoding und `print` sind mit `pcall` fail-safe gekapselt. Telemetry selbst verwendet keine HTTP-/WebSocket-Aufrufe, externen Anbieter oder zusätzlichen Telemetry-Remotes und verändert keine Payload- oder DataStore-Felder. Die separaten Monetarisierungs-Remotes sind oben explizit dokumentiert. Details und das vollständige Event-Schema stehen in `docs/telemetry_v1.md`.

## Monetarisierung und Store-Prompts

### Client -> Server

```lua
RequestMonetizationCatalog -- RemoteFunction
{ }

PromptMonetizationPurchase -- RemoteFunction
{ offerId = string }

RefreshMonetization -- RemoteFunction
{ }
```

```lua
RequestMonetizationCatalog / RefreshMonetization -- Response
{
    ok = boolean,
    reason = string?,
    offers = {
        {
            id = string,
            kind = "Product" | "Pass",
            name = string,
            description = string,
            priceRobux = number?,
            configured = boolean,
            owned = boolean,
            visible = boolean,
            available = boolean,
            reason = string?,
            context = string?,
            count = number?,
        },
    },
    context = table?,
    serverLuckRemaining = number?,
    starterLuckRemaining = number?,
}
```

`PromptMonetizationPurchase` akzeptiert ausschließlich eine Offer-ID, niemals eine Client-Store-ID, einen Preis, Ownership oder einen Receipt. Der separate **SHOP** kann diesen Prompt ortsunabhängig auslösen. Der Server prüft Schema, 1-Sekunden-Cooldown, In-Flight-Sperre, Offer, konfigurierte Store-ID, Kontext und Ownership; eine Marktplatz-Distanz wird nicht mehr verlangt. `StoreId = 0` wird mit `NotConfigured` abgelehnt. Die Antwort `{ ok = true, prompted = true, offerId = string, kind = string }` bestätigt nur den dispatchten Dialog, keinen Kauf.

`RequestMonetizationCatalog` liefert Offer-Präsentation, `configured`, `owned`, `visible`, `available`, `reason`, optional `count` sowie Kontext- und Luck-Restzeiten. `RefreshMonetization` aktualisiert die Pass-Ownership serverseitig und liefert danach denselben Katalog. Clients können daraus keine Grants ableiten.

### Server -> Client

```lua
MonetizationPrompt -- RemoteEvent
{
    offerId = string,
    kind = "Product" | "Pass",
    storeId = number,
}

MonetizationChanged -- RemoteEvent
-- keine Payload; Client fordert frischen Katalog/State an
```

Nach erfolgreicher Serverprüfung sendet `MonetizationService` die geprüfte Store-ID an genau einen Spieler. Erst `MarketplaceClient` öffnet mit diesem Event `PromptProductPurchase` oder `PromptGamePassPurchase` für `Players.LocalPlayer`. Der Client validiert Typ und positive ganzzahlige ID erneut, sendet aber kein „gekauft“ an den Server. Pass-Grants folgen ausschließlich serverseitigen `UserOwnsGamePassAsync`-Prüfungen beim Join/Refresh und nach `PromptGamePassPurchaseFinished`; Product-Grants folgen ausschließlich `ProcessReceipt`.

Details zu Effekten, Cache-/Cooldown-Werten, Kontextangeboten und offenen Trial-/Refund-Fragen stehen in `docs/monetization_v1.md`.

## Receipt-Verarbeitung

`ReceiptHandler` nutzt ausschließlich `MarketplaceService.ProcessReceipt`. `receiptId` wird zusammen mit der Mutation in `processedReceipts` persisted. Bei unbekannter `productId`, fehlendem Spieler oder bereits verarbeitetem Receipt wird keine doppelte Belohnung vergeben. Die Product-ID wird ausschließlich über `MonetizationConfig.getProductByStoreId` aufgelöst; IDs 0 sind nicht auflösbar. Vor der Mutation werden Receipt, Spieler, Product und bei Instant Core-Crack der aktive Tier-Warning-Kontext geprüft. Save-Fehler rollen Receipt-Markierung und erfasste Produktfelder zurück und liefern `NotProcessedYet`/`SaveFailed`; bereits persistierte Receipts liefern `PurchaseGranted`/`AlreadyProcessed` ohne erneuten Grant. Receipt-IDs werden nicht protokolliert.

## DataStore v6

Key: `Player_<userId>`; DataStore-Name und Retry-/Lock-Werte stehen in `GameConfig.DataStore`.

```lua
{
    version = 6,
    coins = number,
    shards = number,
    gems = number,
    traitItems = { [traitId] = number },
    rarityShards = {
        Common = number,
        Rare = number,
        Epic = number,
        Legendary = number,
        Mythic = number,
        Godly = number,
    },
    cannon = {
        caliber = number,
        fireRate = number,
        shellBreaker = number,
        autoFire = number,
    },
    eggs = { [eggId] = number },
    pets = {
        {
            uid = string,
            petId = string,
            rarity = string,
            tier = number,
            variant = "Base" | "Gold" | "Diamond" | "Rainbow",
            trait = string?,
            acquiredAt = number,
        },
    },
    slots = {
        unlocked = number,
        equipped = { [slotNumber] = petUid },
    },
    submittedEggId = string,
    autoRefill = boolean,
    pity = number,
    totalHatches = number,
    totalLayerBreaks = number,
    totalQuestClaims = number,
    highestEggTier = number,
    rebirths = number,
    tierShield = number,
    pityCharm = number,
    serverLuckUntil = number, -- Legacy-personbezogener Luck, bleibt lesbar
    starterPackClaimed = boolean,
    starterLuckUntil = number,
    monetization = {
        passes = { [offerId] = boolean },
        passStoreIds = { [offerId] = number },
    },
    processedReceipts = { [receiptId] = true },
    petIndex = {
        discovered = {
            [petId] = { firstAcquiredAt = number, hatchCount = number },
        },
        progress = { [petId] = true },
        claimed = { [milestoneId] = true },
        roundHatches = number,
        processedRewards = { [rewardUid] = true },
        history = {
            [rebirthNumber] = {
                rebirth = number,
                completedAt = number,
                roundHatches = number,
                discovered = { [petId] = { firstAcquiredAt = number, hatchCount = number } },
                progress = { [petId] = true },
                claimed = { [milestoneId] = true },
            },
        },
    },
    quests = {
        version = 1,
        Daily = {
            period = string,
            progress = { [metric] = number },
            claimed = { [questId] = true },
        },
        Weekly = {
            period = string,
            progress = { [metric] = number },
            claimed = { [questId] = true },
        },
        Normal = {
            progress = { [metric] = number },
            claimed = { [questId] = true },
        },
    },
    pendingRewards = { HatchResult },
    session = {
        id = string,
        updatedAt = number,
    },
}
```

Das Inventar, `petIndex`, die Monetarisierungsfelder, `quests`, `traitItems` und `rarityShards` verwenden das aktuelle Schema v6. Fehlende Felder werden beim Laden additiv ergänzt; der In-Memory-Fallback durchläuft mit `migrateData(nil)` dieselbe Migration. `PetCombatMath.migrateSlotProgress` übernimmt beim Upgrade von v5 rekonstruierbare Normal-Layerwerte und vorhandene gültige Quest-Claims in `totalLayerBreaks` und `totalQuestClaims`; nicht rekonstruierbare ältere Werte starten bei null. Daily und Weekly resetten weiterhin nur ihre eigenen `progress`-/`claimed`-Tabellen beim UTC-Periodenwechsel, nicht den lebenslangen Quest-Claim-Zähler. DPS, Projektilschaden, Angriffsintervall, Pass-Effekte, Rebirth-Multiplikatoren und Questfortschritte werden aus Shared-Config-/Math-Modulen und autoritativen Mutationen abgeleitet, niemals vom Client persistent vorgegeben.

Equip-, Unequip-, AutoEquipBest-, Unlock-, Fusions-, Trait-Item-, Rarity-Upgrade-, Recycling-, Rebirth-, Hatch-Index-, Quest-/Index-Claim- und Receipt-Änderungen verwenden denselben Save-Prozess. Ein Rebirth archiviert zuerst die aktuelle Index-Runde und verändert danach nur die freigegebenen Felder; `quests`, `totalLayerBreaks`, `totalQuestClaims`, `petIndex.discovered` und `petIndex.history` bleiben erhalten. Pets, `traitItems`, `petIndex.progress`, `petIndex.claimed` und `roundHatches` werden geleert, während Gems, allgemeine Shards und `rarityShards` erhalten bleiben. `starterPackClaimed`, `starterLuckUntil`, `monetization`, `tierShield`, `pityCharm`, `serverLuckUntil` und `processedReceipts` bleiben ebenfalls erhalten. Beim Laden normalisieren `EggTiers.migratePetVariants`, `PetCombatMath.normalizeEquipment`, `PetItemMath.ensureData`, `PetIndexMath.ensureData` und `QuestMath.ensureData` ihre jeweiligen Subtabellen, ohne Inventar-Pets oder gültige Archive zu löschen. Die Variantenmigration läuft nach dem Einfügen Offline-Rewards erneut und erfasst deshalb auch alte Pending-Rewards.

`HatchRewardMath.enqueue` dedupliziert Pending-Rewards anhand der Server-UID beziehungsweise stabiler Legacy-Identität. Die Verarbeitung entfernt einen Reward erst nach Erfolg; `petIndex.processedRewards` verhindert bei einem Abbruch doppelte Index-, Hatch- und Quest-Zählungen. `HatchRewardMath.acknowledge` entfernt Pending-Eintrag und Verarbeitungsmarker gemeinsam. Offline verarbeitete Rewards erhalten `skipReveal = true`. Ein Fehler wird protokolliert und lässt den Reward für einen späteren Rejoin in der Warteschlange.

Beim Laden migriert `EggTiers.migrateSaveData` idempotent `CommonEgg → BasicEgg`, `RareEgg → WaterEgg`, `EpicEgg → IceEgg`, `LegendaryEgg → FireEgg` und `MythicEgg → MagmaEgg`. Alte und neue Bestände werden addiert, `submittedEggId` folgt demselben Mapping und unbekannte Werte fallen auf `BasicEgg` zurück. Die stabilen IDs zeigen Commun/Rare/Glace/Epique/Lave/Legendaire/Mythique/Galaxie an; die Egg-Migration selbst benötigt keine weitere ID-Änderung.

Neue Hatches verwenden 42 Animal-`petId`-Werte aus disjunkten, größenbasierten Egg-Pools und starten mit `variant = "Base"`. Die elf alten Pup-IDs bleiben als `Legacy = true` gültig, droppen aber nicht mehr. `rarity`, `tier` und `variant` bleiben die persistenten Pet-Klassifikationen: Rarity steuert weiterhin Drop/Stats, die Optik folgt ausschließlich `variant`. DataStore v4 migriert Normal/Shiny/Void zu Base/Gold/Diamond in Inventar und Pending-Rewards; Rainbow ist neu. Snail cappt bei Diamond, fehlende Hamster-/Crab-Stufen sind prozedural ergänzt. Details stehen in `docs/egg_tiers_v1.md`, `docs/animal_catalog_v1.md` und `docs/animal_variants_v1.md`.

`session` ist ein Lock-/Heartbeat-Feld und kein Client-Snapshot. Beim Laden migriert `DataManager` fehlende Felder auf v6. Ein fremder, noch gültiger Session-Lock wird nicht überschrieben. Nach Timeout darf die neue Session übernehmen; beim Speichern wird die eigene Session-ID erneut geprüft.

## Fail-Safe und Rejoin

- Studio nutzt defaultmäßig In-Memory-Daten; ein DataStore-Fehler darf den Slice nicht stoppen.
- Offene Hatch-Rewards werden in `pendingRewards` gepuffert und beim nächsten Join über denselben `grantReward`-Pfad einschließlich Pet-Index angewendet. Erst die erfolgreiche Verarbeitung entfernt sie; UID-Marker verhindern doppelte Zählungen nach einem Abbruch. Solange sie offen sind, wird ein Rebirth mit `RewardsPending` abgelehnt.
- Autosave, `PlayerRemoving` und `BindToClose` verwenden denselben Speichervorgang.
- Vor produktivem Launch sind DataStore-Retry, Lock-Timeout und Receipt-Idempotenz mit echten Services zu testen.

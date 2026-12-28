# COLOSSUS HATCH

Server-autoritärer Roblox-Vertical-Slice in Luau auf Basis des Master-GDD v1.0. Der Slice umfasst den 0-Pet-Start, eine fadenkreuzgesteuerte Kanone, acht echte Ei-Meshes von Commun bis Galaxie, 42 Tierarten in größenbasierten Lootpols, Solo-Hatch, Pet-Inventar und Equip/Unequip, automatische Pet-Projektile, die Fusion-Station mit Normal/Shiny/Void, Co-op-Pool-Mathematik und eine migrierte DataStore-Basis v2. Die Präsentation nutzt eine separate Bossbühne, einen 10× skalierten Boss und 5,5× größere Pet-Slots mit automatischen Tooltips.

## Start mit Roblox Studio

Voraussetzungen: ein aktuelles Roblox Studio mit `AssetService:CreateMeshPartAsync`/`CreateSurfaceAppearanceAsync` und [Rojo](https://rojo.space/) 7.

```bash
rojo serve
```

In Studio das Rojo-Plugin öffnen und mit dem laufenden Server verbinden. Alternativ eine Platzhalter-Place-Datei erzeugen:

```bash
rojo build -o build/ColossusHatch.rbxlx
```

Danach die **neu erzeugte** `build/ColossusHatch.rbxlx` in Studio öffnen und mit **F5** starten. Die runde `StarterPlatform` mit 360 Studs Durchmesser, `PlatformTop` und neutralem `StarterSpawn` sowie die separate `BossPlatform` mit 180 Studs Durchmesser bei Z = −330 liegen statisch unter `Workspace/ColossusHatch-World` und sind bereits **vor dem Start** im Explorer sichtbar. Die Hauptoberfläche liegt bei Y = 0; der Spawn bei Y = 0,5. Der Boss erscheint beim Zyklusstart auf der eigenen Bühne und verwendet den zehnfachen bisherigen Layer-Maßstab. Nach jeder Änderung am Projekt zuerst neu bauen und die neue Place-Datei öffnen; eine ältere Place-Datei enthält die Korrektur nicht. Die übrigen nativen Modelle werden beim Start erzeugt; externe Assets oder ein manueller FBX-Import sind nicht erforderlich.

## Blender-Starterpack und native Integration

Unter [`assets/generated/`](assets/generated/README.md) liegen die originalen P0-Quellen mit **14 Low-Poly-Assets**. Kanone und Stationen verwenden ihre nativen Roblox-Part-Umsetzungen aus `src/server/AssetFactory.lua`; Eier und Animals verwenden jetzt die Mesh-/Textur-IDs aus [`assets/studio-import/`](assets/studio-import/). Ein manueller FBX-Import oder `InsertService` ist nicht erforderlich. Die FBX-/Blend-Dateien und RBXM-Exporte bleiben Quellen und werden nicht vollständig in die Laufzeitwelt geladen.

## Acht Egg-Tiers – Asset-Pack Phase 1

Die Owner-freigegebene Reihenfolge lautet jetzt **Commun (1), Rare (2), Glace (3), Epique (4), Lave (5), Legendaire (6), Mythique (7) und Galaxie (8)**. Jedes Ei verwendet das echte Mesh und die Textur aus `assets/studio-import/EGG.rbxm` und besitzt eigene HP-, Layer-, Coin-/Shard-Werte und einen Tier-Lootpool. Das HUD zeigt den aktiven Exportnamen an.

Die internen Save-IDs bleiben stabil: Die alten IDs `CommonEgg`, `RareEgg`, `EpicEgg`, `LegendaryEgg` und `MythicEgg` werden weiterhin verlustfrei migriert; `BasicEgg` ist technischer Starter und Free-Fallback für **Commun**. Details und die vollständige Wertetabelle stehen in [`docs/egg_tiers_v1.md`](docs/egg_tiers_v1.md).

Das Animals Pack ist ebenfalls aus dem Studio-Export integriert: **42 Tierarten** sind anhand ihres Bounding-Volumes auf acht disjunkte Lootpols verteilt (fünf Arten pro Tier 1–7, sieben in Tier 8). Rare/Epic verwenden bevorzugt Gold, Legendary Diamond, Mythic/Godly Rainbow und Common Base. Pro sichtbarem Tier wird über die offiziellen AssetService-APIs nur ein gecachtes MeshPart mit SurfaceAppearance erzeugt, nicht das vollständige Rig. Die elf bisherigen Pup-Pets bleiben als Legacy-Bestand für alte Inventare erhalten, droppen aber nicht mehr. Die vollständige Tabelle steht in [`docs/animal_catalog_v1.md`](docs/animal_catalog_v1.md).

## Steuerung und Inventar

- **Turret setzen/absteigen**: **E** am `TurretSeat` setzt dich auf den Turret; im Sitz schaltet die Kamera auf **First-Person** (`LockFirstPerson`), richtet sich zunächst auf das Ei aus und zeigt das Fadenkreuz. **E** steigt über denselben serverseitig geprüften Remote wieder ab; der Debug-Button bleibt als Alternative erhalten. Der E-Absteig ist entprellt und der Sitz-Prompt wird während der Belegung deaktiviert, damit keine doppelten Toggle-Aufrufe entstehen.
- **Kamera und Maus**: Vor jedem Aufsetzen speichert der Client `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` und `MouseIconEnabled`. Sitzend werden First-Person, `LockCenter`, ein ausgeblendeter Mauszeiger und das Fadenkreuz verwendet. Beim Absteigen werden `SeatWeld`, `SeatPart` und `Occupant` geprüft; erst danach werden Position, Physik und WASD-Steuerung wieder freigegeben und **exakt der gespeicherte Kamera-/Maus-Zustand vor dem Sitzen** wiederhergestellt. Property-Listener verwenden denselben Snapshot, damit Roblox ihn nicht anschließend überschreibt; eine spätere Rechtsklick-Kamera mit `LockCurrentPosition` bleibt möglich.
- **Marktplatz**: Zum beschilderten Upgrade-Stand bei **Z = 70** gehen und **E** drücken. Das Menü ist in **TURRET-UPGRADES** und **PET-SOCKEL** geteilt. Der Turret-Tab zeigt für **Kaliber**, **Feuerrate**, **Schalenbrecher** und **Auto-Turret** aktuelles Level, Maximallevel, Kosten und aktuellen/nächsten Wirkungswert. Die Kauf-Buttons verwenden den serverseitig geprüften `UpgradeCannon`-Remote; nach jedem Kauf wird die Übersicht aktualisiert. Beim Öffnen sichert der Marktplatz Kamera- und Mauszustand, pausiert die Turret-Korrektur und erzwingt **Classic/Custom + Default-Maus**, damit `LockFirstPerson` den Cursor nicht weiterhin zentriert. Beim Schließen wird der vorherige Zustand wiederhergestellt.
- **Fusionslab**: Zum beschilderten Stand bei **X = 120 / Z = 40** gehen und **E** drücken. Wähle genau **drei nicht ausgerüstete Pets mit gleicher Pet-ID und Variante**: `3× Normal → Shiny` oder `3× Shiny → Void`; die Fusion kostet keine Coins und `Void` ist die Endstufe. Das Ergebnis erhält eine neue serverseitige UID, das höchste Tier und die höchste Seltenheit der Eingangspets und bleibt zunächst im Inventar. Der Server prüft Nähe, Besitz und Ausrüstung innerhalb der Datenmutation erneut. **X**, **Esc** oder Gamepad **B** schließen das Fenster und stellen den vorherigen Kamera-/Maus-Zustand wieder her.
- **Pet-Sockel 2/3**: Der Tab **PET-SOCKEL** zeigt Coins, Freischaltstatus und den nächsten erforderlichen Schritt. Nach dem ersten Hatch und Sockel 1 kostet **Sockel 2 = 250 Coins**, danach **Sockel 3 = 750 Coins**. Es darf nur der nächste Sockel freigeschaltet werden; Buttons und Status zeigen **FREISCHALTEN**, **ZU TEUER**, **GESPERRT** oder **AKTIV**. Der vorhandene `UnlockSlot`-Remote prüft Reihenfolge, Coins und Fortschritt serverseitig und aktualisiert Inventar, 3D-Sockel und HUD.
- **Auto-Turret**: Die Testfreischaltung kostet **0 Coins** und ist einmalig. Danach feuert der eigene Turret serverseitig auf die aktive Ei-Schicht, **sobald niemand auf ihm sitzt**. Während der Sitzbelegung pausiert die Automatik vollständig; nach dem Absteigen setzt sie mit **80 % Grundschaden und 80 % Feuerrate** (1,25× Cooldown) sowie ohne Weakspot-Bonus wieder ein. Manuelle Schüsse im Sitz bleiben mit vollen Stats, eigenem Cooldown und Weakspot-Treffern unverändert, ohne gleichzeitige Automatikschüsse.
- **Feuern**: Das Ei mit der Bildmitte treffen und **linke Maustaste** drücken oder halten. Alternativen sind **R2** am Gamepad, **F** auf der Tastatur und der mobile **FEUER**-Button. Der Server prüft jeden Treffer gegen die aktive Ei-Schicht. Ablehnungen wie „Ei nicht getroffen“, „außer Reichweite“ oder „Sichtlinie blockiert“ erscheinen unter dem Fadenkreuz.
- **Inventar**: **I**, **Y** am Gamepad oder den Button **Inventar** öffnen. Die GUI-Navigation ist nur bei geöffnetem Inventar aktiv und gibt die Steuerung beim Schließen wieder frei. Nicht ausgerüstete Pets bleiben hier erhalten. **Ausrüsten** wählt den ersten freien freigeschalteten Slot; **Ablegen** entfernt das Pet nur vom Podest. Der Button unter der Liste schaltet den nächsten Slot nach Coins, Hatch-Meilenstein oder Rebirth-Anforderung frei.
- **Auto-Equip-Best**: Der Button **AUTO-EQUIP BEST** sortiert eigene, gültige und eindeutige Pets nach `DPS × Element-Multiplikator der aktiven Ei-Schicht`. Tier, Rarity und Variante fließen in die DPS ein; temporäre Armor-/Weakspot-Buffs sind für alle Pets gleich und verändern die Rangfolge nicht. Der Server belegt nur freigeschaltete Slots ab Slot 1, bei Gleichstand entscheidet die UID. Formation, 3D-Pets, Inventar und Persistenz werden über `AutoEquipBest` und `InventoryChanged` aktualisiert; der Client liefert keine Stats oder Ziel-Elemente.
- **Pet-/Slot-Tooltip**: Einen eigenen Slot oder ein Pet in der Bildmitte ansehen. Bis 120 Studs Entfernung erscheinen Slotnummer, Status und die tatsächlich implementierte Freischaltbedingung. Leere freigeschaltete Slots verweisen auf das Inventar; besetzte Slots zeigen zusätzlich Name, Seltenheit, Tier, Variante, Element und tatsächlichen DPS. Fremde leere Slots sowie verdeckte Slots und Pets zeigen keinen Tooltip.

Die acht Stationen stehen in einem 2×4-Raster. Die zehn Slots pro Station sind 5,5× skaliert und in zwei Reihen mit fünf Slots sowie vergrößerten Abständen angeordnet; die Pet-Darstellung skaliert proportional mit.

## Main-HUD im UIverse-Stil

`GameHudClient` ergänzt eine eigenständige, animierte HUD-Ebene im dunklen Neon-Design:

- **Oben:** COLOSSUS-HATCH-Branding, Coin-Zähler sowie Boss-HP mit Tier, Schicht, aktueller Schicht-HP und Gesamt-HP.
- **Links:** Navigation für Inventar, Marktplatz, Einstellungen und Steuerungshilfe. Der Marktplatz-Button öffnet das Menü in Stand-Nähe; andernfalls zeigt er den Weg zu **Z = 70 / E**.
- **Rechts:** Vorteilskarten für Auto-Turret (80 %, pausiert im Sitz) und manuelle Voll-Stats mit Weakspot im Sitz; bei Sitzbelegung wechselt der Auto-Status zu **PAUSIERT**.
- **Einstellungen:** HUD-Animationen, Pet-Tooltips und kompaktes HUD sowie Kamera-Hinweis und Quellencredit.
- **Toasts:** Server-Notices, Schicht-Breaks, Hatch-Ergebnisse und erfolgreiche Upgrade-Käufe erscheinen animiert unten rechts über dem HUD.

Inventar, Marktplatz und Fusionslab verwenden dieselbe Optik. Käufe und Inventar-Änderungen aktualisieren auch den Coin-Zähler. Die Umsetzung enthält **keine Originaldateien oder Skripte** des Kits; Quelle und Credit stehen in [`docs/THIRD_PARTY_NOTICES.md`](docs/THIRD_PARTY_NOTICES.md): **UIverse Main HUD Kit (Free) by BeePlayz000**.

## Pet-Kampf und Balancing

Jedes ausgerüstete Pet feuert nach seinem eigenen Angriffsintervall ein sichtbares, elementfarbiges Projektil. Basis-DPS, Tier, Seltenheit und Variante bestimmen DPS und Schaden pro Projektil; die genauen Formeln stehen in `docs/gdd_extract_v1.md`. Beim Aufprall prüft der Server erneut Zyklus, Schicht, Besitz, Slot und aktuelle Stats. Ein abgelegtes Pet oder ein veralteter Zyklus erzeugt keinen Schaden mehr.

Die Boss-HP werden **bei Zyklusstart** aus der GDD-Spielerformel, einem Slice-Faktor von **10** und **+25 % pro gültigem ausgerüstetem Pet** berechnet (maximal 80 Pets). Ein Solo-Commun-Ei hat damit 2.400 HP ohne Pets und 4.800 HP mit vier Pets. Ausrüstungsänderungen während eines laufenden Zyklus verändern dessen HP-Schwelle erst im nächsten Zyklus.

`SliceDebugClient` behält die Buttons für Sitz, **Submit Commun Egg**, **Upgrade Caliber** und **Refresh**. Der Client darf weder Schaden noch Cooldowns, Freischaltungen oder Belohnungen festlegen. Ziel, Distanz, Sichtlinie, Cooldown, Pet-Stats, Slot-Rechte, Schaden und Hatch-Ergebnis werden auf dem Server geprüft bzw. berechnet.

## Tests

Unter Studio starten `ServerScriptService/Tests` die Specs für `EggTiers`, `AnimalCatalog`, `HatchMath`, `BossMath`, `CannonConfig`, `TurretMath`, `PetCombatMath` und `FusionMath` automatisch; Ergebnisse erscheinen im Output. Der aktuelle Stand umfasst 73 Standalone-Tests. Mit installierter Luau-CLI laufen dieselben Specs ohne Roblox-Laufzeit:

```bash
luau scripts/standalone-tests.lua
```

### GitHub Actions

`.github/workflows/ci.yml` prüft Pull Requests, Pushes auf `main` und manuelle Workflow-Starts mit **Luau 0.751** und **Rojo 7.8.1**. Der Workflow kompiliert alle Lua-/Luau-Dateien, führt die Standalone-Tests aus und baut die Place-Datei. Er benötigt nur `contents: read`, lädt keine Artifacts hoch und ersetzt keine Roblox-Studio-, DataStore- oder Co-op-Integrationstests.

## Daten und Konfiguration

- `docs/GDD.md` ist die Single Source of Truth.
- `docs/gdd_extract_v1.md` trennt verbindliche GDD-Werte von Slice-Defaults.
- `docs/egg_tiers_v1.md` dokumentiert die acht echten Ei-Meshes, Migration und den Asset-Vertrag; `docs/animal_catalog_v1.md` enthält alle 42 Tierarten, Stats und Lootpols. `docs/GDD.prev.md` sichert die vorherige GDD-Fassung.
- `contracts/` definiert Asset-Anker, Remotes und das DataStore-Schema v2.
- `src/shared/` enthält seiteneffektfreie Konfiguration und Berechnungsmodule.
- `src/server/` enthält die server-autoritären Services.
- `src/client/` enthält ausschließlich Debug-Hooks und Präsentation.

In Studio wird standardmäßig ein flüchtiger In-Memory-DataStore verwendet. Für einen Live-Server ist `GameConfig.DataStore.EnabledInStudio` bzw. die produktive DataStore-Konfiguration zu prüfen. Vor produktiver Verwendung müssen Session-Lock, Retry-Verhalten und `BindToClose` mit echten DataStores getestet werden.

## Aktueller Scope

Der Vertical Slice, die Kernfunktionen aus Sprint 3, der Fusionsblock aus Sprint 4, acht echte Ei-Meshes und 42 Animal-Arten in größenbasierten Lootpols sind enthalten, einschließlich Co-op-Pool-Mathematik, zehn Slot-Modellen, Inventar, **Auto-Equip-Best**, **Normal/Shiny/Void-Fusionen** und DataStore-Migration v2. Als Nächstes sind Traits, Rebirth-System und Index gemäß GDD vorgesehen; ihre fehlenden Vergabe-, Reset- und Meilensteinregeln sind in `tasks/sprint-4-progression.md` als Designfragen dokumentiert. Game Passes und Produkt-IDs, alternative Gruppen-/Quest-Freischaltungen, Rig-Animationen der Animals, Studio-Sichtprüfung und Produktiv-Testing bleiben offen. Offene Punkte stehen in `tasks/egg-pack-phase-1.md`, `tasks/sprint-1-vertical-slice.md`, `tasks/sprint-3-team-and-coop.md` und `tasks/sprint-4-progression.md`.

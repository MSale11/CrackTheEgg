# Sprint 4 — Progression & Synergien

GDD-Referenz: Sprint 4 „Progression & Synergien: Fusion (Shiny/Void), Traits, Elemente, Rebirths, Index.“ Das Element-Dreieck und seine Kampf-Multiplikatoren sind bereits im Vertical Slice implementiert. Dieser Sprint beginnt mit dem vollständig spezifizierbaren Fusionsblock; fehlende Regeln für die übrigen Systeme werden nicht still als GDD-Werte erfunden.

## Tickets

### CH-021 — Fusion-Station und Varianten

- [x] Verbindliche Rezepte aus dem GDD übernehmen: `3× Normal → Shiny` mit 1.6× und `3× Shiny → Void` mit 2.8×.
- [x] Slice-Defaults dokumentieren: genau drei Pets mit gleicher `petId` und `variant`, nur nicht ausgerüstete Eingangspets, kein Coin-Preis, `Void` als Endstufe.
- [x] `FusionMath.evaluateFusion` validiert Payload, Anzahl, eindeutige UIDs, Besitz, bekannte Pet-ID/Rarity, Variante und aktuelle Equipment-Zuordnungen.
- [x] Das Ergebnis erhält eine neue UID, `acquiredAt = now`, das höchste Tier und die höchste Rarity der Eingangspets; es bleibt unausgerüstet im Inventar und fremde Equipment-Zuordnungen bleiben unverändert.
- [x] `FusionService` erzeugt UID und Zeit serverseitig, prüft die Station-Nähe und bewertet die Fusion innerhalb von `DataManager.updatePlayer` erneut, bevor `applyFusion` mutiert.
- [x] Erfolg löst `InventoryChanged` und den vorhandenen DataStore-Save-Prozess aus; das Schema bleibt v1.
- [x] Native `FusionStation` bei X = 120 / Z = 40 mit drei Eingangs-Podesten, schwebendem Ergebnis-Podest, Konsole, Sign und E-`FusionPrompt` über 8 Studs.
- [x] `FusionStationUI` zeigt das Server-Inventar, verhindert gemischte Auswahl und ausgerüstete Eingangspets im Client, entprellt `FusePets` und zeigt Server-Ergebnisse beziehungsweise Ablehnungsgründe.
- [x] Kamera-/Maus-Snapshot und Turret-Protection folgen dem Marktplatz-Muster; X, Esc und Gamepad B stellen den vorherigen Zustand wieder her.
- [x] Sechs neue Unit-Tests decken Normal/Shiny/Void, beste Tier-/Rarity-Vererbung, Coins und Equipment, Mixed Pets, ausgerüstete Pets, falsche Anzahl, Duplikate, unbekannte Pets, ungültige Rarity und UID-Konflikte ab.
- [ ] Studio-Playtest: Station erreichen, E-Prompt öffnen, drei Pets auswählen, Normal → Shiny → Void fusionieren, Inventar/Equip und Persistenz nach Rejoin prüfen.
- [ ] Studio-Regressionstest: Maus, Kamera, WASD und Gamepad vor und nach dem Fusionsfenster sowie abgelehnte Requests und gleichzeitiges Equip/Fusion prüfen.

**DoD für Code und statische Verifikation:** Rezepte und Slice-Defaults sind dokumentiert, die Servermutation ist atomar und erneut validiert, Inventar und Persistenz sind verbunden, Unit-Tests/Syntax/Rojo-Build und die strukturelle Place-Prüfung bestehen. Studio- und Mehrspieler-Tests bleiben ausdrücklich offen.

### CH-022 — Traits

- [x] Owner-freigegebene Vergabe festlegen: 10 % Chance pro berechtigtem Hatch, gleichverteilt auf Splitter, Shatter, Volt, Greed und Overclock; maximal ein Trait pro Pet, kein Kauf und keine separate Entfernung im Slice.
- [x] Fusion verdrahten: Alle drei Eingangspets brauchen denselben Trait einschließlich „kein Trait“; das Ergebnis erbt ihn, `MixedTraits` und `InvalidTrait` werden serverseitig innerhalb der Datenmutation abgelehnt.
- [x] Werte und Stacking in `docs/traits_v1.md` von den Grundwerten aus dem GDD abgrenzen: Splitter 50 %/4 Studs, Shatter +12 % teamweit bis +24 %, Volt 60 %/8 Studs auf ein Ziel, Greed nicht stapelbare +20 % Layer-Coins und Overclock +25 % Tempo/DPS.
- [x] Für den Single-Boss-Slice den owner-freigegebenen Fallback umsetzen: Ohne Zusatzziel +50 % Splitter beziehungsweise +60 % Volt auf das Primärziel; mit Zusatzziel stattdessen normale Splash-/Kettenwirkung.
- [x] Optionales `pets[].trait` ohne Schema-Bump persistieren; Hatch-Roll, Reward, Offline-Reward, Equip-Prüfung, Schaden, Coins und Fusion bleiben server-autoritär.
- [x] Shatter auf Kanonen- und Pet-Schaden anwenden, Receipt-Schaden ausnehmen; Greed vor der Coin-Gutschrift berechnen und Overclock einschließlich Auto-Equip-Ranking berücksichtigen.
- [x] `InventoryChanged`, `HatchResult`, Fusionsantworten, Inventar, Fusionsvorschau, Hatch-Toast, `PetTrait`-Attribute und Tooltips um die Anzeige ergänzen.
- [x] Acht neue Unit-Tests für Roll, Stats, Equip-/Cap-Prüfung, Zielwahl/Fallback, Auto-Equip sowie Fusionsvererbung und Ablehnungen ergänzen.
- [ ] Studio-Playtest: Hatch-Vergabe und Anzeige, alle fünf Effekte, Fusion mit/ohne Trait, Team-Stacking, Persistenz nach Rejoin sowie Maus/Gamepad/Touch an Inventar und Fusionsfenster prüfen.

### CH-023 — Rebirths

- [x] Owner-freigegebene Regeln in `docs/rebirth_v1.md` festlegen: `10 × (rebirths + 1)` lebenslange Hatches, `500 × (rebirths + 1)` Coins und maximal zehn Rebirths.
- [x] Reset-Umfang ausdrücklich festlegen: Coins, alle Pets/Varianten/Traits, Equipment, Kanonen-Level/Auto-Feuer und Eier zurücksetzen; Sockel, Shards, Gems, lebenslange Hatches, Tierrekord, Pity, Consumables, Server-Luck und Receipts erhalten.
- [x] Permanente Boni umsetzen: `1 + 0.10 × min(rebirths, 10)` für Kanonen-/Pet-Schaden und `1 + 0.05 × min(rebirths, 10)` für Layer-Coins, multiplikativ mit Traits und ohne Receipt-Schadensbonus.
- [x] `RebirthMath.getStatus` und `applyRebirth` als seiteneffektfreie Shared-Logik für Anforderungen, Cap, Gründe, Reset und Behalten-Werte implementieren.
- [x] Rebirth nur zwischen Zyklen und ohne `pendingRewards`; aktive Kampf-/Reward-Mutation ist gesperrt, die Celebration nach der Reward-Verteilung bildet das nutzbare Fenster vor dem automatischen Zyklusstart.
- [x] `RebirthService` prüft Payload und Stationsnähe, verwendet eine In-Flight-Sperre und validiert die Mutation erneut innerhalb von `DataManager.updatePlayer`.
- [x] Erfolg setzt den Pool-Eintrag zurück, entfernt eigene Pet-Visuals, aktualisiert Inventar/State und verwendet den vorhandenen DataStore-Save-Prozess; Schema v1 bleibt unverändert.
- [x] Native Rebirth-Station bei X = −145 / Z = 40 mit E-/Gamepad-X-/Touch-Prompt und dokumentierten Ankern ergänzen.
- [x] `RebirthStationUI` mit Status, Boni, Reset-/Behalten-Listen und Zwei-Klick-Bestätigung über den zentralen `MenuInputClient` ergänzen.
- [x] Slots 4–6 akzeptieren ihre Hatch-Meilensteine oder Rebirth 1 als echte Alternative; der Marktplatz zeigt alle Sockel 2–10.
- [x] Sieben Rebirth-Tests und ein Slot-Alternativtest decken Formeln, Cap, Gründe, Reset-Umfang, Doppelrequest, Zyklus-Schutz, ungültige Daten und beide Slot-Wege ab.
- [ ] Studio-Playtest: Station und kurzen Zwischenzyklus erreichen, Statuswechsel abwarten, zwei Klicks bestätigen, Reset/Boni/Slot-Alternativen sowie Maus/Kamera/WASD und Gamepad/Touch prüfen.
- [ ] Echter DataStore-/Rejoin- und Co-op-Test für Reset, erhaltene Werte, Receipts und gleichzeitige Requests.

### CH-024 — Pet-Index

- [x] Owner-Regel umsetzen: Erfassung ausschließlich beim berechtigten Hatch nach der Boss-Ei-Zerstörung; Equip, Ansehen und Fusion erfassen nichts.
- [x] Online- und Offline-Rewards verwenden denselben `grantReward`-Pfad und werden genau einmal erfasst; `acquiredAt` bleibt der ursprüngliche Hatch-Zeitpunkt.
- [x] Duplikate bleiben mit eigener UID für Fusionen im Inventar und erhöhen nur den persistenten Hatch-Zähler der Pet-Art, nicht den Unique-Rebirth-Fortschritt.
- [x] Beispiel-Balancing in `docs/pet_index_v1.md` und `PetIndexConfig` festlegen: 1/3/5/8/11 verschiedene Pets mit 100 Coins, RareEgg, 250 Coins + 100 Shards, EpicEgg + 2 Gems sowie 500 Coins + 250 Shards + 5 Gems + LegendaryEgg.
- [x] Persistente Sammlung von Rebirth-Fortschritt trennen: `discovered` bleibt erhalten, `progress` und `claimed` werden bei Rebirth geleert und können erneut erspielt werden.
- [x] `petIndex` als abwärtskompatible optionale v1-Erweiterung mit DataManager-Migration und Normalisierung persistieren.
- [x] `PetIndexService` mit Stationsnähe, In-Flight-Sperre und atomarer Claim-Mutation innerhalb von `DataManager.updatePlayer` implementieren; doppelte Claims zahlen nichts zweimal.
- [x] Native IndexWall bei Z = 145 mit elf Pet-Sockeln/Ankern, Fortschrittsanzeige und E-/Gamepad-X-/Touch-Prompt ergänzen; Sockelfarben und Fortschritt werden pro Client aus dem Server-Snapshot aktualisiert.
- [x] `PetIndexUI` mit „???“-Silhouetten, Pet-Details, Sammlungs-/Rebirth-Prozentwerten und Claim-Buttons über den zentralen `MenuInputClient` implementieren.
- [x] Zehn neue Index-Tests sowie erweiterte Rebirth-Tests decken Hatch, Duplikate, Migration, alle Reward-Typen, Claim-Ablehnungen und Rebirth-Wiederholung ab.
- [ ] Studio-Playtest: Hatch-/Offline-Erfassung, Duplikate und Fusion, Wandanzeige, Claims, Maus/Kamera/WASD, Gamepad/Touch, Rebirth-Wiederholung und Rejoin-Persistenz prüfen.
- [ ] Owner-Balancing-Feedback zu den Beispielwerten sowie echter DataStore-/Co-op-Test.

### CH-025 — Hotfix: Core-Init ohne optionale Fusion

- [x] Serverseitig initialisieren `HatchPoolService`, `CannonService`, `PetCombatService` und `ReceiptHandler` vor der optionalen Fusion; der Core-Start wird vor dem Fusionsblock protokolliert.
- [x] Clientseitig initialisieren `GameHudClient` und `SliceDebugClient` vor der optionalen `FusionClient`-Initialisierung.
- [x] `TeamService.ensureWorld` erzeugt nur die Kernwelt; `ensureFusionStation` kapselt Stationsmodell und Prompt ausschließlich für die Fusion.
- [x] `InitGuard.runOptional` enthält Require- und Init-Fehler per `pcall`, meldet Modulname und Originalfehler über `warn` und gibt einen Fehlerstatus zurück, statt den Core-Start abzubrechen.
- [x] Der `FusePets`-Handler wird erst nach erfolgreicher Stations- und Prompt-Initialisierung registriert, damit ein fehlgeschlagener optionaler Start keine teilaktive Fusion hinterlässt.
- [x] Zwei Unit-Tests decken erfolgreichen optionalen Start sowie enthaltenen Fehler mit anschließender Core-Initialisierung ab.
- [x] Vom Owner im Studio bestätigt: Core-UI, Marktplatz und Turret funktionieren nach dem Hotfix wieder.

### CH-026 — Fusionsfenster öffnen und Drag-and-drop-Vorschau

- [x] Die Fusionsstation wird vor `PivotTo` geparentet; `FusionPrompt` unterstützt **E**, **Gamepad X** und `ClickablePrompt` für Touch.
- [x] `FusionClient` besitzt einen zusätzlichen Reichweiten-Öffnungsweg für **E** an einer sichtbaren Station; ein Duplicate-Open-Guard verhindert doppelte Kamera-/Maus-Snapshots durch Prompt und Fallback.
- [x] Das Fenster zeigt links `InventoryPane` und rechts `FusionDropZone` mit drei `PreviewSlot`-Plätzen sowie `ResultPreview` für nächste Variante, Multiplikator, höchstes Tier und höchste Rarity.
- [x] Ein eigener `FusionDragGhost` mit gefilterten globalen Maus-/Touch-Events überträgt Pets in die Drop-Zone; `UIListLayout` überschreibt dabei keine Drag-Positionen.
- [x] Normaler Klick und Gamepad-Auswahl bleiben erhalten; ausgerüstete Pets, gemischte Pet-ID/Variante/Traits, `Void` und eine vierte Auswahl werden weiterhin abgelehnt und serverseitig erneut geprüft.
- [ ] Studio-Test: Fenster über Prompt und Fallback öffnen, drei Pets ziehen und alternativ klicken, Ergebnisvorschau prüfen, fusionieren sowie Cursor/Kamera nach dem Schließen kontrollieren.

### CH-027 — Modale Menüs und Stationszugriffe

- [x] `FusionClient` lädt `Players` ausdrücklich über `game:GetService`; der optionale Client-Init scheitert nicht mehr an einer unbekannten globalen Variable.
- [x] `MenuInputClient` besitzt als einzige Menüinstanz Kamera-/Maus-Snapshots, gibt beim Öffnen einen freien Cursor aus und stellt beim Schließen den vorherigen Zustand wieder her.
- [x] Inventar, Marktplatz, Fusionslab und Einstellungen registrieren sich am selben Manager; ein Menüwechsel schließt den vorherigen Besitzer kontrolliert.
- [x] `ContextActionService` konsumiert **E**, **Esc** und Gamepad **B** während eines offenen Menüs, damit dieselbe Taste weder Welt-Prompts noch Turret-Aktionen erneut auslöst.
- [x] `TurretClient` suspendiert Sitzkamera, Fadenkreuz, Feuern und Absteigen während der Menüöffnung und synchronisiert einen währenddessen geänderten Sitzstatus beim Schließen.
- [x] Inventar öffnet über **I**, Gamepad **Y**, den sichtbaren HUD-Button oder einen eigenen Pet-Sockel; **E/Esc/B** und der X-Button schließen es.
- [x] Eigene `Slot_01` bis `Slot_10` besitzen `PetSlotPrompt` für **E**, Gamepad **X** und Touch; `PetStationOpened` übergibt den validierten Slot an das Inventar und fremde Stationen werden serverseitig abgewiesen.
- [x] Vier Unit-Tests decken idempotentes Öffnen, Menüwechsel, owner-bezogenes Schließen und die Sitz-Suspendierung ab.
- [ ] Studio-Regressionstest für Maus, Kamera, WASD, Gamepad und Touch an Marktplatz, Fusionslab, Inventar, Einstellungen, Turret und eigenen/fremden Pet-Sockeln.

### CH-028 — Einzelne Pet-Reihe und doppelter Boss-Maßstab

- [x] `FormationMath.getSlotOffset` zentriert alle zehn Slots in einer einzigen Reihe mit gemeinsamer Z-Position; die bisherige 5+5-Reihenlogik ist entfernt.
- [x] Bei unveränderten 12 Studs Slot-Abstand und 5,5× Slot-Skalierung beträgt die Reihenbreite 117,02 Studs; `Station.ColumnSpacing = 120` verhindert Überschneidungen und lässt 2,98 Studs Zwischenraum.
- [x] Das Fusionslab wechselt von X = 120 auf **X = 145 / Z = 40**, damit die orientierte Stationsbasis keine verbreiterte Pet-Reihe schneidet und vollständig auf der Hauptplattform bleibt.
- [x] `Boss.VisualMultiplier` steigt von 10 auf **20**; die erste Ei-Schicht ist 150 Studs breit und passt auf die 180-Studs-Bossplattform.
- [x] `Boss.Position.Y` wandert von 62 auf **123,5**, damit Core-Anker und anfängliche Kanonenausrichtung der neuen Ei-Mitte entsprechen.
- [x] Drei Unit-Tests decken zentrierte Einzelreihe, Reihenbreite/Stationsabstand und ungültige Slot-Indizes ab; eine zusätzliche Layout-Prüfung kontrolliert Slot-, Stations-, Fusions- und Boss-Geometrie.
- [ ] Studio-Sichtprüfung für alle zehn Sockel, Prompt-Erreichbarkeit, Fusionslab-Zugang, Bossgröße, Weakspot und Kanonenzielung.

### CH-029 — Harte modale Maus-/Kamera-Sperre

- [x] Die eigene Layer `ColossusHatchModalInput` mit `DisplayOrder = 35` und vollflächigem `ModalInputBlocker` fängt Klick-Eingaben unter Inventar, Einstellungen, Marktplatz und Fusionslab ab.
- [x] Property-Listener auf `MouseBehavior`, `MouseIconEnabled`, `CameraMode` und `CameraType` korrigieren externe Änderungen nur während eines aktiven Menüs; es gibt bewusst keine Every-Frame-Schleife.
- [x] Vor der Snapshot-Rückgabe werden sämtliche Modal-Listener getrennt, damit der vorherige Turret-/Gameplay-Zustand wiederhergestellt werden kann.
- [x] `[ColossusHatch] Menu opened/closed` sowie `[ColossusHatch] Modal input corrected` protokollieren Ist-Werte und jede Korrektur für die weitere Studio-Diagnose.
- [x] Ein fünfter `MenuInputMath`-Test deckt die Korrekturbedingung für aktive und geschlossene Menüs ab.
- [ ] Studio-Test mit Output-Protokoll: Inventar und Marktplatz öffnen, Maus frei bewegen, Figur/Kamera kontrollieren, schließen und Prüfen, ob eine Korrektur-Logzeile erscheint.

## Verifikation CH-021

- [x] 54 Standalone-Tests mit der Luau-CLI.
- [x] Luau-Syntaxcheck für 34 Source-/Testdateien.
- [x] Rojo-7.8.1-Build nach `/tmp/ColossusHatch-fusion.rbxlx`.
- [x] 94 Requires in der gebauten Place auflösbar, davon 40 skriptrelative Requires; 7 Client-Module.
- [x] Statische Prüfung von Remote-Verdrahtung, atomarer Servermutation, Persistenz, Inventar-Broadcast, Stations-Prompt, Client-Auswahl, Kamera-/Maus-Snapshot und Plattform-Layout.
- [ ] Roblox-Studio- und echter DataStore-Test; in der Linux-Sandbox nicht verfügbar.

## Verifikation CH-025

- [x] 56 Standalone-Tests mit der Luau-CLI, davon zwei neue `InitGuard`-Regressionstests.
- [x] Luau-Syntaxcheck für 36 Source-/Testdateien.
- [x] Rojo-7.8.1-Build nach `/tmp/ColossusHatch-fusion.rbxlx`.
- [x] 98 Requires in der gebauten Place auflösbar, davon 41 skriptrelative Requires; 7 Client-Module.
- [x] Statische Prüfung bestätigt Core-vor-Fusion auf Server und Client sowie die Entkopplung von `ensureWorld` und `ensureFusionStation`.
- [x] Owner-Rückmeldung bestätigt die Core-Reparatur im Studio; ein eigener Studio-Test war in der Linux-Sandbox nicht verfügbar.

## Verifikation CH-026

- [x] 56 Standalone-Tests und Luau-Syntaxcheck für 36 Source-/Testdateien weiterhin erfolgreich.
- [x] Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx`.
- [x] 98 Requires davon 41 skriptrelativ auflösbar; 7 Client-Module.
- [x] Statische Prüfung von Parent-vor-Pivot, E/X/Touch-Prompt, Reichweiten-Fallback, Duplicate-Open-Guard, Inventar-/Drop-Zone, drei Vorschau-Plätzen, Ergebnisanzeige und eigenem Drag-Ghost.
- [ ] Roblox-Studio-Interaktionstest für Öffnen, Ziehen, Klicken, Fusion und Cursor-Rückgabe; in der Linux-Sandbox nicht verfügbar.

## Verifikation CH-022

- [x] 64 Standalone-Tests mit der Luau-CLI, davon acht neue Trait-/Fusions-Tests.
- [x] Luau-Syntaxcheck für 39 Source-/Testdateien und `git diff --check`.
- [x] Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx`.
- [x] 107 Requires in Source/Tests auflösbar, davon 42 skriptrelative Requires; 7 Client-Module; `TraitConfig` und `TraitMath` sind in der gebauten Place enthalten.
- [x] Statische Prüfung von Hatch-Vergabe und Reward, Greed, Shatter inklusive Receipt-Ausnahme, Splitter-/Volt-Zielplan, Overclock, Auto-Equip, atomarer Fusion sowie Inventar-/Tooltip-/HUD-Anzeigen.
- [ ] Roblox-Studio-, UI-, echter DataStore- und Mehrspieler-Test; in der Linux-Sandbox nicht verfügbar.

## Verifikation CH-027

- [x] 68 Standalone-Tests mit der Luau-CLI, davon vier neue `MenuInputMath`-Regressionstests.
- [x] Luau-Syntaxcheck für 42 Source-/Testdateien, Client-Service-Prüfung und `git diff --check`.
- [x] Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx`.
- [x] 115 Requires in Source/Tests auflösbar, davon 46 skriptrelative Requires; 8 Client-Module und 7 direkte Client-Init-Requires.
- [x] Statische Prüfung von `Players`/`GuiService`-Services, zentralem Snapshot-Manager, konsumierten Schließ-Tasten, Turret-Suspendierung, Menüregistrierungen sowie Podest-Prompt/Remote/Slot-Übergabe.
- [ ] Roblox-Studio-Interaktionstest mit echter Maus, Kamera, Gamepad und Touch; in der Linux-Sandbox nicht verfügbar.

## Verifikation CH-028

- [x] 71 Standalone-Tests mit der Luau-CLI, davon drei neue `FormationMath`-Tests.
- [x] Luau-Syntaxcheck für 44 Source-/Testdateien und `git diff --check`.
- [x] Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx`.
- [x] 118 Requires in Source/Tests auflösbar, davon 47 skriptrelative Requires; 8 Client-Module und 7 direkte Client-Init-Requires.
- [x] Rechnerische Layout-Prüfung: 117,02 Studs Reihenbreite, 2,98 Studs Stationsabstand, keine Slot-/Stations-/Fusions-Überschneidungen, Fusionslab innerhalb der Hauptplattform sowie 150 Studs Ei-Breite auf 180 Studs Bossplattform und Ei-Mitte Y = 123,5.
- [ ] Roblox-Studio-Sicht- und Interaktionstest; in der Linux-Sandbox nicht verfügbar.

## Verifikation CH-029

- [x] 72 Standalone-Tests mit der Luau-CLI, davon fünf `MenuInputMath`-Tests.
- [x] Luau-Syntaxcheck für 44 Source-/Testdateien und `git diff --check`.
- [x] Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx`.
- [x] 118 Requires in Source/Tests auflösbar, davon 47 skriptrelative Requires; 8 Client-Module und 7 direkte Client-Init-Requires.
- [x] Statische Modal-Prüfung: Blocker-Layer 35, vollflächiger aktiver Blocker, vier Property-Listener, Listener-Trennung vor Snapshot-Restore, kein Frame-Loop sowie Diagnose-Logs in der gebauten Place.
- [x] Bestehende Layout- und Interaktionsprüfungen weiterhin erfolgreich.
- [ ] Roblox-Studio-Test mit echtem Mausverhalten und Output-Protokoll; in der Linux-Sandbox nicht verfügbar.

## Verifikation CH-023

- [x] 80 Standalone-Tests mit der Luau-CLI, davon sieben neue `RebirthMath`-Tests und ein neuer Slot-Alternativtest.
- [x] Luau-Syntaxcheck für 49 Source-/Testdateien, Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx` und `git diff --check`.
- [x] 136 Requires in Source/Tests auflösbar, davon 54 skriptrelative Requires; 9 Client-Module und 8 direkte Client-Init-Requires; gebaute Place 443.691 Bytes.
- [x] Rebirth-Static-Check: drei Remotes, atomare Mutation, In-Flight-/Distanz-Schutz, Receipt-Ausnahme, multiplikative Kanonen-/Pet-/Coin-Boni mit einmaliger Rundung, Zyklus-Schutz und Zwei-Klick-UI ohne modalen Bypass.
- [x] Rechnerische Layout-Prüfung: Rebirth-Eckenradius 162,46 Studs auf der 180-Studs-Hauptplattform, 258,75 Studs Abstand zum Fusionslab und 17,49 Studs Abstand zur Pet-Formation; bestehende Layout-, Interaktions- und Modal-Prüfungen bleiben erfolgreich.
- [x] Secret-Scan über alle 23 geänderten/neuen Dateien ohne Befund.
- [ ] Roblox-Studio-, UI-, echter DataStore- und Mehrspieler-Test; in der Linux-Sandbox nicht verfügbar.

## Verifikation CH-024

- [x] 90 Standalone-Tests mit der Luau-CLI, davon zehn neue `PetIndexMath`-Tests und erweiterte Rebirth-Reset-Prüfungen.
- [x] Luau-Syntaxcheck für 54 Source-/Testdateien, Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx` und `git diff --check`.
- [x] 156 Requires in Source/Tests auflösbar, davon 62 skriptrelative Requires; 10 Client-Module und 9 direkte Client-Init-Requires; gebaute Place 487.530 Bytes.
- [x] Index-Static-Check: vier Remotes, Hatch-only-Erfassung einschließlich Offline-Pfad, Fusion-Ausschluss, unverändertes Inventar, atomare Claims mit In-Flight-/Distanz-Schutz, StateChanged/InventoryChanged und Save-Prozess.
- [x] Rebirth-Index-Prüfung: persistente Sammlung, geleerter Fortschritt und geleerte Claims sowie anschließender `PetIndexChanged`-Broadcast.
- [x] IndexWall-/UI-Prüfung: elf Pet-Sockel, lokale Fortschrittsanzeige, `MenuInputClient`, DisplayOrder 57 und kein modaler Bypass.
- [x] Rechnerische Layout-Prüfung: maximaler Wandradius 151,55 Studs auf der Hauptplattform, 20,49 Studs Abstand zur hinteren Pet-Reihe und 61 Studs zum Marktplatz; alle Bestandsvalidatoren bleiben erfolgreich.
- [x] Secret-Scan über alle 27 geänderten/neuen Dateien ohne Befund.
- [ ] Roblox-Studio-, UI-, echter DataStore-, Co-op- und Balancing-Test; in der Linux-Sandbox nicht verfügbar.

# UI-Shell

Owner-scope: UI-Layout nach den fünf Referenzbildern auf einem unabhängigen Branch von `origin/main`. Vorhandene Pets, Eier, persistente Sammlung und Shop-Daten werden wiederverwendet. Quests, Items, Quest-Währung und historische Rebirth-Snapshots werden nicht als funktionierende Systeme vorgetäuscht. Nach Owner-Feedback wurden ToolToolbar und die Inventar-Bindung auf Taste 1 entfernt.

## Umsetzung

- [x] Healthbar und Coins oben behalten; deaktivierte Quest-Währungsanzeige unter Coins ergänzen.
- [x] Vier linke Navigationsbuttons mit prozeduralen Icons für Backpack, Collection, Quests und Shop ergänzen.
- [x] ToolToolbar nach Owner-Feedback vollständig entfernt; Auto-Status bleibt als schmale Textzeile, Options bleibt unten rechts.
- [x] Taste 1 vom Inventar gelöst; I, Gamepad Y, Backpack und Pet-Sockel bleiben als Öffnungswege erhalten, 2–5 bleiben unverändert.
- [x] Backpack-Tabs Pets/Eggs/Items integrieren; Ei-Bestände read-only über den vorhandenen Inventory-Snapshot replizieren.
- [x] Collection-Tab Pets mit vorhandener persistenter Sammlung verwenden; R1–R10 nach Rebirth-Zahl freischalten und fehlende Historie als Platzhalter kennzeichnen.
- [x] Quests-Fenster mit deaktivierten Tabs Daily/Weekly/Normal über `MenuInputClient` integrieren.
- [x] Cartoon-Palette, dunkle Konturen, Viewport-Skalierung, Compact-/Sitz-Verhalten und Gamepad-Fokus erhalten.
- [x] Optionales PetIndexClient über `InitGuard` und einen registrierten Callback entkoppelt halten.
- [x] Reine Logik mit `InterfaceShellMath`- und `InventoryMath`-Specs absichern.
- [x] GDD, README, Remote-Vertrag, Cross-Platform-Doku und Third-Party-Abgrenzung aktualisieren.
- [x] Acht direkt aus `uiIcons.rbxm` verifizierte Berry-Icons für Navigation, Coins, Gems, Options und Schließen-Buttons integrieren; DemoGallery und Pack-Skripte bleiben ungenutzt.
- [x] Service-Stationen auf einen 60-Studs-Ring um Z = 25 zentrieren und die hintere Spielerreihe auf Z = 90 anpassen.
- [x] Orientierte Footprint-Tests inklusive Index-Konsole, Spielerformationen und Natur ergänzen; minimaler Service-/Spieler-Abstand 6,20 Studs.
- [x] 19 Nature-Templates und 25 statische Platzierungen mit 43 BaseParts und sieben Baum-Collidern erzeugen; vollständiges Showcase-Pack und Wind-Skripte bleiben ungenutzt.
- [x] `NatureDecorService` als optionaler, fail-sicherer Fallback und `create_nature_decor.py` mit Manifest/Konservativ-Bounds ergänzen.
- [x] `docs/nature_decor_v1.md`, Asset-Verträge, README und Embedded-Pack-Rechte in `THIRD_PARTY_NOTICES.md` aktualisieren.

## Verifikation

- [x] Finale Luau-Syntaxprüfung: **91 Dateien**, Exit `0`.
- [x] Finale Standalone-Tests: **163 bestanden**, davon sechs neue `InterfaceShellMath`- und vier neue `InventoryMath`-Tests.
- [x] Gezielter Analyzer für die vier neuen reinen Module/Specs: Exit `0`.
- [x] Require-Auflösung: **320 total**, **178 script-relative**, **142 shared**, **14 client_init**, **0 missing**.
- [x] Statische UI-Shell-Prüfung: vier Navigation-Buttons, keine ToolToolbar/Slots, Taste 1 frei, drei Backpack-Tabs, drei Quest-Tabs, R1–R10, acht Ei-Zeilen, keine Platzhalter-Remotes, optionale InitGuard-Entkopplung und Hotkeys 2–5 unverändert.
- [x] Bestehende Regressionprüfung: `STATION_LAYOUT_OK` mit `overlaps=0`, `STATIC_WORLD_OK` mit fünf Modellen/53 Sockets/53 Anchors und `INDEX_WALL_FONT_OK`; neuer UI-Style-Check mit neun Modulen und unveränderten Bestands-Interaktionen.
- [x] Finaler Rojo-7.8.1-Build nach ToolToolbar-Entfernung: **1.061.256 Bytes**, Exit `0`; die gebaute Place enthält keine `ToolToolbar`/`ToolSlot_`-Instanzen mehr.
- [x] Initialer Working-/Staged-Diff: **1.896 Zeilen**, Index-Inhalte identisch; Working- und Staged-Secret-Scans mit **20 Dateien** ohne Befund.
- [x] Follow-up Working-/Staged-Diff: **452 Zeilen in 13 Dateien**, Index-Inhalte identisch; Working- und Staged-Secret-Scans ohne Befund.

### Berry-Icons und Nature-Layout – finaler Follow-up

- [x] **96 Luau-Dateien** fehlerfrei kompiliert; **168 Standalone-Tests** bestanden; gezielter Analyzer für fünf reine Module/Specs mit Exit `0`.
- [x] Require-Auflösung: **333 total**, **187 script-relative**, **146 shared**, **14 client_init**, **0 missing**.
- [x] Generatoren: `STATIC_STATIONS_OK models=5 index_sockets=53 index_anchors=53` und `NATURE_DECOR_OK templates=19 placements=25 base_parts=43 tree_colliders=7`.
- [x] Binary-Prüfung: 20 Berry-Templates gelesen und acht exakte Zuordnungen bestätigt; Nature-Templates bei erneuter Extraktion bytegleich zum Original-Export.
- [x] Rojo 7.8.1: **2.266.595 Bytes**; gebaute Place mit 25 NatureDecor-Modellen, 19 Templates, 43 BaseParts, gültigen PrimaryParts, übereinstimmenden CFrames/Sizes und ohne Nature-Skripte.
- [x] Static World: fünf Stationen, 53 Sockets/Anchors, fünf PrimaryParts, vier Prompts, IndexWall 1024×256 mit 48/36 px und allen neuen Positionen.
- [x] UI: acht Icon-IDs in Config und Tests, Taste 1 frei, I/Y und Hotkeys 2–5 erhalten, keine ToolToolbar/ToolSlot-Instanzen, Icon-Labels nicht interaktiv.

### Studio-Kompatibilitätsfix – Nature-RBXMX

- [x] 26 leere Legacy-`NetAssetRef` aus den Templates und 36 aus den Platzierungen entfernt; alle 62 tatsächlichen Union-`Content`-Asset-URIs bleiben erhalten.
- [x] Generator ergänzt fünf referenzierte SharedString-Definitionen und validiert Vorlage, Ausgabe und Rojo-Place gegen fehlende Referenzen und leere `NetAssetRef`.
- [x] Doppelter Generatorlauf deterministisch; **168 Standalone-Tests** bestanden; struktureller Nature-Diff ohne unerwartete Änderungen.
- [x] Rojo 7.8.1: **2.262.445 Bytes**; **323 SharedString-Referenzen**, **0 fehlende Definitionen**, **0 `NetAssetRef`** und 62 Union-`Content`-URIs in der gebauten Place.

### Main-/Egg-Platform-Layout wiederhergestellt

- [x] Nach Owner-Feedback den Plattform-Commit `195b8bc` vollständig revertiert: keine acht separaten Spielerplattformen, Brücken, lokalen 5/5-Formationen oder zugehörigen 2×-Stations-Skalierungen mehr.
- [x] Das vorherige Layout mit `StarterPlatform`/Main Platform (180 Studs Radius), separater `BossPlatform`/Egg Platform bei Z = −330 und den Spielerreihen Z = −130, −90, 5 und 90 auf der Hauptplattform ist wiederhergestellt.
- [x] Marketplace, Turret und HatchConsole verwenden wieder die ursprüngliche Skalierung; Marketplace-Prompt und Turret-Seat-Distance liegen wieder bei 8 Studs.
- [x] Die später gemergte Fusions-**AUTO-AUSWAHL** einschließlich Tests und Dokumentation bleibt erhalten.
- [x] Der unabhängige Rojo-Attributfix bleibt erhalten, damit `StaticWorld` und `StationType` auch nach dem Layout-Revert in der gebauten Place serialisiert bleiben.
- [x] Generatoren für zehn Dateien doppelt byte-identisch; Asset-Validierung bestätigt Main-/Bossplattform, fünf Stationen, 53 Index-Sockets/Anker, Marketplace in Originalgröße mit Prompt 8 sowie null Spielerplattformen, Brücken oder Richtungsmarker.
- [x] Finalverifikation: **96 Luau-Dateien** fehlerfrei kompiliert, **173 Standalone-Tests** bestanden, gezielter Analyzer Exit `0`, **335 Requires** ohne fehlende Referenz und Rojo-Build mit **2.271.952 Bytes**.

### Solo-Ei-Achse und Skalierungs-Follow-up

- [x] `Slots.FormationCenterX = 0` zentriert die zehn Podeste für die aktuelle Solo-Ansicht exakt auf der globalen Main→Ei-Achse, mit fünf Slots links und fünf rechts; Turret-Positionen und Haupt-/Eggplattform bleiben unverändert.
- [x] Podeste und Pets verwenden 0,5× Skalierung (`VisualScale = 2.75`, `PetVisualScale = 0.85 × 2.75`), der Slot-Abstand halbiert sich auf 6 Studs und die Reihe ist 58,51 Studs breit.
- [x] Turret, HatchConsole und Marketplace verwenden Faktor 2; Marketplace besitzt eine 20 × 1 × 14 Studs Basis mit Prompt 16, der Turret-Sitz ebenfalls Distance 16.
- [x] Acht `StationLayoutMath`-Tests und die Asset-Validierung bestätigen 7,745 Studs minimalen Service-/Formationsabstand, 2,60875 Studs Naturabstand, 123,762353 Studs maximalen Flächenradius sowie weiterhin null Einzelplattformen oder Brücken.
- [x] Finalverifikation: **96 Luau-Dateien**, **174 Standalone-Tests**, Analyzer Exit `0`, **335 Requires** ohne fehlende Referenz, deterministische Generatoren für zehn Dateien und Rojo-Build mit **2.273.226 Bytes**.

### Mehrspieler-Ringe um jeden Turret

- [x] Jeder Spieler erhält einen lokalen Frame von seinem Turret zum Ei und zehn Podeste auf einer Ellipse mit `FormationRadiusX = 30`, `FormationRadiusZ = 10` und 18° Startoffset: fünf Podeste links, fünf rechts, 64,51 Studs volle Ringbreite bei `VisualScale = 2.75`.
- [x] Die HatchConsole verwendet `ConsoleVisualScale = 3` und steht über die gemeinsame Funktion `StationLayoutMath.getConsolePosition` bei lokalem X = 0, Forward = 16 (`FormationRadiusZ + ConsoleForwardOffset = 10 + 6`) und Y = 1,65 vor dem Ring. Turret und Marketplace bleiben 2×.
- [x] Die Turret-Reihen bleiben Z = −130, −90, 5 und 90; `ColumnSpacings = { 120, 120, 180, 120 }` setzt die dritte Reihe auf X = ±90, alle anderen auf X = ±60. Main Platform, Boss Platform und der offene Ei-Sektor bleiben erhalten; separate Spielerplattformen und Brücken werden nicht eingeführt.
- [x] Neun `StationLayoutMath`- und vier `FormationMath`-Tests prüfen 96 Einzel-Footprints: 1,832533 Studs minimaler Eigenabstand, 8,417349 Studs zwischen Spielern, 5,266229 Studs Service-/Spielerabstand, 2,60875 Studs Naturabstand und 167,768994 Studs maximaler Radius.
- [x] Finalverifikation: **96 Luau-Dateien**, **176 Standalone-Tests**, Analyzer Exit `0`, **335 Requires** ohne fehlende Referenz, deterministische Generatoren für zehn Dateien, Asset-Validierung und Rojo-Build mit **2.283.006 Bytes**.

### Quests und kompakte Navigation

- [x] Sichtbare Buttons und Titel auf **BAG / INDEX / QUESTS / SHOP** umgestellt; Navigationsbreite von 196 auf **156 Pixel** reduziert.
- [x] Neun echte Daily-/Weekly-/Normal-Quests mit autoritativen Fortschritts-Hooks, UTC-Resets, DataStore v3 und atomaren Claims implementiert; Details stehen in `tasks/quests.md` und `docs/quests_v1.md`.
- [x] **GEMS** zeigt den echten Serverwert statt eines Platzhalters. Finalstand: **187 Tests**, **101 Luau-Dateien**, **361 Requires**, Rojo-Build **2.317.753 Bytes**.

### Viewport-sicherer SHOP

- [x] Navigationsbuttons auf maximal **140 Pixel** mit 16 Pixel Außenabstand, 2 Pixel Inset, zentrierten Labels und viewport-abhängiger Breite umgestellt.
- [x] **SHOP** öffnet über `MarketplaceClient.toggleShop` ortsunabhängig **ROBUX & PASSES**; der Marktplatz besitzt nur noch **TURRET** und **PET-SOCKEL**.
- [x] Die Marktplatz-Distanz für Store-Prompts ist entfernt; Offer-, Kontext-, Ownership-, Cooldown-, Store-ID- und Receipt-Prüfungen bleiben erhalten. Reale Store-IDs bleiben 0.
- [x] Finalstand: **188 Tests**, **101 Luau-Dateien**, Analyzer Exit `0`, **362 Requires**, Rojo-Build **2.320.211 Bytes**.

### GDD-Abschluss und DataStore v6

- [x] R1–R10 verwenden echte, idempotente Rebirth-Archive aus `petIndex.history`; nicht rekonstruierbare Runden vor v6 bleiben ausdrücklich als nicht aufgezeichnet gekennzeichnet.
- [x] `CannonService.upgrade` und `TeamService.unlockSlot` prüfen Marktplatznähe sowie Level, Kosten und Fortschritt erneut in der Servermutation.
- [x] Layer-, Quest-, Rebirth- und serverseitig geprüfte Gruppenalternativen verwenden `UnlockRequirements`; `totalLayerBreaks` und `totalQuestClaims` sind in v6 migriert.
- [x] Online-/Offline-/Rejoin-Rewards verwenden eine idempotente Pending-Outbox statt vorzeitigen Löschens.

### Recycler im Service-Kreis

- [x] `RecycleStation` liegt bei **135° / X = −42,43 / Z = 67,43** auf dem bestehenden 60-Stud-Ring zwischen Marktplatz und Rebirth; alle sechs Service-Footprints und der freie Ei-Sektor sind getestet.
- [x] Der Marktplatz enthält nur noch **TURRET** und **PET-SOCKEL**. Panel-Titel, Client-Verdrahtung, Config, Server-Näheprüfung, Contracts und aktuelle Doku verwenden ausschließlich den eigenständigen Recycler.
- [x] `create_static_stations.py` akzeptiert StyLua-Spaces und Tabs; die sechs Modelle werden reproduzierbar erzeugt und der Generator läuft als CI-Check.
- [x] Die Owner-Bereitstellungs-Checkliste steht in `docs/owner_checklist_v1.md` und trennt externe IDs/Rechte/QA von meiner Code-, Asset-, Text- und Testarbeit.

### Group-Konfiguration CrackTheEgg

- [x] Die vom Owner bestätigte Community **CrackTheEgg** von **BarschPB** ist mit `GroupId = 153704805` in `GameConfig.Slots.GroupId` eingetragen; Sockel 7/8 zeigen **Gruppe beitreten** statt **ID fehlt**.
- [x] Tests und GDD-Validator sichern die neue ID und verbieten den alten Wert `GroupId = 0` im produktiven Config-/Built-Stand.
- [ ] Der echte Roblox-Test mit Gruppenmitglied und Nichtmitglied bleibt offen; Client-Angaben bleiben niemals autoritativ.

### R1–R10-Archivfunktion entfernt

- [x] Die Owner-Entscheidung „Archivfunktion entfernen“ ist vollständig umgesetzt: keine History-Tabs oder History-Darstellung, kein Snapshot-`history`, kein Remote-Schema-Eintrag, kein Rebirth-Archiv-Callback und keine neuen Archive.
- [x] Vorhandene `petIndex.history`-Rohdaten bleiben einschließlich unbekannter Felder wertgleich als dormanter stored-only Bestand in DataStore v7 erhalten; sie werden nicht repliziert, angezeigt, normalisiert oder neu geschrieben. Es gibt keine DataStore-Löschung und keinen Schema-Drop.
- [x] Verifiziert mit **330 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.026 Warnungen / 0 Parse Errors**, StyLua Exit `0`, **514 Requires ohne fehlende Referenz**, **17 Source-/16 Built-Validatoren** und einem Rojo-Build mit **11.949.403 Bytes**. Owner-Punkt 7b ist erledigt; das Release-Gate meldet weiterhin externe **`ready=false blocked=7`**.

## Offene Abnahme

- [ ] Roblox Studio und echte 1/2/4/8-Spieler-Läufe: Ringoptik, 3× HatchConsole, Sitz, Absteigen, Kamera, Prompts, Kollisionen, Sichtlinien, Schussbahnen und Performance an jedem lokalen Turret-Frame prüfen.
- [ ] Roblox Studio: neu erzeugte Place öffnen und bestätigen, dass `Invalid type conversion from BinaryString to NetAsset` nicht mehr auftritt.
- [ ] Roblox Studio: alle acht Ei-Zeilen, Pets, die aktuelle Index-Sammlung ohne History-Tabs, Quests, Shop, Options, Icons, Kontraste und Toasts visuell prüfen; insbesondere rechte Navigationsränder auf schmalen Viewports und SHOP aus verschiedenen Spielerpositionen.
- [ ] Desktop/Mobile/Gamepad: verschiedene Viewport-Größen, Compact-Restore, Sitz-Verhalten, Fokus, I/Y sowie Hotkeys 2–5 testen und bestätigen, dass Taste 1 keine Aktion auslöst.
- [ ] Roblox Studio: alle 25 Nature-Platzierungen, Unions, Texturen, Skalierungen, PrimaryParts und Baum-Collider visuell prüfen; Fallback durch Entfernen von `NatureDecor` in einer lokalen Kopie testen.
- [ ] Desktop/Mobile/Gamepad: Deko blockiert keine Prompts, Spawn, Camera oder Ei-Sichtachse; Instance Count, Speicher und FPS mit 1/2/4/8 Spielern messen.
- [ ] Recycler bei 135° visuell auf Ringausrichtung, Kollisionen, Prompt, Panel-Titel und freie Ei-Sichtachse prüfen; Marktplatz darf keinen RECYCLE-Tab mehr zeigen und Recycling vom Marktplatz aus muss serverseitig mit `TooFar` abgelehnt werden.
- [ ] Echte DataStore-Migration v6 → v7 und Rejoin einschließlich wertgleich erhaltener, nicht replizierter Legacy-Index-Rohdaten und Rebirth ohne neue Archive in Roblox Studio prüfen.
- [ ] Marktplatz-Distanz, Doppelklicks und alle Slot-Alternativen mit echten Eingaben und mehreren Spielern testen.
- [ ] Echte DataStore-, 1/2/4/8-Spieler-, Performance- und Store-Tests einschließlich realer IDs und ortsunabhängiger Product-/Pass-Prompts.

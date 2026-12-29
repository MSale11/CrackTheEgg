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

### Separate Spielerplattformen und 2×-Stationen

- [x] Acht Spielerplattformen mit je 70 Studs Radius auf einem 260-Studs-Ring und acht kollidierenden Brücken mit je 14 × 8 Studs als statische, vor Play editierbare Rojo-Modelle ergänzt.
- [x] Lokale Spielerplattform-→-Ei-Achsen mit exakt fünf Pet-Slots links und fünf rechts; Formationsradius höchstens 62,69 Studs.
- [x] `TeamService` übernimmt statische `PlatformTop`-Positionen und `ForwardX`/`ForwardZ` für CannonPad, Turret, HatchConsole, Pets, Spawn und Dismount; Fallbacks erhalten dieselben Attribute und Richtungsmarker, freie Indizes verhindern Doppelbelegung bei Rejoin.
- [x] Marketplace, Turret und HatchConsole mit Faktor 2 in Config, statischen Modellen und Runtime-Fallbacks skaliert; Marketplace-Prompt auf 16 Studs erhöht.
- [x] Rojo-Attributspeicherung korrigiert, sodass PrimaryParts sowie `ForwardX`/`ForwardZ`, `StaticWorld`, `StationType` und `VisualScale` im Build erhalten bleiben.
- [x] `PlayerPlatforms` in Client-Aim und Server-LOS ausgenommen, damit Plattformen und Brücken keine Schüsse blockieren.
- [x] Finalverifikation: **96 Luau-Dateien** fehlerfrei kompiliert, **175 Standalone-Tests** bestanden, gezielter Analyzer Exit `0` und **335 Requires** ohne fehlende Referenz (187 relativ, 148 Shared, 14 Client-Init).
- [x] `origin/main` ohne Force-Push gemergt; die neue Fusions-**AUTO-AUSWAHL** und ihre Tests/Doku bleiben erhalten, während die zwischenzeitlich veraltete Main-Layoutbeschreibung an die acht Spielerplattformen angeglichen wurde.
- [x] Doppelter Generatorlauf für elf Plattform-, Stations- und Nature-Dateien byte-identisch; struktureller Asset-Diff ohne unerwartete Änderungen.
- [x] Rojo 7.8.1: **2.688.737 Bytes**; acht Plattformen, acht Brücken, acht Richtungsmarker, gültige PrimaryParts und serialisierte Richtungsattribute in der gebauten Place verifiziert.
- [x] Asset-Integration: Marketplace 20 × 1 × 14 Studs und Prompt 16, lokale Spawn-/Dismount-Ausrichtung sowie Client-/Server-Raycastfreigabe bestätigt; Nature weiterhin 323 SharedString-Referenzen, 0 fehlende Definitionen, 0 `NetAssetRef` und 62 Union-Content-URIs.

## Offene Abnahme

- [ ] Roblox Studio: neu erzeugte Place öffnen und bestätigen, dass `Invalid type conversion from BinaryString to NetAsset` nicht mehr auftritt.
- [ ] Roblox Studio: alle acht Ei-Zeilen, Pets, Collection-Tabs, Quests, Shop, Options, Icons, Kontraste und Toasts visuell prüfen.
- [ ] Desktop/Mobile/Gamepad: verschiedene Viewport-Größen, Compact-Restore, Sitz-Verhalten, Fokus, I/Y sowie Hotkeys 2–5 testen und bestätigen, dass Taste 1 keine Aktion auslöst.
- [ ] Roblox Studio: alle 25 Nature-Platzierungen, Unions, Texturen, Skalierungen, PrimaryParts und Baum-Collider visuell prüfen; Fallback durch Entfernen von `NatureDecor` in einer lokalen Kopie testen.
- [ ] Desktop/Mobile/Gamepad: Deko blockiert keine Prompts, Spawn, Camera oder Ei-Sichtachse; Instance Count, Speicher und FPS mit 1/2/4/8 Spielern messen.
- [ ] Roblox Studio: alle acht Spielerplattformen, Brücken und lokalen 5/5-Formationen sowie 2×-Marketplace, 2×-Turret und 2×-HatchConsole visuell prüfen.
- [ ] Roblox Studio: `PlatformTop`-Position und `ForwardX`/`ForwardZ` an einer lokalen Kopie ändern und die Übernahme durch Formation, Turret, Pets, Spawn und Dismount bestätigen.
- [ ] Desktop/Mobile/Gamepad: Prompt-, Sitz-/Absteig-, Kamera-, Kollisions- und Ei-Sichtlinien an allen acht Plattformen prüfen; Plattformen und Brücken dürfen keine Schüsse blockieren.
- [ ] Leave/Rejoin und Fallback: freie `platformIndex`-Werte nicht doppelt belegen; nach Entfernen einer Plattform in einer lokalen Kopie Attribut-/Marker-Fallback und Formation prüfen.
- [ ] Owner-Entscheidung für echte historische Rebirth-Snapshots inklusive Save-Migration.
- [ ] Separate System-Sprints für Quests, Quest-Währung und Items inklusive Server-Autorität.
- [ ] Separate QA der bestehenden fehlenden Marktplatz-Distanzprüfung in `CannonService.upgrade`; durch diese UI-Shell nicht verändert.
- [ ] Echte DataStore-, 1/2/4/8-Spieler-, Performance- und Store-Tests.

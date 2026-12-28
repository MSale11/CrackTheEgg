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

## Offene Abnahme

- [ ] Roblox Studio: alle acht Ei-Zeilen, Pets, Collection-Tabs, Quests, Shop, Options, Icons, Kontraste und Toasts visuell prüfen.
- [ ] Desktop/Mobile/Gamepad: verschiedene Viewport-Größen, Compact-Restore, Sitz-Verhalten, Fokus, I/Y sowie Hotkeys 2–5 testen und bestätigen, dass Taste 1 keine Aktion auslöst.
- [ ] Owner-Entscheidung für echte historische Rebirth-Snapshots inklusive Save-Migration.
- [ ] Separate System-Sprints für Quests, Quest-Währung und Items inklusive Server-Autorität.
- [ ] Separate QA der bestehenden fehlenden Marktplatz-Distanzprüfung in `CannonService.upgrade`; durch diese UI-Shell nicht verändert.
- [ ] Echte DataStore-, 1/2/4/8-Spieler-, Performance- und Store-Tests.

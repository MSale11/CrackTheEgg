# Sprint 3 — 10-Slot-Team & Co-op-Pool

Ziel: den Vertical Slice zur spielbaren Teamformation ausbauen. GDD-Referenz: Abschnitte 5, 8 und 11, Release-Scope Sprint 3. Der gewichtete Co-op-Durchschnitt, Down-Average-Ausgleich, zehn Slot-Modelle und die grundlegenden Freischaltregeln stammen aus dem Vertical Slice. Dieser Sprint ergänzt die noch fehlende Bestenauswahl.

## Tickets

### CH-017 — Auto-Equip-Best-Ranking

- [x] `PetCombatMath.rankPetsForTarget` sortiert eigene, gültige und eindeutige Pets nach `DPS × Element-Multiplikator der aktiven Ei-Schicht`.
- [x] Tier, Rarity und Variante fließen über `calculateStats` in die DPS ein; temporäre Armor-/Weakspot-Buffs sind für alle Pets gleich und verändern die Rangfolge nicht.
- [x] Bei gleichem Ziel-DPS entscheidet die Pet-UID aufsteigend; doppelte UIDs und unbekannte Pet-Definitionen werden ignoriert.
- [x] `buildBestEquipment` belegt höchstens die freigeschalteten Slots ab 1 und lässt übrige Plätze leer; ohne aktiven Boss wird `Neutral` verwendet.
- [x] Unit-Tests decken Elementwechsel, Shiny-DPS, deterministische Gleichstände, Duplikate, ungültige Pets, leere Inventare und Slot-Limits ab.

### CH-018 — Server-Autorität und Formation

- [x] `AutoEquipBest` ist ein schemavalidierter RemoteFunction ohne Client-Stats oder Ziel-Elemente.
- [x] `HatchPoolService` übergibt das serverseitig aktive Layer-Element an `TeamService.autoEquipBest`.
- [x] Die Datenmutation wertet den aktuellen Bestand erneut aus, ersetzt nur `slots.equipped` und speichert über den vorhandenen DataManager-Prozess.
- [x] Eigene `PetVisual_<petUid>`-Modelle werden an denselben `PetAnchor`-Positionen neu aufgebaut; Slot-Modelle und fremde Stationen bleiben unverändert.
- [x] `InventoryChanged` und `FormationChanged` aktualisieren Inventar, Tooltips und State-Snapshots.

### CH-019 — Inventar-Bedienung

- [x] Der Inventar-Button `AutoEquipBest` startet die serverseitige Optimierung und ist während der Anfrage gegen Doppelklicks gesperrt.
- [x] Statusmeldungen zeigen Fortschritt, Fehler und die Anzahl ausgerüsteter Pets sowie das verwendete Ziel-Element.
- [x] Die Inventar-Layouts lassen Raum für Auto-Equip, Slot-Freischaltung und Footer; Maus, Touch und Gamepad verwenden dieselbe Button-Aktion.

### CH-020 — Studio- und Co-op-Abnahme

- [ ] Mit mehreren unterschiedlich starken Pets und wechselnden Layer-Elementen prüfen, ob die sichtbare Formation der serverseitigen Rangliste entspricht.
- [ ] Nach Auto-Equip kontrollieren, ob alle ausgewählten Pets feuern, abgelegte Pets im Inventar bleiben und die Formation nach Rejoin erhalten ist.
- [ ] 1/2/4/8-Spieler-Test für Co-op-Pool, Formation-Updates, Disconnect während des Hatch und Remote-Spam durchführen.

## Verifikation

- [x] 48 Standalone-Tests bestanden.
- [x] Luau-Syntaxcheck für 30 Source-/Testdateien erfolgreich.
- [x] Rojo-Build mit Rojo 7.8.1 erfolgreich.
- [x] 80 Requires in der gebauten Place aufgelöst, davon 34 skriptrelative Requires.
- [ ] Vollständiger Studio-Playtest und echte DataStore-/Co-op-Integrationstests.

## DoD

Ein Spieler kann mit **AUTO-EQUIP BEST** seine stärksten eigenen Pets entsprechend der aktuellen Ei-Schicht auf alle freigeschalteten Sockel verteilen. Die Auswahl ist deterministisch, serverseitig validiert, persistent und sichtbar in Inventar und 3D-Formation. Mehrspieler- und Rejoin-Verhalten bleibt bis zum Studio-Integrationstest als Restrisiko offen.

## Nächster GDD-Schritt

Sprint 4 — Progression & Synergien: Fusion (Normal → Shiny → Void), Traits, Rebirths und Index. Diese Systeme sind nicht Teil dieses Sprint-3-Abschnitts.

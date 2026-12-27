# Sprint 1 — Vertical Slice

Ziel: ein in Roblox Studio startbarer, server-autoritärer Loop vom 0-Pet-Start bis zum ersten Solo-Hatch. GDD-Referenz: Abschnitte 4–8 und 10; Release-Scope: Sprint 2 des GDD.

## Tickets

### CH-001 — GDD und Verträge

- [x] Master-GDD vollständig nach `docs/GDD.md` übernehmen.
- [x] Rarities, Fusionen, Formeln, Slots und Co-op-Durchschnitt extrahieren.
- [x] Asset-Anker, Remote-Payloads und DataStore-Schema v1 dokumentieren.
- [x] Nicht festgelegte Balancewerte als Slice-Defaults kennzeichnen.

**DoD:** Ein neues Teammitglied kann Scope, Namen, Payloads und Formeln ohne Rückfragen aus `docs/` und `contracts/` ableiten.

### CH-002 — Rojo und Platzhalter-Welt

- [x] `default.project.json` mappt Shared, Server-Core, Client und Tests.
- [x] Fehlende Assets werden durch `CannonPad`, Kanonen-Anker, Slots und `EggBoss` ersetzt.
- [x] `ShellLayer_1` bis `ShellLayer_3`, `Boss_WeakspotAnchor` und `Boss_CorePetAnchor` existieren im Common-Egg-Zyklus.

**DoD:** Rojo-Build und Studio-Join ohne fehlende Pflicht-Assets; finale Asset-Integration bleibt offen.

### CH-003 — Server-autoritäre Kanone

- [x] Client sendet nur Aim-Position und optionale Debug-ID.
- [x] Server prüft Schema, Cooldown, Distanz, Aim-Toleranz und Sichtlinie.
- [x] Caliber, FireRate, ShellBreaker, Weakspot und Armor Crack werden serverseitig berechnet.
- [x] Caliber-/FireRate-/ShellBreaker-Upgrades validieren Level und Coins.

**DoD:** Manipulierte Damage-/Reward-Payloads haben keine Wirkung; Remote-Spam verletzt den Cooldown nicht.

### CH-004 — Ei-Boss und Solo-Hatch

- [x] Common Egg besitzt drei Schichten und skalierte HP.
- [x] Layer-Break vergibt Coins und aktiviert Armor Crack.
- [x] Letzter Layer-Break löst persönlichen Rarity-Roll, Pity und Pet-Reveal aus.
- [x] Erster Hatch schaltet `Slot_01` frei und equippt das Pet.
- [x] Nach der Celebration startet ein neuer Zyklus; leerer Pool nutzt gratis Tier 1.

**DoD:** Ein Solo-Spieler kann ohne Pets und ohne externe Assets vom Spawn bis zum ersten Hatch spielen.

### CH-005 — Co-op-Mathematik und Datenbasis

- [x] Basis-Durchschnitt, Damage-Shares, normierte Anti-Leech-Gewichte und `T_eff` sind reine Funktionen.
- [x] Solo gilt exakt; Zero-Damage und leerer Pool sind definiert.
- [x] Down-Average-Ausgleich ist als Shards/Pity berechnet.
- [x] DataManager besitzt Schema-Migration, Retry, Session-Lock, Autosave und `BindToClose`.
- [x] Offene Rewards besitzen ein `pendingRewards`-Schema für Rejoin.

**DoD:** Unit-Tests decken Solo, Gewichtung, Normierung, HP-Skalierung/Cap, Layer-Schaden und Element-Dreieck ab. Mehrspieler- und Rejoin-Verhalten benötigen weiterhin einen Studio-Integrationstest.

### CH-006 — Receipt-Grundlage

- [x] `ProcessReceipt` prüft Spieler und Produktkonfiguration.
- [x] `processedReceipts` verhindert doppelte Ausführung.
- [ ] Echte Product-IDs und Marketplace-Sandbox-Tests.

**DoD für Slice:** Unknown Products werden nicht granted; die Idempotenzlogik ist vorhanden. Release-DoD bleibt durch den offenen Marketplace-Test blockiert.

### CH-007 — Native Assets und Turret-Sitz

- [x] `AssetFactory` erzeugt native Part-Umsetzungen des Blender-P0-Packs.
- [x] Kanone, Plattform, Stationen, Ei-Layer und Pets verwenden die neuen Modelle.
- [x] Gespeicherte Pets werden beim Rejoin wieder als Modelle dargestellt.
- [x] `TurretSeat` besitzt einen Proximity Prompt und einen abgesicherten Toggle-Remote.
- [x] Feuern setzt einen gültigen Sitz voraus; die Kanone richtet sich vor dem Schuss aus.
- [x] Debug-Client zeigt Sitzzustand und bietet Sitz-, Feuer- und Refresh-Buttons sowie **F** zum Feuern.
- [x] Starterplattform direkt mit 200 Studs Durchmesser, 2 Studs Dicke und Kollisionsoberfläche bei Y = 0 erzeugt; Spawn bei Y = 4.
- [ ] Studio-Playtest für Plattformkollision, Sitzen, Aufstehen, Sitz-Cooldown und Schießen.

**DoD:** Ein Spieler kann ohne manuelle FBX-Imports starten, sich an seinen Turret setzen und damit den Loop bis zum Hatch spielen.

## Verifikation und Restrisiken

- [x] `rojo build default.project.json` mit Rojo 7.8.1 erfolgreich ausführen.
- [x] 21 Standalone-Tests und Luau-Syntaxcheck für alle Source-/Testdateien ausführen.
- [x] 19 skriptrelative Requires in der gebauten Place auflösen und Sitz-Remote sowie AssetFactory prüfen.
- [ ] Solo-Playtest in Roblox Studio: erster Hatch innerhalb des FTUE-Zielkorridors.
- [ ] Integrationstest mit 1/2/4/8 Spielern, Disconnect während Hatch und Remote-Spam.
- [ ] Echtes DataStore-/Receipt-Testing außerhalb des In-Memory-Studio-Modus.

Finale Assets, Pet-Auto-Fire, Fusion, Traits, Rebirths und vollständige UI sind nicht Teil dieses Slices.

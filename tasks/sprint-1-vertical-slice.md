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

- [x] `default.project.json` mappt Shared, Server-Core, Client, Tests sowie die statischen `StarterPlatform`- und `BossPlatform`-Modelle.
- [x] Fehlende Assets werden durch `CannonPad`, Kanonen-Anker, Slots und `EggBoss` ersetzt.
- [x] `ShellLayer_1` bis `ShellLayer_3`, `Boss_WeakspotAnchor` und `Boss_CorePetAnchor` existieren im Common-Egg-Zyklus.

**DoD:** Rojo-Build und Studio-Join ohne fehlende Pflicht-Assets; finale Asset-Integration bleibt offen.

### CH-003 — Server-autoritäre Kanone

- [x] Client sendet nur Aim-Position und optionale Debug-ID.
- [x] Server prüft Schema, endliche Aim-Vektoren, Cooldown, Distanz, Schicht-Ellipsoid mit Aim-Toleranz und Sichtlinie.
- [x] Caliber, FireRate, ShellBreaker, Weakspot und Armor Crack werden serverseitig berechnet.
- [x] Caliber-/FireRate-/ShellBreaker-Upgrades validieren Level und Coins.

**DoD:** Manipulierte Damage-/Reward-Payloads haben keine Wirkung; Remote-Spam verletzt den Cooldown nicht.

### CH-004 — Ei-Boss und Solo-Hatch

- [x] Common Egg besitzt drei Schichten und skalierte HP; Slice-Overlay: 10× Basis sowie +25 % pro Pet bei Zyklusstart.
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
- [x] Debug-Client zeigt Sitzzustand sowie Sitz-, Ei-, Upgrade- und Refresh-Buttons; das Feuern läuft über den separaten Fadenkreuz-Client.
- [x] Statische Starterplattform mit 360 Studs Durchmesser, 2 Studs Dicke und Kollisionsoberfläche bei Y = 0; neutraler Spawn bei Y = 0,5.
- [x] Separate statische Bossplattform mit 180 Studs Durchmesser bei Z = −330; Boss-Layer mit 10× bisherigem Maßstab und aufliegender Unterkante.
- [x] Acht Stationen in einem 2×4-Raster; zehn Slots pro Station mit 5,5× Skalierung, zwei Reihen und vergrößerten Abständen.
- [x] Automatischer Client-Tooltip für besetzte Pets und eigene Slots in der Bildmitte; eigene leere/gesperrte Slots zeigen Slotnummer, Status und Freischaltbedingung, fremde leere Slots und verdeckte Ziele bleiben ohne Anzeige.
- [ ] Studio-Playtest für Plattformkollision, Boss-Darstellung, Slot-Abstände, Tooltips, Sitzen, Aufstehen, Sitz-Cooldown und Schießen.

**DoD:** Ein Spieler kann ohne manuelle FBX-Imports starten, sich an seinen Turret setzen und damit den Loop bis zum Hatch spielen.

### CH-008 — Inventar, Cross-Platform-Zielung und Pet-Kampf

- [x] Fadenkreuz und anfängliche Kameraausrichtung erscheinen nur im Turret-Sitz.
- [x] Linksklick, R2, F und mobiler FEUER-Button verwenden denselben serverseitig geprüften Schussweg; Halten wird unterstützt.
- [x] Der Server akzeptiert sichtbare Treffer auf der aktiven Schicht-Ellipsoid statt nur auf Zentrum oder Weakspot.
- [x] Persistentes Inventar für nicht ausgerüstete Pets mit serverseitigem Equip, Unequip und Slot-Umzug.
- [x] Inventar-UI zeigt tatsächliche DPS-/Projektilwerte und unterstützt Maus, Touch und Gamepad-Selektion.
- [x] Slots 2/3 über Coins, 4–6 über Hatch-Meilensteine und 7–10 über Rebirth-Anforderungen freischaltbar.
- [x] Ausgerüstete Pets feuern elementfarbene Projektile mit statsabhängigem Schaden und eigenem Intervall.
- [x] Aufprall validiert Zyklus, Schicht, Besitzer, Slot und aktuelle Stats erneut; State-Broadcasts werden gebündelt.
- [x] Boss-HP skalieren beim Zyklusstart mit 10× Basis und +25 % pro gültigem Pet, gedeckelt bei 80 Pets.
- [ ] Studio-Playtest für Kamera/Fadenkreuz, Maus/R2/Touch, Inventar, Slot-Käufe, Projektilflug, Aufprall und Balance.

**DoD:** Ein Spieler kann Pets zwischen Inventar und Podesten wechseln, mit den verfügbaren Eingaben auf sichtbare Ei-Bereiche feuern und den langsameren Pet-plus-Turret-Loop spielen.

### CH-009 — Regression: Feuern und Absteigen

- [x] Direkter Ei-Raycast mit unit-getesteter Strahlprojektion als Fallback; weiterhin serverseitige Ellipsoid-, Distanz- und Sichtlinienprüfung.
- [x] Schuss-Ablehnungen als sichtbare Notices für ungültiges Ziel, fehlenden Boss, Reichweite, Blockierung und Laufzeitfehler.
- [x] Absteigen zerstört gezielt `SeatWeld` und wartet auf `SeatPart = nil` sowie `Occupant = nil`, statt sofort Erfolg zu melden.
- [x] Root-Physik, sichere Position, Geschwindigkeit und Humanoid-State werden erst nach bestätigtem Absteigen wiederhergestellt.
- [x] `Humanoid.Seated` aktualisiert den replizierten Sitzstatus auch bei Übergängen und Respawn.
- [x] FEUER-Button nicht selektierbar; Inventar-Auto-Navigation und GUI-Fokus werden beim Schließen freigegeben, Gamepad-Y öffnet das Inventar.
- [ ] Studio-Regressionstest: Schuss trifft und HP sinkt, Fehlermeldungen erscheinen, Absteigen stellt WASD/Gamepad-Steuerung zuverlässig wieder her.

### CH-010 — Regression: Mauszeiger und Slot-Tooltips

- [x] Vor jedem Aufsetzen werden `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` und `MouseIconEnabled` gespeichert; das Absteigen stellt genau diesen Snapshot wieder her.
- [x] Property-Listener auf `CameraMode` und `MouseBehavior` verwenden denselben Snapshot ohne Timer; nur unerwartetes `LockCenter` bei einem Snapshot ohne `LockCenter` wird korrigiert, `LockCurrentPosition` bleibt dynamisch.
- [x] Slot-Modelle replizieren `SlotModel`, `Unlocked` und `UnlockText`; Hatch, Equip, Unequip und Unlock aktualisieren die Attribute serverseitig.
- [x] Eigene leere, besetzte und gesperrte Slots zeigen Slotnummer, Status und die implementierte Freischaltbedingung; besetzte Slots behalten alle Pet-Informationen und der tatsächliche DPS.
- [x] Die Freischalttexte für alle zehn Slots und ungültige Indizes sind unit-getestet; Hatch-Meilensteine werden korrekt als Gesamtzähler bezeichnet.
- [ ] Studio-Regressionstest: Nach dem Absteigen ist der Mauszeiger beweglich und UI bedienbar, WASD und Rechtsklick-Kamera funktionieren; leere, besetzte und gesperrte Slot-Tooltips zeigen die richtigen Werte.

### CH-011 — First-Person-Turret und E-Absteig

- [x] Beim Aufsetzen wechseln `LockFirstPerson`, `CameraType.Custom` und Humanoid/Root als `CameraSubject` in die First-Person-Perspektive; das Fadenkreuz bleibt nur im Sitz sichtbar.
- [x] Sitzend verwenden `MouseBehavior.LockCenter` und `MouseIconEnabled = false` die zentrierte Maus ohne sichtbaren Cursor; beim Absteigen folgen Classic, Default und sichtbarer Cursor.
- [x] **E** löst den Absteig über den vorhandenen server-seitig geprüften `ToggleTurretSeat`-Remote aus; eine In-Flight-Sperre reicht bis nach der Statusaktualisierung.
- [x] Der E-`ProximityPrompt` setzt weiterhin auf und ist während der Sitzbelegung deaktiviert, damit Prompt und Client-Eingabe nicht doppelt togglen.
- [ ] Studio-Playtest: E sitzt und steigt wieder ab, First-Person und Fadenkreuz erscheinen, Maus zielt, Linksklick feuert und nach dem Absteigen funktionieren Cursor, UI, WASD und Rechtsklick-Kamera.

### CH-012 — Marktplatz und Maus-Regression

- [x] Der bisherige 0,5-Sekunden-Timer ist entfernt; `CameraMode`- und `MouseBehavior`-Property-Listener verwenden den gespeicherten Vorher-Zustand, ohne `LockCurrentPosition` zu überschreiben.
- [x] Nativer beschilderter `Marketplace`-Stand bei Z = 70 mit Counter, Dach, Anker und E-`MarketplacePrompt` über 8 Studs.
- [x] `MarketplaceOpened` geht nur an den auslösenden Spieler; `MarketplaceClient` lädt frische State-Daten und zeigt Coins, Level, Maximallevel, Kosten und aktuelle/nächste Wirkung für alle vier Kanonen-Upgrades einschließlich Auto-Turret.
- [x] Kauf-Buttons sind entprellt, verwenden `UpgradeCannon` und aktualisieren die Übersicht nach dem Kauf; Coins und Maximallevel bleiben serverseitig verbindlich.
- [x] `CannonConfig`-Tests decken Startwerte, Kostenkurve, Cooldown-Minimum, ShellBreaker-Layer, Maximallevel und Auto-Turret-Stats ab.
- [ ] Studio-Playtest: Cursor bleibt länger als 0,5 Sekunden nach dem Absteigen frei, Rechtsklick-Kamera funktioniert, E öffnet den Marktplatz und erfolgreiche/abgelehnte Käufe aktualisieren Coins, Level und Wirkungswerte korrekt.

### CH-013 — Vorheriger Kamera-State und Auto-Turret

- [x] `outsideSeatState` speichert vor jedem Sitzen Kamera-Modus/-Typ/-Subject sowie Maus-Verhalten/-Icon und wird beim Absteigen exakt wiederhergestellt; ungültige Subjects fallen auf aktuelles Humanoid/Root zurück.
- [x] `cannon.autoFire = 0/1` ist persistent und im State-Snapshot enthalten; `AutoFire` ist ein einmaliges Upgrade für 0 Coins mit Maximallevel 1.
- [x] `CannonConfig.shouldAutoFire(autoFire, seated)` erlaubt Automatikschüsse nur bei gekauftem Upgrade und nicht sitzendem Spieler; Heartbeat und `fire` prüfen beide über `TeamService.isPlayerSeated(player)`, sodass die Automatik im Sitz pausiert und nach dem Absteigen wieder einsetzt.
- [x] Automatikschüsse verwenden weiterhin 80 % Grundschaden und Feuerrate, 1,25× Cooldown, einen eigenen `lastAutoShots`-Verlauf und keinen Weakspot-Bonus; manuelle Schüsse im Sitz behalten volle Stats und Weakspot-Treffer ohne gleichzeitige Automatikschüsse.
- [x] Die vierte Marktplatz-Kachel zeigt `Automatik: Aus → An`, 0 Coins, `AKTIVIEREN` und den Hinweis **pausiert im Sitz**; Unit-Tests prüfen Freischaltung, 80-%-Stats sowie Sitzpause und Fortsetzung nach dem Absteigen.
- [x] Das HUD zeigt bei gekauftem Upgrade und Sitzbelegung **AUTO-TURRET · PAUSIERT**, außerhalb des Sitzes **AKTIV**.
- [ ] Studio-Playtest: Der individuelle Kamera-/Maus-Zustand vor dem Sitzen kehrt nach dem Absteigen zurück, Auto-Turret kostet 0 Coins, feuert außerhalb des Sitzes mit 80 %, pausiert während des Sitzes und manuelle Schüsse bleiben mit vollen Stats und Weakspot-Treffern möglich.

### CH-014 — UIverse-inspiriertes Main-HUD

- [x] `GameHudClient` ergänzt Branding, animierte Coin-Anzeige, Boss-HP mit Tier/Schicht/Gesamt-HP, Navigation und Auto-/Manuell-Vorteilskarten.
- [x] Inventar und Marktplatz verwenden dasselbe dunkle Neon-Design; die Navigation nutzt `InventoryClient.toggle` und `MarketplaceClient.setOpen` mit Stand-Näheprüfung, der E-Prompt bleibt erhalten.
- [x] `Notice`, `LayerBroken`, `HatchResult` und `MarketplaceClient.PurchaseCompleted` erzeugen Toasts beziehungsweise aktualisieren Coins und Boss-Daten.
- [x] Einstellungen für HUD-Animationen, Pet-Tooltips und kompaktes HUD sind sessionlokal; Kamera-Hinweis und UIverse-Credit sind im Panel sichtbar.
- [x] Eigene Luau-Umsetzung ohne Originaldateien oder die sieben Fremd-Skripte; Quelle, Public-Domain-Hinweis und Credit sind in `docs/THIRD_PARTY_NOTICES.md` dokumentiert. Lucky Wheel, Daily Rewards und Gifting sind nicht enthalten.
- [ ] Studio-Playtest: HUD überlagert Fadenkreuz/Menüs nicht, Boss-HP und Coins aktualisieren sich, Navigation und Einstellungen funktionieren und Toasts verschwinden sauber.

### CH-015 — Marktplatz-Tabs und Pet-Sockel 2/3

- [x] Der Marktplatz besitzt die Tabs **TURRET-UPGRADES** und **PET-SOCKEL**; die vier vorhandenen Turret-Upgrades bleiben im ersten Tab erhalten.
- [x] Der Pet-Tab zeigt Sockel 2 für 250 Coins und Sockel 3 für 750 Coins mit Status, fehlenden Coins, Reihenfolge-Hinweis und den Buttons **FREISCHALTEN**, **ZU TEUER**, **GESPERRT** bzw. **AKTIV**.
- [x] Sockel-Käufe verwenden den vorhandenen `UnlockSlot`-Remote; `unlockedSlots` und `rebirths` sind im State-Snapshot enthalten und `InventoryChanged` aktualisiert die offene Anzeige.
- [x] `PetCombatMath.evaluateSlotUnlock` teilt die Prüfungslogik zwischen Client und Server; die Servermutation validiert erneut, bevor Coins abgezogen und der Sockel freigeschaltet werden. Zwei neue Unit-Tests decken Coins, Reihenfolge, Hatch- und Rebirth-Anforderungen ab.
- [x] Erfolgreiche Sockel-Käufe erzeugen einen eigenen HUD-Toast und aktualisieren Inventar, Slot-Attribute und Coins.
- [ ] Studio-Playtest: Nach dem ersten Hatch Sockel 2 und danach Sockel 3 mit ausreichenden Coins kaufen, mehrere Pets aus dem Inventar einsetzen und deren gleichzeitiges automatisches Feuern prüfen.

### CH-016 — Regression: Marktplatz-Cursor

- [x] Der Marktplatz sichert vor dem Öffnen `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` und `MouseIconEnabled` in einem eigenen Snapshot.
- [x] `TurretClient.setInterfaceProtectionSuspended(true)` verhindert, dass die Outside-Seat-Property-Korrektur den Classic-/Default-Zustand des offenen Menüs wieder überschreibt; anhaltende Feuer-Eingaben werden dabei gelöscht.
- [x] Das geöffnete Menü erzwingt `Classic`, `Custom`, aktuelles Humanoid/Root als `CameraSubject`, `MouseBehavior.Default` und `MouseIconEnabled = true`, damit sich der Charakter nicht mehr durch die zentrierte Maus dreht.
- [x] Beim Schließen werden Kamera und Maus aus dem Snapshot wiederhergestellt und erst danach die Turret-Korrektur reaktiviert; doppelte Öffnungs-Events überschreiben den ursprünglichen Snapshot nicht.
- [ ] Studio-Regressionstest: Marktplatz nach Turret-Nutzung und mit gespeicherter First-Person-Einstellung öffnen, Cursor frei bewegen, Tabs kaufen und beim Schließen den vorherigen Kamera-/Maus-Zustand prüfen.

## Verifikation und Restrisiken

- [x] `rojo build default.project.json` mit Rojo 7.8.1 erfolgreich ausführen.
- [x] 45 Standalone-Tests und Luau-Syntaxcheck für 30 Source-/Testdateien ausführen.
- [x] 79 Requires in der gebauten Place auflösen, davon 34 skriptrelative Requires; neue Client-/Server-Module und Remotes prüfen.
- [x] Rojo-JSON-Modelle reproduzierbar erzeugen und Platz-Hierarchie, Plattformkollision, Layout-Reichweite, Tooltip-, Inventar-, Marktplatz-, Main-HUD-, Auto-Turret-, Kamera-Snapshot-, Zielungs- und Projektil-Verdrahtung strukturell prüfen.
- [ ] Solo-Playtest in Roblox Studio: erster Hatch innerhalb des FTUE-Zielkorridors.
- [ ] Integrationstest mit 1/2/4/8 Spielern, Disconnect während Hatch und Remote-Spam.
- [ ] Echtes DataStore-/Receipt-Testing außerhalb des In-Memory-Studio-Modus.

Finale Assets, Fusion, Traits, ein Rebirth-System, Auto-Equip-Best, alternative Freischaltwege und vollständige UI sind nicht Teil dieses Slices. Grundlegendes Pet-Auto-Fire, Inventar und Cross-Platform-Eingaben sind bereits enthalten.

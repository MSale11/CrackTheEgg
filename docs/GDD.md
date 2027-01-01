Single Source of Truth · 4-Agenten-Workflow (Mistral Vibe)

# COLOSSUS HATCH – Master Game Design Document

Vollständige Release-v1.0-Spezifikation für Roblox (Geschütz-Start, Mehrschicht-Ei-Boss, Co-op-Brütslot & 10-Slot-Team)

|  |  |  |  |
| --- | --- | --- | --- |
| Plattform | Roblox (PC, Mobile, Tablet, Console) | Version | v1.0 Master-GDD |
| Entwicklung | 4 Agents (PM, GD, AP, ENG/QA) + Luau | Zielgruppe | 7–16 Jahre (Co-op, RNG, Auto-Battler-Lite) |

**Verbindliche Arbeitsgrundlage:** Dieses Dokument definiert Scope, Formeln, Benennungen und Abnahmekriterien für alle vier Agenten. Änderungen erfolgen ausschließlich über dokumentierte Sprint-Updates.

## 0. Multi-Agent-Betriebshandbuch (Mistral Vibe – 4 Agents)

| Agent | Kernverantwortung | Pflicht-Deliverables |
| --- | --- | --- |
| **Project Manager (PM)** | Scope-Kontrolle, Milestones, Sprint-Steuerung, Release-Gates, Change-Log | Sprint-Boards, Definition of Done (DoD), Risikoregister, Versionierung |
| **Game Designer (GD)** | Core Loop, Balancing, Formeln, Rarity/Pity, 10-Slot-Progression, Fairness | `GameConfig.lua`, `EggTiers.lua`, `TraitConfig.lua`, `CannonConfig.lua` |
| **Assets Producer (AP)** | 3D-Blocking, Schalen-Schichten, Pet-/Geschütz-Design, VFX/SFX, UI-Wireframes | Asset-Manifest, Naming-Conventions, Material-/Shader-Specs, Audio-Liste |
| **Systems & QA (ENG/QA)** | Server-autoritäre Luau-Systeme, DataStore, Receipts, Anti-Cheat, Edge-Case-Tests | `DataManager.lua`, `HatchPoolService.lua`, `CannonService.lua`, QA-Protokolle |

**Handoff-Regel:** GD liefert Konfig-Tabellen ohne Magic Numbers an ENG; AP liefert verbindliche Pivot-/Attachment-Namen an ENG; ENG liefert reproduzierbare Solo- und Co-op-Testläufe an PM/QA.

## 1. High Concept & Vision

1. **Elevator Pitch:** Ein kooperatives RNG-Auto-Battler- und Geschützspiel, bei dem Spieler ohne Pets auf einer schwebenden Plattform starten und ein gigantisches, mehrschichtiges Ei-Monument in der Ferne gemeinsam knacken.
2. **Erste-Sekunde-Sichtachse (Visual Hook):** Beim Spawn blickt die Kamera sofort auf das eigene Geschütz, die 10 Pet-Sockel und den gigantischen Ei-Boss – null Text-Erklärung nötig.
3. **Geschütz-als-Anker-Fantasie:** Statt eines passiven Clickers steuert der Spieler eine mächtige Kanone, die sowohl Solo-Start als auch späteres Weakspot-Teamplay trägt.
4. **Ei-als-Boss-Twist:** Jeder Boss ist kein abstraktes Monster, sondern die physische Hülle der nächsten Belohnung – man „erkämpft“ sich das Schlüpfen.
5. **Co-op-Brütpool-Identität:** Spieler legen Eier in einen gemeinsamen Brütslot; der gewichtete Durchschnitt macht jedes Lobby-Gefühl dynamisch und sozial.
6. **Vom 0-Pet-Solo zum 10-Slot-Squad:** Die sichtbare Transformation von einer einsamen Kanone zu einem feuernden 10-Pet-Arsenal ist der zentrale Machtzuwachs.
7. **Fairness-Versprechen:** Alle 10 Slots, alle Eggs und die Fusionen sind ohne Robux erspielbar; Geld kauft Komfort, Geschwindigkeit, Schutz vor Down-Averaging und Optik.
8. **Tonalität & Stil:** Buntes, kontrastreiches Stylized-Low-Poly mit starken Neon-/Glow-Akzenten für Risse, Weakspots und Rarity-Explosionen. Die owner-freigegebene UI-Shell überträgt diesen Anspruch mit kräftigen Cartoon-Verläufen, dunklen Konturen, großen Icons aus dem owner-bereitgestellten Berry Basic UI Pack und klar lesbaren Tabs auf das HUD.
9. **Modularität für Live-Ops:** Neue Egg-Tiers, Schalen-Typen, Traits und zeitlich begrenzte Event-Eier lassen sich rein über Konfig-Tabellen (`EggTiers.lua`) nachschieben.
10. **Unique Selling Proposition (USP):** Die Kombination aus aktivem Geschütz-Weakspot-Aiming, mehrschichtiger Boss-Zerstörung und gemeinsamem Egg-Durchschnitt hebt das Spiel klar ab.

## 2. Zielgruppen, Plattformen & KPIs (v1.0)

1. **Kern-Zielgruppe:** Roblox-Spieler zwischen 7 und 16 Jahren mit Vorliebe für Pet-Sammlungen, RNG-Spannung, sichtbares Wachstum und kurze Co-op-Runden.
2. **Sekundär-Zielgruppe:** YouTube-/TikTok-Creator (kurze, clipbare Momente durch Godly-Hatches, Riesen-Ei-Explosionen und Server-Broadcasts).
3. **Desktop-Steuerung:** Maus-Aim auf Weakspots, Linksklick/Halten zum Feuern, optionaler Auto-Fire-/Auto-Aim-Toggle (`F`-Taste), Hotkeys `1–5` für UI-Menüs.
4. **Mobile/Tablet-Steuerung:** Großer Touch-Feuer-Button rechts, automatische Zielhilfe auf den nächsten aktiven Weakspot, einklappbare Seiten-Buttons für hohe Sichtfläche.
5. **Console/Gamepad-Steuerung:** `R2/RT` zum Feuern, rechter Stick zum Zielen, D-Pad für Stationen/Schnell-UI, klarer Fokus-Rahmen auf jedem Button.
6. **Ziel-Session-Länge:** 20–40 Minuten durch den ständigen Wechsel aus aktivem Knacken, Hatch-Spannung und nächsten Slot-/Geschütz-Zielen.
7. **FTUE-Zielwert (2-Min.-Retention):** Mindestens 60 % aller neuen Spieler sollen das erste Ei innerhalb von 120 Sekunden knacken und ihren ersten Pet-Slot füllen.
8. **Langzeit-Retention-Ziele:** D1 ≥ 25 %, D7 ≥ 12 %, D30 ≥ 4 %.
9. **Monetarisierungs-Zielwerte:** Conversion Rate ≥ 3 % (Erstkäufer), Fokus auf günstige Einstiegsangebote (39 Robux) und wiederkehrende Server-Boosts.
10. **Performance-Budget:** Mindestens 60 FPS auf Mittelklasse-Desktops und stabile 30–45 FPS auf Mobilgeräten (strenge Limits für Partikel und Projektile).

## 3. Welt, Level-Design & Kamera-Regie

1. **Hauptplattform (Hub):** Schwebende, klar strukturierte Insel mit heller Bodenplatte, Sicherheitsgeländern und klaren Führungslinien zum Geschütz und zu den Seitenstationen.
2. **Spieler-Station (`CannonPad`):** Individueller Turret pro Spieler (maximal 8 Plätze pro Server) auf der gemeinsamen Hauptplattform, mit eigenem lokalen Frame zum Riesenei.
3. **10-Slot-Team-Formation (`PetFormation`):** Zehn mit `VisualScale = 2.75` skalierte Sockel (`Slot_01` bis `Slot_10`) um den jeweiligen Turret auf einer Ellipse mit 30 × 10 Studs Radius. Der 18° Startoffset ergibt fünf Podeste links und fünf rechts; die volle Ringbreite beträgt 64,51 Studs. Gesperrte Slots zeigen Schloss und Freischalt-Zahl.
4. **Brütslot-Konsole (`HatchConsole`):** Interaktives Podest mit Faktor 3 auf der lokalen Turret→Ei-Achse, 16 Studs vor dem Turret und vor dem Podestring, mit schwebender Vorschau des aktuell eingelegten Eis und Live-Anzeige von T̄ und Teff.
5. **Ei-Boss-Arena (Ferne):** Gigantischer, leicht rotierender Ei-Monolith auf einer abgesetzten Energie-Insel; Distanz so gewählt, dass Geschosse ca. 0.4–0.7s fliegen.
6. **Fusion-Station (`FusionStation`):** Rechts auf der Hub-Plattform gelegen; zeigt visuell 3 Eingangs-Podeste und 1 schwebendes Ergebnis-Podest (Base → Gold → Diamond → Rainbow; Snail maximal Diamond).
7. **Index- & Collection-Wand (`IndexWall`):** Zeigt alle entdeckten Pets als Silhouetten oder 3D-Icons mit Prozent-Fortschritt und Meilenstein-Belohnungen.
8. **Damage- & Hatch-Leaderboard:** Große, von überall lesbare Tafeln für Top Boss Damage (Session), Total Hatches und Highest Egg Tier.
9. **Beleuchtung & Atmosphäre:** Dynamischer Lichtwechsel je nach aktiver Ei-Schicht (Kalk = warmes Gold, Kristall = kühles Cyan, Core-Shell = Violett/Rot).
10. **Kamera-Regie:** 1.5s-Intro-Schwenk beim Join vom Geschütz zum Riesenei; Mikro-Shake bei Layer-Break; Zoom-Fokus beim Hatch-Klimax.
11. **Audio-Raumplanung:** Klarer Kontrast zwischen Schalen-Aufprall, Kristall-Ping, Weakspot-Crit-Chime und Hatch-Fanfare.
12. **Zentrale Stationen & Nature-Deko:** Marketplace, Fusion, Rebirth, IndexWall und Leaderboard liegen auf einem 3/4-Kreis mit 60 Studs Radius um Z = 25; der Viertelkreis zum Ei bleibt frei. Der Viertelkreis wird nicht durch Deko verstellt. 25 statische Platzierungen aus 19 Modellen des owner-bereitgestellten Stud Nature Starter Packs rahmen den Marktplatz, ohne Spawn, Spielerformationen, Prompts oder Kampf-Raycasts zu blockieren.

## 4. Core Gameplay Loop (0-Pet-Start bis 10-Slot-Squad)

1. **Sekunde 0–10 (Instant Action):** Spieler spawnt direkt am Geschütz, sieht die große HP-Bar des ersten Eis und kann sofort schießen.
2. **Sekunde 10–45 (Erste Schicht):** Das Basis-Geschütz knackt `ShellLayer_1`; Coin- und Funkenregen bestätigen den Fortschritt.
3. **Sekunde 45–120 (Erster Hatch):** Nach Bruch der letzten Schicht schlüpft das erste Starter-Pet und fliegt direkt in `Slot_01`.
4. **Brütslot bestücken:** Nach dem ersten Hatch wählt der Spieler ein Ei aus dem Inventar oder nutzt den Standard-Einsatz.
5. **Erstes Team (Slots 1–3):** Durch die nächsten 2–3 schnellen Hatches entsteht ein echtes 3er-Pet-Team mit automatischem Feuer.
6. **Geschütz- & Pet-Synergie:** Treffer auf leuchtende Weakspots markieren das Ziel kurzzeitig und geben Pets +15 % Crit-Chance.
7. **Layer-Break-Belohnungsschleife:** Jede gebrochene Schicht zahlt sofort Coins/Shards aus.
8. **Hatch-Klimax & Reveal:** Bei 0 HP zerspringt die letzte Schale, ein Lichtstrahl steigt auf, jeder Beteiligte erhält seinen persönlichen Pet-Reveal.
9. **Reinvestition:** Coins fließen in Geschütz-Upgrades und höhere Eier; Doppelte werden zu Shiny/Void fusioniert.
10. **Mid-/Endgame-Spiral:** Höhere Egg-Tiers verlangen bessere Traits/Elemente und mehr Slots; Rebirths liefern permanente Multiplikatoren.

## 5. Co-op-Brütslot & Durchschnittsberechnung

1. **Persönlicher Brütslot:** Jeder aktive Spieler besitzt genau einen Brütslot (`SubmittedEggId`), wechselbar für den nächsten Zyklus.
2. **Auto-Refill-Funktion:** Legt nach jedem Hatch automatisch das nächste Ei desselben Tiers aus dem Inventar nach.
3. **Tier-Index-Skala:** Jedes Ei *e* besitzt einen Integer-Wert *T(e)* ∈ {1, 2, 3, 4, 5, 6, 7, 8}. Die Owner-freigegebene Zuordnung zum tatsächlichen Studio-Export lautet **Commun (1), Rare (2), Glace (3), Epique (4), Lave (5), Legendaire (6), Mythique (7) und Galaxie (8)**. Die internen Save-IDs bleiben aus Migrationsgründen stabil.
4. **Solo-Regel:** Bei einem Spieler gilt exakt Teff = T(e1).
5. **Basis-Durchschnitt (UI-Transparenz):** Das HUD zeigt T̄ = (1 / |P|) · ∑ T(ei) als Orientierung.
6. **Anti-Leech-Gewichtung:** wi = 0.7 · DamageSharei + 0.3 · (1 / |P|) (normiert auf ∑ wi = 1).
7. **Effektiver Tier-Wert:** Teff = round(∑ wi · T(ei)) bestimmt serverseitig die aktive Loot-Tabelle.
8. **Down-Average-Ausgleich:** Bei T(ei) − Teff ≥ 1 erhält Spieler *i* Shards/Gems sowie +Pity-Punkte.
9. **Mindestbeitrag:** Mindestens 1 gültiger Geschütz-/Pet-Treffer oder aktiver Brütslot-Einsatz für Hatch-Loot.
10. **Disconnect- & Rejoin-Schutz:** Offene Einsätze/Rewards werden gepuffert und beim Rejoin gutgeschrieben.
11. **Empty-Pool-Fallback:** Sind alle Slots leer, startet automatisch ein gratis Tier-1-Ei (Commun, interne ID `BasicEgg`).

## 6. Geschütz-System (Aktiver Spieler-Beitrag)

1. **Basis-Zustand:** Standard-Kanone ab Sekunde 1 (Caliber Lv.1, FireRate Lv.1, unbegrenzte Munition).
2. **Schadens-Skalierung (`Caliber`):** Exponentieller Grundschaden pro Schuss mit weicher Kostenkurve bis Level 15.
3. **Feuerraten-Skalierung (`FireRate`):** Verkürzt den serverseitig validierten Cooldown (z. B. 0.8s → 0.25s).
4. **Schalenbrecher (`ShellBreaker`):** Bonusschaden gegen äußere Schichten (`ShellLayer_1` & `ShellLayer_2`).
5. **Weakspot-Mechanik:** Leuchtende Riss-Punkte auf der Schale gewähren 1.5×–2.5× kritischen Schaden.
6. **Team-Markierung:** Weakspot-Treffer geben eigenen und verbündeten Pets für 3s +15 % Crit-Chance.
7. **Auto-Fire vs. Manual:** Auto-Fire hält Komfort hoch; manuelles Weakspot-Aiming belohnt Präzision.
8. **Visuelle Evolutionsstufen:** Alle 10 Stufen wechselt Optik/Glow (Bronze → Stahl → Plasma → Void).
9. **Server-Validierung:** Client sendet Ziel/Weakspot-ID; Server prüft Cooldown, Sichtlinie und Distanz.
10. **Rolle im Endgame:** Bleibt durch Weakspot-Mark, ShellBreaker und Super-Cannon-Burst relevant.

## 7. Mehrschicht-Ei-Boss & Progression

1. **Schichten-Konzept:** 3 (Low-Tier) bis 5 (High-Tier) konzentrische Schalen (`ShellLayer_1`–`ShellLayer_5`).
2. **Schicht 1 – Kalk/Stein:** Niedrige HP, neutrales Element, lernt Aiming & Weakspots.
3. **Schicht 2 – Metall/Kristall:** Mittlere HP, Element-Multiplikator, ShellBreaker-Nutzen.
4. **Schicht 3+ – Energie/Obsidian:** Hohe HP, Armor-Crack-Phasen, dramatischer Licht-/Audio-Wechsel.
5. **HP-Skalierung:** HP(Teff, N) = BaseHP(Teff) · (1 + 0.18 · max(0, N − 1)), N gedeckelt auf 8.
6. **Layer-Break-Explosion:** Trümmerflug, 0.15s Hitstop/Shake und sofortige Coin-Auszahlung.
7. **Armor-Crack-Fenster:** Nach jedem Layer-Break +25 % Team-Schaden für 4 Sekunden.
8. **Optionaler Timer:** Bonus-Timer für Extra-Shards ohne harten Totalverlust bei Ablauf.
9. **Hatch-Celebration:** 3–5s Lichtstrahl & Pet-Projektion, danach nahtloser Next-Cycle.
10. **Live-Ops-Skalierbarkeit:** Neue Event-Eier nutzen dieselbe Layer-Architektur über Konfig-Tabellen.
11. **Acht-Eier-Paket:** Die acht oben genannten Ei-Typen verwenden die Mesh- und Textur-IDs aus dem Owner-bereitgestellten Studio-Export. Pro Layer wird ein echtes MeshPart mit den bestehenden PrimaryPart-, Weakspot-/Core-Ankern und der serverseitigen Layer-Sichtbarkeit erzeugt; Pack-URLs werden nicht zur Laufzeit über `InsertService` geladen.

## 8. 10-Slot-Team, Rarity, Traits & Elemente

1. **Slot 1:** Nach erstem Hatch automatisch frei und belegt.
2. **Slots 2 & 3:** Über frühe Layer-Breaks bzw. 250 / 750 Coins.
3. **Slots 4–6:** Über Hatch-Meilensteine (10 / 35 / 75) oder Rebirth 1.
4. **Slots 7 & 8:** Über Rebirth 2 bzw. Gruppenbeitritt/Quest.
5. **Slots 9 & 10:** Rebirth 4 & 6 oder vorzeitig via Game Pass (+2 Team Slots).
6. **Auto-Equip-Best:** Sortiert automatisch die 10 DPS-stärksten Pets (inkl. Element-Bonus).
7. **Rarity-Basis:** Common (60 %), Rare (25 %), Epic (10 %), Legendary (4 %), Mythic (0.9 %), Godly (0.1 %).
8. **Pity-System:** Soft Pity ab 50 Rolls (+2 % Luck/Roll); Hard Pity bei 150 Rolls (mind. Legendary).
9. **Fusion:** 3× Base → Gold (1.6×); 3× Gold → Diamond (2.8×); 3× Diamond → Rainbow (5×). Base wirkt mit 1×; Snail endet bei Diamond.
10. **Traits (max. 1/Pet):** Splitter (Splash), Shatter (+12 % Team-DMG, Cap 24 %), Volt (Chain), Greed (+20 % Coins), Overclock (+25 % Tempo).
11. **Element-Dreieck:** Pyro > Cryo > Volt > Pyro (1.35×); Neutral/Void konstant 1.0×.
12. **Animal-Lootpols:** Die 42 Tierarten aus dem Owner-bereitgestellten Animals-Export werden anhand ihres Bounding-Volumes aufsteigend auf die acht Eier verteilt: fünf Arten pro Tier 1–7 und sieben große Arten in Tier 8. Die Pools sind disjunkt. Die sechs Rarities bleiben pro Hatch-Instanz für Drops und Stats erhalten; die Optik folgt unabhängig davon der Fusionsvariante Base/Gold/Diamond/Rainbow. Die elf bisherigen Pup-Pets bleiben nur als Legacy-Bestand für vorhandene Inventare erhalten und droppen nicht mehr.

### 8.1 Fusionslab-Auto-Auswahl

1. **Auto-Fill-Button:** `AutoFillFusion` befüllt die drei Fusions-Vorschau-Slots mit der ersten vollständig kombierbaren Gruppe in Inventar-Reihenfolge. Die Aktion ersetzt nur die aktuelle Auswahl und löst keine Fusion und keinen Remote-Call aus.
2. **Gleiche Regeln wie der Server:** Berücksichtigt werden nur nicht ausgerüstete Pets mit bekannter Pet-ID und Rarity, gültigem Trait sowie gleicher Pet-ID, Variante und Trait. Base/Gold/Diamond verwenden die konfigurierte Anzahl und die nächste verfügbare Variante; Rainbow, Snail-Diamond sowie ungültige oder doppelte UIDs werden ausgeschlossen.
3. **Deaktiviert ohne Kombination:** Ohne vollständige Gruppe sowie während des Inventar-Ladens und einer laufenden Fusion ist der Button grau und für Maus/Gamepad deaktiviert. Die eigentliche Fusion bleibt ein separater Klick und wird weiterhin vollständig serverseitig geprüft.

## 9. Monetarisierung (Idempotent & Fair)

1. **Starter Pack (39 Robux):** Geschütz-Skin + 15 Min. 2x Luck + Start-Pet.
2. **Game Pass – +2 Team Slots:** Abkürzung zum 10er-Cap (weiterhin gratis erspielbar).
3. **Game Pass – Auto-Hatch & Auto-Refill:** Automatisches Nachlegen und Skip von Reveals.
4. **Game Pass – Super Cannon:** Skin, größere Weakspot-Hitbox, +20 % ShellBreaker.
5. **Game Pass – 2x Coins:** Verdoppelt Coins aus Layer-Breaks und Kills.
6. **Game Pass – 2x Damage:** Verdoppelt kombinierten Geschütz- und Pet-Schaden.
7. **Dev Product – Tier-Shield / Pity-Charm:** Schützt vor Down-Average-Verlust im Co-op.
8. **Dev Product – Server Luck Boost:** 15 Min. Server-Glück mit Dankes-Banner.
9. **Dev Product – Instant Core-Crack:** Orbital-Finisher auf die aktuelle Schale.
10. **Kontext-Angebote:** Nur bei passendem Anlass (gesperrter Slot, volles Inventar, Tier-Warnung).
11. **Idempotenz:** `ProcessReceipt` über persistierte `ProcessedReceipts`.

## 10. Technische Architektur & Asset-Vertrag

1. **Single Source of Truth:** `ReplicatedStorage/Shared/` (`GameConfig`, `EggTiers`, `TraitConfig`, `CannonConfig`).
2. **Reine Logik:** `HatchMath.lua` und `BossMath.lua` ohne Roblox-Side-Effects.
3. **Server-Kern:** `DataManager`, `HatchPoolService`, `CannonService`, `TeamService`, `ReceiptHandler`.
4. **Client-Präsentation:** `CannonClient`, `PetVisualizer`, `HatchRevealClient`, `HudController`.
5. **Remote-Disziplin:** Zentrale `Remotes.lua` mit Schema-Validierung und Debounce.
6. **DataStore-Sicherheit:** Schema-Versionierung, Retry-Backoff, Session-Lock-Prinzip, `BindToClose`.
7. **3D-Anker:** `Cannon_Muzzle`, `Cannon_Pivot`, `Slot_01`–`Slot_10`, `ShellLayer_1`–`ShellLayer_5`, `Boss_WeakspotAnchor`, `Boss_CorePetAnchor`.
8. **Pet-Pooling:** Objekt-Pooling für Projektile, Funken und Damage-Zahlen.
9. **Logging & Telemetry:** Präfix-Logs (`[HatchPool]`, `[Cannon]`, `[Receipt]`) + Funnel-Events.
10. **Fail-Safe Defaults:** Sicherer Fallback bei fehlenden Assets oder DataStore-Ausfällen.
11. **Sprint-Update – UI-Shell:** `HudShellClient` ergänzt die linke Navigation für Backpack, Collection, Quests und Shop, Options unten rechts sowie einen schmalen Auto-Status ohne ToolToolbar. **Taste 1 ist frei**; Backpack öffnet über **I**, Gamepad **Y**, den Navigationsbutton oder einen Pet-Sockel. Backpack nutzt echte Pet-/Ei-Daten; Collection nutzt die persistente Sammlung und schaltet R1–R10 nach Rebirth frei. Historische Rebirth-Daten, Quests, Items und die neue Quest-Währung bleiben ausdrücklich deaktivierte Platzhalter ohne neue Remotes oder DataStore-Migration. Details und offene Abnahme stehen in `docs/ui_shell_v1.md`.
12. **Sprint-Update – Pack-Assets & Layout:** Acht verifizierte Image-IDs aus `Templates/ImageLabels` des Berry Basic UI Packs ersetzen die bisherigen Text-Icons für Navigation, Coins, Gems, Options und Schließen-Buttons; DemoGallery und Pack-Skripte werden nicht geladen. `NatureDecor` enthält 25 statische Platzierungen aus 19 Nature-Templates mit 43 BaseParts und sieben Baum-Collidern. `NatureTemplates` dient nur als optionaler Fallback. Config, statische Rojo-Modelle, Runtime-Fallbacks, orientierte Footprint-Tests und Rechtehinweise sind synchronisiert; Details stehen in `docs/nature_decor_v1.md` und `docs/THIRD_PARTY_NOTICES.md`.

## 11. Release-Checkliste & Sprint-Reihenfolge (v1.0)

1. **Sprint 1 – Konfig & Datenbasis:** Shared-Module ohne Magic Numbers freigegeben.
2. **Sprint 2 – Vertical Slice:** 0-Pet-Geschütz, 1 Ei (3 Schalen), Solo-Hatch, `DataManager`.
3. **Sprint 3 – 10-Slot-Team & Co-op-Pool:** Gewichteter Durchschnitt, Ausgleich, `Slot_01`–`Slot_10`, Auto-Equip.
4. **Sprint 4 – Progression & Synergien:** Fusion (Shiny/Void), Traits, Elemente, Rebirths, Index.
5. **Sprint 5 – Asset-Polish & Juice:** Schalen-Texturen, Partikel, Audio-Mix, Geschütz-Stufen.
6. **Sprint 6 – UI/UX Cross-Platform:** Desktop-, Mobile- und Gamepad-Tests.
7. **Sprint 7 – Monetarisierung & Receipts:** Passes/Products verknüpft, Idempotenz verifiziert.
8. **Sprint 8 – QA & Exploit-Tests:** 1/2/4/8 Spieler, Disconnect im Hatch, Remote-Spam, Leer-Inventar.
9. **Sprint 9 – Store-Präsenz & Launch-Prep:** Thumbnail (Sichtachse), Icon, Beschreibung, 2 Promo-Codes.
10. **Sprint 10 – Post-Launch Week-1-Plan:** FTUE/D1-Monitoring, Hotfix-Puffer, Update 1.1 (Event-Egg + Trait).

## 12. Sprint-Update – Studio-World, UI & Lesbarkeit

### 12.1 Verbindliche Ergänzung zum aktuellen Slice

1. **Statische Studio-World:** `StarterPlatform`, `BossPlatform`, `Marketplace`, `FusionStation`, `RebirthStation`, `IndexWall` und `Leaderboard` liegen als Rojo-JSON-Modelle unter `assets/runtime/` vor. Sie sind vor dem Play-Test unter `Workspace/ColossusHatch-World` sichtbar und editierbar und enthalten die jeweils erforderlichen Anker, SurfaceGuis, ProximityPrompts und PrimaryPart-Referenzen.
2. **Runtime-Wiederverwendung:** `TeamService` verwendet die vorhandenen statischen Service-Stationen wieder und erzeugt ausschließlich fehlende Modelle oder Prompts als Fallback. Spieler-CannonPads, Pets und der zyklusabhängige `EggBoss` werden weiterhin zur Runtime erzeugt; Käufe, Fusion, Rebirth, Claims, Schaden und DataStore bleiben serverseitig autoritativ.
3. **Service- und Spieler-Layout:** Die fünf zentralen Service-Stationen bleiben auf dem 3/4-Kreis mit Radius 60 um Z = 25 angeordnet. Die acht Turret-Stationen stehen auf der gemeinsamen Hauptplattform in den Reihen Z = −130, −90, 5 und 90; `ColumnSpacings = { 120, 120, 180, 120 }` ergibt X = ±60 außer in der dritten Reihe mit X = ±90. Jeder Turret besitzt einen lokalen Frame zum Ei und zehn Podeste auf einer 30 × 10 Studs Ellipse, fünf links und fünf rechts. Die HatchConsole verwendet Faktor 3 und steht 16 Studs auf dieser Achse vor dem Turret; Turret und Marketplace bleiben bei Faktor 2. Die separate Bossplattform liegt bei Z = −330, der Sektor von 225° bis 315° bleibt zum Ei nach −Z offen. Die 96 Einzel-Footprints ergeben 8,417349 Studs minimalen Spieler-gegen-Spieler-Abstand, 5,266229 Studs Service-/Spielerabstand und 167,768994 Studs maximalen Radius.
4. **Gemeinsamer UI-Stil:** `src/client/UIStyleClient.lua` überträgt das Simulator-Card-Design auf Inventar, Marktplatz, Fusion, Rebirth, Pet-Index, Tooltips, Turret-HUD und das optionale F3-Debug-Fenster. Dynamische Listen werden nach jedem Render nachgestylt; Instanznamen, Events, Layout, Interaktionsflags, Statusfarben und der Cyan-Gamepad-Fokus bleiben erhalten.
5. **IndexWall-Lesbarkeit:** Die physische Wandbeschriftung verwendet `CanvasSize = 1024 × 256`, `TextScaled = false`, **48 px** für `IndexWallTitle` und **36 px** für `IndexWallProgress` sowie eine dunkle Textkontur. Dieselben Werte gelten im statischen Modell und im Runtime-Fallback.
6. **Bewusste Runtime-Grenze:** Spieler-CannonPads, Pets und der zyklusabhängige `EggBoss` werden weiterhin zur Runtime erzeugt. Diese Ergänzung ändert keine Ei-/Animal-Asset-IDs und lädt keine Pack-Dateien oder neuen Runtime-Assets.

### 12.2 Offene Abnahme und nächster GDD-Schritt

1. **Sprint 8 – QA & Exploit-Tests:** Als nächster Release-Schritt sind 1/2/4/8-Spieler-Läufe, Disconnect/Rejoin während des Hatches, Remote-Spam, leeres Inventar und die echte DataStore-Migration zu prüfen. Die Linux-Sandbox ersetzt diese Studio- und Mehrspieler-Tests nicht.
2. **Studio- und Geräteabnahme:** Zu prüfen sind der Edit-Modus ohne Play, Prompt-Erreichbarkeit und fehlende Duplikate, alle Menü- und Fokus-Pfade auf Desktop/Mobile/Gamepad, die Lesbarkeit der IndexWall aus der normalen Spielperspektive sowie Pet-Lift und Turret-Setzen/Zielen/Feuern/Absteigen.
3. **Performance und Asset-Abnahme:** Instance Count, Speicher und FPS sind mit 1/2/4/8 Spielern zu messen. Echte Ei-/Animal-Darstellung, Rig-Animationen und der Audio-Mix bleiben separate Abnahme- beziehungsweise Owner-Entscheidungen und werden nicht stillschweigend als abgeschlossen angenommen.
4. **Co-op-Abnahme:** Die lokalen Ringe sind rechnerisch für acht Spieler ohne Footprint-Überlappung ausgelegt. Offen bleiben echte 1/2/4/8-Spieler-Läufe sowie die visuelle Prüfung von Ringoptik, HatchConsole, Sitz, Absteigen, Kamera, Prompts, Sichtlinien, Schussbahnen und Performance.

## 13. Sprint-Update – Quests und kompakte Navigation

### 13.1 Owner-Follow-up

1. **Sichtbare Namen und Breite:** Die linke Navigation heißt jetzt **BAG / INDEX / QUESTS / SHOP** und ist von 196 auf **156 Pixel** reduziert. Die Inventar- und Pet-Index-Titel heißen ebenfalls **BAG** und **INDEX**. Interne Remote- und Instanznamen bleiben kompatibel.
2. **Echte Quests:** `QuestConfig` enthält je drei Daily-, Weekly- und Normal-Quests für Hatches, Layer, Discoveries, Fusionen und Rebirths. Belohnungen verwenden ausschließlich vorhandene Coins, Shards und Gems. Daily resetet täglich um 00:00 UTC, Weekly montags um 00:00 UTC; Normal bleibt persistent. Damit ersetzt dieses Update die zuvor deaktivierten Quest-Platzhalter aus Sprint 11.
3. **Server-Autorität:** Hatch, Discovery, Layer, Fusion und Rebirth schreiben über `QuestMath.addProgress` in denselben `DataManager.updatePlayer`-Mutationen wie die Spielaktion. `RequestQuests` liefert Snapshots; `ClaimQuestReward` prüft Periode, Ziel und Claim erneut innerhalb der Mutation. `QuestChanged`, Währungs-Refresh, Notice und Save folgen erst nach erfolgreicher Gutschrift.
4. **DataStore v3:** `quests` wird additiv migriert. Normal übernimmt vorhandene Hatches, Discoveries und Rebirths; nicht rekonstruierbare Layer-/Fusionswerte starten bei null. Daily/Weekly starten ohne rückwirkende Periode bei null. Auch der In-Memory-Fallback wird migriert, und Rebirth erhält Questdaten.
5. **Quest-UI und Gems:** `QuestClient` zeigt aktive Tabs, Beschreibungen, Fortschrittsbalken, Belohnungstexte und Claim-Zustände über `MenuInputClient`. Die Anzeige unter Coins heißt **GEMS** und zeigt den echten Serverwert statt eines Platzhalters.

### 13.2 Verifikation und offene Abnahme

Aktuell bestehen **187 Standalone-Tests**, **101 kompilierte Luau-Dateien**, Analyzer Exit `0`, **361 Requires ohne fehlende Referenz**, die statische Quest- und bestehende Layout-/Nature-/UI-Validierung sowie ein Rojo-Build mit **2.317.753 Bytes**. Offen bleiben die visuelle Studio-/Geräteabnahme, echte DataStore-Tests für v2 → v3 und UTC-Reset, Rejoin, Doppelclaims/Remote-Spam sowie echte 1/2/4/8-Spieler-Läufe für Co-op-Fortschritte, Performance und Speicher. Details stehen in `docs/quests_v1.md` und `tasks/quests.md`.

## 14. Sprint-Update – Viewport-sichere Navigation und separater SHOP

### 14.1 Owner-Follow-up

1. **Navigation:** Die Buttons verwenden maximal **140 Pixel** Breite, **16 Pixel** Außenabstand und 2 Pixel Inset. `InterfaceShellMath.getNavigationWidth` begrenzt die Breite auf schmalen Viewports; zentrierte Labels mit `TextScaled` verhindern abgeschnittene rechte Ränder.
2. **Getrennte Shops:** **SHOP** öffnet über `MarketplaceClient.toggleShop` ortsunabhängig **ROBUX & PASSES**. Der Marktplatz an **E/Taste 2** enthält nur noch **TURRET** und **PET-SOCKEL**; der frühere Offers-Tab ist entfernt.
3. **Server-Autorität:** Für Monetarisierungs-Prompts entfällt die Marktplatz-Distanz. Payload, Offer, konfigurierte Store-ID, Kontext, Ownership, Cooldown, In-Flight-Sperre und Receipt-Verarbeitung bleiben serverseitig verbindlich. Alle Store-IDs bleiben vorerst 0 und damit deaktiviert.

### 14.2 Verifikation und offene Abnahme

Aktuell bestehen **188 Standalone-Tests**, **101 kompilierte Luau-Dateien**, Analyzer Exit `0`, **362 Requires ohne fehlende Referenz**, die statische SHOP-/Navigationprüfung und ein Rojo-Build mit **2.320.211 Bytes**. Offen bleiben die visuelle Prüfung der rechten Ränder auf echten Viewports, SHOP-Prompts aus verschiedenen Spielerpositionen, echte Product-/Pass-IDs und Store-Käufe sowie Desktop-/Mobile-/Gamepad- und Mehrspieler-Tests.

## 15. Sprint-Update – Animal-Varianten, Fusion und Original-VFX

### 15.1 Owner-Follow-up

1. **Variante statt Rarity für die Optik:** Neue Hatches und das StarterPet starten mit **Base**. Die verbindliche Kette lautet **3 × Base → Gold (×1.6)**, **3 × Gold → Diamond (×2.8)** und **3 × Diamond → Rainbow (×5)**; Base selbst wirkt mit ×1. Die sechs Rarities bleiben für Drops und ihren eigenen Stats-Multiplikator unverändert, bestimmen aber nicht mehr das Animal-Modell. Tier, höchste Rarity, gemeinsamer Trait, neue Server-UID, kostenlose Fusion und die Prüfung nicht ausgerüsteter Pets bleiben wie bisher verbindlich.
2. **Tierabhängige Maxima:** Snail besitzt real Base/Gold/Diamond und stoppt bei **Diamond**. Hamster und Crab besitzen real nur Diamond; ihre fehlenden Base-/Gold-/Rainbow-Stufen werden als **prozedurale Varianten** aus dem Diamond-Template mit Frog- beziehungsweise Goldfish-Farbdonoren ergänzt. Auto-Auswahl und Serverfusion verwenden dieselben Verfügbarkeitsregeln und bieten an Maxima keine unmögliche Gruppe an.
3. **DataStore v4:** Normal/Shiny/Void migrieren idempotent zu Base/Gold/Diamond in Inventar und `pendingRewards`. Nach dem Einfügen von Offline-Rewards läuft die Migration erneut, damit auch alte Pending-/Offline-Rewards den neuen Wert erhalten. Echte Produktivmigration v3 → v4 und Rejoin bleiben offene Abnahme.
4. **Original-Templates und Effekte:** `assets/blender/create_animal_templates.py` erzeugt reproduzierbar schlanke Templates mit **161 Originalmodellen, 161 MeshParts/SurfaceAppearances, 771 ParticleEmittern (692 enabled), 117 PointLights** und geprüften Referenzen. Bones, 1.200 alte Texture-Instanzen, leere Animationscontroller/Animators und SharedString-/Physics-Metadaten werden entfernt. `AssetFactory.createPet` clont die persistente Variante; der AssetService-Pfad bleibt als Fallback. VFX-Parts sind nicht kollidierend, nicht abfragbar und nicht berührbar.
5. **Animationsgrenze:** Der Export enthält **0 Animation-Tracks und 0 Pack-Skripte**. `PetAnimationClient` ergänzt deshalb nur eine ausdrücklich prozedurale Idle-Bewegung mit UID-Phase, maximal 0,08 Studs Bob und 0,08 Radiant Sway auf Basis des replizierten `PetAnimationBase`. Keine nicht vorhandenen Pack-Animationen werden als importiert ausgegeben.

### 15.2 Verifikation und offene Abnahme

Aktuell bestehen **195 Standalone-Tests**, **105 kompilierte Luau-Dateien**, gezielter Shared-Analyzer Exit `0` und **372 Requires ohne fehlende Referenz**. Geprüft werden die vollständige Fusionskette, Rainbow ×5, Snail-Diamond-Cap, Auto-Auswahl, prozedurale Hamster-/Crab-Varianten, Inventar-/Pending-Migration, Original-VFX-Summen und Idle-Mathematik. Details stehen in `docs/animal_variants_v1.md` und `docs/animal_catalog_v1.md`.

Offen bleiben das Öffnen und die Sichtprüfung in Roblox Studio, alle realen und prozeduralen Varianten/VFX, Donor-Farben, Idle-Bewegung, PrimaryPart-/Anchor-Ausrichtung, Instance Count/Speicher/FPS mit 1/2/4/8 Spielern sowie echte DataStore-v4-Migration und Rejoin. Die Linux-Sandbox ersetzt diese Abnahmen nicht.

COLOSSUS HATCH – Master GDD v1.0
Page 1 of 1

## 16. Sprint-Update – Trait-Items, Rarity-Shards und Recycling

### 16.1 Owner-Follow-up

1. **Korrigierte Stationsbeschriftung:** Das statische Fusionslab-Schild und der Runtime-Fallback zeigen jetzt **BASE → GOLD → DIAMOND → RAINBOW / TRAITS & RARITY** statt Normal/Shiny/Void.
2. **Neue Fusionsregeln:** Unterschiedliche Traits blockieren nicht mehr. Der Trait wird nur bei vollständiger Übereinstimmung einschließlich „kein Trait“ vererbt; gemischte Eingaben erzeugen ein Pet ohne Trait. Das Ergebnis erhält das höchste Tier und die **niedrigste Input-Rarity**. Auto-Auswahl und Server verwenden dieselben Regeln.
3. **Vier Fusionslab-Tabs:** **FUSION / TRAIT ABZIEHEN / TRAIT ANLEGEN / RARITY**. Trait-Extraktion kostet **25 Gems**, lässt das Pet ohne Trait erhalten und erzeugt ein Item. Anlegen kostet **40 Gems** plus ein Item und verlangt ein nicht ausgerüstetes Pet ohne Trait. Rarity-Upgrades kosten **25/50/75/100/150 Shards der aktuellen Rarity** und erhalten UID, Tier, Variante, Trait und `acquiredAt`.
4. **Recycling im Marktplatz-Layout:** Die statische `RecycleStation` bei X = 0 / Z = 116 und der Marktplatz-Tab **RECYCLE** öffnen denselben Dialog. Nicht ausgerüstete Pets werden endgültig zerstört und liefern **10/20/40/80/160/320 Shards ihrer Rarity** für Common/Rare/Epic/Legendary/Mythic/Godly. Der Server akzeptiert 8 Studs zur RecycleStation oder 16 Studs zum Marktplatz.
5. **DataStore v5 und echte Items:** `traitItems` und sechs `rarityShards` werden additiv migriert und normalisiert. BAG → ITEMS zeigt echte Bestände. Rebirth löscht Pets und Trait-Items, erhält aber Gems, allgemeine Shards und Rarity-Shards. Alle neuen Remotes prüfen Payload, Nähe, Besitz, Ausrüstung und Werte erneut innerhalb `DataManager.updatePlayer`.

### 16.2 Verifikation und offene Abnahme

Aktuell bestehen **205 Standalone-Tests**, **111 kompilierte Luau-Dateien**, gezielter Shared-Analyzer Exit `0` und **410 Requires ohne fehlende Referenz** (`216 script-relative`, `194 shared`, `18 client-init`). Der Pet-Item-Static-Validator bestätigt Economy, fünf neue Remote-Namen, Server-Guards, UI-Verdrahtung, neue Schilder und Built-Instances. Die RecycleStation besitzt 19 Studs Marktplatzabstand, 7 Studs minimalen Nature-Abstand und 23 Studs Abstand zur nächsten Spielerformation. Der Rojo-Build ist mit **7.873.750 Bytes** erfolgreich. Details stehen in `docs/pet_items_v1.md` und den aktualisierten Verträgen.

Offen bleiben die echte Roblox-Studio-Bedienung aller Tabs auf Desktop/Mobile/Gamepad, Drag-and-drop im bestehenden Fusionsfenster, Lesbarkeit auf kleinen Viewports, visuelle Stationsposition, echte DataStore-v4→v5-Migration/Rejoin, Remote-Spam/Doppelklicks, Live-Economy-Balancing sowie 1/2/4/8-Spieler-Tests für Performance und Speicher. Die Linux-Sandbox ersetzt diese Abnahmen nicht.

## 17. Sprint-Update – Sockel-Pet-Skalierung und VFX-unabhängige Positionierung

### 17.1 Owner-Feedback und Ursache

Der Screenshot eines Goldfischs in Sockel 1 zeigte eine deutlich überdimensionierte Darstellung. Zwei Faktoren wurden bestätigt:

1. `PetVisualScale = 0.85 × 2.75` erzeugte zusammen mit der Tier-Normierung maximale Mesh-Kanten von **3,74 Studs bei Tier 1** bis **6,69 Studs bei Tier 8** bei einem Sockeldurchmesser von **4,51 Studs**.
2. `TeamService` verwendet die gesamte `Model:GetBoundingBox` für die Höhe. Unsichtbare VFXShells können größer als das sichtbare Mesh sein; beim Goldfisch beträgt die native Shell **4,5331 Studs**, das Mesh maximal **2,6279 Studs**. Dadurch wurde das Pet zusätzlich in Richtung Kamera angehoben.

### 17.2 Korrektur

- Sockel-Pets verwenden den separaten `SocketPetVisualScale = 0.34 × 2.75 = 0.935`. Die größte Mesh-Achse beträgt jetzt **1,496 Studs bei Tier 1** und **2,6741 Studs bei Tier 8**. Die Hatch-Reveal-Größe über `PetVisualScale` bleibt unverändert.
- `FormationMath.getImportedPetScale`, `getPetFinalMaximum` und `getPetCenterOffset` machen Skalierung und Positionierung testbar.
- `TeamService` verwendet die sichtbare `PrimaryPart.Size.Y` statt der VFX-haltigen Gesamt-Bounding-Box. Die Formel lautet `primaryHeight / 2 + (0.25 + PetLift) × VisualScale`; `PetLift = 0.60`, Sockel und Hologramm bleiben unverändert.
- Beim Goldfisch ergeben sich **1,16174 Studs Mesh-Höhe**, eine Unterkante bei **3,575 Studs**, ein Zentrum bei **4,15587** und eine Oberkante bei **4,73674 Studs**. Die vorherige VFX-basierte Rechnung hätte das Zentrum auf **4,86530 Studs** gehoben.

### 17.3 Verifikation und offene Abnahme

Aktuell bestehen **208 Standalone-Tests**, **111 kompilierte Luau-Dateien**, Analyzer Exit `0` und **411 Requires ohne fehlende Referenz** (`216 script-relative`, `195 shared`, `18 client-init`). `tests/FormationMath.spec.lua` sichert Tier-Maxima, Goldfisch-Skalierung, PrimaryPart-Positionierung und ungültige Eingaben. Der Socket-Scale-Validator bestätigt Config, unveränderte Reveal-Größe, Goldfisch-Template-Werte und Built-Code; der Rojo-Build ist mit **7.877.659 Bytes** erfolgreich.

Offen bleiben die erneute visuelle Abnahme in Roblox Studio und auf realen Geräten: Goldfisch in Sockel 1, kleine und große Tierarten aller Varianten, VFX-Überstände, Idle-Bewegung, Kameraabstand und Projektile-Startpositionen. Die Linux-Sandbox und die rechnerischen Tests ersetzen diese Sichtprüfung nicht.

### 17.4 Nachkorrektur für alle Sockel-Pets

Das erneute Owner-Feedback hat gezeigt, dass die vorherige Reduktion nicht nur den Goldfisch, sondern die gemeinsame Darstellung **aller Sockel-Pets** betreffen muss. Die aktuelle Korrektur ersetzt die Werte aus 17.2:

- `SocketPetVisualScale = 0.12 × 2.75 = 0.33` reduziert jede importierte Tier-Variante auf weniger als **36 % ihrer vorherigen Größe**. Die größte Mesh-Achse beträgt **0,528 Studs bei Tier 1** und **0,9438 Studs bei Tier 8**; bei einem äußeren Ringdurchmesser von **3,795 Studs** bleibt selbst Tier 8 unter **25 %** des Ringbudgets.
- `SocketPetLift = 0.15` entkoppelt die Sockelposition vom bisherigen `PetLift = 0.60`. Die Formel lautet `primaryHeight / 2 + SocketPetLift × VisualScale`, die sichtbare Mesh-Unterkante liegt bei **1,65 Studs**. Hatch-Reveal und die übrigen `PetLift`-Verwendungen bleiben unverändert.
- Leere Sockel behalten ihr Hologramm mit Transparenz **0,35**. Besetzte Sockel setzen Transparenz und `BaseTransparency` über `FormationMath.getSocketHologramTransparency` auf **1**.
- Der Goldfisch hat jetzt **0,41003 Studs Mesh-Höhe**, Zentrum **1,85501** und Oberkante **2,06003 Studs**.

**Verifikation:** **221 Standalone-Tests**, **117 kompilierte Luau-Dateien**, Analyzer Exit `0`, Selene **0 Errors** und **435 Requires ohne fehlende Referenz** (`236 script-relative`, `199 shared`, `18 client-init`). `tests/SocketScaleCatalog.spec.lua` rechnet **42 Tiere mit 167 Varianten** gegen Ringbudget, Previous-Scale-Reduktion und sichtbare Mesh-Unterkante. Der Socket-Scale-V2-Validator und der Rojo-Build mit **7.969.081 Bytes** sind erfolgreich. Die visuelle Abnahme aller Tierarten, VFX und Hologramm-Zustände in Studio und auf realen Geräten bleibt offen.

### 17.5 Korrektur der importierten Scale-Metadaten

Die weiße Struktur wurde vom Owner als Hamster-Pet im Sockel identifiziert, nicht als Slot-Hologramm. Die weitere Inspektion zeigte, dass die rechnerische Verkleinerung allein die Runtime-Größe nicht sicherstellte: Bei allen 161 Original-Meshes gilt `size = InitialSize × ScaleFactor`; der Hamster hat beispielsweise `InitialSize.Y = 426.09485`, `size.Y = 2.1219053` und `ScaleFactor = 0.00497989`. Der bisherige Template-Generator entfernte `InitialSize`, setzte aber `ScaleFactor = 1`.

- Der Generator erhält `InitialSize` jetzt und normalisiert es bei `ScaleFactor = 1` auf denselben Vektor wie `size`. Alle 161 Paare werden beim Generieren validiert.
- `AssetFactory.scaleImportedPet` erfasst `nativeSize` vor `ScaleTo` und setzt `AnimalMesh.Size` danach ausdrücklich auf `nativeSize × importedScale`. Das gilt für Template- und AssetService-Fallback-Pfade, ohne eine zweite Skalierung einzuführen.
- `scripts/validate_animal_scaling.py` prüft Template-Metadaten, Manifest-Hash, die Reihenfolge der Runtime-Korrektur und die unveränderte unabhängige Hatch-Reveal-Skalierung. Der Validator ist in `.github/workflows/ci.yml` eingebunden.
- `tests/SocketScaleCatalog.spec.lua` prüft zusätzlich Base/Gold/Diamond/Rainbow des Hamsters gegen dieselbe native Diamond-Größe und das Sockel-Zielmaximum. Die bisherigen 42-Tiere-/167-Varianten-Prüfungen bleiben erhalten.

**Aktuelle Verifikation:** **222 Standalone-Tests**, **117 kompilierte Luau-Dateien**, Luau-LSP-Analyzer Exit `0`, Selene **0 Errors**, StyLua und Remote-Wiring grün sowie **435 Requires ohne fehlende Referenz**. `ANIMAL_SCALING_OK models=161 normalized=161 final_size_guard=true reveal_independent=true`; der Rojo-Build ist mit **7.998.577 Bytes** erfolgreich und enthält alle 161 normalisierten `InitialSize`-Werte. Die tatsächliche sichtbare Größe, VFX-Ausrichtung und Performance müssen weiterhin in Roblox Studio und auf realen Geräten abgenommen werden; die Linux-Sandbox kann diese Runtime-Prüfung nicht ersetzen.

### 17.6 Originalgetreue Scale-Faktoren und Skinning-Bones

Das nächste Owner-Screenshot zeigte weiterhin ein solides, überdimensionales Tier. Die Roblox-Dokumentation zu `Model:ScaleTo` und `MeshPart.HasSkinnedMesh` sowie die Source-Inventur zeigten zwei weitere Ursachen, die durch die vorherige Normalisierung nicht ausreichend abgedeckt waren:

- `ScaleTo(newScaleFactor)` setzt einen **absoluten kanonischen Faktor relativ zur Größe bei Faktor 1**. Ein relativer Verkleinerungsfaktor `importedScale` darf daher nicht direkt übergeben werden, wenn das Template bereits `ScaleFactor = s` besitzt. Korrekt ist `canonicalScale = s × importedScale`.
- Alle 161 Animal-Meshes haben `HasSkinnedMesh = true` und zusammen **3.563 Bones**. Das bisherige Entfernen der Bones und das Setzen von `HasSkinnedMesh = false` war nicht kompatibel mit dieser Asset-Struktur; die Eigenschaft wird von der Engine beim Laden automatisch aus den Mesh-Daten bestimmt.

Die aktuelle Korrektur ersetzt den Mechanismus aus 17.5:

- Der Generator erhält die originalen `ScaleFactor`-/`InitialSize`-Werte, alle Bones und `HasSkinnedMesh = true`. Entfernt werden weiterhin nur alte Texture-Instanzen, leere AnimationController/Animators und nicht benötigte Metadaten.
- `AnimalVariants.lua` führt `SourceScale` je Variante; prozedurale Hamster-/Crab-Varianten erben den Diamond-Wert. `FormationMath.getCanonicalPetScale` berechnet `currentScale × importedScale`; Templates verwenden `SourceScale`, der neue AssetService-Fallback `model:GetScale()`.
- Nach `ScaleTo(canonicalScale)` wird `AnimalMesh.Size = nativeSize × importedScale` gesetzt. `SourceScale`, `CanonicalScale`, `NativeSize` und `FinalSize` werden repliziert, damit der tatsächliche Runtime-Zustand in Studio ausgelesen werden kann.
- `scripts/validate_animal_scaling.py` prüft jetzt 161 originale Scale-Beziehungen, 161 Skinning-Flags, 3.563 Bones, Manifest-Hash, kanonische Scale-Berechnung, FinalSize-Diagnose und unveränderte Reveal-Skalierung. `tests/FormationMath.spec.lua` enthält den originalen Hamster-Nachweis `426.09485 × (0.00497989 × importedScale) = 2.1219053 × importedScale`.

**Verifikation des neuen Stands:** **223 Standalone-Tests**, **117 kompilierte Luau-Dateien**, Luau-LSP Exit `0`, Selene **0 Errors**, StyLua, Remote-Wiring und **435 Requires ohne fehlende Referenz** sind grün. `ANIMAL_SCALING_OK models=161 scale_relations=161 bones=3563 relative_scale_guard=true final_size_guard=true diagnostics=true reveal_independent=true`. Der Rojo-Build ist mit **11.098.366 Bytes** erfolgreich und enthält alle 3.563 Bones sowie die originalen Scale-Werte. Die höhere Template-Größe ist eine bewusste Korrektur zugunsten intakter Skinned Meshes; Instance Count, Replikation, Speicher und FPS bleiben eine offene Studio-/Mehrspieler-Abnahme. Auch die sichtbare Größe und VFX-Ausrichtung müssen nach diesem neuen Build erneut in Roblox Studio oder auf einem realen Gerät bestätigt werden.

### 17.7 Owner-Feedback: Sockel-Pets um Faktor 1,5 vergrößern

Das nächste Owner-Screenshot zeigte eine bereits bessere Darstellung, aber der sichtbare Frosch war noch zu klein. Die aktuelle Korrektur ersetzt daher ausschließlich die Sockel-Skalierung aus 17.4–17.6; die älteren Abschnitte bleiben als Historie unverändert:

- `SocketPetVisualScale = 0.18 × 2.75 = 0.495` entspricht exakt dem **1,5-Fachen des vorherigen Werts `0,33`**. Die größte Mesh-Achse beträgt jetzt **0,792 Studs bei Tier 1** und **1,4157 Studs bei Tier 8**. Der Frosch wächst von **0,528 auf 0,792 Studs Höhe**.
- Bei einem äußeren Ringdurchmesser von **3,795 Studs** entsprechen die Tier-Maxima etwa **20,9 % beziehungsweise 37,3 %** und bleiben unter **40 %** des Ringbudgets. Podest-`VisualScale = 2.75`, `SocketPetLift = 0.15` und `PetLift = 0.60` bleiben unverändert; die sichtbare Mesh-Unterkante liegt weiterhin bei **1,65 Studs**.
- Die Hatch-Reveal-Größe über `PetVisualScale = 0.85 × 2.75` und `JuiceConfig.RevealPetScale` bleibt unabhängig und unverändert. Der Goldfisch hat jetzt **0,61504 Studs Höhe**, Zentrum **1,95752** und Oberkante **2,26504 Studs**.
- `tests/FormationMath.spec.lua` enthält den ausdrücklichen Frosch-Fall und den Vergleich mit dem vorherigen Scale. `tests/SocketScaleCatalog.spec.lua` prüft für **42 Tiere mit 167 Varianten**, dass jede neue maximale Mesh-Achse exakt das **1,5-Fache** des vorherigen Werts besitzt und die Unterkante konstant bleibt.

**Verifikation:** **223 Standalone-Tests**, **117 kompilierte Luau-Dateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei erlaubten Warnungen, StyLua, Remote-Wiring und **435 Requires ohne fehlende Referenz** sind grün. `ANIMAL_SCALING_OK` bestätigt `socket_scale=0.495`, `socket_increase=1.5` und `reveal_independent=true`. Der Socket-Scale-V3-Validator bestätigt `tier1=0.792`, `tier8=1.4157`, `tier8_fraction=0.3730`, `bottom=1.650` und `reveal_unchanged=true`; der Rojo-Build ist mit **11.099.071 Bytes** erfolgreich. Die neue sichtbare Größe, VFX-Ausrichtung und Performance müssen noch in Roblox Studio oder auf einem realen Gerät abgenommen werden.

### 17.8 Temporärer Creator-Button für 1000 Coins

Vor dem nächsten Test wünscht der Owner einen kleinen Button rechts unten, der pro Klick **1000 Coins** gutschreibt und später wieder entfernt wird. Die Umsetzung ist ausdrücklich temporär und von der bestehenden 1,5×-Sockel-Skalierung unabhängig:

- `TempCoinClient` erzeugt **+1000 COINS** mit **124 × 40 Pixeln**, `AnchorPoint = (1,1)`, `Position = (1,-160,1,-20)` und DisplayOrder **13** links neben Options. Außerhalb von Studio ist ausschließlich `player.UserId == game.CreatorId` berechtigt. Negative ganzzahlige Test-UserIds werden nur in Studio für Play Solo akzeptiert, weil Studio hier abweichende IDs und teilweise clientseitiges `CreatorId = 0` verwendet; positive fremde IDs bleiben auch dort gesperrt.
- `GameConfig.TempCoinGrant.Enabled = false` blendet den Client-Button aus und lässt der Server jeden Call mit `Disabled` ablehnen. Die vollständigen Entfernungsschritte für die temporären Module, Remote-Schema, Tests, Validator und CI stehen in `contracts/remotes_and_schemas.md`.
- `TempGrantCoins` besitzt ein leeres Payload-Schema. Der Client kann weder Betrag noch Kontostand übergeben. `TempCoinService` prüft Payload und Berechtigung serverseitig, eine In-Flight-Sperre verhindert parallele Doppelausführung, und `TempCoinMath.grant` addiert innerhalb von `DataManager.updatePlayer` ausschließlich die konfigurierten **1000 Coins**. Erfolg aktualisiert State und Inventory, sendet eine Notice und startet den Save-Prozess.
- `tests/TempCoinMath.spec.lua` sichert Config, Creator-/Studio-Autorisierung, wiederholte Fixed-Amount-Gutschriften und unveränderte Daten bei ungültigen Eingaben. `scripts/validate_temp_coin_grant.py` prüft zusätzlich Client und Server, Position, leeres Payload und Initialisierung und läuft als eigener CI-Step.

**Verifikation:** **227 Standalone-Tests**, **121 kompilierte Luau-Dateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.543 erlaubten Warnungen, StyLua und **451 Requires ohne fehlende Referenz** (`245 script-relative`, `206 shared`, `19 client-init`) sind grün. Remote-Wiring: **42 Registry / 26 incoming / 26 Guards / 16 outgoing / 26 Client**. `TEMP_COIN_GRANT_OK creator=game.CreatorId studio_test_ids=true live_creator_only=true amount=1000 bottom_right=true empty_payload=true server_authoritative=true`. Der Rojo-Build ist mit **11.110.788 Bytes** erfolgreich und enthält Button, Remote, Creator-/Studio-Guards sowie unverändert `SocketPetVisualScale = 0.18 * 2.75`. Der tatsächliche Klick, die sichtbare Coins-Erhöhung, Studio-IDs und das Zusammenspiel mit echten DataStores müssen noch in Roblox Studio beziehungsweise einem kontrollierten Live-Test abgenommen werden.

### 17.9 Vollständige Entfernung des temporären Creator-Buttons

Der Owner hat die Testfunktion nach ihrer Bereitstellung wieder entfernt. Abschnitt 17.8 bleibt als Historie erhalten, beschreibt aber keinen aktiven Zustand mehr:

- `TempCoinClient.lua`, `TempCoinService.lua`, `TempCoinMath.lua`, `tests/TempCoinMath.spec.lua` und `scripts/validate_temp_coin_grant.py` sind gelöscht. Auch die Init-Einträge, `GameConfig.TempCoinGrant`, das `TempGrantCoins`-Schema, die Manifest-Einträge, der CI-Step und die aktuellen UI-/Remote-Dokumente wurden entfernt.
- Produktivcode, Tests, Remote-Schemas und CI entsprechen nach der Entfernung exakt dem Stand `cf8d2bf` vor dem temporären Button. Die 1,5×-Sockel-Skalierung, Animal-Varianten, Traits, Recycling, Quests, Shop und alle übrigen Branch-Funktionen bleiben unverändert.
- Das Remote-Wiring ist zurück bei **41 Registry / 25 incoming / 25 Guards / 16 outgoing / 25 Client**. Der gebaute Place enthält keine `TempCoin`-, `TempGrantCoins`- oder `tempCoin`-Reste mehr und behält `SocketPetVisualScale = 0.18 * 2.75`.

**Verifikation der Entfernung:** **223 Standalone-Tests**, **117 kompilierte Luau-Dateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.516 erlaubten Warnungen, StyLua und **435 Requires ohne fehlende Referenz** (`236 script-relative`, `199 shared`, `18 client-init`) sind grün. `BUILT_TEMP_REMOVAL_OK temp_button=false temp_remote=false temp_config=false socket_scale_unchanged=true`; der Rojo-Build ist mit **11.099.071 Bytes** erfolgreich. Die sichtbare 1,5×-Pet-Größe und die übrigen Runtime-Punkte bleiben wie in 17.7 für die Studio-Abnahme offen.

## 18. Sprint-Update – GDD-Abschluss, Slot-Alternativen und Rebirth-Historie

### 18.1 Owner-Auftrag und verbindlicher aktueller Stand

Der Owner hat die Umsetzung des gesamten Spiels gemäß dieser GDD angefordert. Die Bestandsaufnahme hat die vorhandenen Systeme nicht neu gebaut, sondern die verbleibenden Code-Lücken geschlossen. Dieser Abschnitt ersetzt die älteren offenen Punkte zu Slot-Alternativen, historischer Index-Darstellung, Reward-Rejoin und Marktplatz-Distanz; ältere Sprint-Abschnitte bleiben als Historie erhalten.

1. **Slot-Progression:** `GameConfig.Slots.UnlockRequirements` ist die autoritative Alternativliste. Sockel 2/3 akzeptieren 250/750 Coins **oder 1/3 Layer-Breaks**, Sockel 4–6 weiterhin 10/35/75 Hatches **oder Rebirth 1**, Sockel 7 Rebirth 2 **oder 1 Quest-Claim oder Gruppe**, Sockel 8 Rebirth 2 **oder 3 Quest-Claims oder Gruppe**, Sockel 9/10 Rebirth 4/6. Eine erfüllte Gratisalternative ersetzt die Coin-Zahlung. `totalLayerBreaks` und `totalQuestClaims` sind lebenslang und bleiben bei Rebirth sowie Daily-/Weekly-Resets erhalten.
2. **Gruppengrenze:** Die Mitgliedschaft wird ausschließlich serverseitig über `Player:IsInGroup` geprüft. `GroupId = 0` deaktiviert bis zur Owner-Konfiguration nur diese Alternative; Quest- und Rebirth-Wege bleiben nutzbar. Eine Client-Angabe zur Gruppe ist niemals autoritativ.
3. **DataStore v6:** Die Migration übernimmt rekonstruierbare Normal-Layerwerte und vorhandene gültige Quest-Claims. Nicht rekonstruierbare ältere Werte starten bei null. `UpgradeCannon` und `UnlockSlot` prüfen Marktplatznähe sowie Level, Kosten, Reihenfolge und Fortschritt erneut innerhalb der Servermutation.
4. **Reward-Outbox:** Online-, Offline- und Rejoin-Rewards verwenden dieselbe `pendingRewards`-Warteschlange über `HatchRewardMath`. Ein Reward wird erst nach erfolgreicher Verarbeitung entfernt. `petIndex.processedRewards` verhindert doppelte Index-, Hatch- und Quest-Zählungen nach einem Abbruch und wird atomar mit dem Pending-Eintrag gelöscht. Offline-Rewards erhalten `skipReveal = true`; ein Teilnehmerfehler blockiert nicht die übrigen Co-op-Rewards.
5. **Rebirth-Historie:** Vor jedem erfolgreichen Reset archiviert `PetIndexMath.archiveRebirth` die Runde in `petIndex.history` mit Gesamtsammlung, Rundenfunden, Claims, `roundHatches` und `completedAt`, maximal zehn Runden. Archive sind idempotent und unveränderlich. `ArchiveFailed` verhindert den Reset. R1–R10 zeigen echte Archive lesend; nicht rekonstruierbare Runden vor v6 werden ausdrücklich als nicht aufgezeichnet angezeigt und nicht erfunden.
6. **Boss und Verträge:** Der Ei-Boss rotiert mit `RotationSpeed = 0.08` Radiant/Sekunde um seinen gespeicherten Ausgangs-Pivot; Layer- und Weakspot-Positionen bleiben serverseitig authoritative. Die Cannon-Trefferprüfung transformiert das Ziel über `layerCFrame` in das lokale Layer-Koordinatensystem, und Pet-Ziel-Offsets verwenden denselben Frame. `RemoteSchemas.lua`, `contracts/remotes_and_schemas.md`, Server und Clients sind synchron. Die Zahl der Remotes bleibt **41**.

### 18.2 Verifikation und verbleibende Release-Blocker

Aktuell bestehen **239 Standalone-Tests**, **119 kompilierte Luau-Dateien** einschließlich Tests/Skripten, Luau-LSP Exit `0`, Selene **0 Errors** bei erlaubten Warnungen, StyLua und **444 Requires ohne fehlende Referenz**. Remote-Wiring, Animal-Scaling, der neue GDD-Completion-Validator und der Rojo-Build sind grün. Details und die vollständige Abdeckungsmatrix stehen in `docs/gdd_completion_v1.md`.

**Nicht als erledigt ausgegeben werden:** echte Roblox-Group-ID, Product-/Pass-IDs und Store-Preise (weiterhin 0), Trial-/Refund-Entscheidungen, freigegebene Audio-Assets und Mix-Werte, kommerzielle Animals-Pack-Rechte, nicht rekonstruierbare Index-Runden vor v6 sowie echte Studio-, Geräte-, DataStore-, Receipt-, Performance- und 1/2/4/8-Spieler-Abnahmen. Der Owner mergt später selbst; dieser Sprint enthält keinen Merge nach `main`.

## 19. Sprint-Update – Recycler im Service-Kreis und Owner-Bereitstellung

### 19.1 Verbindlicher aktueller Stand

Dieser Abschnitt ersetzt die älteren Orts- und Tab-Beschreibungen des Recyclers; historische Sprint-Abschnitte bleiben unverändert.

1. **Ringposition:** `GameConfig.Station.ServiceAngles.Recycle = 135` und `GameConfig.RecycleStation.Position = { X = -42.43, Y = 0, Z = 67.43 }` platzieren die Station auf dem bestehenden **60-Stud-Ring um Z = 25** zwischen Marktplatz und Rebirth. Alle anderen Stationen bleiben in ihrer Position unverändert. Der Sektor **225°–315°** zum Ei bleibt frei.
2. **Getrennte Bedienung:** `InterfaceShellMath.MarketplaceTabs` enthält nur noch **TURRET** und **PET-SOCKEL**. Der Recycler öffnet über seinen E-/Gamepad-X-Prompt das Panel **RECYCLING STATION**. `RecycleService` akzeptiert `RecyclePet` ausschließlich innerhalb von 8 Studs zum `RecyclePrompt`; `MarketplaceDistance` und der Marktplatz-Fallback sind entfernt.
3. **Layout und Generierung:** `StationLayoutMath` enthält den 14 × 10 Studs großen Recycle-Footprint. Der minimale Service-Abstand beträgt **6,0760 Studs** zwischen Recycle und Rebirth; die globalen Minima bleiben **5,266229 Studs** zu Spielern und **2,60875 Studs** zu Nature-Deko. `create_static_stations.py` akzeptiert Tabs und StyLua-Spaces und erzeugt alle sechs Stationsmodelle reproduzierbar; CI prüft die Generierung vor dem Rojo-Build.
4. **Owner-Bereitstellung:** `docs/owner_checklist_v1.md` enthält nur externe Owner-Aufgaben: Group-ID, zehn Store-ID-Zuordnungen mit Preisen/Regeln, freigegebene Audio-Assets, Asset-Rechte, vorbereitete QA sowie Veröffentlichung. Audio-Mix, Promo-Vorschlag, Store-Text und Testplan sind bereits von mir vorbereitet; Code, Layouts, prozedurale Ergänzungen, Tests, CI und Doku übernehme ich.

### 19.2 Verifikation

Aktuell bestehen **240 Standalone-Tests**, **119 kompilierte Luau-Dateien** einschließlich Tests/Skripten und **443 Requires ohne fehlende Referenz**. Luau-LSP endet mit Exit `0`, Selene mit **0 Errors** bei 2.544 erlaubten Warnungen und StyLua ist grün. Die neue Layout-Spec prüft Ringposition, sechs Service-Footprints, Recycler-eigene Abstände und den freien Ei-Sektor; die Interface-Spec sichert genau zwei Marktplatz-Tabs. `STATIC_STATIONS_OK models=6 index_sockets=53 index_anchors=53` und der erweiterte GDD-Completion-Validator mit `recycle_ring=true marketplace_tabs=2 built=true` sind grün. Der Rojo-Build umfasst **11.140.569 Bytes**; die visuelle Studio- und Geräte-Abnahme bleibt offen.

## 20. Sprint-Update – Group-ID für CrackTheEgg

### 20.1 Verbindlicher aktueller Stand

Dieser Abschnitt ersetzt die ältere Konfigurationsbeschreibung `GroupId = 0`; frühere Sprint-Abschnitte bleiben als Historie erhalten.

1. **Bestätigte Community:** Der Owner hat den Share-Link mit der Kennung **153704805** bereitgestellt. Die kanonische Roblox-Community-Seite bestätigt **CrackTheEgg** als Name und **BarschPB** als Owner.
2. **Konfiguration:** `GameConfig.Slots.GroupId = 153704805` aktiviert die Gruppenalternative für Sockel 7 und 8. `TeamService.refreshGroupMembership` prüft weiterhin ausschließlich serverseitig über `Player:IsInGroup`; Client-Payloads besitzen keine Mitgliedschaftsautorität.
3. **Anzeige und Tests:** Die Sockel-Texte lauten jetzt **Gruppe beitreten** statt **Gruppe (ID fehlt)**. Die Standalone-Spec sichert die konkrete ID und die neuen Texte; der GDD-Completion-Validator verlangt **153704805** und verbietet **GroupId = 0** im produktiven Config- und Built-Stand.
4. **Offene Live-QA:** Konfiguration und statische Prüfung sind abgeschlossen. Der echte Roblox-Test mit Gruppenmitglied und Nichtmitglied bleibt ausdrücklich offen und ist in `docs/owner_checklist_v1.md` als Schritt 1b beziehungsweise QA-Schritt 6 geführt.

### 20.2 Verifikation

Es bestehen weiterhin **240 Standalone-Tests**, **119 kompilierte Luau-Dateien** und **443 Requires ohne fehlende Referenz**. Luau-LSP endet mit Exit `0`, Selene mit **0 Errors** bei 2.544 erlaubten Warnungen und StyLua ist grün. Remote-Wiring, Animal-Scaling und die reproduzierbare Stationsgenerierung bleiben grün. Der Rojo-Build mit der eingetragenen Group-ID umfasst **11.140.626 Bytes**; `GDD_COMPLETION_OK ... built=true` bestätigt den Built-Stand. Ein echter `IsInGroup`-Aufruf ist in der Linux-Sandbox nicht möglich und wird nicht als erfolgreich ausgegeben.

## 21. Sprint-Update – Automatische Boss-Eier und Store v2

### 21.1 Verbindlicher aktueller Stand

Dieser Abschnitt ersetzt die älteren Beschreibungen zu Ei-Inventar, `SubmitEgg`, Auto-Refill, Co-op-Pool/Down-Average und den bisherigen Monetarisierungs-Offers. Frühere Sprint-Abschnitte bleiben als Historie erhalten.

1. **Automatische Runden:** Jede neue Boss-Runde erhält serverseitig genau ein zufälliges gemeinsames Ei. Ei-Inventar, `SubmitEgg`, manuelles Einlegen, `submittedEggId`, Auto-Refill und der alte Co-op-Pool sind entfernt. BAG enthält nur noch **PETS / ITEMS**. Alte Ei-Bestände werden bei **DataStore v6 → v7 ausdrücklich gelöscht**; Pets, Währungen, Slots, Quests, Index-Daten, Receipts und bestehende `pendingRewards` bleiben erhalten.
2. **Boss-Tier-Verteilung:** Die Basis sind **80 % Tier 1** und insgesamt **20 % linear absteigend für Tier 2–8**. Die Gewichte lauten `80, 5, 30/7, 25/7, 20/7, 15/7, 10/7, 5/7`. `ServerLuckBoost` gewährt pro Kauf **+1 Luck und +15 Minuten**; aktive Stacks aller verbundenen Spieler werden beim Spawn summiert und auf **+4** gedeckelt. Nur die Gewichte der Tier 2–8 werden mit `(1 + L)` multipliziert, danach wird normiert. Änderungen während eines laufenden Bosses gelten erst für die nächste Runde.
3. **Reward-Tiers:** Maßgeblich ist der tatsächliche persönliche Schadensanteil: **mindestens 10 %** voller Boss-Tier, **5 % bis unter 10 %** −1 Tier, **1 % bis unter 5 %** −2 Tier, **über 0 % bis unter 1 %** −3 Tier, **0 Schaden** kein Reward. Das Minimum bleibt Tier 1. Beispiel: Boss Tier 8 bei 0,1 % Anteil ergibt Reward Tier 5.
4. **Getrennter Rarity-Luck:** `RarityLuckBoost` ist ein separates persönliches Developer Product mit **+1 Rarity-Luck und +15 Minuten pro Kauf**, maximal **+4 aktive eigene Stacks**. Es wirkt nur auf Pet-Rarity, nicht auf den Boss-Ei-Tier. Beim Disconnect werden Pity und persönlicher Rarity-Luck für Offline-Rewards am Pool-Eintrag gesichert.
5. **Genau acht Offers:** `CombatBundle` (+50 % Layer-Break-Coins und +50 % Schaden), `CoinBoost` (+50 % Layer-Break-Coins), `DamageBoost` (+50 % Schaden), `TeamSlotI`, `TeamSlotII`, `AutoTurretMastery`, `ServerLuckBoost` und `RarityLuckBoost`. Bundle und Einzel-Pässe stapeln nicht pro Kategorie; redundante Käufe werden serverseitig abgelehnt. `AutoTurretMastery` erhöht automatischen Schaden **und** Feuerrate von 80 % auf 100 %.
6. **Team-Sockel:** Die Gratis-Freischaltung über **Rebirth 4/6** bleibt. `TeamSlotI` und `TeamSlotII` sind sequenzielle einmalige Developer Products und füllen nur gesperrte Sockel von 9/10. Ist Slot 9 bereits gratis frei, schaltet bereits `TeamSlotI` Slot 10 frei. Alle Store-IDs bleiben **0**, Preise unset; `TeamSlotII` muss später teurer als `TeamSlotI` sein.
7. **Index-Belohnungen:** Die drei ehemaligen Ei-Belohnungen werden zu Coins: `WaterEgg` → **90**, `IceEgg` → **180**, `FireEgg` → **360 Coins**. Damit lauten die Meilensteine `Discover3 = 90 Coins`, `Discover8 = 180 Coins + 2 Gems`, `Discover11 = 860 Coins + 250 Shards + 5 Gems`. Bereits abgelohte Meilensteine werden nicht nachträglich vergütet.
8. **Verträge:** `RemoteSchemas.lua`, `contracts/remotes_and_schemas.md`, Server und Clients verwenden **40 Remotes: 24 eingehend, 24 Guards, 16 ausgehend und 24 Client-Referenzen**. Alte Pending-Reward-Felder bleiben nur optional lesbar, damit die bestehende Outbox alte Einträge genau einmal verarbeiten kann.

### 21.2 Abgrenzung und offene Abnahme

Die alten Offers `StarterPack`, `TeamSlots`, `AutoHatch`, `SuperCannon`, `DoubleCoins`, `DoubleDamage`, `TierShield`, `PityCharm` und `InstantCoreCrack` sind nicht mehr Bestandteil des Stores. Die Implementierungsdetails stehen in [`monetization_v1.md`](monetization_v1.md), [`egg_tiers_v1.md`](egg_tiers_v1.md) und [`gdd_completion_v1.md`](gdd_completion_v1.md).

Nicht als erledigt ausgegeben werden: echte Store-IDs/Robux-Preise und Trial-/Refund-Regeln, echte Roblox-Receipts und Pass-Ownership, DataStore-Migration v6→v7 im produktiven Service, sichtbare HUD-/Shop-Abnahme sowie 1/2/4/8-Spieler-Tests für Lobby-Luck, Damage-Shares, Disconnect/Rejoin und Reward-Idempotenz. Der Owner mergt und veröffentlicht später selbst.

## 22. Sprint-Update – Größere Leaderboards mit einzeiligen Einträgen

### 22.1 Verbindlicher aktueller Stand

Dieser Abschnitt ersetzt die ältere Leaderboard-Darstellung; frühere Sprint-Abschnitte bleiben als Historie erhalten.

1. **Größe:** Die Station misst jetzt **60 × 8 Studs** statt 48 × 8 Studs. `DamageBoard`, `HatchBoard` und `TierBoard` messen jeweils **19 × 18 Studs** statt 15,2 × 12 Studs; die Panel-Fläche wächst damit um **87,5 %**. Die Signs messen **18,2 × 17,2 Studs**, alle SurfaceGuis verwenden **CanvasSize = 2048 × 2048**.
2. **Ein Zeile pro Eintrag:** Die Listenlabels verwenden `TextScaled = true` und **`TextWrapped = false`**. `LeaderboardMath.formatEntries` trennt Datensätze mit genau einem expliziten `\n`; CR/LF in DisplayNames werden zu Leerzeichen normalisiert. Damit entsteht kein automatischer Zeilenumbruch und auch kein ungeplanter Umbruch durch einen Namen.
3. **Layout:** Die orientierte Prüfung bestätigt **2,491070 Studs** minimalen Abstand zwischen Leaderboard und `Player_5_Slot_8`. Eine Breite von 66 Studs wurde verworfen, weil sie diesen Sockel überdecken würde. Andere Stationen, Nature-Deko und der freie Ei-Sektor bleiben unverändert.
4. **Absicherung:** Statisches JSON-Modell und `AssetFactory`-Fallback verwenden identische Maße. `scripts/validate_leaderboard_display.py` prüft Generator, Fallback, Footprint, Shared-Formatierung und die serialisierten Labels im Built-Place und läuft als eigener CI-Step.

### 22.2 Verifikation und offene Sichtabnahme

Aktuell lokal verifiziert: **241 Standalone-Tests**, **122 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.517 erlaubten Warnungen, StyLua und **450 Requires ohne fehlende Referenz**. Der Rojo-Build umfasst **11.132.684 Bytes**; `LEADERBOARD_DISPLAY_OK width=60 depth=8 panel=19x18 canvas=2048 wrapped=false explicit_lines=true built=true` bestätigt den Built-Stand.

Offen bleibt die echte Roblox-Studio-Abnahme mit leeren Listen, einzelnen und acht Einträgen sowie langen DisplayNames auf Desktop, Mobile und Gamepad. Die statische Prüfung ersetzt keine visuelle Kontrolle auf Abschneiden, Lesbarkeit und Blickwinkel.

## 23. Sprint-Update – DPS-Cap für Boss-Eier, Turret-Tempo und DPS-Anzeige

### 23.1 Verbindlicher aktueller Stand

Dieser Abschnitt ersetzt die ältere unbegrenzte Boss-Tier-Auswahl; frühere Sprint-Abschnitte bleiben als Historie erhalten.

1. **Nominale persönliche DPS:** Der Server berechnet manuelle Turret-DPS aus Kaliber-Schaden und FireRate-Cooldown plus die DPS gültiger, freigeschalteter und eindeutig ausgerüsteter Pets. Tier, Rarity, Variante und Overclock sowie permanente Rebirth-/Damage-Boosts fließen ein. Weakspot-, Element-, Armor-Crack-, Shatter- und andere situative oder Team-Boni sind nicht enthalten.
2. **Lobby-Summe und 60-Sekunden-Cap:** Die persönlichen Werte aller Teilnehmer werden summiert. Für jeden Tier wird dieselbe gerundete Gesamt-HP wie bei der Layer-Erzeugung einschließlich Spieler- und Pet-Skalierung berechnet. Nach dem Luck-Roll gilt `spawnTier = min(Roll, höchster Tier mit skalierter HP <= Lobby-DPS × 60 s)`, mindestens Tier 1. Cap und HP werden beim Spawn eingefroren; spätere Equip-, Pass-, Rebirth- und Luck-Änderungen gelten erst für die nächste Runde.
3. **Turret-Tempo:** Basisschaden und gesamte Cooldown-Kurve wurden halbiert. Level 1 lautet jetzt **5 Schaden / 0,4 s = 12,5 DPS**; Cooldown und Schaden bleiben auf jedem Upgrade-Level im gleichen Verhältnis wie zuvor, wodurch die nominale DPS unverändert bleibt. AutoFire und Mastery verwenden dieselbe neue Basis.
4. **HUD und Verträge:** Direkt unter GEMS zeigt ein grünes Panel mit weißem Rahmen die persönliche nominale DPS als **`/sec`**. `StateChanged` enthält zusätzlich `dps`, `lobbyDps`, `dpsTierCap` und `dpsTargetSeconds`; Remote-Schemas und Contracts sind synchron. Es wurden keine neuen Remotes eingeführt.

### 23.2 Absicherung und offene Abnahme

Aktuell lokal verifiziert: **246 Standalone-Tests**, **122 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.528 erlaubten Warnungen, StyLua und **450 Requires ohne fehlende Referenz**. Der Rojo-Build umfasst **11.140.462 Bytes**; `BOSS_EGG_V7_OK ... dps_target=60 ... built=true` bestätigt den Built-Stand.

Die Standalone-Suite prüft die 60-Sekunden-Grenzen, ungültige DPS-Eingaben, konfigurierbare Zielzeit, übereinstimmende Cap-/Layer-HP, gültig ausgerüstete eindeutige Pets und die DPS-Erhaltung auf mehreren Turret-Leveln. `scripts/validate_boss_egg_v7.py` prüft zusätzlich Spawn-, State-, HUD- und Built-Place-Verdrahtung. Offen bleiben das tatsächliche Schussgefühl, die HUD-Lesbarkeit auf Desktop/Mobile/Gamepad sowie echte 1/2/4/8-Spieler-Läufe mit unterschiedlichen DPS-Werten und Änderungen während einer Runde.

## 24. Sprint-Update – Separater Rebirth-Tab und einheitlich englische Spieltexte

### 24.1 Verbindlicher aktueller Stand

Dieser Abschnitt ergänzt die aktuelle UI-Regel, ohne ältere Sprint-Abschnitte nachträglich umzuschreiben.

1. **Index-Tab-Reihenfolge:** Die verbindliche Reihenfolge lautet **PETS → REBIRTH → R1–R10**. Tab 1 (`State = "Collection"`) rendert ausschließlich die persistente Pet-Sammlung. Tab 2 (`State = "Milestones"`) ist immer freigeschaltet und rendert ausschließlich die aktuellen Meilensteine mit dem Hinweis **REBIRTH MILESTONES · CLAIM AGAIN AFTER REBIRTH**. Erst ab Tab 3 rendert der Client mit `rebirth = index - 2` die lesenden R1–R10-Archive. Der frühere Meilenstein-Block unter dem Pets-Inhalt ist entfernt.
2. **Englische Spieltexte:** Alle spielerseitigen Texte verwenden Englisch: HUD, Menüs, Tabs, Tooltips, Quests, Inventar, Fusion Lab, Marketplace, Prompts, Benachrichtigungen, Leaderboards, Config-Namen/-Beschreibungen und statische Welt-Schilder. Einheitliche Begriffe sind unter anderem **Slot / PET SLOTS**, **Inventory**, **Marketplace**, **Fusion Lab**, **Damage**, **Fire Rate**, **Progress**, **Claim / CLAIMED**, **Locked / Unlocked**, **Collection**, **Milestones** und **No entries yet**.
3. **Stabile interne Werte:** Remote-Namen, Reason-Codes, Save-Felder, Migrationen und Spiellogik bleiben unverändert. `Normal` als Quest-Gruppe, `Void` als Element-/Cannon-Evolution, die französischen `Style`-/`ModelName`-IDs und `CannonConfig.EvolutionStages[].Id = "Stahl"` sind keine sichtbaren Übersetzungsziele. Die sichtbaren Egg-Namen lauten dagegen **Common, Rare, Ice, Fire, Magma, Legendary, Mythic und Galaxy**.
4. **Statische Welt:** `assets/blender/create_static_stations.py` enthält die englischen Schilder und Prompts; alle sechs Runtime-Modelle wurden reproduzierbar neu erzeugt. Es wurden keine Remote-Schemas oder Datenfelder geändert.
5. **Qualitätssicherung:** `scripts/validate_english_game_text.py` prüft Lua-String-Literale, Generator-Texte, sichtbare Runtime-JSON-Texte und optional die sichtbaren Texte sowie die Tab-Verdrahtung im Built-Place. CI führt den Validator vor und nach dem Rojo-Build aus. Die aktuellen GDD-/Interface-/Index-Tests und der GDD-Completion-Validator verwenden die englischen Labels; historische Dokumente, `docs/GDD.prev.md` und `tasks/` werden nicht global übersetzt.

Offen bleibt die visuelle Roblox-Studio-Abnahme der längeren englischen Texte, Umbrüche, Tab-Breite und Lesbarkeit auf Desktop, Mobile und Gamepad. Die statischen Prüfungen ersetzen diese Abnahme nicht.

### 24.2 Verifikation des neuen Stands

Aktuell lokal verifiziert: **247 Standalone-Tests**, **122 kompilierte Luau-Dateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.528 erlaubten Warnungen, StyLua und **450 Requires ohne fehlende Referenz**. Remote-Wiring bleibt mit **40 Registry / 24 incoming / 24 Guards / 16 outgoing / 24 Client** grün. `STATIC_STATIONS_OK models=6 index_sockets=53 index_anchors=53` und ein erneuter Hash-Vergleich bestätigen die reproduzierbare Generierung.

Der Rojo-Build umfasst **11.140.981 Bytes**. `ENGLISH_GAME_TEXT_OK lua_strings=6651 generator_strings=401 runtime_strings=22 tabs=PETS,REBIRTH,R1-R10 built_strings=22 built=true` bestätigt Source, Generator, Runtime und Built-Place. `LEADERBOARD_DISPLAY_OK`, `BOSS_EGG_V7_OK` und `GDD_COMPLETION_OK` enden jeweils mit `built=true`; `ANIMAL_SCALING_OK` bestätigt zusätzlich alle 161 Scale-Beziehungen und 3.563 Bones. Die visuelle Studio-/Geräte-Abnahme der englischen Textlängen und des neuen Tab-Layouts bleibt wie in 24.1 ausdrücklich offen.

## 25. Sprint-Update – Mehr Egg-Layer mit stabilem HP- und Reward-Budget

### 25.1 Verbindlicher aktueller Stand

Dieser Abschnitt ersetzt die älteren Layer-Anzahlen und pauschalen Layer-Belohnungen für die aktuelle Runde; frühere Sprint-Abschnitte bleiben als Historie erhalten. Der Owner hat ausdrücklich **„Linear & budgetstabil“** bestätigt.

1. **Layer-Staffel:** Tier 1–8 besitzt jetzt **3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 Layer**. `EggTiers.Tiers[tier].LayerWeights`, `LayerCoinRewards` und `LayerShardRewards` enthalten für jeden Tier genau so viele Einträge. Die Namen `ShellLayer_1` bis `ShellLayer_10` bleiben stabil.
2. **Lineare HP-Verteilung:** Bei `n` Layern erhält Schicht `i` das Gewicht `i / (n × (n + 1) / 2)`. `BossMath.createLayers` rundet kumulativ und weist die letzte Differenz der letzten Schicht zu, damit die gerundeten Einzel-HP exakt die bisherige Gesamt-HP ergeben. `BaseHP`, Spieler-/Pet-Skalierung, DPS-Cap und Gesamt-HP bleiben unverändert.
3. **Aufsteigende Belohnungen:** Coins steigen in jedem Tier streng von Schicht zu Schicht. Shards fallen nicht und erhalten bei jedem Tier mit Shard-Budget auf der letzten Schicht einen streng höheren Wert als auf der vorherigen. Tier 1 bleibt bei 0 Shards. Die bisherigen **Coin- und Shard-Gesamtsummen pro Ei bleiben exakt erhalten**; zusätzliche Layer erhöhen weder Economy noch Gesamt-HP.
4. **Tier 1:** Solo bleiben es **2.400 Gesamt-HP**, jetzt verteilt als **400 / 800 / 1.200 HP**. Die Layer-Belohnung lautet exakt **20 / 40 / 60 Coins** bei weiterhin **120 Coins und 0 Shards insgesamt**.
5. **Bestehende Multiplikatoren:** Greed, Rebirth und Monetarisierung wirken weiterhin auf den jeweiligen Coin-Layer-Break. Shard-Werte werden wie zuvor pro Schicht addiert. Rarity, Pet-Lootpools, Reward-Tiers und sonstige Boss-Regeln ändern sich nicht.
6. **Visuelle Skalierung:** `BossMath.getLayerScale` folgt dem Owner-Feedback zum Matroschka-Prinzip. Tier 1 verwendet **2,5 / 2,4 / 2,3**; sein bisheriger Layer 3 bleibt mit `MinLayerScale = 2.3` das unverändert kleinste Innen-Ei aller Tiers. Der Step beträgt nur noch **0,10**. Jeder höhere Tier fügt genau eine größere Schale außen hinzu; alle bisherigen Größen wandern um einen Index nach innen und enden weiterhin bei 2,3. `BaseLayerCount = 3` und `BaseLayerScale = 2.5` definieren die Tier-1-Ausgangsgröße.
7. **Persistenz und Verträge:** `GameConfig.Version` bleibt **7**. Es sind keine Save-Migration und keine Remote-Schema-Änderung erforderlich. Alle spielerseitigen Texte bleiben Englisch; interne IDs und Save-Felder bleiben stabil.

| Tier | Layer | BaseHP unverändert | Coins pro Layer | Shards pro Layer | Coins gesamt | Shards gesamt |
| ---: | ---: | ---: | --- | --- | ---: | ---: |
| 1 | 3 | 240 | 20 / 40 / 60 | 0 / 0 / 0 | 120 | 0 |
| 2 | 4 | 600 | 27 / 54 / 81 / 108 | 0 / 0 / 1 / 2 | 270 | 3 |
| 3 | 5 | 1.500 | 48 / 96 / 144 / 192 / 240 | 0 / 1 / 2 / 2 / 3 | 720 | 8 |
| 4 | 6 | 3.600 | 86 / 171 / 257 / 343 / 429 / 514 | 1 / 2 / 3 / 4 / 4 / 6 | 1.800 | 20 |
| 5 | 7 | 8.000 | 134 / 268 / 402 / 535 / 669 / 804 / 938 | 1 / 3 / 4 / 6 / 7 / 9 / 10 | 3.750 | 40 |
| 6 | 8 | 16.000 | 208 / 417 / 625 / 833 / 1.042 / 1.250 / 1.458 / 1.667 | 2 / 4 / 7 / 9 / 11 / 13 / 16 / 18 | 7.500 | 80 |
| 7 | 9 | 32.000 | 333 / 667 / 1.000 / 1.333 / 1.667 / 2.000 / 2.333 / 2.667 / 3.000 | 4 / 7 / 11 / 14 / 18 / 21 / 25 / 28 / 32 | 15.000 | 160 |
| 8 | 10 | 64.000 | 545 / 1.091 / 1.636 / 2.182 / 2.727 / 3.273 / 3.818 / 4.364 / 4.909 / 5.455 | 6 / 12 / 17 / 23 / 29 / 35 / 41 / 47 / 52 / 58 | 30.000 | 320 |

`LayerElements` besitzt weiterhin fünf Einträge; höhere Layer verwenden den bestehenden `Neutral`-Fallback. ShellBreaker wirkt unverändert nur auf Layern 1 und 2. Die vollständige Asset- und Reward-Referenz steht in [`egg_tiers_v1.md`](egg_tiers_v1.md).

### 25.2 Verifikation und offene Abnahme

Aktuell lokal verifiziert: **248 Standalone-Tests**, **122 kompilierte Luau-Dateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.528 erlaubten Warnungen, StyLua und **450 Requires ohne fehlende Referenz**. Remote-Wiring bleibt mit **40 Registry / 24 incoming / 24 Guards / 16 outgoing / 24 Client** grün.

`tests/EggTiers.spec.lua` sichert Layer-Anzahlen, lineare HP-Gewichte, streng steigende Coins, nicht fallende Shards, Final-Shard-Boni sowie die unveränderten Coin-/Shard-Budgets und exakt **20 / 40 / 60** für Tier 1. `tests/BossMath.spec.lua` prüft **400 / 800 / 1.200 HP**, das gemeinsame Innen-Ei und dass jeder höhere Tier alle bisherigen Skalen um einen Index nach innen übernimmt und genau eine äußere Schale ergänzt. `scripts/validate_boss_egg_v7.py` bestätigt dieselben Werte numerisch sowie Server- und Built-Place-Verdrahtung: `BOSS_EGG_V9_OK ... layers=3-10 budgets=preserved built=true`.

Der Rojo-Build umfasst **11.144.059 Bytes**. `ENGLISH_GAME_TEXT_OK`, `LEADERBOARD_DISPLAY_OK`, `BOSS_EGG_V7_OK`, `GDD_COMPLETION_OK` und `ANIMAL_SCALING_OK` enden jeweils mit `built=true`. Offen bleiben die visuelle Roblox-Studio-Abnahme aller bis zu zehn Schalen, ihre Matroschka-Skalierung und Weakspots, VFX, Performance auf Desktop/Mobile sowie das tatsächliche Belohnungsgefühl und echte Mehrspieler-Läufe.

## 26. Sprint-Update – Owner-Reference-UI mit Glossy-Cartoon-Stil

### 26.1 Verbindlicher aktueller Stand

Dieser Abschnitt definiert die aktuelle Präsentation auf Grundlage der drei Owner-Referenzbilder und der anschließenden detaillierten Style-Spezifikation. Frühere Sprint-Abschnitte bleiben als Historie erhalten. Die Beispiel-Spielwerte der KI-Bilder werden nicht übernommen: DataStore **v7**, Fusions-, Trait-, Rarity-, Recycling-, Store- und Reward-Regeln, englische Spieltexte, Remote-Schemas und Server-Guards bleiben unverändert.

1. **Theme und Layer:** `src/shared/UIThemeConfig.lua` enthält die exakten Owner-RGB-Werte. DarkWindow verläuft von **48/56/115** zu **28/33/74**, PrimaryBlue von **65/165/255** zu **28/105/225**; ActionGreen, ActionGold, ActionPurple, ActionRed und LockedGrey verwenden ebenfalls die bestätigten Werte. `UIStyleClient` erzeugt BottomBevel mit 5 Pixeln Offset, UICorner 18/12/10 beziehungsweise Pill 0.5, äußere Rahmen, 2 Pixel weiße Gloss-Strokes mit 0.25 Transparency und TopHighlights mit 0.92 × 0.22 bei 0.78 Transparency.
2. **Typografie:** Titel und Button-Labels verwenden **FredokaOne**, Zahlen und Stats **GothamBlack**, Fließtext Gotham. Textkonturen verwenden **15/18/38** mit 2 Pixeln bei Titeln, 1.5 Pixeln bei übrigen Texten und 1.25 Pixeln bei Buttons. Tabs verwenden weiße beziehungsweise helle Eisblaue Schrift, `TextScaled`, 9–14 Pixel und eine 1-Pixel-Kontur, damit kleine Labels nicht von der Outline überdeckt werden. Der vorhandene Cyan-Gamepad-Fokus adressiert weiterhin `ReferenceOuterStroke`.
3. **Dynamische Zustände:** Buttons und Frames aktualisieren ihren `UIGradient`, wenn sich die Hintergrundfarbe ändert. Dadurch überdeckt ein alter Gradient keine Auswahl-, Sperr-, Bereit- oder Bestätigungsfarbe mehr. Die bereite Fusions-Hauptaktion verwendet ActionGold; die finale Rebirth-Bestätigung ActionRed.
4. **HUD:** Die linke Navigation besteht aus vier **76 × 76 Pixel** Buttons mit **10 Pixeln** Abstand und **16 Pixeln** Außenabstand. Icons belegen 70 % und Labels die unteren 30 %. Coins und Gems sind Pills mit überstehenden Icons und grünen Plus-Buttons, die ausschließlich den vorhandenen Shop öffnen. Die persönliche DPS-Pill bleibt direkt darunter. Der Boss-Balken besitzt Sparkles, eine zentrierte Layer-Pill, pinken HP-Verlauf und einzeilige Stats.
5. **Fenster und Karten:** Zentrale Fenster verwenden einen 52 Pixel hohen Floating-Header mit −18 Pixeln Offset und einen runden 44 Pixel großen roten Close-Button. Pet-Listen verwenden quadratische Rarity-Karten mit Header, Variant-/Trait-Badges und Info-Leiste. Der Shop verwendet ein zweispaltiges Grid; Fusion trennt Inventar-Grid und vertikale Slots; Rebirth verwendet rote Reset- und grüne Keep-Karten.
6. **Icons:** `UIAssetClient` erzeugt **28 eindeutige prozedurale Icons mit 128 × 128 Pixeln** über `AssetService:CreateEditableImage`, Draw-Methoden und `Content.fromObject`. Aliase für Upgrades und Offers lösen auf kanonische Drawer auf. Da Roblox EditableImage in veröffentlichten Spielen standardmäßig blockiert, folgen acht verifizierte Berry-`PackFallbacks` und für alle 28 Namen konfigurierte sichtbare `GlyphFallbacks`. Close verwendet bei Blockierung direkt `×`; die prozedurale Zuweisung erfolgt nur über `ImageContent`, ohne anschließendes Leeren von `Image`. Es werden keine neuen Asset-IDs erfunden, keine Uploads durchgeführt und keine Referenzpixel kopiert.
7. **Animal-Portraits:** `UIPetCardClient` clont vorhandene Animal-Templates in ViewportFrames mit WorldModel und eigener Kamera. Variante und prozedurale Tints kommen aus `AnimalVariants`; Rarity, DPS, Trait und Equip-Status aus dem Server-Snapshot. Particles und PointLights werden nur in UI-Portraits deaktiviert, nicht an Welt-Pets. Legacy- und undiscovered Einträge verwenden Paw- beziehungsweise `?`-Fallbacks.
8. **Abgrenzung:** Die Umsetzung ändert keine Serverdateien oder Remote-Schemas. Sie ersetzt keine echte EditableImage-, Layout-, Viewport- oder Performance-Abnahme in Roblox Studio. Die vollständige Style-Referenz steht in [`reference_ui_v1.md`](reference_ui_v1.md).

### 26.2 Verifikation und offene Abnahme

Aktuell lokal verifiziert: **255 Standalone-Tests**, **125 kompilierte Luau-Dateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.685 erlaubten Warnungen, StyLua grün und **467 Requires ohne fehlende Referenz**. Remote-Wiring bleibt mit **40 Registry / 24 incoming / 24 Guards / 16 outgoing / 24 Client** grün. `tests/UIThemeConfig.spec.lua` prüft die exakten Theme-Werte und Navigationsmaße; `tests/UIAssetConfig.spec.lua` sichert 28 eindeutige Icons, ihre Aliase und vollständige Glyph-Fallbacks.

`scripts/validate_reference_ui.py` prüft Theme, Style-Layer, Drawer- und Glyph-Vollständigkeit, Fallback-IDs, Tab-Lesbarkeit, Screen-Integrationen und optional den Built-Place. CI führt ihn vor und nach dem Rojo-Build aus. Der aktuelle Build umfasst **11.208.681 Bytes**; `REFERENCE_UI_OK version=1 colors=exact icons=28 navigation=76x76 grids=inventory,fusion,shop,recycle headers=floating built=true` sowie `ENGLISH_GAME_TEXT_OK`, `LEADERBOARD_DISPLAY_OK`, `BOSS_EGG_V7_OK` und `GDD_COMPLETION_OK` mit `built=true` bestätigen denselben Kandidaten; `ANIMAL_SCALING_OK` läuft zusätzlich erfolgreich gegen diesen Built-Place.

Offen bleiben die echte EditableImage-Darstellung auf der verwendeten Roblox-Version, Icon-Erkennbarkeit, FredokaOne-Textmetriken, Bevel-/ZIndex-Verhalten, Floating-Header-Überlappungen, Grid- und Scroll-Layouts auf Desktop/Mobile/Gamepad, Viewport-Kamerawinkel sowie Instance Count, Speicher und FPS mit großen Inventaren und mehreren Spielern. Statische und Built-Place-Prüfungen ersetzen diese visuelle und performancebezogene Abnahme nicht.

## 27. Sprint-Update – Viewport-sichere Fenster, lesbare Tabs und stabile Quest-Rahmen

### 27.1 Verbindlicher aktueller Stand

Dieser Abschnitt antwortet auf die Owner-Screenshots zu abgeschnittenen Fenstern, schlecht lesbaren Tabs und flackernden Rahmen. Ältere Sprint-Abschnitte bleiben als Historie erhalten.

1. **Viewport-Clamps:** `InterfaceShellMath.getPanelSize` begrenzt Breite und Höhe auf Viewport, bisherige Maximalgröße und feste Reserven: **16 Pixel pro Seite, 30 Pixel oben und 12 Pixel unten**. Der Mittelpunkt erhält **9 Pixel Y-Offset**. Damit bleiben Floating-Header, Close-Button und BottomBevel innerhalb des Screens. `UIStyleClient.fitPanelToViewport` setzt absolute Pixelmaße und reagiert auf `ViewportSize`-Änderungen. Angemeldet sind Bag, Index, Quests, Marketplace, Fusion, Pet-Items, Recycling, Rebirth und Options. Bag besitzt wieder die erforderlichen Namen `Title` und `Close`.
2. **Lesbare Buttons und Tabs:** Auf TextButtons sind die zusätzliche kontextuelle Text-Stroke und das TopHighlight deaktiviert. Der roblox-eigene `TextStroke` mit 0,20–0,25 Transparency übernimmt die Kontur. Tabs verwenden weiße beziehungsweise helle Eisblaue Schrift, `TextScaled` und 9–14 Pixel; inaktive Marketplace-Tabs bleiben hell.
3. **Entkoppelte Fokus-Rahmen:** `MenuInputClient` verändert `ReferenceOuterStroke` nicht mehr. Der Cyan-Fokus liegt in einem eigenen `SelectionFocusStroke` und erscheint nur bei `UserInputService.GamepadEnabled = true`. Theme-, Hover- und Fokus-Darstellung überschreiben dadurch nicht mehr dieselbe Umrandung.
4. **Quest-Pushes statt Dauer-Polling:** `QuestService.notifyChanged` sendet nach tatsächlichem Hatch-/Discovery-, Layer-, Fusions- oder Rebirth-Fortschritt einen frischen `QuestChanged`-Snapshot. Der Client lädt beim Öffnen einmal über `RequestQuests` und baut die Liste nicht mehr bei jedem allgemeinen `StateChanged` neu auf. Remote-Namen, Payload-Schemas, Claims und serverseitige Autorität bleiben unverändert.
5. **Absicherung:** `tests/InterfaceShellMath.spec.lua` prüft normale, kleine und ungültige Viewports sowie die Reserven. `scripts/validate_reference_ui.py` prüft Panel-Anmeldungen, Fokus-Trennung, Bag-Namen und die Quest-Push-Verdrahtung in Source und Built-Place.

### 27.2 Verifikation und offene Abnahme

Aktuell lokal verifiziert: **257 Standalone-Tests**, **125 kompilierte Luau-Dateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.694 erlaubten Warnungen, StyLua grün und **471 Requires ohne fehlende Referenz**. Remote-Wiring bleibt mit **40 Registry / 24 incoming / 24 Guards / 16 outgoing / 24 Client** grün.

Der Rojo-Build umfasst **11.213.283 Bytes**. `REFERENCE_UI_OK ... built=true`, `ENGLISH_GAME_TEXT_OK ... built=true`, `LEADERBOARD_DISPLAY_OK ... built=true`, `BOSS_EGG_V7_OK ... built=true` und `GDD_COMPLETION_OK ... built=true` bestätigen denselben Kandidaten; `ANIMAL_SCALING_OK` läuft zusätzlich erfolgreich gegen diesen Built-Place.

Offen bleibt die echte Studio-/Geräte-Abnahme der Fensterränder auf unterschiedlichen Viewports, der Tab-Lesbarkeit sowie der Rahmenstabilität während Boss-Schaden, Quest-Pushes und Gamepad-Wechseln. Statische Prüfungen und Screenshots ersetzen diese Laufzeitabnahme nicht.

## 28. Sprint-Update – Combo-abhängige Ei-Rotation und Weakspot-Damage

### 28.1 Verbindlicher aktueller Stand

Dieser Abschnitt ersetzt für die aktuelle Runde die frühere konstante Boss-Rotation. DataStore **v7**, Rewards, Rarity, Fusion, Traits, Remote-Anzahl und übrige Server-Guards bleiben unverändert.

1. **Owner-bestätigte Formeln:** Die Basis beträgt **25°/s** (`math.rad(25)`). Pro Combo steigt das Spin-Ziel um **8 %** auf höchstens **3,5×**: `min(1 + 0.08 × Combo, 3.5)`. Der Damage-Faktor steigt um **12,5 %** auf höchstens **3,5×**: `min(1 + 0.125 × Combo, 3.5)`. Bei Combo 14 sind das 2,12× Spin und 2,75× Damage; das HUD rundet auf 2,1× SPIN und 2,8× DMG.
2. **Manueller Scope:** Nur manuelle Cannon-Treffer auf einen der fünf aktiven Weakspots erhöhen die persönliche Combo und refreshen ihren Timer. Alle manuellen Cannon-Schüsse desselben Spielers erhalten während der aktiven Combo den Damage-Faktor. Auto- und Pet-Schüsse bauen keine Combo auf, refreshen keinen Timer und erhalten keinen Combo-Damage. Der treffende Weakspot-Schuss erhöht die Combo vor seiner eigenen Damage-Berechnung.
3. **Reset und Multiplayer:** Ohne manuellen Weakspot-Treffer läuft die Combo nach **3 Sekunden** ab. Damage und Timer bleiben persönlich; die höchste aktive Combo aller verbundenen Spieler steuert die gemeinsame Rotation. Disconnect entfernt den eigenen Eintrag, ein Layer-Wechsel erhält eine noch aktive Combo, finaler Hatch und neuer Zyklus leeren alle Einträge.
4. **Genau eine Rotation:** Das vorhandene `rotateBoss`-Heartbeat in `HatchPoolService` wurde erweitert, nicht durch ein Zweitskript ersetzt. Es glättet mit `alpha = 1 - exp(-10 × deltaTime)` und `math.lerp`, begrenzt deltaTime auf 0–0,25 Sekunden und schreibt weiterhin genau einmal den Modell-Pivot. `EggBoss.ComboSpeedMult` repliziert den geglätteten Ist-Wert. Layer, Armor und Weakspots rotieren als Kinder mit; es gibt keine separate Zusatzrotation.
5. **HUD und VFX:** Das Turret-HUD zeigt `COMBO × n · DMG · ⚡ SPIN` und einen lokal weiterlaufenden **COMBO TIMER** in einer kompakten Bottom-Pill bei **0,96 Viewport-Höhe**, **42 % Breite und 68 Pixeln Höhe**. Gold-Orange-Violett-Verlauf, 2,5-Pixel-Goldrahmen, BottomBevel, weiße FredokaOne-Schrift und segmentierter Timer-Balken entsprechen der Referenz. Die Pill ist auch bei **Combo x0** sichtbar und erscheint beim Betreten des Turrets mit einem Pop-Tween. Strikt über **1,2× Spin** zeigen nur der aktuelle Layer zwei goldene `ComboSpeedSegment`-Ringe und `ComboSpeedTrails`; der Audio-Loop bleibt bei **2,0×**.
6. **Pet-Ziele:** `BossMath.getPetTargetOffset` begrenzt die lokale Y-Komponente auf **−1/6 bis −1/2 der Layer-Höhe**. Pet-Projektile treffen dadurch das untere Ei-Drittel und folgen über `layerCFrame` weiterhin der rotierenden Schale.
7. **Verträge:** `StateSnapshot` erhält `combo`, `lobbyCombo`, `comboDamageMultiplier`, `comboSpinMultiplier`, `comboTimeRemaining` sowie optional **0–5 aktive** `weakspotPositions` und den Layer-skalierten `weakspotRadius`. `RemoteSchemas.lua`, `contracts/remotes_and_schemas.md`, Server und Client sind synchron; es gibt weiterhin **40 Remotes** und keine Client-Autorität.
8. **Audio konfiguriert:** `RotationSoundId = "rbxassetid://141268701"` verwendet den vom Owner angehörten **Engine Loop** von iiSiv; `PowerDownSoundId = "rbxassetid://162611968"` verwendet **PowerDown** von FlyScript. Der Loop startet ab 2,0× und folgt mit `PlaybackSpeed`, Power-Down ertönt beim Verlust der letzten Lobby-Combo. Herkunft, Rechtehinweise und Credits sind in `docs/THIRD_PARTY_NOTICES.md` dokumentiert; die echte Studio-/Geräte-Audioabnahme bleibt offen.

Die vollständige Regel-, Integrations- und QA-Referenz steht in [`combo_rotation_v1.md`](combo_rotation_v1.md).

### 28.2 Verifikation und offene Abnahme

`tests/ComboMath.spec.lua`, die erweiterten BossMath-/RemoteSchemas-Tests und beide Test-Registries sichern Formeln, Caps, Reset, Lobby-Maximum, Disconnect, Glättung, Damage-Scope, HUD-Text, untere Pet-Ziele und State-Grenzen. `scripts/validate_combo_rotation.py` prüft Source und Built-Place einschließlich genau einem Heartbeat/Pivot, manuelm Scope, VFX/HUD/Schema und die freigegebenen Nicht-PSE-Audio-IDs; CI führt ihn vor und nach dem Rojo-Build aus. Die aktuellen Messwerte und der exakte CI-Lauf werden in `README.md` und der PR-Beschreibung geführt.

Offen bleiben die echte Roblox-Studio-/Geräte-Abnahme von Rotation und Weakspot-Treffen, Partikel-Dichte, Textmetriken, FPS/Speicher, tatsächlicher Audio-Wiedergabe und Mix sowie echte 1/2/4/8-Spieler-Läufe mit Reset, Layer-Wechsel und Disconnect. Statische Tests und der Rojo-Build ersetzen diese Abnahme nicht.

### 28.3 Turret-Schusssound

Der Owner hat nach ausdrücklichem Hinweis auf das Reupload-Risiko **`rbxassetid://134876319507428`** für **Short laser gun shot** ausgewählt. `CannonService` startet den nicht loopenden Sound erst nach dem gemeinsamen `shotAccepted`-Abschluss aus `recordShot` oder dem regelkonformen `recordArmorBlock`. Manuelle und automatische Cannon-Schüsse verwenden denselben Pfad; abgelehnte Versuche und Pet-Schüsse bleiben stumm. Pro `Cannon_Muzzle` wird höchstens ein `CannonShotSound` wiederverwendet, bei acht Spielern also maximal acht Instanzen. Lautstärke **0,30**, Reichweite **150 Studs**, Fail-Safe-Protokollierung und Cleanup über die Spielerstation sind konfiguriert. Remotes, Remote-Schemas und DataStore v7 bleiben unverändert.

`tests/CannonConfig.spec.lua` und `scripts/validate_cannon_audio.py` sichern Config, akzeptierten Schuss-Scope, beide Feuerpfade, Wiederverwendung und Built-Place. Herkunft, Mixkit-Lizenz, Credits und das ausdrücklich vom Owner akzeptierte Reupload-Risiko stehen in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md); Details und offene Studio-/Geräte-/Mehrspieler-Abnahme in [`cannon_audio_v1.md`](cannon_audio_v1.md).

### 28.4 Sichtbare Weakspots, Armor und Crit-Feedback

Jeder Layer besitzt **fünf echte manuelle Weakspots** in der Äquator-Zone bei **25–75 % der lokalen Ei-Höhe**. Nach dem **zweiten Treffer oder nach 8 Sekunden** verschwindet ein Weakspot global für **0,65 Sekunden** und erscheint über `AssetFactory.relocateWeakspot` nach einem echten Oberflächen-Raycast an einer freien anderen der zwölf Directions wieder; `WeakspotMath` wählt die Position mit maximalem Abstand zu anderen aktiven Zielen, und Layer-/Ei-Wechsel setzen Zähler und Countdown zurück. Goldene SurfaceGui-Fadenkreuze sind um **45 % vergrößert**, besitzen eine runde Goldfüllung mit **0,65 Transparency**, 4–6-px-Linien, Gold-Weiß-Glow sowie einen inneren 8-Sekunden-Timer und liegen **0,05 Welt-Studs** über der Raycast-Oberfläche. `weakspotPosition` bleibt für ältere Clients die erste aktive Position; `weakspotPositions` und `weakspotTimesRemaining` replizieren **0–5 aktive** Ziele beziehungsweise fünf Restzeiten. Acht ebenfalls halbierte, **0,008 native Studs** dünne `ArmorPlate`-Schuppen ohne separaten Bevel sind vorbereitet; sichtbar und treffbar sind **min(3 + höchste aktive Lobby-Combo, 8)**. Ein validierter Cannon-Treffer auf aktive Armor verursacht **0 Schaden**, zeigt **BLOCKED** und löscht die persönliche Combo. `recordArmorBlock` prüft die Plattengeometrie erneut serverseitig; Pet-Schüsse und Rewards bleiben unverändert. Bestätigte Weakspot-Treffer zeigen goldene **CRIT!**-Popups mit Tausendertrennung und `CritBurst` über den vorhandenen Damage-Number-Pool.

`scripts/validate_boss_visuals.py` sichert diese Regeln sowie Bottom-Combo-Pill mit sichtbarer x0-Anzeige, Pop-Tween, Zwei-Treffer-Respawns, Combo-Stufen von 3–8 Armor-Platten, Crit-Feedback und 1,2×-Speed-Ringe in Source und Built-Place. Details stehen in [`combo_rotation_v1.md`](combo_rotation_v1.md) und [`contracts/asset_anchors.md`](../contracts/asset_anchors.md). Die echte Okklusion, Lesbarkeit, Treffergefühl, Instance Count und Mehrspieler-Wirkung bleiben Studio-/Geräte-QA.

### 28.5 Spawn-Sperren für Weakspots und Armor

Weakspot-Zentren spawnen ausschließlich bei **25–75 % der lokalen Ei-Höhe**; `WeakspotEquatorHalfBandFraction = 0.25` begrenzt sie auf **|Y| ≤ 0,25 × gesamte Ei-Höhe**. Die Kandidatenvorauswahl verwendet `BossMath.getWeakspotSpawnSurface`, der finale Spawn und jede Relocation zusätzlich einen Workspace-Raycast mit echter Treffernormale. Armor behält separat die zuvor vereinbarte Sperre der oberen und unteren **10 %** über `SpawnCapExclusionFraction = 0.1`, `BossMath.getSpawnSurface` und `AssetFactory.surfaceFrame`. Alle zwölf Weakspot- und acht Armor-Richtungen bleiben mit ihren Mindestabständen erhalten.

Der Fail-safe reaktiviert nach drei fehlgeschlagenen Versuchen nur eine gültige aktuelle Position; eine Kap-Position bleibt inaktiv. Tests prüfen die exakte Grenze, beide Ei-Geometrien und das Überspringen von Kap-Kandidaten. `scripts/validate_boss_visuals.py` rechnet die Sperre und Abstände in Source und Built-Place nach. Die Regel gilt in lokalen Layer-Koordinaten und rotiert mit dem Ei; die tatsächliche Sichtbarkeit bleibt Studio-/Geräte-QA.

### 28.6 Aktuelle Weakspot-Optik, Äquator-Raycasts und 8-Sekunden-Lebensdauer

Dieser Abschnitt ersetzt für Weakspots die früheren Größen-, Lift- und Höhenwerte aus 28.4 und 28.5; Armor bleibt unverändert.

1. **Optik und Größe:** `WeakspotVisualScale = 1.45` und `WeakspotNativeRadius = 0.4` vergrößern Durchmesser und Trefferradius um 45 %. Die nativen Träger messen 0,6525 × 0,6525 × 0,004 Studs. Ringe und Striche verwenden 4–6 px. Eine runde Goldfüllung mit **0,65 Transparency**, konzentrische Glow-Ebenen in **Color3.fromRGB(255, 235, 110)** und ein Core-Glow erzeugen die neue Optik. `AlwaysOnTop = false` bleibt Pflicht.
2. **Äquator und Oberfläche:** `WeakspotEquatorHalfBandFraction = 0.25` beschränkt Zentren auf **25–75 % der lokalen Ei-Höhe** (**|Y| ≤ 0,25 × Gesamthöhe**). Nach Scaling und Workspace-Parenting ermittelt ein Include-Raycast von außen zum Shell-Mittelpunkt die echte `RaycastResult.Position` und `RaycastResult.Normal`. Visual und Anker verwenden **0,05 Welt-Studs** Lift und exakt `CFrame.lookAt(hitPos + hitNormal * 0.05, hitPos + hitNormal)`; Relocations nutzen denselben Pfad.
3. **Countdown:** `WeakspotLifetime = 8` läuft nur auf dem aktiven Layer. Zweiter Treffer oder 0 Sekunden starten den 0,65-Sekunden-Respawn; Layer-Aktivierung und erfolgreicher Respawn setzen frische 8 Sekunden. `weakspotTimesRemaining` repliziert fest fünf Werte von 0–8 ohne neues Remote. Der innere `WeakspotLifetimeRing` interpoliert klientseitig, der äußere Combo-Timer bleibt getrennt.
4. **Animation:** Back/Out-Pop über 0,35 Sekunden ab 5 % Größe, 3,5-%-Puls bei 3 rad/s sowie weißer Hit-Flash und Scale-out auf das 1,35-Fache über 0,18 Sekunden. Der Server sperrt den zweiten Treffer sofort logisch; das vorhandene CRIT!-Popup bleibt unverändert.

`tests/BossMath.spec.lua`, `tests/WeakspotMath.spec.lua`, `tests/WeakspotVisualMath.spec.lua` und `tests/RemoteSchemas.spec.lua` sichern Grenzen, Countdown, Puls und Schema. `scripts/validate_weakspot_presentation.py` prüft Source und Built-Place; Details und offene Studio-/Geräte-QA stehen in [`weakspot_presentation_v1.md`](weakspot_presentation_v1.md).

## 29. Sprint-Update – Sequenzielle Hintergrundmusik

### 29.1 Verbindlicher aktueller Stand

Der Owner hat **[Marimba Street Celebrations](https://create.roblox.com/store/asset/129345637953330/Marimba-Street-Celebrations)** (`129345637953330`) und **[Marimba Sunshine](https://create.roblox.com/store/asset/86098854099019/Marimba-Sunshine)** (`86098854099019`) als Hintergrundmusik ausgewählt. `GameConfig.Music` enthält beide URIs in dieser Reihenfolge und `Volume = 0.35`.

`MusicClient` wird einmal über den optionalen Client-`InitGuard` gestartet und erzeugt pro Track einen nicht loopenden `Sound` unter dem klientseitigen `SoundService`. Das natürliche `Ended`-Event des ersten Tracks startet den zweiten; das `Ended`-Event des zweiten springt über `MusicMath.getNextIndex` wieder zum ersten. Die Sequenz lautet daher **Street Celebrations → Sunshine → Street Celebrations → …**. Vor jedem Wechsel werden die anderen Musik-Sounds gestoppt, die Startposition auf 0 gesetzt und veraltete Events über `currentIndex` verworfen. Menüs und State-Updates lösen keinen Neustart aus.

Es gibt **kein neues Remote**, kein Server-Audio und keinen Timer, der Tracks abschneidet. Remote-Schemas, DataStore v7, Combo-Audio und Turret-Schusssound bleiben unverändert. Die Rechte der beiden Assets wurden nicht unabhängig verifiziert und müssen vor einer Veröffentlichung erneut geprüft werden; es wurden keine Audiodateien heruntergeladen, umcodiert oder hochgeladen.

`tests/MusicMath.spec.lua` sichert IDs, Reihenfolge, Lautstärke, Wrap-around und ungültige Eingaben in beiden Testregistries. `scripts/validate_music.py` prüft Source und Built-Place auf die `Ended`-Kette, nicht loopende Sounds, Client-only-Initialisierung, fehlende Remotes und Dokumentation; CI führt ihn vor und nach dem Rojo-Build aus. Details und offene Abnahme stehen in [`background_music_v1.md`](background_music_v1.md) und [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md). Aktuell lokal verifiziert sind **295 Standalone-Tests**, **135 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors**, StyLua, **500 Requires ohne fehlende Referenz**, unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.314.636 Bytes**; `MUSIC_OK ... built=true` und alle bisherigen Built-Place-Validatoren sind grün. Tatsächliche Wiedergabe, Lautstärke, Übergänge, Loop und Mix bleiben Roblox-Studio-/Geräte-QA.

## 30. Sprint-Update – UI-Kontrast, Animal-Portraits und sichtbare Fenstergrenzen

### 30.1 Verbindlicher aktueller Stand

Dieser Abschnitt antwortet auf die neuen Owner-Screenshots zu PET BAG, PET INDEX und QUESTS. Die älteren Sprint-Abschnitte bleiben als Historie erhalten; Server-Logik, Remote-Schemas, DataStore v7, Quest-Regeln und Welt-Pet-Skalierung werden nicht geändert.

1. **Lesbare dynamische Beschriftungen:** `UIStyleClient` setzt Button-Labels auf weiße, nicht transparente Schrift mit dunkler Kontur. Tabs und `Claim_`-Buttons verwenden einzeiligen skalierten Text; Tabs erlauben 9–18 Pixel, Claim-/Locked-Buttons 9–14 Pixel. `refreshTextContrast` läuft nach den dynamischen Updates in Bag, Index, Quests, Marketplace und Fusion sowie nach jedem gerenderten Tree. Dadurch überschreiben spätere Status-Updates die Lesbarkeit nicht wieder.
2. **Sichtbare Fenstergrenzen:** `InterfaceShellMath.PanelViewport` reserviert 16 Pixel seitlich, 40 Pixel oben und 20 Pixel unten bei 10 Pixel Y-Mittelpunkt-Offset. `getVisibleViewportDimension` wählt pro Achse die kleinere gültige positive Dimension aus `Camera.ViewportSize` und `ScreenGui.AbsoluteSize`; `fitPanelToViewport` reagiert auf beide Signale. Floating-Header, Close-Button, Footer und BottomBevel bleiben dadurch auch bei abweichenden Studio-Dock-/Kamera-Maßen innerhalb des sichtbaren Bereichs.
3. **Erkennbare UI-Portraits:** Ausschließlich die klientseitigen `UIPetCardClient`-Klone verwenden `ColorMapOnly`: vorhandene `ColorMapContent` wird auf `MeshPart.TextureContent` übertragen, die PBR-SurfaceAppearance im Klon entfernt und das Mesh auf `SmoothPlastic` mit vorhandenem prozeduralem Tint normalisiert. Weißes Ambient-/LightColor, `LightEnergy = 1.25`, normalisierte Lichtrichtung und ein dunkler Portrait-Hintergrund verbessern die Darstellung. Particles, PointLights und VFX-Hilfsgeometrie werden nur im UI-Portrait deaktiviert beziehungsweise transparent. Original-Templates, Welt-Pets und deren VFX bleiben unverändert; es werden keine Animation-Tracks oder neuen Asset-IDs behauptet.

### 30.2 Verifikation und offene Abnahme

Lokal verifiziert sind **297 Standalone-Tests**, **135 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.936 erlaubten Warnungen und 0 Parse Errors, StyLua, **500 Requires ohne fehlende Referenz**, unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.318.228 Bytes**. `tests/InterfaceShellMath.spec.lua` prüft die neuen Reserven, kurze Viewports und abweichende Kamera-/GUI-Dimensionen. `scripts/validate_reference_ui.py` prüft Kontrast-, Portrait- und Dual-Viewport-Verträge in Source und Built-Place; alle bisherigen Built-Place-Validatoren bleiben grün.

Roblox Studio und physische Geräte sind in der Linux-Sandbox nicht verfügbar. Die tatsächliche visuelle Abnahme der drei Screenshots, Textmetriken, ZIndex-/Bevel-Darstellung, ColorMap-Darstellung auf der verwendeten Roblox-Version, Scroll-Positionen und Fenstergrenzen auf Desktop/Mobile/Gamepad bleibt ausdrücklich offen. Statische Tests und der Rojo-Build beweisen keine finale visuelle Qualität.

## 31. Sprint-Update – Armor-Platten mit Weakspot-Feedbackoptik

### 31.1 Verbindlicher aktueller Stand

Die grafischen Weakspot-Verbesserungen werden auf Owner-Wunsch nun auch für die Armor-Platten übernommen. Die Platten behalten ihre eigene Metall-/Hazard-Identität; Weakspot-Fadenkreuze und Lifetime-Timer werden nicht kopiert. Server-Regeln, Remote-Schemas, DataStore v7 und die zuvor vereinbarte 10-%-Kappensperre bleiben unverändert.

1. **Neue Armor-GUI:** `AssetFactory.createArmorGui` ergänzt drei Gold-Weiß-Glow-Ebenen in **255/235/110**, eine dunkle Metallfläche, einen **6 px** Außenrahmen, einen **3 px** Innenrahmen, Armor-Core, verstärkte Nieten und die vorhandenen Warnstreifen. `AlwaysOnTop = false` und `ZOffset = 0` bleiben erhalten.
2. **Getrennte Skalierung:** `ArmorPresentationScale = 1.45` und der klientseitige `ArmorPulseScale` liegen auf verschachtelten Frames. Der Spawn-Pop dauert **0,35 Sekunden**, der Puls verwendet **0,035 Amplitude bei 3 rad/s**. Ein bestätigter Block erzeugt einen **0,18-sekündigen** Hit auf **1,35×**, einen weißen Flash und eine **0,22-sekündige** Rückführung. Generation-Tokens und Tween-Cancellation verhindern veraltete Animationen.
3. **Unveränderte Trefferlogik:** Die logischen Trefferboxen bleiben bei **0,36 × 0,475 × 0,008 native Studs**. Der Animationspfad verändert weder `Size`, `CFrame` noch `CanQuery`. Aktiv und treffbar bleiben **min(3 + höchste aktive Lobby-Combo, 8)** Platten. `recordArmorBlock` erhält nur eine interne `Instance`-Referenz für das Feedback; 0 Schaden, BLOCKED, Combo-Reset, Pet-Schüsse und Rewards bleiben unverändert.

Details stehen in [`armor_presentation_v1.md`](armor_presentation_v1.md) und [`combo_rotation_v1.md`](combo_rotation_v1.md).

### 31.2 Verifikation und offene Abnahme

Lokal verifiziert sind **298 Standalone-Tests**, **135 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.982 erlaubten Warnungen und 0 Parse Errors, StyLua, **500 Requires ohne fehlende Referenz**, unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.326.929 Bytes**. `tests/WeakspotVisualMath.spec.lua` prüft die neuen Werte und die unveränderte Armor-Staffel. `scripts/validate_boss_visuals.py` prüft Source und Built-Place auf die neue Optik und verbietet Geometrie-Mutationen im Animationspfad; `ARMOR_PRESENTATION_OK scale=1.45 glow=255,235,110 pop=true pulse=true hit=true hitbox_unchanged=true built=true` sowie alle bisherigen Built-Place-Validatoren sind grün.

Offen bleiben die echte Glow-/Rahmen-Darstellung, die 1,45× UI-Skalierung auf gekrümmten Ei-Oberflächen, Okklusion, Pop/Puls/Hit-Timing, Warnstreifen-Lesbarkeit, Treffergefühl und Performance in Roblox Studio und auf physischen Geräten. Die statischen Prüfungen beweisen keine finale visuelle Qualität.

## 32. Sprint-Update – Armor-Platten flach auf der realen Ei-Oberfläche

### 32.1 Verbindlicher aktueller Stand

Dieser Abschnitt ergänzt Abschnitt 31 nach dem Owner-Screenshot einer abstehenden Armor-Kante. Die genehmigte Armor-GUI bleibt unverändert; korrigiert wird ausschließlich ihre bisherige Ellipsoid-Platzierung. Die historische Aussage in 31.1 bezieht sich weiterhin nur auf den Animationspfad. Für die einmalige Oberflächenplatzierung gilt jetzt:

1. **Echter Mesh-Raycast:** `HatchPoolService.createBossVisual` ruft `AssetFactory.alignArmorPlates` nach `ScaleTo`, World-Parenting und Layer-Positionierung auf. `raycastArmorSurface` verwendet einen Include-Raycast ausschließlich gegen die skalierte Shell und übernimmt die reale `RaycastResult.Position` und `RaycastResult.Normal`.
2. **Weakspot-Ausrichtung mit Armor-Kappe:** Position und Normale werden mit `ArmorSurfaceLift = 0.05` Welt-Studs und `CFrame.lookAt(hitPos + hitNormal * 0.05, hitPos + hitNormal)` angewendet. Armor behält seine eigene obere/untere **10-%-Kappensperre** und übernimmt nicht die Weakspot-Äquatorzone von 25–75 %.
3. **Dieselbe logische Platte:** `alignArmorPlates` setzt genau ein `plate.CFrame = surface.Frame`, erneuert den Weld und lässt GUI, Size und Präsentationszustand bestehen. Es gibt kein zusätzliches Visual- oder Trefferpart. `getTargetInfo` liest Position, Size und CFrame von der ausgerichteten logischen Platte, sodass sichtbare Geometrie und Server-Hitbox zusammenfolgen.
4. **Unveränderte Regeln:** Die native Größe bleibt **0,36 × 0,475 × 0,008**, aktiv bleiben **min(3 + höchste aktive Lobby-Combo, 8)** gültig ausgerichtete Platten. 0 Schaden, BLOCKED, persönlicher Combo-Reset, Pet-Schüsse, Rewards, Remote-Schemas und DataStore v7 bleiben unverändert. Der Animationspfad mutiert weiterhin keine logische Geometrie.
5. **Fail-safe und Diagnose:** Fehlende Treffer, falsche Instanzen, ungültige Normalen oder reale Treffer in der Kappe setzen `ArmorSurfaceSource = "RaycastFailed"` und `ArmorSurfaceValid = false`; die Platte wird unsichtbar, inaktiv und nicht abfragbar, ihre GUI deaktiviert und sie bleibt auch bei späteren Combo-Updates aus den Server-Targets ausgeschlossen. Erfolgreiche Platten replizieren `Raycast`, Lift, Position und Normale als Attribute.

### 32.2 Regressionen und offene Abnahme

`tests/BossMath.spec.lua` trennt die Armor-Kappe von der Weakspot-Äquatorzone; `tests/WeakspotVisualMath.spec.lua` sichert den gemeinsamen 0,05-Lift und die unabhängigen Höhenregeln. `scripts/validate_boss_visuals.py` prüft Source und Built-Place auf Raycast-Reihenfolge, Position/Normale/Lift, Weld-Erneuerung, unveränderte Size, genau eine logische Platte, Server-Target-Folge und Fail-safe. Die Ausgabe lautet `ARMOR_PRESENTATION_OK ... hitbox_size_unchanged=true surface_raycast=true armor_lift=0.05 fail_safe=true`.

Lokal verifiziert sind **300 Standalone-Tests**, **135 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.985 erlaubten Warnungen und 0 Parse Errors, StyLua, **500 Requires ohne fehlende Referenz**, unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.330.382 Bytes**. Alle elf Built-Place-Validatoren einschließlich `BOSS_VISUALS_OK ... armor_surface_raycast=true built=true` und `ARMOR_PRESENTATION_OK ... surface_raycast=true fail_safe=true built=true` sind grün.

Roblox Studio und physische Geräte sind in der Linux-Sandbox nicht verfügbar. Die tatsächliche flache Anlage ohne abstehende Kante, die Treffer jeder konfigurierten Richtung auf jedem importierten Ei-Mesh, Okklusion, Mitrotation, Treffergefühl und Performance müssen weiterhin visuell und interaktiv abgenommen werden. Statische Tests und Rojo beweisen diese reale Mesh-Darstellung nicht.

## 33. Sprint-Update – Einheitliche Menü-Lesbarkeit und Rebirth-Tab in Quests

### 33.1 Verbindlicher aktueller Stand

Dieser Abschnitt ersetzt für die aktuelle UI die älteren Tab- und Kontrastbeschreibungen. Spielmechanik, DataStore v7, Remote-Schemas und Server-Guards bleiben unverändert.

1. **Funktionale Tab-Verschiebung:** **QUESTS** führt **DAILY / WEEKLY / NORMAL / REBIRTH**. Der vierte Tab rendert die aktuellen Rebirth-Meilensteine mit Fortschritt und Claims über `RequestPetIndex`, `PetIndexChanged` und `ClaimPetIndexReward`. **PET INDEX** führt nur noch **PETS / R1–R10**; die Archive beginnen mit R1 bei Tab 2 über `rebirth = index - 1`. Die IndexWall-Näheprüfung für Claims bleibt bestehen.
2. **Gemeinsamer Textkontrast:** `UIStyleClient` liest die tatsächlichen `UIGradient`-Keypoints und wählt über `InterfaceShellMath.getContrastingTextRole` bei mittlere Leuchtdichte ab **0,55** dunklen Text, sonst hellen Text. Tabs verwenden **11–18 Pixel**, Claims **10–14 Pixel**. Normale Labels erhalten genau einen UIStroke statt nativer und zusätzlicher UI-Kontur. Alle sechs Tab-Clientfamilien und acht zentralen Menü-Clients verwenden denselben Style-/Contrast-Pfad.
3. **Sichtbare Pet-Karten:** TextButtons werden nicht mehr über ihren eigenen Inhalt gehoben. Karten besitzen explizite ZIndex-Ebenen für Hintergrund, Header, Viewport, Badges und Info-Bar. UI-Portrait-Klone entfernen VFX-Hilfsgeometrie und berechnen die Kamera aus `model:GetBoundingBox()` mit Faktor **3**; `PortraitBounds` und `PortraitDistance` dienen der Studio-Diagnose. Die minimale Kartenschrift beträgt **9 Pixel**.
4. **Viewport und Bottom-Layout:** Sichtbare zentrale Fenster werden über Signale, `task.defer` und `RunService.RenderStepped` nachgemessen. Ungültige Viewports liefern **0 × 0** statt übergroßer Maximalmaße. BAG trennt Liste, AUTO-EQUIP, Unlock und Footer mit **8 / 14 / 38 Pixeln** und behält **6 Pixel** unteren Footer-Abstand.

### 33.2 Regressionen und offene Abnahme

`tests/InterfaceShellMath.spec.lua` sichert die vier Quest-Tabs, die neu indizierten R1–R10-Archive, Hell-/Dunkel-Schwellen und Viewport-Grenzfälle. `scripts/validate_reference_ui.py` prüft acht Menü-Clients, alle Tab-Familien, echte Gradient-Nutzung, einfache Konturen, Karten-Layer, Bounding-Box-Kamera, RenderStep-Fit und die BAG-Abstandsgeometrie in Source und Built-Place. `scripts/validate_english_game_text.py` und `scripts/validate_gdd_completion.py` sichern die neue funktionale Remote-/Tab-Verdrahtung.

Lokal verifiziert sind **301 Standalone-Tests**, **135 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.962 erlaubten Warnungen und 0 Parse Errors, StyLua, **499 Requires ohne fehlende Referenz**, unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.335.460 Bytes**. Alle elf Built-Place-Validatoren sind grün, einschließlich `REFERENCE_UI_OK version=2 ... quest_tabs=4 contrast=dynamic refit=true menu_coverage=8 card_layers=true inventory_bottom=true built=true` und `ENGLISH_GAME_TEXT_OK ... tabs=DAILY,WEEKLY,NORMAL,REBIRTH|PETS,R1-R10 built=true`.

Roblox Studio und physische Geräte sind in der Linux-Sandbox nicht verfügbar. Die tatsächliche Lesbarkeit aller aktiven/inaktiven/gesperrten Tabs und Buttons, vollständige Pet-Portraits mit Name/Stats, untere Fenster- und Footer-Grenzen sowie Scroll- und Gamepad-Verhalten müssen für **BAG, INDEX, QUESTS, SHOP, FUSION, PET-ITEMS, RECYCLING, REBIRTH und OPTIONS** visuell abgenommen werden. Statische Tests und Rojo beweisen diese finale visuelle Qualität nicht.

## 34. Sprint-Update – Weiße Button-Schrift, robuste Pet-Karten und lesbare Leaderboards

### 34.1 Verbindlicher aktueller Stand

Dieser Abschnitt löst für die aktuelle UI die dynamischen Kontrast- und Portraitbeschreibungen aus Abschnitt 33 sowie die Leaderboard-Canvas aus Abschnitt 22 ab. Spielmechanik, DataStore v7 und Server-Guards bleiben unverändert.

1. **Einheitlich weiße Button-Schrift:** `UIStyleClient` setzt Button-, Tab- und Claim-Labels auf nicht transparente weiße Schrift mit dunkler nativer Kontur (`TextStrokeTransparency = 0.12`). `InterfaceShellMath.getContrastingTextRole` liefert dafür unabhängig von der Hintergrundleuchtdichte weiterhin die kompatible Rolle `Light`; eine Umschaltung auf dunkle Schrift auf hellen Gradienten findet nicht mehr statt. Die bisherigen TextScaled-Größen bleiben bestehen.
2. **Geschützte Pet-Karten:** `PetCardRoot` nimmt die komplette Karte und ihre Kinder von der generischen Frame-/Button-Nachbearbeitung aus. Header, Viewport, Badges, Info-Bar und Labels behalten ihre expliziten Layer und erhalten eigene dunkle Textkonturen. Die gesamte Viewport-Erzeugung über `buildPetViewport` ist durch einen `pcall`-Fallback abgesichert: Ein fehlerhafter Animal-Clone bricht die Karte nicht mehr ab, sondern zeigt Fallback-Glyphe und Pet-Namen und setzt `PortraitError` zur Diagnose.
3. **Sockelpreis und Zahlung getrennt:** `PetCombatMath.evaluateSlotUnlock` liefert zusätzlich `coinCost` als konfigurierten Coin-Preis und behält `cost` als tatsächliche Zahlung. Slot 2/3 zeigen weiterhin **250/750 Coins oder 1/3 Layer-Breaks**. Ein bereits erfüllter Gratisweg bucht serverseitig weiterhin 0 Coins, wird in BAG und Marketplace aber nicht mehr als konfigurierter Preis „0 Coins“ dargestellt. `RemoteSchemas.lua` und `contracts/remotes_and_schemas.md` enthalten das optionale `coinCost`-Rückgabefeld.
4. **Lesbare Leaderboards:** Alle drei SurfaceGuis verwenden **`SizingMode = FixedSize` und CanvasSize = 512 × 512** statt 2048 × 2048. Die reduzierte Pixeldichte vergrößert die Welttext-Darstellung. `LightInfluence = 0`, `ZOffset = 1`, `AlwaysOnTop = false`, weiße Titel-/Listenschrift mit deckender Navy-Kontur und `ZIndex = 2` sind in Generator, statischem JSON und Runtime-Fallback synchron. `TextScaled = true`, `TextWrapped = false` und genau ein expliziter Zeilenumbruch pro Eintrag bleiben unverändert.

### 34.2 Regressionen und offene Abnahme

Es bestehen **301 Standalone-Tests**, **135 Syntaxprüfungen**, Luau-LSP Exit `0`, Selene **0 Errors**, StyLua und **499 Requires ohne fehlende Referenz**. Alle elf Built-Place-Validatoren sind gegen denselben Rojo-Build grün, einschließlich `REFERENCE_UI_OK ... contrast=white ... built=true` und `LEADERBOARD_DISPLAY_OK ... canvas=512 ... built=true`. Die aktuellen Warn- und Byte-Werte stehen in `README.md` und `docs/reference_ui_v1.md`.

Roblox Studio und physische Geräte sind in der Linux-Sandbox nicht verfügbar. Die tatsächliche Darstellung der Animal-Portraits statt Fallbacks, die Lesbarkeit aller Tab-Zustände, lange Sockeltexte sowie Leaderboard-Titel und volle Acht-Einträge-Listen mit langen DisplayNames müssen visuell abgenommen werden. Statische Tests und Rojo beweisen diese finale visuelle Qualität nicht.

## 35. Sprint-Update – Podest-Kontext, echte Animal-Portraits und getrennte Auto-Turret-Pfade

### 35.1 Verbindlicher aktueller Stand

Dieser Abschnitt ersetzt für die betroffenen Abläufe die älteren Beschreibungen aus den Abschnitten 33, 34 und den bisherigen Auto-Turret-Regeln. Alle nicht genannten Spiel-, Fusions-, Trait-, Rarity-, Quest- und Store-Regeln bleiben unverändert.

1. **Sockelbezogene Inventar-Aktionen:** `InventoryClient` verwendet `selectedSlotIndex` für Anzeige und Anfrage des grünen Unlock-Buttons. **AUTO-EQUIP BEST** und der grüne Button erscheinen nur nach dem Öffnen über einen eigenen Pet-Sockel, nicht über BAG oder **I** ohne Sockelkontext. Der Server akzeptiert für `UnlockSlot` weiterhin den Marketplace und zusätzlich die Nähe zum ausgewählten eigenen Sockel bis `GameConfig.Slots.InteractionDistance + 2`. Die sequenzielle Freischaltung `unlocked + 1`, Besitz-, Kosten- und Fortschrittsprüfungen innerhalb `DataManager.updatePlayer` bleiben bestehen.
2. **Animal-Portraits statt Template-Fehler:** `UIPetCardClient` überträgt die autoritative `AnimalVariants.ColorMap` über `Content.fromUri` auf `MeshPart.TextureContent`. Aus der Mesh entsteht ein neues Einzel-Modell mit `PrimaryPart`, konfigurierter `AnimalVariants.Size` und `CFrame.new()`; das skalierte Template-Gerüst und VFX-Hilfsgeometrie verfälschen die Bounding-Box nicht mehr. Die Kamera nutzt `portrait:GetBoundingBox()` mit Faktor **2,4**. Reale Varianten behalten ihre originalen Texturen; prozedurale Hamster-/Crab-Varianten verwenden weiterhin ihr reales Diamond-Template und den dokumentierten Donor/Tint. Der diagnostische `pcall`-Fallback bleibt für tatsächlich fehlende Legacy-Templates erhalten.
3. **Finale Button- und Tab-Schrift:** `UIStyleClient.applyButtonTextContrast` läuft nach dem Styling erneut, setzt weiße nicht transparente Schrift, `TextStrokeTransparency = 0` und deaktiviert den zusätzlichen `ReferenceTextStroke` an Buttons. Inventory, Marketplace und Pet Index starten Tabs ebenfalls mit weißer statt gedämpfter Schrift. Dynamische Updates dürfen die finale helle Rolle nicht mehr durch einen späteren Style-Durchlauf verdunkeln.
4. **Getrennte Auto-Turret-Pfade:** `AutoFire` steuert Schaden, `AutoFireSpeed` steuert Tempo. Beide besitzen sechs Stufen mit totalen Multiplikatoren **0,50 / 0,56 / 0,62 / 0,68 / 0,74 / 0,80**. Speed ist ausdrücklich **kein additiver Bonus**, sondern der Anteil der normalen Turret-Geschwindigkeit; der Cooldown wird durch diesen Wert dividiert. Damage-Stufen kosten **100 / 200 / 400 / 800 / 1.600 / 3.200 Coins**. Der Kauf von Damage-Stufe 1 schaltet die Automatik frei und enthält **Speed-Stufe 1 mit 50 % kostenlos**. Speed-Stufen 2–6 kosten **200 / 400 / 800 / 1.600 / 3.200 Coins** und steigern auf 56 / 62 / 68 / 74 / 80 %. Direkte Speed-Käufe ohne die Damage-Freischaltung werden mit `AutoFireRequired` abgelehnt.
5. **Migration, Mastery und Verträge:** `CannonConfig.migrateData` überführt alte `autoFire = 1`-Saves auf Damage/Speed-Stufe 1, klemmt Level auf 0–6 und erzwingt bei Damage 0 auch Speed 0. Rebirth setzt beide Felder auf 0. `AutoTurretMastery` überschreibt weiterhin nur den automatischen Schaden auf **100 %** und verändert die gekaufte Speed-Stufe nicht. `UpgradeCannon` akzeptiert `AutoFireSpeed`; `StateSnapshot` enthält `autoFireSpeed` und `autoFireSpeedMultiplier`. Marketplace und HUD zeigen Damage und Speed getrennt, der bisherige **ACTIVATE**-Text ist durch normale **BUY**-Käufe ersetzt.

### 35.2 Regressionen und offene Abnahme

Lokal verifiziert sind **304 Standalone-Tests**, **135 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **2.973 erlaubten Warnungen** und 0 Parse Errors, StyLua, **501 Requires ohne fehlende Referenz**, unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.346.481 Bytes**. `tests/CannonConfig.spec.lua` sichert alle sechs Stufen, exakte Kosten, totale Speed-Werte, die Damage-Voraussetzung und die Migration; `tests/RebirthMath.spec.lua` sichert den Reset beider Pfade. Alle zwölf lokal ausgeführten Built-Place-Validator-Skripte sind gegen denselben Place grün, einschließlich `INVENTORY_AUTO_TURRET_OK podium_context=true portrait_mesh=true white_tabs=true auto_levels=6 speed_total=true speed_level_one_included=true built=true`. Die CI-Konfiguration führt den neuen Validator ebenfalls in Source- und Built-Place-Phase aus.

Roblox Studio, physische Geräte und echte DataStores sind in der Linux-Sandbox nicht verfügbar. Offen bleiben insbesondere die sichtbare Crab-/Hamster-Textur statt `?`, die Lesbarkeit aller aktiven/inaktiven/gesperrten Tabs auf echten Bildschirmgrößen, die Podest-Nähe und sequenziellen Unlocks im Live-Spiel, die reale v7-Save-Migration, das Fahrgefühl der 50–80-%-Auto-Geschwindigkeit, Mastery-Ownership sowie Mehrspieler- und Performance-Abnahme. Statische Tests und Rojo beweisen diese visuelle, interaktive und persistente Qualität nicht.

## 36. Sprint-Update – Pet-Sockel 2 und 3 ausschließlich mit Coins

### 36.1 Verbindlicher aktueller Stand

Dieser Abschnitt ersetzt ausschließlich die Layer-Break-Alternativen für Sockel 2/3 aus den älteren Abschnitten 18 und 34 sowie den entsprechenden älteren Extrakten. Alle übrigen Slot-, Auto-Turret-, UI- und Spielregeln bleiben unverändert.

1. **Nur noch Coin-Anforderungen:** `GameConfig.Slots.UnlockRequirements[2]` enthält ausschließlich `{ Type = "Coins", Value = 250 }`, `[3]` ausschließlich `{ Type = "Coins", Value = 750 }`. Die beiden früheren `LayerBreaks`-Einträge mit Wert 1 und 3 sind entfernt. `PetCombatMath.getSlotUnlockText` liefert deshalb **250 Coins** beziehungsweise **750 Coins** ohne „or Layer-Break“.
2. **Server- und Client-Verhalten:** `PetCombatMath.evaluateSlotUnlock` und `evaluateInventorySlotUnlock` erhalten für diese Sockel genau eine Coin-Bedingung. Bei zu wenig Coins lautet der Grund jetzt `NotEnoughCoins`; bei ausreichendem Guthaben gelten `cost = coinCost = 250/750`. Ein Layer-Break-Gratisweg und eine Zahlung von 0 Coins existieren für Sockel 2/3 nicht mehr. Marketplace und Inventar übernehmen Text und Status automatisch aus derselben Shared-Logik.
3. **Unveränderter Rest:** Sockel 4–10 behalten ihre Hatch-, Rebirth-, Quest-, Gruppen- und TeamSlot-Regeln. `totalLayerBreaks` bleibt persistent und wird weiterhin für Belohnungen und Quests verwendet, steuert aber keine Sockel-2/3-Freischaltung mehr. Bereits bestehende Freischaltungen werden durch diese Regeländerung nicht nachträglich entzogen.

### 36.2 Regressionen und offene Abnahme

Lokal verifiziert sind **304 Standalone-Tests**, **135 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **2.973 erlaubten Warnungen** und 0 Parse Errors, StyLua, **501 Requires ohne fehlende Referenz**, unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.346.332 Bytes**. Die angepassten `PetCombatMath`-Tests weisen mit **99 Layer-Breaks und 0 Coins** die Ablehnung nach und bestätigen die Freischaltung erst mit 250/750 Coins. Alle zwölf lokal ausgeführten Built-Place-Validator-Skripte sind grün; `GDD_COMPLETION_OK` meldet zusätzlich `early_slots_coins_only=true` und verbietet die beiden alten Config-Einträge auch im Built-Place.

Offen bleiben der echte Kauf über Marketplace und Podest in Roblox Studio, die Anzeige bei 249/749 Coins sowie das Verhalten bestehender Spielstände mit echten DataStores. Statische Tests und Rojo ersetzen diese interaktive und persistente Abnahme nicht.

## 37. Sprint-Update – Eigenständiges Glossy-ComboHudGui

### 37.1 Verbindlicher aktueller Stand

Dieser Abschnitt ersetzt ausschließlich die ältere Bottom-Combo-Pill und ihre Regel „bei Combo x0 sichtbar“ aus den historischen Abschnitten. Combo-Aufbau, manuelle Weakspot-Treffer, Damage-Boni, Lobby-Rotation, Armor, Audio, Remote-Schemas, DataStore v7 und Server-Autorität bleiben unverändert.

1. **Getrennte Client-Hierarchie:** `src/client/ComboHudClient.lua` erzeugt **`ComboHudGui`** mit `ResetOnSpawn = false`, `IgnoreGuiInset = true`, `ZIndexBehavior = Sibling` und `DisplayOrder = 31`. `TurretClient` delegiert State und Sichtbarkeit an das Modul, behält aber Kamera, Crosshair, Eingabe und Audio. Weder `UIStyleClient.styleTree` noch `stylePanel` laufen über das neue ScreenGui.
2. **ComboBar-Geometrie und Rahmen:** `AnchorPoint = (0.5, 1)`, `Position = (0.5, 0, 1, -28)`, `Size = (0.46, 0, 0, 92)`, `MinSize = (340, 78)`, `MaxSize = (640, 104)`, Hintergrund `Color3.fromRGB(42, 26, 66)`, `BorderSizePixel = 0` und Corner 16. `BgGradient` läuft 90° von `#3B2954` zu `#221436`; `OuterGold` hat 3 Pixel und `#F7C948` mit Goldverlauf. `InnerBevel` verwendet 6 Pixel Innenabstand, Corner 13 sowie `InnerHighlight` mit 1,5 Pixel, 0,35 Transparency und `#FFF2B2`.
3. **Funktionales Layout:** Padding beträgt oben/unten 8 und links/rechts 14 Pixel, das zentrierte vertikale `UIListLayout` hat 6 Pixel Abstand. Padding und Layout liegen auf `InnerBevel`, damit der transparente Overlay-Rahmen nicht selbst vom Layout verschoben wird. Diese robuste Roblox-Anordnung ersetzt die wörtlich fehleranfällige Platzierung eines Overlay-Frames als Listensibling, ohne die sichtbaren Maße zu ändern.
4. **RichText-Stats:** `StatsLabel` ist eine zentrierte, nicht umbrechende Zeile mit `TextScaled = true`, 16–30 Pixel, FredokaOne und abgesichertem GothamBlack-Fallback sowie dunkelblauer 3-Pixel-Kontur. `ComboMath.formatComboRichText` verwendet `#FFD84D` für Combo, `#FFC93C` für DMG, `#FFE047` für SPIN und `#FFF3C4` für die Trennpunkte.
5. **Timer und Ticks:** `TimerHolder` ist 26 Pixel hoch, `TimerTrack` 18 Pixel mit `#1D1130` und 2-Pixel-Stroke `#C9922A`. `ClipFrame.ClipsDescendants = true` clippt den runden `TimerFill`; `FillGradient` läuft von `#7C4DFF` über `#F59E0B` bei 0,55 zu `#FDE047`. `TicksOverlay` enthält **sieben** 2-Pixel-Ticks mit 0,72 Transparency. `TimerLabel` zeigt `COMBO TIMER` und Restsekunden in GothamBlack, `#FFF7D6` und dunkler 2-Pixel-Kontur.
6. **Prozedurale Sparkles:** Vier transparente `Frame`-Container enthalten jeweils vier geometrische `SparkleRay`-Strahlen in `#FFF3B0` mit 0,15 Transparency. Vertikale, horizontale und diagonal rotierte Rechtecke erzeugen sichtbare Sterne ohne Font-Glyph, neue Asset-IDs oder vorgetäuschte importierte Sprites.
7. **Smoothing und Feedback:** Eine eigene `RenderStepped`-Verbindung läuft mit 60–240 FPS und glättet über `ComboMath.smoothFraction` mit Rate 10. Die Füllung nutzt `UDim2.fromScale(comboDisplayProgress, 1)` im ClipFrame. Jeder Combo-Anstieg erzeugt **1,08× in 0,07 Sekunden → 1,0× in 0,14 Sekunden** mit Quad/Out. Unter **25 % Restzeit** pulsiert der Track-Stroke zwischen `#C9922A` und `#FF5E5E`. Generation-Tokens verhindern veraltete fachliche Tween-Callbacks; `TweenLifecycle` trennt, entfernt und zerstört abgeschlossene oder abgebrochene Tween-Instanzen unabhängig davon genau einmal.
8. **Neue Sichtbarkeitsregel:** `ComboMath.shouldShowHud` verlangt Combo > 0, Restzeit > 0, Turret-Sitz, aktiven Boss, kein Interface-Protection-Suspend und HUD-Freigabe. Bei **Combo x0 oder Timer 0** skaliert die Leiste in 0,12 Sekunden auf 0,85 und wird danach ausgeblendet; ein neuer aktiver Combo zeigt sie mit 0,18 Sekunden Back/Out. Die bestehenden `WeakspotGui`-/`WeakspotTimerRing`-Instanzen und ihre lokale Restzeit bleiben erhalten.
9. **Öffentliche lokale API:** `ComboHudClient.updateCombo(combo, dmgMult, spinMult, timeLeft, maxTime)` und die delegierende Funktion `TurretClient.updateCombo` steuern nur die Darstellung. `maxTime` ändert ausschließlich die lokale Timer-Dauer; es entsteht kein neuer Remote und keine Client-Autorität.

### 37.2 Regressionen und offene Abnahme

`tests/ComboMath.spec.lua` sichert zusätzlich exaktes RichText, optionale Timer-Dauer, Fraction-Smoothing ohne Overshoot und sämtliche Sichtbarkeitsbedingungen einschließlich Combo/Restzeit 0. `scripts/validate_combo_hud.py` prüft Source und Built-Place auf Hierarchie, Geometrie, Farben, RichText, ClipFrame, sieben Ticks, vier prozedurale Sparkles, RenderStepped, Hit-Pop, Low-Time-Warnung, API und `zero_hidden=true`. `validate_combo_rotation.py` und `validate_boss_visuals.py` wurden auf das neue Modul und `combo_zero_hidden=true` umgestellt; CI führt den neuen Validator in beiden Phasen aus.

Lokal verifiziert sind **307 Standalone-Tests**, **136 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **3.036 erlaubten Warnungen** und 0 Parse Errors, StyLua Exit `0`, **502 Requires ohne fehlende Referenz**, unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.357.107 Bytes**. Alle **14 Source-Validatoren** und **13 place-fähigen Repository-Validatoren** sind grün, einschließlich `COMBO_HUD_OK hierarchy=ComboHudGui/ComboBar rich_text=true clip_timer=true smooth=true hit_pop=true low_time=true zero_hidden=true api=true ticks=7 sparkles=4 procedural=true built=true`.

Roblox Studio und physische Geräte sind in der Linux-Sandbox nicht verfügbar. Offen bleiben die tatsächliche RichText-/FredokaOne-Lesbarkeit, Doppelrahmen- und ZIndex-Darstellung, Clip-Timer mit runden Endkappen, Sparkles, Hit-Pop, Low-Time-Puls, Fade bei x0/Timeout, Interface-Protection, Weakspot-Ringe sowie FPS und Instance Count auf Desktop, Mobile und Gamepad und in echten Mehrspieler-Läufen. Statische Tests und Rojo beweisen diese visuelle, interaktive und performancebezogene Qualität nicht.

## 38. Sprint-Update – ComboBar vollständig im Viewport

### 38.1 Verbindlicher aktueller Stand

Dieser Abschnitt korrigiert die Positionierung aus Abschnitt 37. Der Owner-Screenshot zeigte nur noch die obere Goldkante am unteren Bildrand. Alle übrigen ComboBar-Inhalte, Sichtbarkeitsregeln und Server-Mechaniken bleiben unverändert.

1. **Explizite Oberkanten-Position:** `ComboBar.AnchorPoint` ist jetzt `(0.5, 0)` statt `(0.5, 1)`. Die initiale Position lautet `(0.5, 0, 1, -120)` für 92 Pixel Höhe plus 28 Pixel Bottom-Margin.
2. **Dynamische Bottom-Berechnung:** `fitComboBarToViewport` liest die tatsächliche `AbsoluteSize.Y` und berechnet den Offset über `ComboMath.getViewportBottomOffset(height, 28)`. Die Position lautet damit **ViewportBottom − 28 − tatsächliche Höhe**. Bei nicht messbarer Höhe dient 92 als sicherer Fallback.
3. **Nachführung während aller Tweens:** Die Funktion läuft bei `AbsoluteSize`-Änderungen von ScreenGui und ComboBar sowie in `RenderStepped`. Dadurch bleiben Hit-Pop, Entrance und Fade innerhalb des Viewports; die Leiste kann nicht mehr nur mit ihrer Oberkante am unteren Rand stehen.
4. **Regressionsschutz:** Die vorhandenen ComboMath-Tests prüfen zusätzlich `92 + 28 = 120`, den Fallback bei Höhe 0 und die Begrenzung negativer Eingaben, ohne die Anzahl der Testfunktionen zu verändern. `scripts/validate_combo_hud.py` verlangt die dynamische Positionslogik in Source und Built-Place und meldet `viewport_safe=true`.

### 38.2 Regressionen und offene Abnahme

Lokal verifiziert sind **307 Standalone-Tests**, **136 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **3.037 erlaubten Warnungen** und 0 Parse Errors, StyLua Exit `0`, **502 Requires ohne fehlende Referenz**, unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.358.054 Bytes**. Alle **14 Source-Validatoren** und **13 place-fähigen Repository-Validatoren** sind grün, einschließlich `COMBO_HUD_OK ... viewport_safe=true ... built=true`.

Roblox Studio und physische Geräte sind weiterhin erforderlich, um die tatsächlich sichtbare Unterkante, den 28-Pixel-Abstand und das Verhalten während Hit-Pop/Fade sowie bei verschiedenen Viewport-Größen zu bestätigen. Statische Tests und Rojo beweisen die reale Darstellung nicht.

## 39. Sprint-Update – Lesbare Tabs und statische Pet-Portraits

### 39.1 Verbindlicher aktueller Stand

Dieser Abschnitt korrigiert ausschließlich die zentrale UI-Darstellung nach dem Owner-Screenshot der PET BAG. Er ersetzt für diesen Pfad die ältere MeshPart-/`TextureContent`-Portraitbeschreibung aus Abschnitt 35. Spielregeln, Remote-Schemas, DataStore v7, Welt-Pets, Animal-Templates, VFX, Animationen und Welt-Skalierung bleiben unverändert.

1. **Kein Gloss-Overlay über Inhalten:** `UIStyleClient.hasContent` erkennt echte `GuiObject`-Kinder außerhalb der Style-Hilfsinstanzen. `ReferenceTopHighlight` wird nur noch auf inhaltsleeren Deko-Frames angezeigt; Fenster, Karten und andere Container erhalten keinen grauen Schleier mehr über Titel, Status, Tabs oder Pet-Inhalten.
2. **Einheitliche Tab-Lesbarkeit:** Tabs erhalten in `styleButton` und `applyButtonTextContrast` `ZIndex ≥ 4`. Ihre Schrift bleibt bei initialen und dynamischen Updates weiß mit dunkler Kontur auf dem farbigen Hintergrund. Die Regel gilt über den gemeinsamen Style-Pfad für alle acht Menü-Clients, nicht nur für den Market.
3. **Ursache der `?`-Portraits:** Goldfish- und Owl-Base-Templates sind vorhanden. Der frühere UI-Pfad löste ihr Skinned Mesh aus dem Template-Verbund und zerstörte Children einschließlich der benötigten Bones; dadurch lief er in den `pcall`-Fallback. Der Export enthält weiterhin **161 Skinned Meshes und 3.563 Bones**.
4. **Statischer Portrait-Pfad nur für UI:** `UIPetCardClient.createStaticPortraitMesh` erzeugt im `ViewportFrame` ein neues **`Part + SpecialMesh`** mit `MeshType = FileMesh`, autoritativer `MeshId`, `ColorMap` als `TextureId`, optionalem `VertexColor`-Tint, konfigurierter `Size` und `CFrame.new()`. `PrimaryPart`, Bounding-Box-Kamera, `FieldOfView = 32` und Distanzfaktor 2,4 bleiben erhalten. Das Diagnoseattribut lautet `PortraitMaterial = StaticSpecialMesh`. Der `pcall`-Fallback bleibt nur für tatsächlich fehlende oder ungültige Legacy-Templates.
5. **Welt-Assets unverändert:** Alle 161 Welt-Meshes bleiben `HasSkinnedMesh = true`; alle 3.563 Bones, SurfaceAppearances, VFX, Animationen und die Welt-Skalierung bleiben erhalten. Particles, PointLights und VFX-Hilfsgeometrie werden nicht in das statische UI-Modell übernommen. Es werden keine neuen Asset-IDs erfunden und keine Pack-Animationen vorgetäuscht.

### 39.2 Regressionen und offene Abnahme

Lokal verifiziert sind **307 Standalone-Tests**, **136 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **3.041 erlaubten Warnungen** und **0 Parse Errors**, StyLua Exit `0`, **502 Requires ohne fehlende Referenz** (`271` script-relative / `231` shared / `20` client-init), unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.358.905 Bytes**. Alle **14 Source-Validatoren** und **13 place-fähigen Repository-Validatoren** sind grün. `REFERENCE_UI_OK ... content_safe=true static_portrait=true built=true` und `INVENTORY_AUTO_TURRET_OK ... content_safe=true static_portrait=true templates=goldfish+owl built=true` prüfen Source und denselben Built-Place einschließlich der realen Goldfish-/Owl-Base-Templates mit `HasSkinnedMesh = true` und vorhandenen Bones.

Roblox Studio und physische Geräte sind in der Linux-Sandbox nicht verfügbar. Offen bleiben die tatsächlich sichtbare SpecialMesh-Darstellung statt `?`, Kameraframing, Tab-Lesbarkeit ohne Overlay, ZIndex-/Rahmenstabilität und Performance auf Desktop, Mobile und Gamepad. Statische Tests, XML-Inventur und Rojo beweisen die sichtbare Engine-Darstellung nicht.

## 40. Sprint-Update – ComboBar über absolute Safe-Area-Bounds

### 40.1 Verbindlicher aktueller Stand

Dieser Abschnitt ersetzt die Positionierungsregel aus Abschnitt 38, nachdem die Leiste weiterhin nur am unteren Bildrand sichtbar war. Die First-Person-Kamera ist nicht die Ursache: `LockFirstPerson` verändert keine `ScreenGui`-Hierarchie. Die bisherigen Top-/Bottom-Anchor-Formeln waren rechnerisch äquivalent und prüften nicht die tatsächlich gerenderte Kante gegen die Device Safe Area. Alle Combo-, Damage-, Rotations-, Audio-, Remote- und Sichtbarkeitsregeln bleiben unverändert.

1. **Gemeinsamer Koordinatenraum:** `GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets)` liefert das Zielrechteck relativ zu CoreUISafeInsets. `comboPanel.AbsolutePosition` verwendet laut Roblox ebenfalls diesen Koordinatenraum. Zielmitte und Zielunterkante werden daher direkt mit der tatsächlich gerenderten Mitte und Unterkante aus `AbsolutePosition + AbsoluteSize` verglichen.
2. **Geschlossene Pixelkorrektur:** `ComboMath.getAbsoluteFitDelta` berechnet die fehlenden X-/Y-Offsets mit 0,5 Pixel Deadzone. Die Zielunterkante liegt 28 Pixel über `area.Max.Y`; die Breite folgt mit `ComboMath.getComboBarWidth` weiterhin 46 % der Safe Area und den Limits 340–640 Pixel. Die Korrektur läuft höchstens einmal pro Render-Frame, damit AbsoluteSize-Events und RenderStepped nicht mehrfach dieselbe Abweichung anwenden.
3. **Scale-Tweens bleiben erhalten:** Hit-Pop, Entrance und Fade verändern weiterhin `UIScale`. Da die Messung die skalierte AbsoluteSize einschließt, wird die Unterkante während dieser Tweens nachgeführt statt nur die unskalierte Basisgröße zu verwenden.
4. **Fallback und Reaktionen:** Vor der ersten sichtbaren Messung bleibt die bisherige parent-relative Formel als Fallback erhalten. AbsoluteSize von ScreenGui/ComboBar, Camera.ViewportSize und GuiService.TopbarInset lösen zusätzlich eine neue Messung aus. Ältere Clients ohne `GetInsetArea` verwenden einen CoreUISafeInsets-Fallback über `GetGuiInset`.
5. **Laufzeitdiagnose:** `FitState`, `FitSource`, `FitAreaWidth/Height`, `FitTargetCenterX`, `FitTargetBottomY`, `FitActualCenterX`, `FitActualBottomY`, `FitDeltaX/Y`, `FitPositionX/Y` und `FitCameraMode` werden am `ComboBar` ausgegeben. Im eingeschwungenen sichtbaren Zustand lautet `FitState = AbsoluteBounds`, die Deltas liegen nahe 0 und Actual/Target-Bottom weisen höchstens 0,5 Pixel Abstand auf. `FitCameraMode = LockFirstPerson` ist zulässig und wird nicht als Fehler behandelt.

### 40.2 Regressionen und offene Abnahme

`tests/ComboMath.spec.lua` prüft positive und negative Korrekturen, die Konvergenz nach einem Korrekturschritt, die Deadzone sowie Breiten von 340/460/640 Pixel. Lokal verifiziert sind **308 Standalone-Tests**, **136 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **3.048 erlaubten Warnungen** und **0 Parse Errors**, StyLua Exit `0`, **502 Requires ohne fehlende Referenz** und ein Rojo-Build mit **11.363.775 Bytes**. `COMBO_HUD_OK ... viewport_safe=true absolute_fit=true inset_aware=true diagnostics=true ... built=true` besteht in Source und Built-Place.

Roblox Studio und physische Geräte bleiben erforderlich. Offen ist die sichtbare Bestätigung, dass die gesamte Leiste in First Person und auf Desktop/Mobile/Gamepad innerhalb der Safe Area liegt. Falls weiter nur eine Kante erscheint, sind die aktuellen `Fit*`-Attribute zusammen mit Screenshot, Gerät und Viewport-Größe auszuwerten; statische Tests und Rojo allein beweisen die Engine-Darstellung nicht.

## 41. Sprint-Update – Nachgewiesene Runtime-Ursachen für Portraits, Tabs und ComboBar

### 41.1 Verbindlicher aktueller Stand

Dieser Abschnitt korrigiert die aktuellen Aussagen aus den Abschnitten 38–40. Die Abschnitte 37–40 bleiben als historischer Verlauf unverändert; die folgenden Werte und Ursachen sind ab diesem Nachtrag maßgeblich. Spielregeln, Remote-Schemas, DataStore v7, Welt-Pets und Server-Autorität bleiben unverändert.

1. **Nachgewiesene `?`-Portraitursache:** Der Owner-Meldewert `PortraitError: LightEnergy is not a valid member of ViewportFrame` bewies, dass `viewport.LightEnergy = 1.25` in `UIPetCardClient` vor der Template-Verarbeitung eine ungültige Property-Zuweisung auslöste und dadurch den `pcall`-Fallback aktivierte. Die Zuweisung ist entfernt; `ViewportFrame` besitzt keine `LightEnergy`-Property. Der Textur-Fallback verwendet zusätzlich die korrekte Property `sourceMesh.TextureID` statt `sourceMesh.TextureId`. Die vorhandenen Bones waren **nicht** die nachgewiesene Ursache. Der aktuelle statische `Part + SpecialMesh`-Portraitpfad bleibt bestehen, ohne die 161 Skinned Meshes oder 3.563 Bones der Welt-Templates zu verändern. Seine sichtbare Darstellung ist noch nicht owner-bestätigt.
2. **Finale Button- und Tab-Schrift:** `UIStyleClient.applyButtonTextContrast` setzt abschließend `TextColor3 = C.Text`, `TextTransparency = 0`, `TextStrokeColor3 = C.Outline` und `TextStrokeTransparency = 1`; der zusätzliche `ReferenceTextStroke` wird deaktiviert. Damit ist an Buttons weder die native noch die zusätzliche Textkontur aktiv. Der initiale Marketplace-Tab verwendet denselben transparenten nativen Stroke, Tabs behalten `ZIndex ≥ 4`. Diese statisch geprüfte Korrektur ist noch keine visuelle Bestätigung der Tab-Lesbarkeit.
3. **Nachgewiesene ComboBar-Überdeckung:** Der angedockte Studio **Asset Manager** lag über dem unteren Spiel-Viewport und verdeckte die Leiste. Nach dem Schließen des Asset Managers zeigte der Owner-Screenshot die vollständige Leiste mit `COMBO x1 · 1.1x DMG · ⚡ 1.1x SPIN` und `COMBO TIMER · 2.0s`. First Person war nicht die Ursache. Die späteren Positionierungserweiterungen sind daher zurückgebaut: `ComboBar.AnchorPoint = (0.5, 1)` und `ComboBar.Position = (0.5, 0, 1, -28)`; die Breite bleibt 46 % des ScreenGui mit Limits 340–640 Pixel. `GetInsetArea`-, Absolute-Fit- und `Fit*`-Diagnoseerweiterungen existieren nicht mehr. Für Studio-QA müssen untere angedockte Fenster geschlossen oder seitlich verschoben werden.

### 41.2 Regressionen und offene Abnahme

Lokal verifiziert sind **307 Standalone-Tests**, **136 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **3.040 erlaubten Warnungen** und **0 Parse Errors**, StyLua Exit `0`, **502 Requires ohne fehlende Referenz** (`271` script-relative / `231` shared / `20` client-init), unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.357.824 Bytes**. Alle **14 Source-Validatoren** und **13 place-fähigen Repository-Validatoren** sind grün. `REFERENCE_UI_OK` verbietet die ungültige `LightEnergy`-Zuweisung und den falschen `TextureId`-Fallback in Source und Built-Place; `INVENTORY_AUTO_TURRET_OK` sichert zusätzlich den statischen Portraitpfad und die realen Template-Fixtures. `COMBO_HUD_OK` sichert die einfache Bottom-Anchor-Position ohne die entfernten Safe-Area-Fit-Merkmale.

Roblox Studio und physische Geräte sind in der Linux-Sandbox nicht verfügbar. Offen bleiben besonders die sichtbaren Hamster-/Goldfish-Porträts statt `?`, die tatsächliche weiße Lesbarkeit aller Tabs und Buttons sowie die vollständige ComboBar bei **geschlossenem oder seitlich verschobenem Asset Manager**. Falls weiterhin ein Portrait-Fehler auftritt, wird nur der neue `PortraitError` benötigt; statische Tests, XML-Inventur und Rojo ersetzen die visuelle Engine-Abnahme nicht.

## 42. Design-Layout – Galerie-Satelliten und verbindliche Stationsrahmen

### 42.1 Verbindlicher aktueller Stand

Dieser Abschnitt hält die Owner-Klarstellungen zu den zweiten Stationsansichten und die zunächst umgesetzte Insel-Graybox fest. Ältere Layout-Abschnitte bleiben als Verlauf erhalten; die derzeitigen Turrets, Stationen, Boss-Position und Spielregeln werden durch diesen Insel-Schritt nicht verändert.

1. **Stationsrahmen für den späteren Umbau:** Fusion erhält drei Input-Pylone und einen zentralen Ergebnis-Kessel. Beim Marketplace erhält nur der mittlere Stand eine Funktion, die seitlichen Stände bleiben Dekoration. Beim Leaderboard bleiben **Top Boss Damage / Total Hatches / Highest Egg Tier** und maximal acht einzeilige Einträge verbindlich; Treppen, Geländer und Podest gehören in den späteren Full-Footprint. Das Pet-Index-Buch öffnet nur das bestehende Index-Menü und erhält keine physische Pet-Galerie.
2. **Acht Galerie-Satelliten als Graybox:** `Workspace.ColossusHatch-World.GalleryIslands` enthält `GalleryIsland_01` bis `GalleryIsland_08` mit jeweils genau einer kollidierenden Plattform und Brücke. Orbitradius **270**, Plattformradius **45**, Winkel **0 / 40 / 80 / 100 / 140 / 180 / 210 / 330°**, Brücken **6 × 1 × 61 Studs** mit **8 Studs** Überlappung auf beiden Seiten. Der Sektor **220–320° Richtung Ei** bleibt einschließlich Plattformrändern und Brücken mit gemessen **100,811864°** frei. Es gibt noch keine Galerien, Ownership, Spawns, Prompts, Pet-Anker, Remotes oder DataStore-Änderungen.
3. **Abstände:** Der kleinste Insel-Zwischenraum beträgt **3,770016 Studs**, der kleinste Boss-Plattform-Abstand **169,466747 Studs**. Die Brücken beginnen bei Radius **172** und enden bei **233**; Tests prüfen sie gegen das bestehende Spieler-, Stations- und Nature-Layout. Details stehen in `docs/gallery_islands_v1.md` und `contracts/asset_anchors.md`.
4. **Optionale spätere Skalierung:** Die Main-Insel bleibt vorerst bei **180 Studs Radius**. Falls ein späterer Full-Footprint-Stand mehr Platz benötigt, müssen **Main-Insel, Ei, Ei-Plattform und ihre Positionen einheitlich skaliert** und Kamera, Reichweiten, Projektile, Raycasts, Sichtlinien und Kollisionen erneut geprüft werden. HP, DPS und Belohnungen werden nicht automatisch mit skaliert.

### 42.2 Regressionen und offene Abnahme

Lokal verifiziert sind **313 Standalone-Tests**, **138 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **3.040 erlaubten Warnungen** und **0 Parse Errors**, StyLua Exit `0`, **506 Requires ohne fehlende Referenz** (`274` script-relative / `232` shared / `20` client-init), unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.394.775 Bytes**. Alle **15 Source-Validatoren** und **14 place-fähigen Repository-Validatoren** sind grün. `GALLERY_ISLANDS_OK islands=8 bridges=8 orbit=270 platform_radius=45 bridge_length=61 egg_gap=100 clear_egg_gap=100.811864 min_island_gap=3.770016 min_boss_clearance=169.466747 built=true` bestätigt denselben Place. Der Generator erzeugt Main-, Boss- und Gallery-Modelle reproduzierbar; CI prüft den Gallery-Validator vor und nach dem Build.

Offen bleibt die echte Studio-Begehung aller acht Brücken in beide Richtungen, die Sichtkontrolle der freien Eier-Achse sowie Mehrspieler-, Kamera-, Kollisions- und FPS-Tests. Die späteren Galerie-Inhalte und Spielerzuordnungen sind ausdrücklich nicht Teil dieses Stands.

## 43. Hauptinsel- und Stationsumbau nach den Bildvorlagen

### 43.1 Verbindlicher aktueller Stand

Dieser Abschnitt ersetzt die älteren Positions- und Stationsbeschreibungen für das aktuelle Layout. Die acht äußeren Galerie-Inseln samt Brücken aus Abschnitt 42, `MainPlatformRadius = 180`, die Boss-Plattform bei **Z = −330**, `Boss.VisualMultiplier = 20`, DataStore **v7**, Menüs, Remotes, Server-Guards, Monetarisierung und Spielregeln bleiben unverändert. Die neuen Modelle sind prozedurale Low-poly-Interpretationen der Owner-Vorlagen, keine importierten Gemini-3D-Modelle und verwenden keine erfundenen Asset-IDs.

1. **Terrasse und Spieleranordnung:** `GameConfig.World.MainTerrace` definiert eine erhöhte Terrasse bei **X = 0 / Z = −29**, Radius **151** und Oberkante **Y = 6**. `create_runtime_platform.py` erzeugt acht beschriftete Pads in zwei Viererreihen bei **Z = −96/−16** und **X = −100/−33,333333/33,333333/100**, drei Treppen mit je sechs und insgesamt **18 Steps**, Geländer, sechs Stationswege, Randbefestigung und einen Brunnen bei **Z = 150** mit acht Jets. `StarterSpawn` liegt bei **X = 0 / Y = 6,5 / Z = 20**. Die lokalen Pet-Formationen verwenden **26 × 10 Studs** und bei `VisualScale = 2.75` eine Breite von **56,51 Studs**.
2. **Sechs Stationen:** Die Basispositionen lauten **Marketplace −90/90**, **Fusion −140/50**, **Recycle 50/136**, **Rebirth 140/50**, **PetIndex −50/136** und **Leaderboard 90/90**, jeweils mit `RotationY = 180`. Die Full-Footprints enthalten Grundplatte, Treppen und Interaktionsfläche und verwenden `OffsetZ = −6`. Der Marketplace besitzt drei Stände, aber nur der mittlere Counter ist funktional; die seitlichen Stände sind Dekoration und haben keinen Prompt. Fusion besitzt genau **drei** Input-Pylone und Anker plus zentralen Kessel und Ergebnis-Anker. Der Recycler besitzt Machine Body, Hopper, Förderband, drei Zahnräder, Sammelbehälter und grünen Core. Rebirth besitzt Arch, Flügel, Cyan-/Violett-Portal, Kristalle und Treppen.
3. **Pet Index und Leaderboard:** Das aus Kompatibilität weiterhin `IndexWall` genannte Modell ist ein aufgeschlagenes Buch mit Hologramm und öffnet ausschließlich das bestehende Menü. `IndexPetSocket_*`, `IndexPetAnchor_*` und `IndexWallProgress` sind entfernt; Sammlung, R1–R10-Archive, Rebirth-Meilensteine in QUESTS und die bestehende Claim-Näheprüfung bleiben erhalten. Das passive Leaderboard behält **Top Boss Damage / Total Hatches / Highest Egg Tier**, maximal acht einzeilige Einträge und `TextWrapped = false`. Seine Basis misst **54 × 1 × 26 Studs**, der Full-Footprint **54 × 38**; die drei Panels messen **15 × 16 Studs**. Treppen, Geländer, Sign, Crown und Podest gehören zum Modell.
4. **PrimaryParts und Generierung:** `StarterPlatform` und alle sechs Stationen besitzen im Built-Place eine aufgelöste PrimaryPart-Referenz. Dieselben JSON-Dateien werden nicht zusätzlich unter `StationTemplates` dupliziert, weil identische `Rojo_Id`-Werte die Referenzen mehrdeutig machen. `TeamService` positioniert vorhandene `WorldPositioned`-Modelle nicht erneut; vereinfachte Runtime-Fallbacks bleiben für fehlende Modelle erhalten. `create_runtime_platform.py`, `create_static_stations.py` und `create_nature_decor.py` erzeugen ihre Runtime-Dateien reproduzierbar; `BossPlatform.model.json` und `GalleryIslands.model.json` bleiben byteidentisch.
5. **Clearance:** Die orientierten Tests ergeben **1,441719 Studs** minimalen Eigenabstand, **9,996321** zwischen Spielern, **42,856182** Service/Spieler, **4** Service/Service, **2,744199** Service/Nature, **2,477074** Nature/World, **2,328750** Nature/Nature und **2,311011** Gallery-Bridge/Nature. Die maxima betragen **166,037832** für Spieler, **176,615401** für Service/Spieler und **176,899315** für Nature bei **177** RailClearance. Die höchste Spieler-Footprint-Ecke liegt **148,584311** vom Terrassenzentrum entfernt und damit innerhalb Radius **151**. Fountain und CenterStairs haben genau **2 Studs** Abstand. Details und sämtliche Paarungen stehen in `docs/main_station_layout_v1.md`.

### 43.2 Regressionen und offene Abnahme

Lokal verifiziert sind **314 Standalone-Tests**, **138 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **3.022 erlaubten Warnungen** und **0 Parse Errors**, StyLua Exit `0`, **506 Requires ohne fehlende Referenz** (`274` script-relative / `232` shared / `20` client-init), unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.910.610 Bytes**. Alle **16 Source-Validatoren** und **15 place-fähigen Repository-Validatoren** sind grün. `MAIN_LAYOUT_OK terrace=151 pads=8 steps=18 stations=6 fusion_inputs=3 market_stands=3 functional_stands=1 index_book=true primary_parts=7 built=true` bestätigt denselben Place wie `GALLERY_ISLANDS_OK ... built=true`. CI führt alle drei Generatoren, `git diff --exit-code -- assets/runtime` und den Main-Layout-Validator vor und nach dem Rojo-Build aus.

Roblox Studio und physische Geräte sind in der Linux-Sandbox nicht verfügbar. Offen bleiben die optische Übereinstimmung mit den Bildvorlagen, Lesbarkeit der Schilder, Begehbarkeit von Terrasse, Treppen, Brunnen und Stationen, Kamera, Kollisionen, Prompt-Reichweiten, Sichtachsen, Mehrspieler-Verhalten, Instance Count, Speicher und FPS. Die statischen Tests und der Rojo-Build ersetzen diese Abnahme nicht.

## 44. Layout v5 – Rechteckiger Spielhof statt dominierendem Rundpodest

### 44.1 Verbindlicher aktueller Stand

Dieser Nachtrag ersetzt ausschließlich die Terrassen-, Spielerreihen-, Spawn- und Clearance-Werte aus Abschnitt 43. Er reagiert auf das Owner-Feedback, dass das große runde Podest zu dominant war. Alle sechs Stationen, ihre Positionen und Funktionen, die acht äußeren Galerie-Inseln und Brücken, `MainPlatformRadius = 180`, die Boss-Plattform bei **Z = −330**, `Boss.VisualMultiplier = 20`, DataStore **v7**, Menüs, Remotes, Server-Guards, Monetarisierung und Spielregeln bleiben unverändert.

1. **Rechteckiger Hof:** `GameConfig.World.MainTerrace` definiert **Width = 266**, **Depth = 134**, **CenterX = 0**, **CenterZ = −49** und **TopY = 6**. Hinterkante und Vorderkante liegen bei **Z = −116 beziehungsweise 18**. `PlayerTerraceBase` und `PlayerTerraceTop` verwenden `Shape = Block`; 50 Fliesen bilden ein 10×5-Raster. Die höchste Terrassenecke liegt bei **176,479461 < 180** und damit vollständig auf der Main Platform.
2. **Spieler und Zugang:** Die acht Pads stehen weiterhin in vier Spalten bei **X = −100/−33,333333/33,333333/100**, jetzt in Reihen bei **Z = −87/−12**. Ihr Durchmesser wurde von **64 auf 56 Studs** reduziert; ihre Mitte liegt bei **Y = 6,09**. Alle Spieler-Footprints sind vollständig im Rechteck enthalten. Drei frontseitige Treppen mit je sechs Steps bleiben erhalten: Mitte X **0**, Run **14**, sowie Seiten X **±105**, Run **20**. `StarterSpawn` liegt bei **Y = 6,5 / Z = 10**. Brunnen, lokale **26 × 10**-Formationen und **56,51 Studs** Reihenbreite bleiben unverändert.
3. **Rand und Wege:** Sieben rechteckige Rim-/Rail-Segmente lassen alle Treppenöffnungen frei. Der Generator dedupliziert Eckpfosten auf **43 eindeutige `TerraceRailPost`-Instanzen**, damit identische Doppelgeometrie kein Z-Fighting verursacht. Sieben Wege einschließlich `Path_CenterStairs` verbinden den offenen Vordergrund und die Stationen. `LayoutVersion = 5` sowie `TerraceWidth` und `TerraceDepth` werden im Built-Place repliziert.
4. **Clearance:** Die orientierten Minima betragen **1,441719** eigene Formation, **9,994415** zwischen Spielern, **39,015490** Service/Spieler, **4** Service/Service, **2,744199** Service/Nature, **25,578957** Spieler/Nature, **16** Service/Terrasse, **19,722954** Nature/Terrasse, **14,456369** Terrasse/Gallery-Bridge und **2,311011** Gallery-Bridge/Nature. Die maxima betragen **160,188677** für Spieler, **176,615401** für Service/Spieler und **176,899315** für Nature. Details und sämtliche Paarungen stehen in `docs/main_station_layout_v1.md`.

### 44.2 Regressionen und offene Abnahme

Lokal verifiziert sind **314 Standalone-Tests**, **138 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **3.022 erlaubten Warnungen** und **0 Parse Errors**, StyLua Exit `0`, **506 Requires ohne fehlende Referenz** (`274` script-relative / `232` shared / `20` client-init), unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.932.193 Bytes**. Alle **16 Source-Validatoren** und **15 place-fähigen Repository-Validatoren** sind grün. `MAIN_LAYOUT_OK terrace=266x134 rectangular=true pads=8 pad_diameter=56 rail_posts=43 unique_posts=true steps=18 stations=6 fusion_inputs=3 market_stands=3 functional_stands=1 index_book=true primary_parts=7 built=true` bestätigt denselben Place wie `GALLERY_ISLANDS_OK ... built=true`. `BossPlatform.model.json` und `GalleryIslands.model.json` sind per SHA-256 unverändert; die drei Runtime-Generatoren sind reproduzierbar.

Eine Top-down-Skizze aus den generierten CFrames bestätigt Rechteckform, acht enthaltene Pads und den offenen Vordergrund, ist aber kein Roblox-Rendering. Roblox Studio und physische Geräte bleiben für die visuelle Owner-Abnahme erforderlich: wahrgenommene Hofgröße, Treppen und Kollisionen, Kamera, Sichtachsen, Prompt-Reichweiten, rail-freie Zugänge, Mehrspieler-Verhalten, Instance Count, Speicher und FPS. Linux-Tests, statische Validatoren und Rojo ersetzen diese Abnahme nicht.

## 45. Layout v6 – Verbundener Steinplatz und referenznahe Stationsanordnung

### 45.1 Verbindlicher aktueller Stand

Dieser Nachtrag ersetzt die Stationspositionen, Brunnenposition, Wege und entsprechenden Clearance-Werte aus Abschnitt 44. Der vom Owner bestätigte rechteckige **266 × 134** Spielhof, seine acht **56-Studs**-Pads, die drei Treppen, `MainPlatformRadius = 180`, die acht äußeren Galerie-Inseln, die Boss-Plattform bei **Z = −330**, `Boss.VisualMultiplier = 20`, DataStore **v7**, Menüs, Remotes, Server-Guards, Monetarisierung und Spielregeln bleiben unverändert.

1. **Stationsanordnung:** Marketplace liegt jetzt bei **X = −65 / Z = 65** mit Footprint-Mitte **Z = 71**, Leaderboard bei **X = 65 / Z = 65** ebenfalls mit Mitte **Z = 71**. Fusion **−140/50**, Rebirth **140/50**, Pet Index **−50/136** und Recycler **50/136** behalten ihre Positionen und `RotationY = 180`. Der Brunnen wandert von **Z = 150 auf Z = 110**; Index und Recycler liegen mit Footprint-Mitten bei **Z = 142** dadurch wie in der Vorlage vor ihm.
2. **Verbundener Platz:** Neun Segmente ersetzen die bisherigen sieben radialen Wege. `Path_CenterStairs` ist **24 Studs** breit, `Path_CrossBack` und `Path_CrossFront` jeweils **26**, die Stationszweige **18** und die Zugänge zu Fusion/Rebirth **16 Studs**. Die hintere Querachse bei **Z = 48** verbindet die Seitentreppen und überlappt ihre äußeren Kanten um **3 Studs**. Die vordere Querachse liegt auf der Brunnenmitte **Z = 110**. Marketplace und Leaderboard erhalten sichtbare rechtwinklige Verbinder bei **X = ±65** mit **23 Studs** Länge. `FountainPlaza` besitzt Radius **26**. Unterschiedliche Y-Lagen von **0,06 bis 0,14** verhindern koplanares Flackern an Überschneidungen.
3. **Config und Validierung:** Die Weg-Zielpunkte werden aus den jeweiligen Stations-`Position`- und `RotationY`-Werten abgeleitet statt doppelt hardcodiert zu werden. `LayoutVersion = 6`, `FountainZ = 110`, `FountainPlazaRadius = 26`, `BranchPathWidth = 18` und `CrossPathWidth = 26` werden im Built-Place repliziert. `scripts/validate_main_layout.py` prüft alle neun Positionen und Größen sowie den Brunnenplatz in Source und Built-Place.
4. **Clearance:** Service/Service beträgt jetzt **29** zwischen Marketplace und Pet Index, Service/Nature und Nature/World jeweils **2,950000** zwischen Fusion und Bush_West, Main Structure/Gallery Bridge **50,175335**. Service/Spieler bleibt **39,015490**, Service/Terrasse **16**, Terrasse/Gallery Bridge **14,456369**, Gallery Bridge/Service **5,865989** und Gallery Bridge/Nature **2,311011**. Alle Footprints bleiben innerhalb der Main Platform und ohne ungewollte Überschneidung.

### 45.2 Regressionen und offene Abnahme

Lokal verifiziert sind **314 Standalone-Tests**, **138 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **3.022 erlaubten Warnungen** und **0 Parse Errors**, StyLua Exit `0`, **506 Requires ohne fehlende Referenz**, unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.935.454 Bytes**. Alle **16 Source-Validatoren** und **15 place-fähigen Repository-Validatoren** sind grün. `MAIN_LAYOUT_OK terrace=266x134 rectangular=true pads=8 pad_diameter=56 rail_posts=43 unique_posts=true steps=18 paths=9 plaza=26 cross=26 stations=6 fusion_inputs=3 market_stands=3 functional_stands=1 index_book=true primary_parts=7 layout_version=6 built=true` bestätigt den Export. `BossPlatform.model.json` und `GalleryIslands.model.json` bleiben per SHA-256 unverändert.

Die finale Top-down-Skizze aus den generierten CFrames zeigt alle neun Segmente als zusammenhängendes Netz einschließlich der Marketplace-/Leaderboard-Verbinder, ist aber kein Roblox-Rendering. Offen bleiben die visuelle Owner-Abnahme gegen die Bildvorlage, tatsächliche Wegebreiten und Sichtachsen, Begehbarkeit, Prompt-Reichweiten, Kollisionen, Kamera, Mehrspieler-Verhalten, Instance Count, Speicher und FPS in Roblox Studio und auf physischen Geräten.

## 46. Options-Audio, moderat größere Podest-Pets und projizierte Pet-Porträts

### 46.1 Verbindlicher aktueller Stand

Dieser Nachtrag ergänzt die Owner-Rückmeldung zu Options, Podestgröße und dem abgeschnittenen Owl-Portrait. Layout v6, DataStore **v7**, Remote-Schemas, Server-Guards, Spielregeln, Welt-Templates, VFX und die Hatch-Reveal-Skalierung bleiben unverändert.

1. **Unabhängige Musik- und SFX-Regler:** `AudioSettingsMath` und `AudioSettingsClient` stellen zwei lokale `SoundGroup`-Kanäle für **Music Volume** und **Sound Effects Volume** bereit. Beide starten sessionlokal bei **100 % und Enabled = true**, damit die vorhandenen individuellen Basis-Volumes zunächst unverändert wirken. Die Options bieten Slider, Prozentanzeige, −/+-Buttons in **5-%-Schritten** und getrennte **ON/OFF**-Schalter. ON/OFF verändert nur die effektive Gruppenlautstärke; Sliderwert, `TimePosition`, Wiedergabe und die Musik-`Ended`-Sequenz bleiben erhalten. Es gibt keine neuen Remotes oder DataStore-Felder.
2. **Vollständige Audio-Erfassung:** `AudioSettingsClient` initialisiert vor `TurretClient`, `GameHudClient` und `MusicClient`. Vorhandene und spätere Descendants in **`SoundService` und `Workspace`** werden erfasst. `BackgroundMusic_1/2` gehören zu Music; Combo-, Turret- und der am Muzzle liegende `CannonShotSound` gehören zu SFX. Die bisherige Musiksequenz, die serverseitige Schussannahme und sämtliche Basis-Volumes bleiben unverändert. Das Optionsfenster verwendet einen scrollbaren Inhaltsbereich und `fitPanelToViewport(settingsPanel, 600, 620, 0.86, 0.86)`.
3. **Moderate Podest-Vergrößerung:** `SocketPetVisualScale` steigt von **0,495 auf 0,51975**, also um weitere **5 %** und insgesamt auf das **1,575-Fache** des ursprünglichen Werts `0,33`. Die größte Mesh-Achse beträgt **0,8316 Studs bei Tier 1** und **1,486485 Studs bei Tier 8**. Gegen das Ringbudget **1,518 Studs** bleiben bei Tier 8 **0,031515 Studs Headroom**. Alle **42 Tiere / 167 Varianten** werden gegen das Ringbudget geprüft; die sichtbare Mesh-Unterkante bleibt bei **1,65 Studs** und die Hatch-Reveal-Größe ist unverändert.
4. **Projizierte Portrait-Einrahmung:** Der UI-only-Pfad **`Part + SpecialMesh` / `StaticSpecialMesh`** bleibt bestehen. Statt die Mesh auf `CFrame.new()` zu setzen, übernimmt der Klon die relative Original-`CFrame` aus `model:GetPivot():ToObjectSpace(sourceMesh.CFrame)`. `PortraitMath.getCameraDistance` projiziert alle acht Bounding-Box-Ecken gegen **FOV 32**, Viewport-Seitenverhältnis und **0,82 Margin**, einschließlich Near-Padding. `PortraitBounds`, `PortraitDistance`, `PortraitAspectRatio` und `PortraitMargin` dienen der Diagnose. Tests prüfen die Owl-Maße und alle **42 Tiere / 167 Varianten** gegen vier unterschiedliche Karten-/Listen-Seitenverhältnisse einschließlich eines schmalen Viewports. Welt-Meshes, Bones, VFX und Animationen werden nicht verändert.

### 46.2 Regressionen und offene Abnahme

Lokal verifiziert sind **329 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **3.069 erlaubten Warnungen** und **0 Parse Errors**, StyLua Exit `0`, **519 Requires ohne fehlende Referenz** (`282` script-relative / `237` shared / `21` client-init), unverändertes Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.963.897 Bytes**. Alle **17 Source-Validatoren** und **16 place-fähigen Repository-Validatoren** sind grün. Die **14 Runtime-Dateien** bleiben nach erneuter Generierung byteidentisch. `AUDIO_SETTINGS_OK groups=2 default_volume=1 step=0.05 independent_toggles=true session_local=true sound_service=true workspace=true descendant_sounds=true scrollable_options=true init_order=true built=true`, `ANIMAL_SCALING_OK ... socket_scale=0.51975 socket_increase=1.575 additional_increase=1.05 reveal_independent=true` sowie die Reference-UI-/Inventory-Prüfungen bestätigen denselben Place. CI führt den neuen Audio-Validator vor und nach dem Build aus.

Roblox Studio und physische Geräte sind in der Linux-Sandbox nicht verfügbar. Offen bleiben die tatsächliche SoundGroup-Wiedergabe und der Mix, Slider-Drag sowie Touch/Gamepad-Bedienung, ON/OFF ohne hörbaren Musik-Neustart, die Erreichbarkeit aller Options auf kleinen Viewports, das sichtbare SpecialMesh-Framing einschließlich Badges und prozeduraler Varianten, die wahrgenommene Podestgröße ohne Ring-/Nachbarkollision sowie Instance Count, Speicher und FPS. Die projizierten Bounding-Box-Tests beweisen insbesondere nicht, wie die Engine die jeweilige FileMesh-Geometrie letztlich rendert; eine visuelle Owner-Abnahme bleibt erforderlich.

## 47. Gesichtsfokus, externe Button-Labels und größere Podest-Pets

### 47.1 Verbindlicher aktueller Stand

Dieser Nachtrag präzisiert die Punkte 3 und 4 aus Abschnitt 46.1 sowie die Button-Textdarstellung aus der Reference-UI. Layout v6, DataStore **v7**, Remote-Schemas, Server-Guards, Spielregeln, Audio-Regler, Welt-Templates, VFX, Animationen und die Hatch-Reveal-Skalierung bleiben unverändert.

1. **FileMesh-Skalierung und Pivot:** Der UI-only-Pfad **`Part + SpecialMesh` / `StaticSpecialMesh`** setzt jetzt `SpecialMesh.Scale = Vector3.new(SourceScale, SourceScale, SourceScale)` und `SpecialMesh.Offset = sourceMesh.PivotOffset.Position`. Damit wird die FileMesh relativ zu ihren ursprünglichen Upload-Dimensionen statt fälschlich relativ zur Part-Größe skaliert. Die relative Original-`CFrame`, autoritative `MeshId`/`ColorMap`, prozedurale Tints und der Fallback bleiben erhalten. Welt-Meshes, Bones, SurfaceAppearances und VFX werden nicht verändert.
2. **Gesichtsfokus:** `PortraitMath.CameraDirection = { 0.35, 0.18, 1 }` und `getFaceFocusOffset` wählen einen konservativen Fokus bei **18 % der Höhe und 24 % der Tiefe**. `getCameraDistance` projiziert alle acht um diesen Fokus verschobenen Bounding-Box-Ecken gegen **FOV 32**, Viewport-Seitenverhältnis, **0,82 Margin** und Near-Padding. `PortraitFocusOffset`, `PortraitMeshScale` und `PortraitMeshOffset` ergänzen die bestehenden Diagnoseattribute. Da die generischen Bones keine verlässliche Kopfposition liefern, ist dies kein behauptetes semantisches Head-Rig.
3. **Lesbare Button-Texte:** TextButtons ohne eigenes fachliches GuiContent erhalten ein vollflächiges **`ReferenceButtonLabel`** in weißem GothamBlack. Es synchronisiert native Textwechsel und übernimmt Skalierung, Umbruch, Alignment, RichText und TextSize-Constraints. Der native Text wird mit Reentrancy-Guard geleert; Close- und Custom-Content-Buttons erhalten keine Doppelbeschriftung. Das Label beginnt mit `Reference` und wird deshalb vom generischen Styler nicht überschrieben. Tabs, **AUTO-EQUIP BEST** und Slot-Status verwenden denselben Pfad.
4. **Podestgröße und Überstand:** `SocketPetVisualScale = 2.25` und `SocketPetOverhang = 0.5` ersetzen das vorherige Ringbudget. Die größte Mesh-Achse beträgt **3,6 Studs bei Tier 1** und **6,435 Studs bei Tier 8**. Bei **2,255 Studs Podestradius** sind **1,1275 Studs Überstand pro Seite** beziehungsweise **6,765 Studs volle Breite** erlaubt; Tier 8 erreicht **0,9625 Studs pro Seite**. Der kleinste Nachbarabstand beträgt **7,694538 Studs**. Alle **42 Tiere / 167 Varianten** werden gegen diese drei Grenzen geprüft. Die sichtbare Unterkante bleibt bei **1,65 Studs**; der Goldfisch misst jetzt **2,795631 Studs Höhe**, Zentrum **3,047815** und Oberkante **4,445631 Studs**.

### 47.2 Regressionen und offene Abnahme

`tests/PortraitMath.spec.lua`, `tests/FormationMath.spec.lua` und `tests/SocketScaleCatalog.spec.lua` sichern Fokus-Offsets, Mesh-Größen, Tier-Maxima, Überstand, Nachbarabstände, Unterkante und ungültige Eingaben. `scripts/validate_reference_ui.py`, `scripts/validate_inventory_auto_turret.py` und `scripts/validate_animal_scaling.py` prüfen die neuen Verträge in Source und Built-Place. Die aktuellen Gesamtmesswerte und Validator-Ausgaben stehen in [`gdd_completion_v1.md`](gdd_completion_v1.md).

Roblox Studio und physische Geräte sind in der Linux-Sandbox nicht verfügbar. Offen bleiben insbesondere die echte FileMesh-Darstellung mit Scale/Offset, die sichtbare Gesichtsführung bei Goldfish, Owl, Hamster und prozeduralen Varianten, externe Label-Darstellung und spätere Textwechsel auf Desktop/Mobile/Gamepad sowie die wahrgenommene Podestgröße und zulässige Überstände. Statische Projektionen und Built-Place-Prüfungen beweisen weder die Engine-Darstellung noch Lesbarkeit, Instance Count, Speicher oder FPS; diese Abnahme bleibt ausdrücklich offen.

## 48. Layout v7 – Stationen zur Mittelachse und sieben Wege

### 48.1 Verbindlicher aktueller Stand

Dieser Nachtrag ersetzt die Stationspositionen, Rotationen, Footprint-Mitten und die Weganzahl aus den Abschnitten 45–47. Der rechteckige **266 × 134** Hof, die acht Pads, 18 Steps, Brunnen bei **Z = 110**, DataStore **v7**, Menüs, Prompts, Remotes, Server-Guards, Spielregeln, Audio, Pet-Darstellung und Monetarisierung bleiben unverändert.

1. **Pet Index und Recycler:** Beide behalten ihre Basispositionen **−50/136** beziehungsweise **50/136**, wechseln aber von `RotationY = 180` auf **`RotationY = 0`**. Ihre Footprint-Mitten liegen dadurch bei **Z = 130** statt 142. Die Fronten bei **Z = 114** liegen innerhalb der **26 Studs** breiten `Path_CrossFront` bei **Z = 110**. `Path_Index` und `Path_Recycle` sind entfernt; es verbleiben **sieben statt neun Wegesegmente**.
2. **Leaderboard:** Die passive Station rückt von **65/65 auf 55/65** und behält `RotationY = 180`; ihre Footprint-Mitte bleibt bei **Z = 71**, nun bei **X = 55**. `Path_CrossFront` reicht von **X = −65 bis 55**, hat Mitte **X = −5** und Länge **120**. `Path_Leaderboard` verläuft rechtwinklig bei **X = 55**.
3. **Fusion und Rebirth:** Fusion liegt bei **−130/60** mit **`RotationY = -90`**, Footprint-Mitte **−124/60** und Front **−108/60**. Rebirth liegt bei **130/60** mit **`RotationY = 90`**, Footprint-Mitte **124/60** und Front **108/60**. Ihre Konsolen zeigen damit zur Mittelachse. Die kurzen oberen Anschlüsse haben Mitten **−106,5/54** beziehungsweise **106,5/54**, Breite **16** und Länge **√153 ≈ 12,369317 Studs**.
4. **Fallbacks:** `TeamService.movePrimaryPartToRotation` verwendet für Fusion, Recycler, Rebirth, Index und Leaderboard dieselben konfigurierten `RotationY`-Werte wie die statischen Modelle. Nähe-Guards und Prompts bleiben an den jeweiligen Konsolen verankert.
5. **Clearance:** Die minima betragen **12,000000** Service/Service zwischen Fusion und Marketplace, **41,524774** Service/Spieler zwischen Rebirth und `Player_7_Slot_6`, **2,950000** Service/Nature zwischen Fusion und Bush_West, **5,000000** Service/Main Structure zwischen Fusion und LeftStairs sowie **25,000000** Service/Terrasse zwischen Fusion und PlayerTerrace. Gallery Bridge/Service beträgt **17,865989** zwischen Recycle und GalleryBridge_03; Gallery Bridge/Nature bleibt **2,311011**. Der maximale Service-/Spieleradius beträgt **165,604952**, der Naturradius unverändert **176,899315 Studs**.

### 48.2 Regressionen und offene Abnahme

Lokal verifiziert sind **332 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.069 Warnungen / 0 Parse Errors**, StyLua Exit `0`, **519 Requires ohne fehlende Referenz**, Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.964.789 Bytes**. Alle **17 Source-Validatoren** und **16 Built-Place-Validatoren** sind grün; alle **14 Runtime-Dateien** sind nach erneuter Generierung byteidentisch. `MAIN_LAYOUT_OK ... paths=7 ... layout_version=7 rotations=verified built=true` bestätigt Positionen, CFrame-Rotationen, Weggeometrie und entfernte Diagonalwege in Source und Built-Place. Eine Top-down-Skizze aus den Runtime-CFrames bestätigt die Frontausrichtung und das Wegnetz, ist aber kein Roblox-Rendering.

Roblox Studio und physische Geräte bleiben für die visuelle Abnahme erforderlich: tatsächliche Konsolen- und Schilderausrichtung, Begehbarkeit aller sieben Wege und Stationszugänge, Prompt-Reichweiten, Kamera, Kollisionen, Sichtachsen, Mehrspieler-Verhalten, Instance Count, Speicher und FPS. Statische Clearance- und Built-Place-Prüfungen ersetzen diese Abnahme nicht.

## 49. Auto-Turret-Optionen zuerst im Marktplatz

### 49.1 Verbindlicher aktueller Stand

Dieser Nachtrag ändert ausschließlich die Anzeigereihenfolge im **TURRET**-Tab. `MarketplaceClient.upgradeDefinitions` legt jetzt fest: **1. Auto-Turret Damage, 2. Auto-Turret Speed, 3. Caliber, 4. Fire Rate, 5. Shell Breaker**. Die vorhandene Indexzuweisung an `LayoutOrder` übernimmt diese Reihenfolge für Maus, Touch und Gamepad. Upgrade-IDs, State-Keys, Kosten, Level, Multiplikatoren, Evolutionen und Server-Guards bleiben unverändert; Speed bleibt ohne die Damage-Freischaltung gesperrt und Stufe 1 ist weiterhin im ersten Damage-Kauf enthalten.

### 49.2 Regressionen und offene Abnahme

`scripts/validate_inventory_auto_turret.py` vergleicht die komplette Upgrade-Reihenfolge in Source und Built-Place mit der verbindlichen Liste und meldet `auto_order=damage_speed_first`. Lokal verifiziert sind **332 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.069 Warnungen / 0 Parse Errors**, StyLua Exit `0`, alle **17 Source-Validatoren** und **16 Built-Place-Validatoren** sowie ein Rojo-Build mit **11.964.789 Bytes**. Die sichtbare Scroll- und Fokusreihenfolge auf Desktop, Mobile und Gamepad bleibt eine Roblox-Studio-/Geräte-Abnahme.

## 50. Release-Vorbereitung – Store-Entwürfe und verbindliches Freigabe-Gate

### 50.1 Vorbereitete Artefakte

Unter `assets/store/` liegen ein eigener **512 × 512 Icon-Draft** und ein **1920 × 1080 Thumbnail-Draft**. `assets/store/create_store_artwork.py` erzeugt beide PNG-Dateien ausschließlich mit der Python-Standardbibliothek aus eigenen geometrischen Formen und einem eigenen Bitmap-Font. Wiederholte Läufe sind byteidentisch; die sichtbar als **DRAFT** markierten Bilder wurden zusätzlich visuell auf Lesbarkeit, Safe-Areas und Überschneidungen geprüft. Sie enthalten keine Pack-Screenshots und sind noch keine Store-Freigabe.

`docs/store_presence_v1.md` enthält englische Kurz-/Vollbeschreibung und Promo-Vorlagen ohne erfundene Codes oder Release-Termine. `docs/release_readiness_v1.md` definiert die Launch-Reihenfolge, externe Nachweise und den Umgang mit späteren Anpassungen. Die Galerie-Inseln bleiben Graybox ohne Ownership/Showcases, Animal-Idle bleibt prozedural und nicht rekonstruierbare alte Index-Runden bleiben `NOT RECORDED`; diese Scope-Grenzen benötigen eine ausdrückliche Launch-Entscheidung.

### 50.2 Release-Gate und verbleibende Blocker

`scripts/release_gate.py` prüft die acht namentlich bekannten Offers auf positive, eindeutige Store-IDs, die externen Owner-Nachweise und einen nicht leeren finalen Place-Build. **`tests/test_release_gate.py` enthält 6 bestandene Unit-Tests** und ist in CI eingebunden; CI prüft außerdem die reproduzierbare Store-Artwork-Generierung und setzt `PYTHONDONTWRITEBYTECODE=1`, damit keine Cache-Ordner in den Rojo-Build gelangen.

Lokal verifiziert sind weiterhin **332 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.069 Warnungen / 0 Parse Errors**, StyLua Exit `0`, **17 Source-** und **16 Built-Place-Validatoren** sowie **11.964.789 Bytes**. Der Gate-Lauf mit diesem Place endet erwartungsgemäß mit **`RELEASE_GATE_SUMMARY ready=false blocked=8`**: Store-IDs, Live-Gruppentest, Store-Produkte/-Preise, Audio/Mix, Asset-Rechte, Studio-/Geräte-QA, Store-Upload und Promo-/Live-Ops-Entscheidung. Erst `ready=true blocked=0` und eine anschließende ausdrückliche Owner-Freigabe erlauben Merge und produktive Veröffentlichung.

## 51. Verbindliche Launch-Entscheidungen des Owners

### 51.1 Umfang und Vorgaben

1. **Promo-Codes:** Der Launch startet ausdrücklich **ohne Promo-Codes**. `HATCH100` und `TEAM250` werden nicht implementiert; Owner-Checklistenpunkt 7 ist damit erledigt. Spätere Codes oder Live-Ops erfordern einen separaten Change mit serverseitiger Einlösung, Schema, Contracts, Missbrauchsschutz und Tests.
2. **Galerie-Inseln:** Die acht äußeren Inseln werden als **Graybox-Erkundungsumfang** akzeptiert. Ownership, Galerien und Pet-Showcases sind nicht Bestandteil dieses Launch und werden nicht im Store versprochen; ein späterer Ausbau bleibt separater Scope.
3. **Animal-Idle:** Das vorhandene **prozedurale Idle** wird nach visueller und Performance-QA für den Launch akzeptiert. Echte Animation-Tracks sind optional für eine spätere Erweiterung.
4. **Audio-Mix:** Verbindlich akzeptiert sind **Impact 0,35/maximal 6**, **Kristall 0,45/maximal 4**, **Weakspot 0,55/maximal 4** und **Hatch 0,70/maximal 1**. Die vier Sound-Assets/IDs, ihre Nutzungsrechte, Verdrahtung und Geräte-Abnahme bleiben offen.
5. **Weiterhin offen:** Für nicht rekonstruierbare Pet-Index-Runden vor DataStore v6 mit `NOT RECORDED` fehlt noch eine ausdrückliche Launch-Entscheidung. Balancing, FTUE und Store-Preise bleiben ebenfalls von Playtests beziehungsweise Owner-Entscheidungen abhängig.

### 51.2 Gate-Auswirkung

Die Entscheidungen sind in `docs/owner_checklist_v1.md`, `docs/release_readiness_v1.md`, `docs/store_presence_v1.md`, `docs/gdd_completion_v1.md` und `README.md` synchronisiert. Spielcode, Runtime-Assets, Store-IDs und produktive Konfiguration wurden nicht verändert. Die **6 Release-Gate-Unit-Tests** bleiben grün. Der Gate-Lauf mit dem vorhandenen Place meldet jetzt **`RELEASE_GATE_SUMMARY ready=false blocked=7`**: Store-IDs, Live-Gruppentest, Store-Produkte/-Preise, Audio-Assets/Rechte, Asset-Rechte, Studio-/Geräte-QA und Store-Upload. Der Promo-Punkt blockiert nicht mehr.

## 52. Release-Gate-Härtung für alte Index-Runden

### 52.1 Neue verbindliche Owner-Prüfung

Owner-Checklistenpunkt **7b** macht den bisher nur dokumentierten offenen Scope-Punkt zu einer echten Gate-Bedingung. Für nicht rekonstruierbare Pet-Index-Runden vor DataStore v6 muss der Owner entweder **`NOT RECORDED` für den Launch akzeptieren** oder die betroffene alte Index-Historie vor dem Launch ausblenden/zurückbauen. Es werden keine historischen Daten erfunden; die aktuelle Sammlung und neu ab DataStore v6 aufgezeichnete R1–R10-Archive bleiben unberührt.

### 52.2 Tests und aktueller Gate-Stand

`scripts/release_gate.py` erkennt Checklistenpunkt `7b` und meldet bei fehlender Entscheidung `legacy_index_scope_decision`. Ein neuer Regressionstest prüft genau diesen Fall bei bereits erledigtem Promo-Punkt; insgesamt bestehen jetzt **7 Release-Gate-Unit-Tests**. Der aktuelle Lauf meldet **`RELEASE_GATE_SUMMARY ready=false blocked=8`**: Store-IDs, Live-Gruppentest, Store-Produkte/-Preise, Audio-Assets/Rechte, Asset-Rechte, Studio-/Geräte-QA, Store-Upload und Legacy-Index-Scope. Der Anstieg von sieben auf acht Blocker kommt ausschließlich daher, dass der zuvor nicht vom Gate kontrollierte Alt-Index-Punkt jetzt sichtbar mitgezählt wird. Spielcode und Runtime-Assets bleiben unverändert.

## 53. Pet-Index – vollständige Entfernung der R1–R10-Archivfunktion

### 53.1 Verbindlicher aktueller Stand

Dieser Nachtrag ersetzt die Archiv-, History- und `NOT RECORDED`-Aussagen aus den früheren Abschnitten für den aktuellen Stand. Die früheren Abschnitte bleiben als historischer Verlauf unverändert. Die Owner-Entscheidung lautet ausdrücklich **„Archivfunktion entfernen“**, nicht lediglich alte Einträge auszublenden oder als nicht aufgezeichnet zu kennzeichnen.

1. **Nur noch die aktuelle Sammlung:** `PetIndexClient` zeigt ausschließlich die persistente **PETS**-Sammlung und den aktuellen Rebirth-Fortschritt. R1–R10-Tabs, History-Renderer, `latestHistoryLookup`, `CollectionTabs`, `NOT RECORDED` und die zugehörige Tab-Logik sind entfernt. Die Liste nutzt den freigewordenen Bereich direkt. Die aktuellen Meilensteine und Claims bleiben im vierten Tab **REBIRTH** unter **QUESTS** mit denselben Remotes und der bestehenden IndexWall-Näheprüfung.
2. **Keine Archivierung mehr:** `PetIndexMath.archiveRebirth`, `normalizeHistory`, `MaxHistory`, der `beforeReset`-Callback und `ArchiveFailed` sind entfernt. `RebirthService` ruft `RebirthMath.applyRebirth` ohne Archiv-Callback auf. `petIndexHistoryEntry`, das Snapshot-Feld `history` und `InterfaceShellMath.getCollectionTabState` existieren nicht mehr. `RequestPetIndex` und `PetIndexChanged` replizieren keine Legacy-History.
3. **Legacy-Rohdaten ohne Datenverlust:** DataStore **v7** und `GameConfig.Version = 7` bleiben unverändert; es gibt keine DataStore-Löschung und keinen Schema-Drop. Eine vorhandene `petIndex.history`-Tabelle wird von `PetIndexMath.ensureData` unverändert einschließlich unbekannter Felder übernommen, aber nicht normalisiert, repliziert, angezeigt oder neu beschrieben. Die generischen `deepCopy`-, `fillMissing`- und Save-Pfade lassen sie erhalten. Rebirth löscht weiterhin nur `progress`, `claimed` und `roundHatches`; `discovered` und die dormanten Legacy-Rohdaten bleiben erhalten, und es entsteht kein neuer Archive-Eintrag.
4. **Verträge und Store-Text:** `contracts/remotes_and_schemas.md`, `contracts/asset_anchors.md`, die aktuellen Docs und der englische Store-Text beschreiben nur noch die aktuelle Sammlung. Die Source-/Built-Validatoren verlangen den Removal-Vertrag und verbieten die alten Archivpfade, statt deren frühere Existenz zu verlangen.

### 53.2 Regressionen, Gate und offene Abnahme

Lokal verifiziert sind **330 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.026 Warnungen / 0 Parse Errors**, StyLua Exit `0`, **514 Requires ohne fehlende Referenz** (`282` script-relative / `232` shared / `21` client-init), unverändertes Remote-Wiring **40/24/24/16/24**, alle **17 Source-Validatoren** und **16 Built-Place-Validatoren** sowie ein Rojo-Build mit **11.949.403 Bytes**. Die Runtime- und Store-Artefakte sind bei wiederholter Generierung byteidentisch. Die Tests sichern insbesondere, dass die Archiv-API fehlt, Snapshots kein `history` enthalten, das Remote-Schema ein mitgesendetes `history` als unbekanntes Feld ablehnt, Rebirth keine neue Runde archiviert und vorhandene Rohdaten einschließlich unbekannter Felder unverändert bleiben. `GDD_COMPLETION_OK ... history=removed legacy_raw_preserved=true built=true` bestätigt denselben Place.

Owner-Checklistenpunkt **7b** ist nach diesem grünen Lauf erledigt. Die **7 Release-Gate-Unit-Tests** bestehen; der Gate-Lauf mit dem finalen lokalen Place meldet erwartungsgemäß **`RELEASE_GATE_SUMMARY ready=false blocked=7`**: Store-IDs, Live-Gruppentest, Store-Produkte/-Preise, Audio-Assets/Rechte, Asset-Rechte, Studio-/Geräte-QA und Store-Upload. `legacy_index_scope_decision` blockiert nicht mehr.

Roblox Studio und physische Geräte sind in der Linux-Sandbox nicht verfügbar. Offen bleiben die sichtbare Darstellung ohne History-Tabs, Maus/Kamera/Gamepad/Touch, Prompt- und Claim-Abläufe, echte DataStore-Migration/Save/Rejoin mit wertgleich erhaltenen und nicht replizierten Legacy-Rohdaten, Rebirth ohne neue Archive, Mehrspieler, Store-Käufe und FPS. Statische Tests und der Rojo-Build ersetzen diese Abnahme nicht.

## 54. Boss & XP – Level-Progression, Safety-Reroll und Recovery

### 54.1 Verbindlicher aktueller Stand

Dieser Nachtrag ersetzt für den aktuellen Stand den früheren harten 60-Sekunden-DPS-Cap und die konstante Boss-Tier-Verteilung. Er enthält ausschließlich das vom Owner freigegebene Paket **„Erst Boss & XP“**. Rebirth-Schwellen und -Kosten, Shards, Gems, Map, Multiplayer-Anreize, Bulk-Fusion, Index-Claims, Leaderboard-Darstellung und die acht Store-Angebote mit weiterhin `StoreId = 0` und ohne Preise bleiben unverändert.

1. **XP und Level:** Jeder berechtigte, nicht doppelte Hatch vergibt **10 XP** in derselben Servermutation wie `totalHatches`, Pet-Index und Questfortschritt. Für das nächste Level werden **`50 + 10 × (aktuelles Level − 1)` XP** benötigt; das Maximum ist **Level 80**. Level 2 wird nach 5 Hatches erreicht, Level 10 nach insgesamt 81 Hatches und Level 80 nach 3.476 Hatches. `PlayerDataMath.migrateV8` migriert additiv von DataStore **v7 auf v8**: Fehlt XP beim ersten Wechsel, wird sie aus **`totalHatches × 10`** abgeleitet; vorhandene XP wird nicht überschrieben. Die Migration ist idempotent, erhält Economy, Pending-Rewards und dormante Legacy-Index-Rohdaten und läuft vor `fillMissing`. XP und das aus XP abgeleitete Level bleiben bei Rebirth erhalten.
2. **Level-Wahrscheinlichkeiten:** Die Gewichte für Tier 1–8 werden zwischen den folgenden Stützstellen linear interpoliert und zu Wahrscheinlichkeiten normiert:

   | Level | T1 | T2 | T3 | T4 | T5 | T6 | T7 | T8 |
   | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
   | 1 | 90 | 8 | 2 | 0 | 0 | 0 | 0 | 0 |
   | 5 | 70 | 20 | 8 | 2 | 0 | 0 | 0 | 0 |
   | 10 | 50 | 25 | 15 | 7 | 3 | 0 | 0 | 0 |
   | 20 | 25 | 25 | 20 | 15 | 10 | 5 | 0 | 0 |
   | 40 | 10 | 15 | 20 | 20 | 15 | 10 | 6 | 4 |
   | 60 | 5 | 10 | 15 | 20 | 20 | 15 | 10 | 5 |
   | 80 | 2 | 5 | 10 | 15 | 20 | 20 | 18 | 10 |

3. **Lobby-Level:** Bei **1–2 Spielern** wird der normale Durchschnitt aller verbundenen Level verwendet, bei **3 Spielern** der Median. Ab **4 Spielern** werden je ein niedrigster und höchster Wert entfernt und die verbleibenden Level gemittelt. Anschließend multipliziert aktiver `ServerLuckBoost` die interpolierten Gewichte der Tiers 2–8 mit **`1 + L`**, maximal **`L = 4`**; Tier 1 bleibt unverändert.
4. **Safety-Reroll:** Ein Tier ist unsicher, wenn seine mit Spielerzahl und Pets skalierten Gesamt-HP über **`Lobby-DPS × 180 s`** liegen. Nach einem unsicheren Roll entfernt der Server die unsicheren Tiers aus der Gewichtung, renormalisiert die verbleibenden Wahrscheinlichkeiten und rollt erneut. **Tier 1 bleibt immer als Fallback möglich.** Der frühere harte `min(Roll, DPS-Cap)` wird nicht wiederhergestellt.
5. **Recovery:** Nach **zwei aufeinanderfolgenden gehatchten Runden über 240 Sekunden** wird der nächste Spawn um eine Tier-Stufe gesenkt, mindestens Tier 1; danach startet der Zähler neu. Eine schnellere Runde setzt den Zähler ebenfalls zurück. Es gibt keinen starren Spawn-Timer.
6. **DPS und Pet-HP:** Die Startkanone verwendet **`BaseDamage = 10`** bei unveränderter Cooldown-Kurve und damit **25 nominale DPS** statt zuvor 12,5. Jedes gültig ausgerüstete Pet erhöht die Boss-HP jetzt um **10 %** statt zuvor 25 % (`PetHPScale = 0.10`). Ein Solo-Common-Ei hat 2.400 HP ohne Pets und 3.360 HP mit vier Pets. Die schadensbasierten Reward-Schwellen bleiben unverändert.
7. **Sichtbarkeit und Diagnose:** Unter der persönlichen DPS-Anzeige zeigt eine **LevelMeter**-Pill Level, XP-Fortschritt und bei Level 80 **MAX**. Ein Level-up erscheint im Hatch-Toast als `LEVEL <n>`. F3 enthält Level, Lobby-Level, XP, ursprünglichen Roll, Safety-Cap, Reroll und Recovery. Lokale Telemetry protokolliert `cycle_started` mit den Spawn-Diagnosen und `cycle_finished` mit Tier und Clear-Zeit.

### 54.2 Regressionen, Gate und offene Abnahme

Lokal verifiziert sind **336 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.040 Warnungen / 0 Parse Errors**, StyLua Exit `0`, **517 Requires ohne fehlende Referenz** (`282` script-relative / `235` shared / `21` client-init), unverändertes Remote-Wiring **40/24/24/16/24**, alle **17 Source-Validatoren** und **16 Built-Place-Validatoren** sowie ein Rojo-Build mit **11.967.835 Bytes**. Die Tests decken XP-Kurve und Migration, Interpolation, Trimmed Mean, Luck-Cap, Safety-Renormalisierung, Recovery, die verdoppelte Cannon-Kurve, die neue Pet-HP-Skalierung und den Erhalt von XP bei Rebirth ab. `BOSS_EGG_V8_OK` und `GDD_COMPLETION_OK ... level_system=true ... built=true` bestätigen denselben Place. Die **7 Release-Gate-Unit-Tests** bestehen; das Release-Gate bleibt erwartungsgemäß mit **`ready=false blocked=7`** wegen der unveränderten externen Store-, Audio-, Rechte-, Gruppen-, Studio-/Geräte- und Upload-Punkte gesperrt. Ein grüner CI-Lauf für diesen Head wird nicht behauptet.

Roblox Studio, physische Geräte und produktive DataStores sind in der Linux-Sandbox nicht verfügbar. Offen bleiben insbesondere die echte v7→v8-Migration und Rejoin, Offline-/Pending-Rewards mit genau einmaliger XP, LevelMeter und Level-up-Toast auf Desktop/Mobile/Gamepad, 1/2/4/8-Spieler-Lobbys mit Level-Ausreißern, tatsächliche Safety-/Recovery-Clear-Zeiten und Balance, Mehrspieler-Verhalten sowie FPS und Speicher. Statische Tests und der Rojo-Build ersetzen diese externe Abnahme nicht.

## 55. Technical- und Stability-Audit mit reproduzierbarer Balancing-Baseline

### 55.1 Verbindlicher aktueller Stand

Dieser Nachtrag dokumentiert den Audit auf Baseline `fe2c4918239a048ae11bb141e614bb146c10bed6`; die alte und die neu ausgewählte Baseline sind identisch, weil die Referenz bei Arbeitsbeginn bereits der jüngste Remote-Branch war. Frühe Abschnitte bleiben historische Dokumentation. Der vollständige Befund mit Klassifikationen, Reproduktionen, Risiken und Owner-Optionen steht in [`audits/technical_stability_audit_2026-12-31.md`](audits/technical_stability_audit_2026-12-31.md).

1. **Reward-UID-Fix:** `HatchRewardMath.acknowledge` löscht den verarbeiteten Pending-Eintrag, aber nicht mehr den `processedRewards`-Marker. `enqueue` nimmt eine bereits verarbeitete UID nicht erneut auf; ein bereits pending Retry kann einen Abbruch vor dem Pet-Grant weiterhin heilen. Eine nach dem Acknowledge erneut eingereichte gleiche UID erzeugt damit kein zweites Pet und keinen zweiten Index-/Hatch-/Quest-/XP-Effekt, auch nicht nach simuliertem Recycling. Die Marker-Tabelle wächst mit jeder Reward-UID; DataStore-Größe und Retention bleiben offene Prüfpunkte. Bereits acknowledged alte Marker werden nicht rekonstruiert.
2. **Weakspot-Timeout-Fix:** `WeakspotMath.canRecordHit` und die serverseitige Registrierung prüfen `expiresAt` bei Target-Erzeugung und Treffer. Abgelaufene Weakspots erzeugen keine Combo, keinen Crit und keinen zweiten Respawn mehr; ein ansonsten gültiger Schuss kann nur noch normalen Layer-Schaden verursachen. Cannon-Telemetry verwendet den tatsächlich akzeptierten Weakspot-Status.
3. **Offener numerischer Grenzfall:** Bei `version = 7`, fehlender XP und `totalHatches = 1e308` läuft die Migration derzeit über `math.huge` und normalisiert anschließend auf 0 XP. Das ist reproduziert, aber wegen der nicht darstellbaren exakten Gesamt-XP nicht stillschweigend durch eine neue Save-Policy oder Level-80-Kappung geändert. Die Owner-Optionen sind im Audit dokumentiert.
4. **Offener Legacy-Fall:** Rewards ohne `petUid` besitzen nur eine queue-lokale Fallback-Identität und können nach Acknowledge erneut verarbeitet werden. Die Reproduktion ergab zwei Index-/Round-Hatches. Eine UID-Migration, Quarantäne oder Bestandsdatenreparatur erfordert eine ausdrückliche Owner-Policy; der neue UID-Fix wird nicht als Lösung für diese Legacy-Rewards dargestellt.
5. **Keine Balancing-Änderung:** Armor, Pet-HP, Safety 180 s, Recovery 240 s/zwei Runden, Last Hit, Reward-Tiers, XP-Kurve, Auto-Turret-Kosten, Fusion, Shards/Gems, Rebirth-Anforderungen, Map, Store-Angebote und DataStore v8 bleiben unverändert. DataStore-Read-only-, Save-/Release-Risiken sowie nominale gegen effektive DPS sind als Risiken beziehungsweise Designpunkte klassifiziert, nicht als behobene Bugs dargestellt.

### 55.2 Baseline, Regressionen und offene Abnahme

[`audits/balance_baseline_2026-12-31.json`](audits/balance_baseline_2026-12-31.json) wird durch `scripts/balance_baseline.lua` aus den aktuellen Luau-Funktionen erzeugt und durch `scripts/validate_balance_baseline.py --check-generated` bytegenau reproduziert. Sie enthält **192 Szenarien**, **4 gemischte Active/AFK-Lobbys** und **20 Join/Leave-Tierzeilen**. Beispiele unter den ausdrücklich dokumentierten Perfect-Hit-Annahmen: Solo/Level 1/ohne Pets/manuell 96 s Clear und 10 % Safety-Reroll; Auto Stufe 6 erreicht 16 DPS gegen 25 manuelle Basis-DPS bei kumuliert 12.500 Coins; Level 80 benötigt 34.760 XP/3.476 Hatches ohne XP-Kappung. Echte Aim-, Armor-, Last-Hit-, Clear-, Recovery- und Mehrspieler-Messwerte bleiben **UNVERIFIED**.

Lokal verifiziert sind **343 Standalone-Tests**, **145 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.040 Warnungen / 0 Parse Errors**, StyLua Exit `0`, **531 Requires ohne fehlende Referenz** (`296` script-relative / `235` shared / `21` client-init), unverändertes Remote-Wiring **40/24/24/16/24**, **19 Source-Validatoren** und **18 Built-Place-Validatoren**. Der Rojo-Build umfasst **11.980.278 Bytes**; Runtime-Artefakte, Store-PNGs und ein zweiter Place-Build sind byteidentisch reproduziert. Die **7 Release-Gate-Unit-Tests** bestehen; das Gate bleibt erwartungsgemäß mit **`ready=false blocked=7`** wegen Store-IDs, Live-Gruppentest, Produkten/Preisen, Audio, Asset-Rechten, Studio-/Geräte-QA und Store-Upload gesperrt.

Roblox Studio, physische Geräte und produktive DataStores waren nicht verfügbar. Offen bleiben insbesondere echte Reward-/Weakspot-Races, DataStore-Migration und Save-Reihenfolge, Session Locks, Rejoin/Disconnect, 1/2/4/8-Spieler-Lobbys, tatsächliche Balance und FPS. Ein grüner CI-Lauf für diesen Head und Release-Bereitschaft werden nicht behauptet.

## 56. Stability-Follow-up: transaktionale Rewards und serielle Sessions

### 56.1 Verbindlicher aktueller Stand

Dieser Nachtrag dokumentiert den zweiten Stability-Lauf auf Baseline `6006aa65272b205a2503b03ba382e628b9f43450`. Die erneute Remote-Prüfung bestätigte diesen Branch-Tip als jüngste Spitze; `main` wurde nicht verwendet. Der erste Audit und Abschnitt 55 bleiben historische Dokumentation. Befunde, Reproduktionen, Code-Referenzen, Nebenwirkungen und weiteren Owner-Schritten stehen in [`audits/stability_followup_2026-12-31.md`](audits/stability_followup_2026-12-31.md).

1. **Atomare Reward-Grenzen:** `PlayerDataMath.updateAtomic` und `DataManager.updatePlayerAtomic` rollen kritische Index-/XP-/Quest-, Pet-Grant- und Acknowledge-Mutationen bei Fehlern vollständig zurück. Sieben injizierte Grenzen werden gegen eine fehlerfreie Kontrollmutation getestet. UID-/Identitätskollisionen werden vor der Index-Mutation abgelehnt; bestehende Pet-Visuals werden UID-idempotent erneut präsentiert. Andere häufige Gameplay-Mutationen wurden nicht pauschal auf Copy-on-Write umgestellt.
2. **Legacy-Policy „Reparatur + Fail-closed“:** DataStore **v9** repariert fehlende Pet-/Reward-UIDs deterministisch aus stabilen Pet-Feldern. Kollisionen, ungültige Identitäten und mehrdeutige Rewards werden vollständig in `petIndex.quarantinedPets` beziehungsweise `petIndex.quarantinedRewards` verschoben, niemals still gelöscht. `processedRewardCount` wird aus den Markern abgeleitet. Quarantäne und vorhandene `petIndex.history`-Rohdaten bleiben wertgleich stored-only und werden weder repliziert noch angezeigt; Rebirth löscht sie nicht.
3. **Begrenzte Duplikat-Marker:** `PetIndexConfig.MaxProcessedRewards = 4096` blockiert neue Marker mit `RewardRetentionLimit`, bevor Index oder XP mutieren. Neue Rewards bleiben pending, alte Marker werden nicht evikt und verarbeitete Retry-UIDs dürfen weiterhin heilen. Ein bereits größerer Altbestand wird nicht abgeschnitten. Pending-Rewards können im Notfallzustand weiter wachsen und erfordern eine ausdrückliche spätere Owner-Migration; dies ist keine dauerhafte Retention-Lösung.
4. **Read-only und serielle Sessions:** `SessionActionMath` serialisiert Saves, Reward-Enqueues und Release pro Spieler; pendende Save-Requests werden koalesziert, Reward- und Release-Actions bleiben einzeln FIFO-geordnet. Snapshots entstehen erst bei der Verarbeitung; Revisionen verhindern das Löschen neuerer Dirty-Stände. `releasing` sperrt neue Mutationen, Rewards vor dem Release laufen vor dem finalen Snapshot und Rewards danach nach dem Lock-Release offline. Read-only-Loads blockieren Mutation und Save, trennen vor Attach mit englischer Meldung und verbrauchen Offline-Rewards nicht. Fehlgeschlagene Releases bleiben als `orphaned` für Retry erhalten; periodische Saves pausieren, der erste Retry folgt nach `SaveInterval`, weitere nach `SessionTimeout`, und Rejoin bricht den Retry ab sowie setzt dessen Zähler zurück.
5. **Weakspot-Nacharbeit:** `WeakspotMath.canRecordHit` verlangt eine finite Zeitquelle. Cannon-Telemetry und Tracer entstehen erst nach `recordShot` mit `acceptedWeakspot = weakspotAccepted == true`; abgelaufene Treffer erscheinen nicht mehr als akzeptierter roter Weakspot-Treffer. Die echte Frame- und Tracer-Darstellung bleibt externe QA.
6. **Keine Balancing- oder Store-Änderung:** Armor, Pet-HP, Safety 180 s, Recovery 240 s/zwei Runden, Last Hit, Reward-Tiers, XP-Kurve, Auto-Turret-Kosten, Fusion, Shards/Gems, Rebirth-Anforderungen, Map, acht Store-Offers, IDs und Preise bleiben unverändert. Die analytische Baseline behält 192 Szenarien, 4 gemischte Lobbys und 20 Join/Leave-Zeilen; nur `configVersion` steigt auf 9. Der extreme Legacy-Fall `totalHatches = 1e308` bleibt offen und wird nicht durch XP-Kappung oder Sättigung „repariert“.

### 56.2 Regressionen und offene Abnahme

Verifiziert sind **363 Standalone-Tests**, **7 Release-Gate-Unit-Tests**, **147 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.050 Warnungen / 0 Parse Errors**, StyLua Exit `0`, **538 Requires ohne fehlende Referenz** (`299` script-relative / `239` shared / `21` client-init), Remote-Wiring **40/24/24/16/24**, **20 Source- und 19 Built-Validatoren** sowie `BALANCE_BASELINE_OK scenarios=192 mixed=4 joinLeave=20 reproducible=True`. Der Rojo-Place umfasst **12.024.416 Bytes** mit SHA-256 `7e226630dbd1d86debc0c3cb3ee66d767c256eda08f8a196d271060cfba06458`; **14 Runtime-Dateien und 2 Store-PNGs** sowie ein zweiter Place sind byteidentisch reproduziert. Das Release-Gate bleibt erwartungsgemäß bei **`ready=false blocked=7`** mit Exit `1` wegen Store-IDs, Live-Gruppentest, Produkten/Preisen, Audio, Asset-Rechten, Studio-/Geräte-QA und Store-Upload. CI-Lauf [52993781145](https://github.com/MSale11/CrackTheEgg/actions/runs/52993781145) ist für Code-Head `71d0cc86f1e997c89c2caf64d9754674fa0d2b4e` einschließlich 363 Tests und beider Follow-up-Validatoren als `success` beobachtet; der aktuelle Delivery-Head und sein CI-Status stehen im PR-Body.

**UNVERIFIED** bleiben Roblox Studio, physische Geräte, echte Grant-/Weakspot-/Pet-Visual-Races, produktive DataStores und Bestandsdaten, Migration bis v9, Session Locks, Save-/Release-Timing, BindToClose, Rejoin/Disconnect, verteilte Offline-Rewards, Mehrspieler, Balance, FPS und Speicher sowie Store-, Audio- und Asset-Rechte-Abnahme. Der server-lokale produktive Memory-Fallback meldet `false` und ist keine verteilte durable Queue. Release-Bereitschaft wird nicht behauptet; PR #15 bleibt Draft und wird nicht gemergt.

## 57. P0 Stability: revisionssichere Saves und durable Reward-Retry

### 57.1 Verbindlicher aktueller Stand

Dieser Nachtrag dokumentiert die P0-Nacharbeit auf Baseline `c7ed9dbb053a3e3c3bab6dc12de997acfbd881b3`; Abschnitte 55 und 56 bleiben historische Dokumentation. Der vollständige Befund steht in [`audits/stability_p0_2026-12-31.md`](audits/stability_p0_2026-12-31.md). Die finale Suite wurde gegen ein temporäres Archiv dieser Baseline gegengeprüft: **15 von 19 produktionsnahen Fällen waren dort rot**, vier Kontrollen blieben grün. Auf dem Arbeitsstand sind alle 19 grün.

1. **Revision statt fremder Save-Bestätigung:** Jeder `savePlayer`-Auftrag erfasst seine `targetRevision` beim Aufruf. `saveSessionNow` erfasst den Snapshot erst bei Ausführung und persistiert `session.revision` als Nachweis. Coalescing über `findPending` ist nur bei ausreichender Zielrevision zulässig; `persistedRevision` muss mindestens die Aufruferrevision erreichen. Mutation nach einem Snapshot erzeugt einen abgedeckten Folgesave in derselben FIFO. Fehlende oder ersetzte Sessions melden `false`, nicht länger still `true`.
2. **Fail-closed Save und Lock:** `saveFailed` sperrt produktive Mutationen bis zum erfolgreichen Recovery-Save; `lockLost` sperrt Mutationen, weitere Schreibzugriffe und auch den lokalen Rollback auf dem verworfenen Stand. `canRollback` erlaubt nur den korrektiven Receipt-Rollback nach gewöhnlichem Save-Fehler. Receipt prüft die Mutationssperre vor einem lokalen Processed-Marker und gibt ohne nachweislich persistierten Save kein `PurchaseGranted` aus. Finale Save-/Lock-Release-Fehler halten die Session und melden `false`; ein Rejoin stellt recovery-fähige Orphans wieder her und bricht deren Retry ab.
3. **Reward-Retry-State-Machine:** `finishHatch` claimt nur bei `queueReward == true`. Der Claim speichert initial Pending/Recovery, dann Grant einschließlich Index/XP/Quests/Pet bei weiterhin Pending, dann Acknowledge. Erst nach dem Acknowledge-Save laufen Presentation und externe Events. `TeamService.addPet(..., true)` und `presentPetGrant` trennen Datenmutation und Visuals. Das ist **keine verteilte Transaktion**: Retry ist UID-idempotent, aber Visuals, Telemetry und Remote-Events können nach einem Abbruch ausgelassen werden und sind nicht exactly-once.
4. **Offline-Recovery ohne vorzeitigen Verbrauch:** Server-lokale Offline-Kopien bleiben nach dem Merge mit einer Recovery-Revision erhalten, bis ein Save diese Revision bestätigt. Erst dann werden nur die übernommenen Einträge entfernt. Die Kopie bleibt ausdrücklich keine verteilte durable Queue und kann bei einem Prozessabsturz verloren gehen. Offline-Writes entfernen abgelaufene Locks, und produktive Saves verlangen exakte Lock-Ownership, damit eine alte Session keinen Offline-Reward überschreiben kann. Reine Legacy-Reparatur/Quarantäne ohne Pending-Grant wird ebenfalls gespeichert; Equipment wird nach Migration normalisiert.
5. **Retention weiterhin Owner-Blocker:** `MaxProcessedRewards = 4096` bleibt unverändert und ist keine gelöste Retention-Strategie. Die Marker-Grenze liegt nach Level 80 bei 34.760 XP/3.476 Hatches nur etwa 620 weitere Hatches entfernt; danach können neue Rewards/XP stoppen. Pending, Quarantäne und Offline-Kopien können weiter wachsen. Kompaktere Deduplizierung, versioniertes Archiv oder separater Outbox-/Dedup-Speicher sind im Audit als Optionen mit Risiken beschrieben. Reale Bytegrößen sind UNVERIFIED. Keine Erhöhung, Eviction, Legacy-Truncation, XP-Kappung oder Precision-Migration ohne ausdrückliche Owner-Entscheidung.
6. **Keine Balancing- oder Store-Änderung:** DataStore bleibt v9; `session.revision` ist ein optionaler Nachweis. Armor, Boss-HP, DPS, Safety/Recovery, Reward-Tiers, Last Hit, Pet-HP, XP-Kurve, Fusion, Auto-Turret-Preise, Shards/Gems, Rebirth, Map, Store-Offers, IDs und Preise bleiben unverändert. Auch `totalHatches = 1e308` und die bisherigen Weakspot-Zeit-/Tracer-Fixes bleiben unverändert.

### 57.2 Regressionen und offene Abnahme

Der Produktions-Harness lädt die echten DataManager-, ReceiptHandler-, HatchPoolService-, PetIndexService- und TeamService-Module; nur Roblox-Dienste, Presentation und DataStore sind kontrolliert gefälscht. Test-Hooks existieren nur im temporär generierten Runner, nicht in produktiven Dateien. `python3 scripts/test_server_stability.py` ist in CI verdrahtet und deckt 19 Fälle ab: revisionssicheres Coalescing, Receipt-Save-/Session-Fehler, Before-/After-Write-Fehler, Lock-Verlust vor Grant/Acknowledge, Unterbrechung nach Grant, Reward/Leave/Release-FIFO, finale Save-/Lock-Fehler, Orphan-Rejoin, Offline-Recovery, Legacy-Vollpfad/Quarantäne/Equipment und tatsächliche v7-Migration.

Lokal verifiziert sind **365 Standalone-Tests**, **19/19 Produktions-Fault-Injection-Tests** (Baseline-Gegenlauf 15/19 rot), **148 Syntaxdateien**, **7 Release-Gate-Unit-Tests**, Luau-LSP Exit `0`, Selene **0 Errors / 3.053 Warnungen / 0 Parse Errors**, StyLua Exit `0`, **20 Source- und 19 Built-Validatoren**, **538 Requires ohne fehlende Referenz** (`299` script-relative / `239` shared / `21` client-init) und Remote-Wiring **40/24/24/16/24**. `BALANCE_BASELINE_OK scenarios=192 mixed=4 joinLeave=20 reproducible=True` bleibt unverändert. Der Rojo-Place umfasst **12.059.313 Bytes** mit SHA-256 `a251ded9b6b3d48760a8aa636f1d34a198ccd0287f8744d9fc29d463e3dfaf82`; ein zweiter Place sowie **14 Runtime-Dateien und 2 Store-PNGs** sind byteidentisch reproduziert. `git diff --check` ist sauber. Das Release-Gate bleibt erwartungsgemäß bei **`ready=false blocked=7`** mit Exit `1`. Der CI-Status wird erst nach Push für den exakten Delivery-Head beobachtet und im PR-Body festgehalten; finale Working-/Staged-Secret-Scans sind Teil der Delivery.

**UNVERIFIED** bleiben Roblox Studio und Geräte, echte Bestandsdaten und DataStore-Bytegrößen, echte UpdateAsync-Atomarität und After-Write-Timings, Session-Lock-Fencing, lange Service-Yields, produktive Migration, Leave/Reward/Release/Rejoin-/Disconnect-Races, BindToClose, verteilte Offline-Recovery, Multiplayer, exactly-once Presentation über Prozessabstürze sowie Store-, Audio- und Asset-Rechte-Abnahme. Der Release-Gate darf weiterhin `ready=false blocked=7` melden; die Retention-Entscheidung ist zusätzlich ein Merge-Blocker. Release-Bereitschaft wird nicht behauptet; PR #15 bleibt Draft und wird nicht gemergt.

## 58. P0-Nachreview: FIFO-Alter und durchgängige Gameplay-Sperren

### 58.1 Verbindlicher aktueller Stand

Dieser Nachtrag ergänzt die Nachreview auf Baseline `e91302608dd2e72232c0cb5f06fac8bc8235e57f`; Abschnitt 57 bleibt historische Dokumentation. Die erweiterte Suite wurde gegen ein frisches Archiv dieser Baseline geprüft: **9 von 30 Fällen waren rot**, auf dem korrigierten Stand sind **30/30 grün**. Details stehen in [`audits/stability_p0_2026-12-31.md`](audits/stability_p0_2026-12-31.md) Abschnitt 8.

1. **Ältere Rewards vor Release:** `releasePlayer` darf eine bereits eingereiht, aber noch nicht gestartete ältere Reward-Action nicht durch `SessionReleasing` verwerfen. `isCurrentActionBeforeRelease` erlaubt diese Ausnahme nur, wenn sich die Release-Action nachweislich hinter der aktuellen Reward-Action in derselben FIFO befindet. Der Reward wird vor dem finalen Snapshot durable gespeichert. Spätere Rewards bleiben hinter dem Release und laufen nach einem erfolgreichen Release offline; direkte Gameplay-Mutationen bleiben während `releasing` gesperrt.
2. **Zentrale Daten- und Boss-Sperre:** `DataManager.assertMutable` und `getData` verwenden denselben Mutationszustand wie `updatePlayer`/`updatePlayerAtomic`. Dadurch erreichen Quest- und Monetization-Reads ihre `ensureData`-Normalisierung nach `saveFailed`/`lockLost` nicht mehr. Zusätzliche Guards vor Layer-Break, `recordArmorBlock`, `recordShot` und `recordPetShot` verhindern Weakspot-, Combo-, HP- und Damage-Mutationen auch bei direktem Aufruf oder bereits unterwegs befindlichen Pet-Projektilen. Receipt prüft die Sperre vor dem Datenzugriff.
3. **Echte Servicepfade im Test:** Der Harness lädt jetzt zusätzlich die tatsächlichen CannonService-, PetCombatService-, QuestService- und MonetizationService-Module. Neue Fälle decken queued Reward hinter blockiertem Save, Cannon-/Direkt-/Weakspot-Schüsse, Pet-Heartbeat und In-flight-Impact, Armor-Combo-Reset sowie Quest-/Monetization-Normalisierung ab. Gesunde Cannon- und Pet-Kontrollen verändern auf beiden Ständen nachweislich HP und Damage, sodass die Sperr-Tests nicht durch ungültige Zielgeometrie grün werden.
4. **Unveränderter Scope:** Keine Balancing-, Store-, XP-, Retention- oder Save-Versionsänderung. `MaxProcessedRewards = 4096`, die Owner-Optionen A/B/C und `totalHatches = 1e308` bleiben unverändert. Die Retention-Entscheidung bleibt ein Merge-Blocker.

### 58.2 Regressionen und offene Abnahme

Aktuell verifiziert sind **365 Standalone-Tests**, **30/30 Produktions-Fault-Injection-Tests** (Baseline-Gegenlauf 9/30 rot), **148 Syntaxdateien**, **7 Release-Gate-Unit-Tests**, Luau-LSP Exit `0`, Selene **0 Errors / 3.053 Warnungen / 0 Parse Errors**, StyLua Exit `0`, **20 Source- und 19 Built-Validatoren**, **538 Requires ohne fehlende Referenz** (`299` script-relative / `239` shared / `21` client-init) und Remote-Wiring **40/24/24/16/24**. `BALANCE_BASELINE_OK scenarios=192 mixed=4 joinLeave=20 reproducible=True` bleibt unverändert. Der Rojo-Place umfasst **12.070.216 Bytes** mit SHA-256 `9c31c35da3795ae545ea17f7bbd5f86171b9ba18e70fd2268592e32d1ba76521`; ein zweiter Place sowie **14 Runtime-Dateien und 2 Store-PNGs** sind byteidentisch. `git diff --check` ist sauber, das Release-Gate bleibt bei **`ready=false blocked=7`**. Finale Working-/Staged-Secret-Scans und der CI-Status für den neuen Delivery-Head werden vor Delivery im PR-Body festgehalten.

**UNVERIFIED** bleiben echte Roblox-Schuss-/Weakspot-/Pet-Visual-Races, Studio und Geräte, produktive DataStores und Bestandsdaten, echte UpdateAsync-/Lock-Timings, Rejoin/Disconnect/Multiplayer, verteilte Offline-Recovery und exactly-once externe Events. Release-Bereitschaft wird nicht behauptet; PR #15 bleibt Draft und wird nicht gemergt.

## 59. P0-Nachreview: Reward-Erhalt und Skalierung trotz Session-Sperre

### 59.1 Verbindlicher aktueller Stand

Dieser Nachtrag ergänzt die Nachreview auf Baseline `78f7b0c4973706ec795098730ac00db6391862a0`; Abschnitte 57 und 58 bleiben historische Dokumentation. Die PR-Basis bleibt `vibe/main-station-layout-288d65` bei `fe2c4918239a048ae11bb141e614bb146c10bed6`. Die finale 36-Fälle-Suite wurde gegen ein frisches Archiv der Baseline geprüft: **4 von 36 Fällen waren rot**, auf dem korrigierten Stand sind **36/36 grün**. Details stehen in [`audits/stability_p0_2026-12-31.md`](audits/stability_p0_2026-12-31.md) Abschnitt 9.

1. **Kein Reward-Verlust mehr vor `queueReward`:** War ein verbundener berechtigter Teilnehmer vor `finishHatch` bereits durch `saveFailed` oder `lockLost` gesperrt, verhinderte der direkte `getData`-Zugriff bisher die Reward-Erzeugung vollständig. `finishHatch` verwendet jetzt einen Deep-Copy-Snapshot für Pity und persönlichen Rarity-Luck und erreicht `queueReward` weiterhin fail-closed. Bei Snapshot-Fehler bleiben die initialisierten Pool-Werte erhalten; es gibt keinen stillen Neutral-Fallback. Die Offline-Kopie wird erst nach Rejoin gemergt und claimed. FIFO und die eng begrenzte Release-Ausnahme sind unverändert.
2. **Skalierungsregression behoben:** Die neue Lesesperre hatte gesperrte Spieler aus Lobby-DPS, Level, Pet-Anzahl, Server-Luck und Shatter entfernt; DamageBoost konnte zusätzlich still auf 1 fallen. Reine Cycle-/Reward-Berechnungen verwenden jetzt `DataManager.getDataSnapshot`. Der Damage-Multiplikator wird aus demselben Snapshot berechnet; Server-/Rarity-Luck und Shatter lesen bei gesunden Sessions weiter live und nutzen den Snapshot nur nach einem fehlgeschlagenen gesperrten Live-Zugriff. Gesunde Schüsse erhalten keinen zusätzlichen Deep Copy pro Schuss. Die Ausgrenzung war ein bestätigter Guard-Regressionsbug, keine Design-Entscheidung.
3. **Mutationssperren bleiben geschlossen:** `getData`, `assertMutable`, Update-, Receipt-, Cannon-, Pet-, Quest- und Monetization-Guards bleiben bestehen. Snapshot-Normalisierung verändert nachweislich nur die Kopie, nicht den gesperrten Live-Spielstand. Die Freshness des letzten lokalen Snapshots nach einem echten verteilten `lockLost` und reale Deep-Copy-Speicher-/FPS-Kosten bleiben **UNVERIFIED**.
4. **Unveränderter Scope:** Keine Balancing-, Store-, XP-, Retention- oder Save-Versionsänderung. `MaxProcessedRewards = 4096`, Owner-Optionen A/B/C und `totalHatches = 1e308` bleiben unverändert. Die Retention-Entscheidung bleibt ein Merge-Blocker.

### 59.2 Regressionen und offene Abnahme

Die roten Baseline-Nachweise sind fehlender Offline-Reward nach bereits bestehendem Save-Fehler/Lock-Verlust und Mixed-Lobby-DPS **86,03815789473684 → 25**. Die Healthy-`finishHatch`- und Snapshot-Normalize-Kontrollen blieben auf beiden Ständen grün. Mit Roll 50 erzeugen Pity 17/Luck 4 nach der echten HatchMath **Rare statt Common**; Recovery erzeugt nach Rejoin genau ein Pet/einen Hatch/eine Presentation mit Pity 18, ein zweiter Claim keine Duplikate. Beide Mixed-Lobbys halten DPS, Level, Pets, Server-Luck und Shatter nach der Sperre identisch.

Lokal verifiziert sind **365 Standalone-Tests**, **36/36 Produktions-Fault-Injection-Tests** (Baseline 4/36 rot), **148 Syntaxdateien**, **7 Release-Gate-Unit-Tests**, Luau-LSP Exit `0`, Selene **0 Errors / 3.053 Warnungen / 0 Parse Errors**, StyLua Exit `0`, **20 Source- und 19 Built-Validatoren**, **538 Requires ohne fehlende Referenz** (`299` script-relative / `239` shared / `21` client-init) und Remote-Wiring **40/24/24/16/24**. `BALANCE_BASELINE_OK scenarios=192 mixed=4 joinLeave=20 reproducible=True` bleibt unverändert. Der Rojo-Place umfasst **12.078.928 Bytes** mit SHA-256 `bdd17d1a6a5636c09f1f24166192b0713f7d3d34901704526a61c49ae4e1c385`; ein zweiter Place sowie **14 Runtime-Dateien und 2 Store-PNGs** sind byteidentisch. Das Release-Gate bleibt erwartungsgemäß bei **`ready=false blocked=7`**.

**UNVERIFIED** bleiben Roblox Studio und Geräte, echte Bestandsdaten/DataStores, UpdateAsync-/Lock-Timings, verteilte Snapshot-Freshness nach `lockLost`, Rejoin/Disconnect/Multiplayer, Prozessabsturz vor Rejoin, reale Snapshot-Speicher-/FPS-Kosten, verteilte Offline-Recovery und exactly-once externe Events. Server-lokale Offline-Kopien sind keine verteilte durable Queue. Release-Bereitschaft wird nicht behauptet; PR #15 bleibt Draft und wird nicht gemergt. Finale Diff-/Secret-Prüfung und CI für den exakten Delivery-Head stehen im PR-Body.

## 60. P0-Nachreview: autoritative Reward-Rolls und Deferred-Handoff

### 60.1 Verbindliche Owner-Policy und Umsetzung

Dieser Nachtrag auf Baseline `d9b85c84890a0261e245ce243b149407e6fb8a72` präzisiert die historischen Abschnitte 58 und 59: Lokale Snapshots sind produktiv nur bei `saveFailed` erlaubt. Nach `lockLost`, `readOnly` oder `releasing` dürfen alte lokale Daten nicht mehr für Lobby-DPS, Level, Pet-Anzahl, Server-Luck, Shatter oder Hatch-Pity/Luck verwendet werden. Die `saveFailed`-Mixed-Lobby und alle gesunden Kontrollen bleiben bestehen.

1. **Getrennte Lese- und Mutationssperren:** `SessionActionMath.canUseLocalSnapshot` und `DataManager.getCalculationData` lassen gesunde Live-Reads ohne Deep Copy sowie Kopien bei `saveFailed` zu; die drei anderen Sperrgründe werfen einen Fehler. `getData`, Updates, Receipts und Gameplay-Mutationen bleiben fail-closed.
2. **Owner-Auswahl Durable Entitlement + Handoff:** Kann `finishHatch` keinen erlaubten Stand lesen oder ist der Spieler nicht verbunden, wird kein Reward aus Pool-Caches gerollt. Ein versioniertes Entitlement unter `DeferredPlayer_<userId>` bewahrt Cycle, Tier, Damage Share, Zeitpunkt und GUID. Der Hauptstand bleibt DataStore **v9**; `pendingRewards` und `HatchResult` bleiben unverändert.
3. **Autoritative Auflösung:** Erst der Rejoin/Load unter dem Haupt-Lock rollt fehlende UIDs aus dem durable Pity/Luck-Stand. Mehrere Entitlements nutzen eine sortierte, regressionsfreie `pityCursor`-Kette. Der Deferred-Eintrag wird erst nach erfolgreichem Haupt-Save bestätigt; Pending-/Processed-/Pet-UIDs verhindern Doppel-Rolls nach einem Abbruch dazwischen.
4. **Keine verteilte Transaktionsbehauptung:** Haupt- und Deferred-Key sind nicht atomar. Die Lösung ist eine idempotente Retry-State-Machine. Memory-Kopien nach Schreibfehlern und der Studio-Memory-Modus sind nicht durable; Visuals, Telemetry und Remote-Events sind nicht exactly-once.

### 60.2 Nachweise und offene Grenzen

Aktuell lokal grün sind **366 Standalone-Tests** und **49 Server-/Roll-Fälle**. Der Konkurrenztest stellt lokal Pity 17/Luck 4 gegen einen neueren durable Stand mit Pity 40/Luck 0, XP 999, einem Pet und sieben Hatches. Vor Rejoin werden keine alten Scaling-Werte verwendet und kein `pityAfter` vorweggenommen; nach Rejoin entsteht aus dem autoritativen Stand genau ein `Common/41`-Pending-Reward. Nach Claim gelten Pity 41, XP 1009, zwei Pets, acht Hatches und genau ein `HatchResult`; ein zweiter Claim erzeugt kein Duplikat und keine Pity-Regression. Getrennte Fälle decken `lockLost`, `readOnly`, `releasing`, Deferred-Write-, Haupt-Save- und Ack-Fehler sowie die unveränderte `saveFailed`-Mixed-Lobby ab. Ein zusätzlicher No-Store-Fall belegt den Memory-Handoff ohne Durability-Behauptung: Nach Verwerfen des alten lokalen Hauptstands wird aus dem frischen Memory-Stand `Common/1` statt aus Pity 17/Luck 4 gerollt; Claim und Retry bleiben duplikatfrei.

Bei 4095 Markern vermieden die gesunden Calculation-Reads die bisherigen fünf Snapshot-Copies (`calculation_calls=5`, `snapshot_calls=0`); der Grant bis 4096 erfolgte dennoch genau einmal. Die synthetische Vorher/Nachher-Messung und ihre Grenzen stehen im Audit Abschnitt 10; reale Roblox-Speicher-/FPS-Kosten und DataStore-Größen sind **UNVERIFIED**.

Weitere lokal grüne Checks: **150 Syntaxdateien**, **7 Release-Gate-Unit-Tests**, **20 Source-/19 Built-Validatoren**, Luau-LSP Exit 0, Selene **0 Errors / 3.062 Warnungen / 0 Parse Errors**, StyLua Exit 0, **548 Requires ohne fehlende Referenz**, Remote-Wiring **40/24/24/16/24** und reproduzierbare Balance-Baseline **192/4/20**. Zwei Rojo-Builds sind byteidentisch mit **12.108.950 Bytes** und SHA-256 `f3792624c1abc9ab5edfd51cf5cbf547c69197c551144b894d051a51cb9004e8`; **14 Runtime-Dateien, 2 Store-PNGs und die Animal-Config** sind ebenso reproduzierbar. Der Release-Gate bleibt bei **`ready=false blocked=7`**.

Keine Balancing-, Store-, XP-, Retention- oder Haupt-Save-Versionsänderung. `MaxProcessedRewards = 4096`, die Retention-Optionen A/B/C und `totalHatches = 1e308` bleiben offene Owner-Entscheidungen; Deferred-Entitlements werden in die spätere Größenbetrachtung einbezogen, aber nicht eigenmächtig evikt oder gekürzt. Echte Roblox-, Bestandsdaten-, DataStore-, Lock-, Rejoin- und Multiplayer-Prüfungen bleiben **UNVERIFIED**. Release-Bereitschaft wird nicht behauptet; PR #15 bleibt Draft.

## 61. Variante A sowie In-flight- und Pending-Pity-Stability

### 61.1 Entscheidungszeitpunkt und unveränderter Scope

Der Owner hat **Variante A – separate Warteliste über `DeferredPlayer_` – erst am `2026-12-31T19:56:20Z` als Architektur freigegeben**. Die Freigabe gilt nicht rückwirkend und nicht für einen Merge oder eine produktive Migration. Owner-Checkliste 7d bleibt für Implementierung und QA offen; 7c und die Retention-Grenze bleiben unverändert. Die Baseline ist `543b7650e0758b8bb32160d1fbd667d4229fd117`, der Hauptspielstand bleibt **DataStore v9**.

1. **In-flight-Sperren:** Beginnt ein Roll healthy und tritt danach vor oder während des Reward-Saves `lockLost`, `readOnly` oder `releasing` ein, erzeugt `queueReward` keinen fertigen Offline-Reward mehr. `RewardRollMath.fromReward` erhält nur das ungerollte Entitlement mit derselben UID. Lokale Kopien werden nur bei identischer UID, `cycleId` und `acquiredAt` verworfen. `saveFailed` behält sein bisheriges Verhalten.
2. **Pending zuerst:** Der Handoff migriert und normalisiert vorhandene Pending-Rewards vor jedem Deferred-Roll. Der Pity-Cursor folgt dem letzten Pending-`pityAfter` in FIFO-/Claim-Reihenfolge und danach der Kette neuer Entitlements. Durable Pity 17 plus Pending 18 ergibt daher Deferred Common mit Pity 18 und `pityAfter = 19`.
3. **Keine Architektur-erweiterung:** Es gibt keine neuen Keys, Schemas, Features oder Retention-, Balancing-, Store- und XP-Regeln. Zwei Keys bleiben keine atomare Transaktion; Memory-Kopien sind nicht durable und externe Events nicht exactly-once.

### 61.2 Rot/grün-Nachweis und offene Abnahme

Ein frisches Archiv von `543b765` mit nur den neuen Tests und der After-Write-Fault-Injection ergab **55 Fälle mit 6 roten Fällen**; die bisherigen 49 blieben grün. Rot waren vor-write und after-write mit offline `Rare/18`, `readOnly` und `releasing` nach gesundem Roll sowie die Pity-Sequenzen 18 statt 19 und 18/18/19 statt 18/19/20. Auf dem korrigierten Stand sind **55/55 grün**.

Die In-flight-Tests verwenden vor-write und after-write einen neueren Fremdstand mit Pity 40, XP 999, einem Pet und sieben Hatches. Nach Rejoin entsteht autoritativ genau ein `Common/41`; Claim und Retry bleiben duplikatfrei. Der Pending-Test belegt `migrate` vor `roll` und die Sequenz 18/19. Zwei Deferred-Entitlements ergeben 18/19/20; ein Ack-Retry erhöht die Roll-Anzahl nicht und erzeugt nach Claim genau drei Ergebnisse ohne Pity-Regression.

Lokal verifiziert sind **366 Standalone-Tests**, **55/55 Server-/Roll-Fälle**, **150 Syntaxdateien**, **7 Release-Gate-Unit-Tests**, **20 Source-/19 Built-Validatoren**, Luau-LSP Exit 0, Selene **0 Errors / 3.062 Warnungen / 0 Parse Errors**, StyLua Exit 0, **548 Requires ohne fehlende Referenz**, Remote-Wiring **40/24/24/16/24** und reproduzierbare Balance-Baseline **192/4/20**. Der synthetische Healthy-Cycle-Benchmark über fünf Läufe liegt bei Minimum **0,022891 s**, Median **0,023156 s** und Maximum **0,024619 s**; reale Roblox-Kosten bleiben ungemessen. Zwei Rojo-Builds sind byteidentisch mit **12.122.300 Bytes** und SHA-256 `ac7ea9e838fd15cd06f0593ab3a92715a1e1153419c8c2515d16dd906d6701df`; **14 Runtime-Dateien, 2 Store-PNGs und die Animal-Config** sind reproduzierbar. Der Release-Gate bleibt bei **`ready=false blocked=7`**.

Echte Roblox-, Bestandsdaten-, DataStore-, Session-Lock-, Rejoin- und Multiplayer-Prüfungen bleiben **UNVERIFIED**. After-write ist nur mit neuem Fremdstand getestet; mehrdeutige After-Write-Ergebnisse ohne neueren Fremdstand sind nicht als gelöst dargestellt. Release-Bereitschaft wird nicht behauptet; PR #15 bleibt Draft.

## 62. Retention „Messen + kompakt“ – lokale Messung und R2-Vorlage

### 62.1 Owner-Auswahl ohne Kapazitäts- oder Schemaänderung

Auf Baseline `9762230da669ff40de25711f83f9643a376c9ea0` hat der Owner für Retention **„Messen + kompakt“** gewählt. Die konkrete Zahl und Umsetzung bleiben offen. `MaxProcessedRewards = 4096`, **DataStore v9** und die vorhandene `DeferredPlayer_`-Warteliste bleiben unverändert. Es gibt keine Eviction, Legacy-Truncation, XP-Kappung, neuen DataStore-Keys oder Balancing-/Store-Änderungen. Sämtliche neuen Bytegrößen sind **lokale JSON-Schätzwerte**, keine produktiven oder sonstigen echten DataStore-Messungen.

### 62.2 Messwerte und bedingte Empfehlung

Das [Messprotokoll](audits/reward_retention_2026-12-31.md) misst 0/3.476/4.096 Marker sowie repräsentative 8 Pending-, 8 Pet-, 4+4 Quarantäne- und 8 Deferred-Bestände. Bei 4.096 kanonischen GUIDs beträgt die lokale Marker-Payload current **180.274 Bytes**, Full-UID-Array **159.794 Bytes** und R2 **122.964 Bytes** (−31,790 %). Mit den Reward-Teilmengen einschließlich separatem Deferred sind es **186.672 → 166.192 → 129.362 Bytes** (−30,701 % für R2). Bei ausschließlich Legacy-UIDs spart R2 mit 139.314 → 139.348 Bytes praktisch nichts. Die synthetischen Python-CPU-/Speicherwerte und ihre Grenzen sind im Protokoll dokumentiert; sie sind keine Luau-/Roblox-Messung.

Die [einseitige Owner-Vorlage](audits/reward_retention_proposal_2026-12-31.md) spezifiziert R2 innerhalb des vorhandenen `processedRewards`-Feldes: kanonische GUIDs behalten volle 128 Bit als 22 Base64URL-Zeichen, alle anderen UIDs bleiben als Full-UID-Fallback erhalten. Migration ist verlustfrei mit Dual-Read und Full-UID-/Count-Vergleich; Dedup umfasst weiter Processed, Pending, Pets und Deferred. Rollback expandiert R2 vor einem alten Binary wieder zu Current-Maps. **5120 Marker** sind nur eine bedingte Empfehlung (+25 %) bei mindestens 10 % Byte-Reserve für den real gemessenen UID-Mix; lokal beträgt die Reserve 14,244 % kanonisch und 11,197 % im synthetischen 90/10-Mix, aber −23,917 % bei nur Legacy. Finale Zahl und Migration benötigen eine separate ausdrückliche Testkopien-Freigabe und echte Messung. Bis dahin bleibt **4096** maßgeblich und Retention ein Merge-Blocker; PR #15 bleibt Draft.

## 63. Release-Entscheidungen, Precision-Fail-safe und Rechte-Hold

### 63.1 Verbindlicher Stand für PR #17

Der Owner hat den früheren PR-#17-Stand abgenommen und Lighting, Precision und Retention delegiert. Die neuen Änderungen an PR #17 sind davon nicht automatisch als abgenommen zu behandeln. `default.project.json` setzt **Lighting Technology = Voxel** explizit; der Built-Place serialisiert das Enum als `1`. Die visuelle Studio-/Geräte-QA bleibt offen.

Bei nicht endlichem `totalHatches` oder nicht endlicher Legacy-Ableitung `totalHatches × 10` wirft `PlayerDataMath.migrateV8` vor der Zuweisung **`InvalidLegacyXpOverflow`**. Es gibt keine stille Migration auf `xp = 0`, keine Sättigung oder XP-Kappung und kein neues Schema. DataManager verwendet eine Deep Copy; der Fehler führt zu `readOnly`, ohne den durable Originalbestand zu überschreiben. Echte Migrations-, Rejoin- und Bestandsdaten-QA bleibt UNVERIFIED.

Retention bleibt bei **`MaxProcessedRewards = 4096`**, DataStore v9 und `DeferredPlayer_`. **R2 ist nur ein Zielkandidat**, keine aktuelle Implementierung und keine Kapazitätsfreigabe. Echte Testkopien müssen UID-Mix, Bytegrößen und Luau-Kosten liefern; bei Legacy-lastigem Bestand ist ein Full-UID-Array mit Runtime-Index zu prüfen. Keine Eviction, Legacy-Truncation, neuen Keys oder Balancing-/Store-Änderungen.

### 63.2 Audio-Rechte und geschlossener Test

Die Rechteprüfung am **2027-01-01** gibt die IDs `131554175554758`, `5226834046`, `76843646912123` und `79394794551747` nicht frei. Der Kristall-Ping verweist ausdrücklich auf **Terraria**, die Fanfare auf **„straight from the files“**; für Impact und Weakspot sind Datei-/Lizenz-/Upload-Ketten nicht bewiesen. Die DistroKid-Tracks `129345637953330` und `86098854099019` sind durch **`Music.Enabled = false`** und einen Client-Guard deaktiviert, bis ihre Rechtekette nachgewiesen ist. `IsPublicDomain = true` allein ist keine Rechtsfreigabe. Animals Pack und abgeleitete Templates bleiben ebenfalls ein schriftlicher Rechte-Blocker. Details stehen im [Release-Audit](audits/release_decisions_2027-01-01.md) und in [THIRD_PARTY_NOTICES](THIRD_PARTY_NOTICES.md).

Der Owner wählt **„Geschlossener Test zuerst“**. Erst nach geklärten Rechten, grüner CI für den exakten Head, Voxel-Smoke, Precision-Testkopie sowie minimalen Save/Load/Rejoin- und Zwei-Spieler-Reward-Tests darf ein privater Test mit deaktiviertem Shop, benannten Testern, Feedback-Kanal und Rollback-Plan laufen. Er ersetzt nicht die vollständige Owner-QA. Öffentlicher Release erst nach vollständiger Checkliste, restlicher QA, finaler Retention-/Deferred-Abnahme, **`ready=true blocked=0`** und ausdrücklicher Owner-Freigabe.

### 63.3 Rot-/Grün-Nachweis und Verifikationsgrenzen

Auf unveränderter Produktionsbaseline `d7ee80de90be66bc57102888a57420697527398f` schlugen nach Hinzufügen der Regressionen genau zwei von 382 Standalone-Tests fehl: Music-Rights-Hold und Legacy-XP-Overflow. Der final gültige Production-Baseline-Lauf hatte **57 Fälle mit genau einem roten neuen Overflow-Test**; die 56 bisherigen Fälle blieben grün. Nach den Fixes sind lokal **382 Standalone-Tests**, **57/57 Server-Stability-Fälle in fünf Läufen**, **7 Release-Gate- und 6 Retention-Unit-Tests**, **154 Syntaxdateien**, **23/23 Source- und 20/20 Built-Validatoren** grün; Luau-LSP, Selene (0 Errors) und StyLua bestehen ebenfalls. Zwei Rojo-Builds sind byteidentisch bei **12.146.048 Bytes**, SHA-256 `94be848ca2419fcc0ed0ac9078344340805f2c164d07e8aebd75fc8a6b3304b0`, und enthalten Voxel als `Technology = 1`. Das Release-Gate bleibt erwartungsgemäß bei Exit `1` und **`ready=false blocked=7`**. CI wird erst für den tatsächlich ausgelieferten neuen Head ausgewiesen. Reale Roblox-, Lighting-, Audio-, DataStore-, Migrations-, Lock-, Rejoin-, Multiplayer- und Geräteprüfungen bleiben **UNVERIFIED**.

## 64. Offizieller Audio-Ersatz und lizenzklarer Animals-Ersatzweg

### 64.1 Gameplay-Audio und APM-Musik

Auf Baseline `7957458028e07a6854e11c6d86aa0482923135c4` waren nach alleinigem Hinzufügen der Regressionen **4/384 Standalone-Tests** und **5/63 Produktionsfälle** rot. Nach dem Fix sind **384/384** und **63/63** grün. `AudioService` und `JuiceConfig.Audio` implementieren Impact `9118628948` (0,35/6), Crystal `9126073011` (0,45/4), Weakspot `9126072433` (0,55/4) und Hatch `1836370118` (0,70/1) bei 250 Studs. Nur bestätigter positiver Schaden löst einen Hit-Sound aus; **Weakspot hat Vorrang**, `Cryo` wählt Crystal, und die Fanfare ertönt genau einmal pro abgeschlossenem Boss-Zyklus. Abgelehnte Schüsse bleiben stumm. Combo- und Turret-Audio sind unverändert.

Die Musik ist mit `Music.Enabled = true` auf APMOfficial **Simply Marimba `1840485563` → Happy Song `1843403987`** umgestellt. Die offiziellen Roblox-ProSoundEffects-/APM-Katalogquellen und Lizenzgrenzen sind in [THIRD_PARTY_NOTICES](THIRD_PARTY_NOTICES.md) dokumentiert. Die APM-Nutzung ist royalty-free auf der **Roblox-Plattform**, nicht weltweit oder für separate Downloads. Reale Asset-Verfügbarkeit, Hör-QA und Geräte-Mix bleiben **UNVERIFIED**.

### 64.2 Animals-Entscheidung ohne stille Migration

Der Owner hat am **2027-01-01** einen **lizenzklaren visuellen Ersatz** für `115938450122568` gewählt. Der alte Upload erbringt keinen ausreichenden Nachweis der kommerziellen Rechte; Ähnlichkeit zu anderen Packs beweist weder Identität noch eine Verletzung. Kandidaten sind offizielles Quaternius-CC0 und einzeln lizenzierte Poly-Pizza-Modelle unter CC0 oder CC-BY 3.0. CC-BY erfordert titelgenaue Credits, Links und Änderungsvermerke.

Vor der Umsetzung müssen Original-GLB-ZIPs, eine vollständige 42-Art-Zuordnung, Rig-/Mesh-/Texturprüfungen, eigene Anpassungen und erforderliche Roblox-Uploads konkret freigegeben werden. Ziel ist der Erhalt der 42 Pet-IDs, Stats, UIDs und **DataStore v9**. Bis dahin bleiben alte Templates, `MaxProcessedRewards = 4096` und `DeferredPlayer_` unverändert. Die lokalen Messwerte stehen in Abschnitt 64.3; CI und Artefaktvergleich werden erst für den tatsächlichen Head ausgewiesen. PR #17 bleibt Draft und wird nicht gemergt.

### 64.3 Lokaler Verifikationsstand des Audio-Nachtrags

Lokal grün sind **384 Standalone-Tests** und **63/63 Server-Stability-Fälle** in jeweils fünf Läufen, **7 Gate-/6 Retention-Unit-Tests**, **155 Syntaxdateien**, **24 Source-/21 Built-Validatoren**, Luau-LSP Exit 0, Selene **0 Errors / 3.068 Warnungen / 0 Parse Errors** und StyLua Exit 0. Der Require-Scan meldet **567 Aufrufe ohne fehlendes Ziel**; Remote-Wiring bleibt **40/24/24/16/24**. Balance **192/4/20** und Retention sind reproduzierbar, der Generator-Diff für Runtime und Store-PNGs ist leer.

Zwei Rojo-Builds sind byteidentisch mit **12.152.706 Bytes** und SHA-256 **`4e2de388f40e6bbdc0fb68c9f4fcefbe6ed99c28d7900431693dea5214460c68`**. Das Release-Gate bleibt erwartungsgemäß bei Exit 1 und **`ready=false blocked=7`**. CI und Artefaktvergleich werden erst für den tatsächlichen Push-Head ausgewiesen. Reale Roblox-, Audio-, DataStore-, Migrations-, Lock-, Rejoin-, Multiplayer-, Animals- und Geräteprüfungen bleiben **UNVERIFIED**; PR #17 bleibt Draft.

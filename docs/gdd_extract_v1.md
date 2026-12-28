# GDD-Extrakt v1

Dieser Extrakt ist ein Arbeitsabriss für ENG/QA. Bei Abweichungen gilt ausschließlich `docs/GDD.md`.

## Verbindliche Werte und Formeln aus dem Master-GDD

### Egg-Tiers und Co-op-Durchschnitt

- Tier-Index: `T(e) ∈ {1, 2, 3, 4, 5, 6, 7, 8}`; Zuordnung: Commun, Rare, Glace, Epique, Lave, Legendaire, Mythique und Galaxie.
- Solo: `T_eff = T(e_1)`.
- Basis-Durchschnitt: `T_avg = (1 / |P|) * Σ T(e_i)`.
- Damage Share: `DamageShare_i = Damage_i / Σ Damage`.
- Anti-Leech-Gewicht: `w_i = 0.7 * DamageShare_i + 0.3 * (1 / |P|)`, normiert auf `Σ w_i = 1`.
- Effektiver Tier: `T_eff = round(Σ w_i * T(e_i))`.
- Down-Average-Ausgleich: bei `T(e_i) - T_eff >= 1` gibt es Shards/Gems und +Pity.
- Loot-Mindestbeitrag: mindestens ein gültiger Geschütz-/Pet-Treffer **oder** ein aktiver Brütslot-Einsatz.
- Leerer Pool: automatischer gratis Tier-1-Fallback (Commun).
- Maximal skalierte Boss-Spielerzahl: `N = min(Anzahl, 8)`.

### Boss und Geschütz

- Boss-HP: `HP(T_eff, N) = BaseHP(T_eff) * (1 + 0.18 * max(0, N - 1))`, `N` gedeckelt auf 8.
- Low-Tier: 3 Schalen; High-Tier: bis zu 5 Schalen (`ShellLayer_1` bis `ShellLayer_5`).
- Armor Crack nach Layer-Break: +25 % Team-Schaden für 4 Sekunden.
- Weakspot-Schaden: 1.5× bis 2.5×.
- Weakspot-Team-Markierung: 3 Sekunden, +15 % Crit-Chance für eigene und verbündete Pets.
- ShellBreaker wirkt auf `ShellLayer_1` und `ShellLayer_2`.
- Basis-Feuerrate: Beispielkorridor 0.8 s bis 0.25 s; Caliber maximal Level 15.
- Layer-Break: sofortige Coin-Auszahlung; optischer Hitstop/Shake 0.15 s.
- Hatch-Celebration: 3–5 Sekunden.

### Rarities

| Rarity | Basiswahrscheinlichkeit |
| --- | ---: |
| Common | 60 % |
| Rare | 25 % |
| Epic | 10 % |
| Legendary | 4 % |
| Mythic | 0.9 % |
| Godly | 0.1 % |

- Soft Pity: ab 50 Rolls +2 % Luck pro Roll.
- Hard Pity: bei 150 Rolls mindestens Legendary.

### Fusionen und Traits

- `3× Normal -> Shiny`, Shiny-Multiplikator 1.6×.
- `3× Shiny -> Void`, Void-Multiplikator 2.8×.
- Maximal ein Trait pro Pet.
- Splitter: Splash; Shatter: +12 % Team-DMG, Cap 24 %; Volt: Chain; Greed: +20 % Coins; Overclock: +25 % Tempo.
- Element-Dreieck: `Pyro > Cryo > Volt > Pyro` mit 1.35×; Neutral/Void konstant 1.0×.

### Slots

| Slot | GDD-Freischaltung |
| --- | --- |
| 1 | Nach erstem Hatch automatisch frei und belegt |
| 2 | Frühe Layer-Breaks oder 250 Coins |
| 3 | Frühe Layer-Breaks oder 750 Coins |
| 4–6 | Hatch-Meilensteine 10 / 35 / 75 oder Rebirth 1 |
| 7–8 | Rebirth 2 bzw. Gruppenbeitritt/Quest |
| 9–10 | Rebirth 4 und 6 oder vorzeitig via Game Pass (+2 Team Slots) |

## Slice-Defaults (keine zusätzlichen GDD-Festlegungen)

Die folgenden Werte machen den Slice spielbar und sind in `GameConfig.lua`, `EggTiers.lua`, `CannonConfig.lua`, `PetCombatMath.lua` und `FusionMath.lua` zentral änderbar:

- Commun: Tier 1, 240 Basis-HP, drei Schichtgewichte 0.25 / 0.35 / 0.40.
- Tier-Basis-HP: 240 / 600 / 1500 / 3600 / 8000 / 16000 / 32000 / 64000; Schichtanzahl 3 / 3 / 4 / 5 / 5 / 5 / 5 / 5. Die vollständige Ei-, Reward- und Migrations-Tabelle steht in [`egg_tiers_v1.md`](egg_tiers_v1.md).
- Slice-HP-Overlay bei Zyklusstart: `round(BaseHP × (1 + 0.18 × max(0, N−1)) × 10 × (1 + 0.25 × min(Pets, 80)))`. `Pets` zählt eindeutige, gültige Pets in freigeschalteten Slots aller Teilnehmer. Solo Commun: 2.400 HP ohne Pets, 4.800 HP mit vier Pets. Equip-Änderungen während des Zyklus verändern seine HP-Schwelle erst beim nächsten Zyklus.
- Kanone Level 1: 10 Schaden und 0.8 s Cooldown; Weakspot-Faktor 2.0×.
- Caliber-Wachstum: 1.18^(Level-1); FireRate-Reduktion: 0.04 s pro Level, Minimum 0.25 s.
- Aim-Toleranz: 10 Studs; Weakspot-Radius: 5 Studs; maximale Zieldistanz: 500 Studs. Die Aim-Position wird gegen die aktive Schicht-Ellipsoid plus Toleranz geprüft; Direkter Kamera-Raycast oder die unit-getestete Strahlprojektion, Maus, R2, F und Touch verwenden denselben Server-Remote; Ablehnungsgründe erscheinen als Notice.
- Pet-Tier-Multiplikator: `1 + 0.15 × (Tier−1)`.
- Pet-Rarity-Multiplikatoren: Common 1.0 / Rare 1.15 / Epic 1.35 / Legendary 1.6 / Mythic 2.0 / Godly 2.5.
- Pet-Varianten: Normal 1.0 / Shiny 1.6 / Void 2.8.
- Pet-DPS: `BaseDPS × Tier-Multiplikator × Rarity-Multiplikator × Varianten-Multiplikator`. Schaden pro Projektil: `DPS × AttackInterval`; die petspezifischen Intervalle stehen in `EggTiers.Pets`. Der Tier-Multiplikator ist auf `GameConfig.Coop.MaxTier = 8` begrenzt.
- Animal-Lootpols: 42 echte Tierarten sind anhand des exportierten Bounding-Volumes aufsteigend auf disjunkte Pools verteilt (5 Arten pro Tier 1–7, 7 in Tier 8). Die vollständigen Arten, Sizes, Elemente, DPS-Werte und Intervalle stehen in [`animal_catalog_v1.md`](animal_catalog_v1.md). Die elf Pup-Pets sind nur noch Legacy-Bestand und droppen nicht.
- Animal-Optik: Common → Base, Rare/Epic → Gold, Legendary → Diamond, Mythic/Godly → Rainbow; fehlende Varianten verwenden einen dokumentierten Fallback. Pro sichtbarem Pet wird nur ein MeshPart mit SurfaceAppearance erzeugt, nicht das vollständige Rig mit Bones und Particles.
- Pet-Projektile: 180 Studs/Sekunde, Elementfarbe und größenabhängige Neon-Darstellung. Der Aufprall wendet zusätzlich Element-, Armor-Crack- und aktive Weakspot-Team-Mark-Multiplikatoren an; die Team-Markierung gibt im Slice deterministisch +15 % Pet-Schaden.
- Inventar: Neue Pets werden automatisch in den ersten freien Slot gesetzt; weitere Pets bleiben dauerhaft im Inventar. Manuelles Equip wählt ebenfalls den ersten freien Slot, Unequip entfernt nur die Slot-Zuordnung. Tasten zum Öffnen sind I, Gamepad-Y oder der UI-Button; GUI-Fokus und Auto-Navigation werden beim Schließen freigegeben.
- Auto-Equip-Best: `PetCombatMath.rankPetsForTarget` sortiert eigene, gültige und eindeutige Pets nach `calculateStats(...).DPS × BossMath.elementMultiplier(PetElement, aktivesLayerElement, GameConfig.Hatch.Elements)`. Tier, Rarity und Variante sind in der DPS enthalten; temporäre Armor-/Weakspot-Buffs sind für alle Pets gleich und ändern die Rangfolge nicht. Bei Gleichstand sortiert die UID aufsteigend. `buildBestEquipment` belegt höchstens die freigeschalteten Slots ab 1, lässt übrige Plätze leer und nutzt ohne aktiven Boss `Neutral`. `TeamService.autoEquipBest` validiert innerhalb der Datenmutation erneut, aktualisiert eigene Pet-Modelle und speichert die Formation; `AutoEquipBest` nimmt keine Client-Stats oder Ziel-Elemente an.
- Implementierte Slot-Wege: Slot 1 nach dem ersten Hatch, Slots 2/3 über 250/750 Coins, Slots 4–6 über 10/35/75 Hatches insgesamt, Slots 7/8 über Rebirth 2 sowie Slots 9/10 über Rebirth 4/6. Es darf weiterhin nur der nächste Slot freigeschaltet werden. Alternative Layer-Break-, Rebirth-1-, Gruppen-, Quest- und Game-Pass-Wege sind nicht Teil dieses Slice.
- Slot-Tooltips: Eigene leere, besetzte und gesperrte Slots zeigen Slotnummer, Status und genau diese implementierte Bedingung über die replizierten Attribute `Unlocked` und `UnlockText`. Besetzte Slots behalten ihre Pet-Statistik; fremde leere Slots bleiben ohne Tooltip. Die Hatch-Bedingung bezieht sich auf `totalHatches`, nicht auf verbrauchbare Inventar-Items.
- Fusion-Station: Die verbindlichen Rezepte `3× Normal → Shiny` und `3× Shiny → Void` werden am nativen `FusionStation`-Stand bei `{ X = 120, Y = 0, Z = 40 }` mit E-Prompt und 8 Studs Reichweite angeboten. Als Slice-Defaults kosten Fusionen keine Coins, verlangen genau drei nicht ausgerüstete Pets mit gleicher `petId` und `variant` und enden bei `Void`. Das Ergebnis erhält eine neue Server-GUID, `acquiredAt = os.time()`, das höchste Tier und die höchste Rarity nach `EggTiers.Rarities`; es bleibt unausgerüstet im Inventar und vorhandene Equipment-Zuordnungen bleiben unverändert. `FusePets` validiert innerhalb von `DataManager.updatePlayer` erneut, bevor `FusionMath.applyFusion` die Pets ersetzt. Danach folgen `InventoryChanged` und der normale Save-Prozess. Die Station und das Auswahlfenster verwenden keine Client-Stats oder Client-Rewards als Autorität.
- First-Person und Zustandssnapshot am Turret: Vor jedem Aufsetzen werden `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` und `MouseIconEnabled` gespeichert. Sitzend werden `LockFirstPerson`, `LockCenter`, ausgeblendeter Mauszeiger und Fadenkreuz aktiviert; **E** steigt entprellt über `ToggleTurretSeat` ab. Beim Absteigen wird exakt der Snapshot wiederhergestellt, mit aktuellem Humanoid/Root als Fallback für ein ungültiges Subject. Property-Listener verwenden denselben Snapshot gegen späteres Überschreiben; `LockCurrentPosition` bleibt für die Rechtsklick-Kamera dynamisch.
- Marktplatz: Ein nativer, beschilderter Stand bei `GameConfig.Marketplace.Position = { X = 0, Y = 0, Z = 70 }` besitzt einen E-Prompt mit 8 Studs Reichweite. `MarketplaceOpened` öffnet nur beim auslösenden Spieler das Menü mit den Tabs **TURRET-UPGRADES** und **PET-SOCKEL**. Der Turret-Tab zeigt über frische `RequestState`-Daten und `CannonConfig` Coins, Level, Maximallevel, Kosten sowie aktuelle/nächste Werte für Caliber, FireRate, ShellBreaker und AutoFire; Käufe verwenden `UpgradeCannon`. Der Pet-Tab zeigt vorerst Sockel 2/3 mit 250/750 Coins, Status und fehlender Coins bzw. vorheriger Freischaltung. Diese Käufe verwenden `UnlockSlot`; `PetCombatMath.evaluateSlotUnlock` prüft Reihenfolge, Coins und Fortschritt gemeinsam für Client-Anzeige und Server. Der Server wertet die Anfrage innerhalb der Datenmutation erneut aus, damit gleichzeitige Anfragen nicht doppelt abbuchen oder denselben Sockel zweimal freischalten können. Gegen den zentrierten Mauszeiger sichert der Marktplatz beim Öffnen Kamera und Maus, suspendiert die Turret-Property-Korrektur und verwendet Classic/Custom mit Default-Maus; beim Schließen wird der vorherige Snapshot wiederhergestellt.
- Auto-Turret: `cannon.autoFire = 0/1` ist persistent und im State enthalten. Die einmalige Testfreischaltung kostet `0` Coins (`MaxLevels.AutoFire = 1`). `CannonConfig.shouldAutoFire(autoFire, seated)` erlaubt die Automatik nur bei gekauftem Upgrade und nicht sitzendem Spieler; Heartbeat und `fire` prüfen beide über `TeamService.isPlayerSeated(player)`. Während der eigenen Sitzbelegung pausiert die Automatik vollständig und setzt nach dem Absteigen auf `target.layerPosition` wieder ein, mit denselben Ziel-, Distanz- und Sichtlinienprüfungen wie manuell. `AutoFireStatMultiplier = 0.8` multipliziert Grundschaden und Feuerrate; der Cooldown wird durch `0.8` geteilt. `lastAutoShots` ist vom manuellen Cooldown getrennt und Automatikschüsse haben keinen Weakspot-Bonus. Manuelle Schüsse im Sitz behalten volle Stats, eigenen Cooldown und Weakspot-Treffer ohne gleichzeitige Automatikschüsse. Das HUD zeigt während der Pause **AUTO-TURRET · PAUSIERT**.
- Main-HUD im UIverse-Stil: `GameHudClient` ergänzt eine eigenständige animierte Ebene mit Branding, Coins, Boss-HP, linker Navigation, Auto-/Manuell-Vorteilen, Einstellungen und Toasts. Inventar, Marktplatz und Fusionslab verwenden dasselbe Design; Käufe und Inventar-Änderungen aktualisieren den Coin-Zähler. Einstellungen für Animationen, Pet-Tooltips und kompaktes HUD gelten sessionlokal. Es werden keine Originaldateien oder Skripte des Kits verwendet; Credit und Abgrenzung stehen in `docs/THIRD_PARTY_NOTICES.md` (UIverse Main HUD Kit Free by BeePlayz000).
- Down-Average-Ausgleich: 5 Shards pro fehlendem Tier und +1 Pity pro betroffenem Hatch.
- Zero-Damage-Pool: Damage Shares werden gleich verteilt, damit die Gewichte endlich und normiert bleiben.
- Hard Pity: Auswahl nur noch aus Legendary, Mythic und Godly mit ihren relativen Basisgewichten.
- Soft Pity/Luck: multiplikativer Bonus auf Nicht-Common-Gewichte; die genaue Balancing-Kurve ist ein Slice-Default.
- Hatch-Celebration im Slice: 3 Sekunden.

## Bewusst nicht im aktuellen Stand

Traits, ein Rebirth-System, alternative Layer-Break-/Gruppen-/Quest-/Game-Pass-Freischaltungen, Index, Leaderboards, monetarisierte Products/Passes, produktive Live-Ops-Konfiguration und Rig-Animationen der Animals bleiben offen. Die acht echten Ei-Meshes und 42 Animal-Arten in größenbasierten Lootpols sind mit DataStore-v2-Migration enthalten; Egg-Tier und Pet-Rarity bleiben getrennte Systeme. Cross-Platform-Eingaben, Inventar, automatisches Pet-Feuer, Co-op-Pool-Mathematik, Auto-Equip-Best und die Fusion-Station sind bereits enthalten; die zusätzlichen Fusionsregeln stehen oben ausdrücklich unter Slice-Defaults. Studio-Sichtprüfung und Performance-Tests bleiben offen.

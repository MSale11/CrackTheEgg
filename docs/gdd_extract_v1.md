# GDD-Extrakt v1

Dieser Extrakt ist ein Arbeitsabriss für ENG/QA. Bei Abweichungen gilt ausschließlich `docs/GDD.md`.

## Verbindliche Werte und Formeln aus dem Master-GDD

### Egg-Tiers und Co-op-Durchschnitt

- Tier-Index: `T(e) ∈ {1, 2, 3, 4, 5}`.
- Solo: `T_eff = T(e_1)`.
- Basis-Durchschnitt: `T_avg = (1 / |P|) * Σ T(e_i)`.
- Damage Share: `DamageShare_i = Damage_i / Σ Damage`.
- Anti-Leech-Gewicht: `w_i = 0.7 * DamageShare_i + 0.3 * (1 / |P|)`, normiert auf `Σ w_i = 1`.
- Effektiver Tier: `T_eff = round(Σ w_i * T(e_i))`.
- Down-Average-Ausgleich: bei `T(e_i) - T_eff >= 1` gibt es Shards/Gems und +Pity.
- Loot-Mindestbeitrag: mindestens ein gültiger Geschütz-/Pet-Treffer **oder** ein aktiver Brütslot-Einsatz.
- Leerer Pool: automatischer gratis Tier-1-Fallback (Common Egg).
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

Die folgenden Werte machen den Slice spielbar und sind in `GameConfig.lua`, `EggTiers.lua`, `CannonConfig.lua`, `PetCombatMath.lua`, `FusionMath.lua`, `TraitConfig.lua`, `TraitMath.lua`, `RebirthConfig.lua`, `RebirthMath.lua`, `PetIndexConfig.lua`, `PetIndexMath.lua`, `LeaderboardMath.lua`, `JuiceConfig.lua`, `JuiceMath.lua`, `JoinIntroConfig.lua`, `JoinIntroMath.lua`, `CrossPlatformMath.lua`, `EffectPoolMath.lua`, `TelemetryConfig.lua` und `TelemetryMath.lua` zentral änderbar:

- Common Egg: Tier 1, 240 Basis-HP, drei Schichtgewichte 0.25 / 0.35 / 0.40.
- Tier-Basis-HP: 240 / 600 / 1500 / 3600 / 8000; Schichtanzahl 3 / 3 / 4 / 5 / 5.
- Slice-HP-Overlay bei Zyklusstart: `round(BaseHP × (1 + 0.18 × max(0, N−1)) × 10 × (1 + 0.25 × min(Pets, 80)))`. `Pets` zählt eindeutige, gültige Pets in freigeschalteten Slots aller Teilnehmer. Solo Common Egg: 2.400 HP ohne Pets, 4.800 HP mit vier Pets. Equip-Änderungen während des Zyklus verändern seine HP-Schwelle erst beim nächsten Zyklus.
- Kanone Level 1: 10 Schaden und 0.8 s Cooldown; Weakspot-Faktor 2.0×.
- Caliber-Wachstum: 1.18^(Level-1); FireRate-Reduktion: 0.04 s pro Level, Minimum 0.25 s.
- Geschütz-Evolution: Ausschließlich Caliber bestimmt die owner-freigegebene Slice-Optik **Bronze 1–4 / Stahl 5–9 / Plasma 10–14 / Void 15**. Die kompakten Schwellen lösen den Konflikt zwischen „alle 10 Stufen“ und Maxlevel 15 ausdrücklich für diesen Slice; Schaden, Kosten und Maxlevel bleiben unverändert. Körper/Material, Glow, genau ein wiederverwendeter Muzzle-PointLight und normale Tracer folgen derselben `CannonConfig.EvolutionStages`; Join, Caliber-Kauf und Rebirth synchronisieren die Optik. Details stehen in [`cannon_evolution_v1.md`](cannon_evolution_v1.md).
- Aim-Toleranz: 10 Studs; Weakspot-Radius: 5 Studs; maximale Zieldistanz: 500 Studs. Die Aim-Position wird gegen die aktive Schicht-Ellipsoid plus Toleranz geprüft; Direkter Kamera-Raycast oder die unit-getestete Strahlprojektion, Maus, R2, F und Touch verwenden denselben Server-Remote; Ablehnungsgründe erscheinen als Notice.
- Pet-Tier-Multiplikator: `1 + 0.15 × (Tier−1)`.
- Pet-Rarity-Multiplikatoren: Common 1.0 / Rare 1.15 / Epic 1.35 / Legendary 1.6 / Mythic 2.0 / Godly 2.5.
- Pet-Varianten: Normal 1.0 / Shiny 1.6 / Void 2.8.
- Pet-DPS: `BaseDPS × Tier-Multiplikator × Rarity-Multiplikator × Varianten-Multiplikator`. Schaden pro Projektil: `DPS × AttackInterval`; die petspezifischen Intervalle von 0.65 bis 1.5 Sekunden stehen in `EggTiers.Pets`.
- Pet-Projektile: 180 Studs/Sekunde, Elementfarbe und größenabhängige Neon-Darstellung. Der Aufprall wendet zusätzlich Element-, Armor-Crack- und aktive Weakspot-Team-Mark-Multiplikatoren an; die Team-Markierung gibt im Slice deterministisch +15 % Pet-Schaden.
- Inventar: Neue Pets werden automatisch in den ersten freien Slot gesetzt; weitere Pets bleiben dauerhaft im Inventar. Manuelles Equip wählt ebenfalls den ersten freien Slot, Unequip entfernt nur die Slot-Zuordnung. Tasten zum Öffnen sind I, Gamepad-Y oder der UI-Button; GUI-Fokus und Auto-Navigation werden beim Schließen freigegeben.
- Auto-Equip-Best: `PetCombatMath.rankPetsForTarget` sortiert eigene, gültige und eindeutige Pets nach `calculateStats(...).DPS × BossMath.elementMultiplier(PetElement, aktivesLayerElement, GameConfig.Hatch.Elements)`. Tier, Rarity, Variante und Overclock sind in der DPS enthalten; temporäre Armor-/Weakspot-Buffs sind für alle Pets gleich und ändern die Rangfolge nicht. Bei Gleichstand sortiert die UID aufsteigend. `buildBestEquipment` belegt höchstens die freigeschalteten Slots ab 1, lässt übrige Plätze leer und nutzt ohne aktiven Boss `Neutral`. `TeamService.autoEquipBest` validiert innerhalb der Datenmutation erneut, aktualisiert eigene Pet-Modelle und speichert die Formation; `AutoEquipBest` nimmt keine Client-Stats oder Ziel-Elemente an.
- Implementierte Slot-Wege: Slot 1 nach dem ersten Hatch, Slots 2/3 über 250/750 Coins, Slots 4–6 über 10/35/75 lebenslange Hatches **oder Rebirth 1**, Slots 7/8 über Rebirth 2 sowie Slots 9/10 über Rebirth 4/6. Es darf weiterhin nur der nächste Slot freigeschaltet werden; der Marktplatz zeigt alle Sockel 2–10. Alternative Layer-Break-, Gruppen-, Quest- und Game-Pass-Wege sind nicht Teil dieses Slice.
- Slot-Tooltips: Eigene leere, besetzte und gesperrte Slots zeigen Slotnummer, Status und genau diese implementierte Bedingung über die replizierten Attribute `Unlocked` und `UnlockText`. Besetzte Slots behalten ihre Pet-Statistik und zeigen bei vorhandenem Trait dessen Namen und Beschreibung über `PetTrait`; fremde leere Slots bleiben ohne Tooltip. Die Hatch-Bedingung bezieht sich auf `totalHatches`, nicht auf verbrauchbare Inventar-Items.
- Layout: `FormationMath` zentriert zehn 5,5× skalierte Pet-Slots in einer Reihe. Bei 12 Studs Slot-Abstand beträgt die Reihe 117,02 Studs; `Station.ColumnSpacing = 120` lässt 2,98 Studs Zwischenraum. Das Fusionslab steht bei X = 145 / Z = 40 und die Rebirth-Station symmetrisch bei X = −145 / Z = 40 die IndexWall bei Z = 145 und die passive Leaderboard-Station bei Z = −90 ohne Überschneidung und innerhalb der Hauptplattform. `Boss.VisualMultiplier = 20` verdoppelt die vorherige Ei-Darstellung; die erste Schicht ist 150 Studs breit auf einer 180-Studs-Plattform, ihre Mitte und `Boss.Position.Y` liegen bei 123,5.
- Fusion-Station: Die verbindlichen Rezepte `3× Normal → Shiny` und `3× Shiny → Void` werden am nativen `FusionStation`-Stand bei `{ X = 145, Y = 0, Z = 40 }` mit E-Prompt und 8 Studs Reichweite angeboten. Als Slice-Defaults kosten Fusionen keine Coins, verlangen genau drei nicht ausgerüstete Pets mit gleicher `petId`, `variant` und gleichem `trait` (einschließlich „kein Trait“) und enden bei `Void`. Das Ergebnis erbt den gemeinsamen Trait und erhält eine neue Server-GUID, `acquiredAt = os.time()`, das höchste Tier und die höchste Rarity nach `EggTiers.Rarities`; es bleibt unausgerüstet im Inventar und vorhandene Equipment-Zuordnungen bleiben unverändert. `FusePets` validiert innerhalb von `DataManager.updatePlayer` erneut, bevor `FusionMath.applyFusion` die Pets ersetzt. Danach folgen `InventoryChanged` und der normale Save-Prozess. Die Station und das Auswahlfenster verwenden keine Client-Stats oder Client-Rewards als Autorität.
- Traits: Jeder berechtigte Hatch hat serverseitig 10 % Chance auf einen gleichverteilten der fünf Traits. Splitter und Volt nutzen bei fehlendem Zusatzziel den freigegebenen Primärziel-Bonus (+50 %/+60 %); mit Zusatzziel gilt stattdessen Splash/Chain. Shatter addiert +12 % Team-Schaden auf Kanonen- und Pet-Schaden bis +24 %, Greed gibt nicht stapelbare +20 % Layer-Coins und Overclock +25 % Tempo/DPS. Alle Werte, Equip-Prüfungen, Reichweiten, Fusion und der Single-Boss-Fallback stehen in [`traits_v1.md`](traits_v1.md); sie sind Owner-freigegebene Slice-Regeln und keine nachträglich in das Master-GDD hineingelesenen Zitate.
- Rebirths: Das owner-freigegebene Paket aus [`rebirth_v1.md`](rebirth_v1.md) ist implementiert. Voraussetzungen sind `10 × (rebirths + 1)` lebenslange Hatches und `500 × (rebirths + 1)` Coins, maximal zehn Rebirths. Der Reset löscht Coins, Pets/Varianten/Traits, Equipment, Kanonen-Upgrades und Eier auf die Startwerte; Sockel, Shards/Gems, `totalHatches`, `highestEggTier`, Pity, Consumables, Server-Luck und Receipts bleiben erhalten. Kanonen-/Pet-Schaden skaliert mit `1 + 0.10 × min(rebirths, 10)`, Layer-Coins mit `1 + 0.05 × min(rebirths, 10)`, multiplikativ mit Traits und ohne Receipt-Schadensbonus. `RebirthService` prüft Nähe, In-Flight-Sperre, Zyklus und pendingRewards sowie die Mutation erneut innerhalb von `DataManager.updatePlayer`. Die Celebration nach der Reward-Verteilung bildet das Fenster vor dem automatischen nächsten Zyklus. Die native Station bei X = −145 / Z = 40 und das modale Zwei-Klick-Fenster verwenden denselben Input-Manager wie die anderen Menüs.
- Pet-Index: Die Owner-Regeln und Beispielwerte aus [`pet_index_v1.md`](pet_index_v1.md) sind implementiert. Pet-Arten werden ausschließlich beim berechtigten Boss-Ei-Hatch erfasst; Online- und Offline-Rewards nutzen denselben Pfad genau einmal, Fusion und Equip erfassen nichts. Duplikate bleiben für Fusionen im Inventar und erhöhen nur `hatchCount`, nicht den Unique-Rebirth-Fortschritt. Die persistente Sammlung `discovered` bleibt bei Rebirth erhalten, `progress` und `claimed` werden geleert. Beispiel-Meilensteine bei 1/3/5/8/11 verschiedenen Pets geben 100 Coins, 1 RareEgg, 250 Coins + 100 Shards, 1 EpicEgg + 2 Gems sowie 500 Coins + 250 Shards + 5 Gems + 1 LegendaryEgg. Claims an der IndexWall bei Z = 145 werden mit Distanz-, In-Flight- und atomarer Datenprüfung serverseitig validiert. `petIndex` ist eine optionale abwärtskompatible v1-Erweiterung; die IndexWall und `PetIndexUI` (DisplayOrder 57) zeigen beide Fortschrittswerte und verwenden den zentralen modalen Input-Manager.
- Leaderboards: GDD 3.8 ist mit drei passiven Tafeln bei Z = −90 umgesetzt. **Top Boss Damage** verwendet ausschließlich serverseitig bestätigten `dealt`-Schaden aus Kanonen-, Pet-, Receipt- und Sekundär-Trait-Treffern der aktuellen Server-Session; die flüchtige Tabelle bleibt bei Rejoin im selben Prozess erhalten, bei Rebirth unverändert und wird beim Serverneustart geleert. **Total Hatches** und **Highest Egg Tier** verwenden die persistenten v1-Felder. Pro Kategorie werden maximal acht verbundene Spieler mit positivem Wert nach dokumentierten Tie-Regeln sortiert; Änderungen werden mit Dirty-Flag alle 0,5 Sekunden über `LeaderboardChanged` gebündelt und `RequestLeaderboards` liefert frische Snapshots. `LeaderboardClient` verändert nur die lokalen Listen-Labels und berechnet keine Werte. Details stehen in [`leaderboards_v1.md`](leaderboards_v1.md).
- Layer-Break- und Hatch-Juice: `JuiceService` erzeugt vor dem Schalen-Löschen maximal 8 Debris-Bursts à 10 Fragmente mit 0,15 s Debris-Hitstop und anschließendem deterministischem Flug. `JuiceClient` ergänzt einen additiven 0,15-s-Shake und einen 0,9-s-Hatch-Zoom, ohne CameraMode, CameraType, CameraSubject, Maus-Properties oder Workspace.TimeScale zu verändern; Menüs verwerfen Effekte und effektfreie Frames kehren sofort zurück. Aktuelle Online-Hatches erhalten genau einen 100-Studs-Strahl und maximal 8 schwebende Pet-Projektionen über 3 Sekunden; Offline-Rewards lösen keine nachträglichen Effekte aus. Neutral/Cryo/Volt/Pyro/Void besitzen eigene PointLight-Styles mit Flash und Generation-Token. Alle VFX-Aufrufe sind fail-safe. Details und Caps stehen in [`juice_v1.md`](juice_v1.md); der Audio-Mix bleibt separat offen.
- Object Pooling und Hit-Präsentation: Getrennte Pools begrenzen **96 Pet-Projektile, 64 Cannon-Tracer, 8×10 Debris-Fragmente, 32 Impact-Sparks und 24 Damage-Zahlen**. Freigaben brechen Tweens ab und setzen `Parent = nil`; Oldest-Active-Recycling und Generation-Tokens schützen vor späten Callbacks. Impact-Sparks und Damage-Zahlen verwenden erst serverseitig bestätigtes `dealt`/`totalDealt`; Pet-Impacts laufen unabhängig von visuellem Reuse weiter und die gesamte Präsentation bleibt fail-safe. Es gibt keine neuen Remotes oder DataStore-Felder. Details stehen in [`pooling_v1.md`](pooling_v1.md).
- Lokale Logging & Funnel-Telemetry: `TelemetryService` schreibt sanitierte JSON-Events ausschließlich mit **`[HatchPool]`**, **`[Cannon]`** und **`[Receipt]`** in die Server-Ausgabe. Der typische Funnel umfasst Join, Ei bereit, ersten Cannon-Schuss, ersten Layer-Break, ersten Hatch und ersten Pet-Slot; neue Spieler werden gegen **120 Sekunden** ausgewertet. First-Events erst nach erfolgreicher Ausgabe, Online-only-Hatch-Events, keine DisplayNames/Receipt-IDs/Secrets und keine externen Aufrufe oder Schema-Änderungen. Details stehen in [`telemetry_v1.md`](telemetry_v1.md).
- Join-Intro: `JoinIntroClient` schwenkt einmal pro Client-Session über **1,5 s** vom eigenen `Cannon_Pivot` zum replizierten `Boss_CorePetAnchor`. Smoothstep, 0,25-s-Ein-/0,35-s-Ausblendung und ein additiver `camera.CFrame:Lerp` nach der Standardkamera-Priorität sichern eine weiche Rückkehr. Das Intro schreibt keine CameraMode-/CameraType-/CameraSubject-/Maus-Properties oder Workspace.TimeScale und verwendet kein Scriptable. Eigene Eingabe, Maus/Thumbsticks, Menüs, Sitzen, Juice-Effekte, Respawn oder eine fehlende Kamera brechen es sofort ab; nach Abbruch gibt es keinen Neustart. Eigene Kanonen-/Boss-Anker werden maximal 3 s gesucht, die Initialisierung ist optional über `InitGuard`. Details stehen in [`join_intro_v1.md`](join_intro_v1.md).
- Cross-Platform UI/UX: Touch verwendet bei sichtbarem `weakspotPosition` innerhalb von **35 % der kleineren Viewport-Dimension** um die Bildmitte den replizierten Weakspot; außerhalb bleiben Raycast/Layer-Projektion und Desktop/Gamepad unverändert, der Server prüft weiterhin jeden Schuss. Slice-Hotkeys sind **1 Inventar / 2 Marktplatz / 3 Fusion / 4 Rebirth / 5 Pet-Index**, Stationsmenüs nur in bisheriger Nähe. Außerhalb geöffneter Menüs und außerhalb des Turret-Sitzes gilt am Gamepad **D-pad Up = Marktplatz / Right = Fusion / Down = Pet-Index / Left = Rebirth**, ebenfalls nur in Stationsnähe; Inventar bleibt auf 1/I/Y, B schließt und die Menünavigation bleibt unverändert. Kompaktes HUD blendet `Navigation` und `Offers` aus und `CompactNavigation` (**MENÜ**) stellt sie wieder her. `MenuInputClient` markiert `GuiService.SelectedObject` ereignisgesteuert mit Cyan-`UIStroke` und stellt beim Wechsel/Schließen die ursprünglichen Rahmenwerte ohne Frame-Schleife wieder her. Details stehen in [`cross_platform_v1.md`](cross_platform_v1.md).
- First-Person und Zustandssnapshot am Turret: Vor jedem Aufsetzen werden `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` und `MouseIconEnabled` gespeichert. Sitzend werden `LockFirstPerson`, `LockCenter`, ausgeblendeter Mauszeiger und Fadenkreuz aktiviert; **E** steigt entprellt über `ToggleTurretSeat` ab. Beim Absteigen wird exakt der Snapshot wiederhergestellt, mit aktuellem Humanoid/Root als Fallback für ein ungültiges Subject. Property-Listener verwenden denselben Snapshot gegen späteres Überschreiben; `LockCurrentPosition` bleibt für die Rechtsklick-Kamera dynamisch.
- Marktplatz: Ein nativer, beschilderter Stand bei `GameConfig.Marketplace.Position = { X = 0, Y = 0, Z = 70 }` besitzt einen E-Prompt mit 8 Studs Reichweite. `MarketplaceOpened` öffnet nur beim auslösenden Spieler das Menü mit den Tabs **TURRET-UPGRADES** und **PET-SOCKEL**. Der Turret-Tab zeigt über frische `RequestState`-Daten und `CannonConfig` Coins, Level, Maximallevel, Kosten sowie aktuelle/nächste Werte für Caliber, FireRate, ShellBreaker und AutoFire; beim Caliber kommen aktuelle Evolutionsstufe, Glow-Farbe und nächste Optik-Schwelle hinzu. Käufe verwenden `UpgradeCannon`. Der Pet-Tab zeigt alle Sockel 2–10 mit Coins, Status und der implementierten Bedingung einschließlich der Hatch-/Rebirth-Alternative für Sockel 4–6. Diese Käufe verwenden `UnlockSlot`; `PetCombatMath.evaluateSlotUnlock` prüft Reihenfolge, Coins und Fortschritt gemeinsam für Client-Anzeige und Server. Der Server wertet die Anfrage innerhalb der Datenmutation erneut aus, damit gleichzeitige Anfragen nicht doppelt abbuchen oder denselben Sockel zweimal freischalten können. Gegen den zentrierten Mauszeiger sichert der zentrale `MenuInputClient` beim Öffnen Kamera und Maus, suspendiert die Turret-Property-Korrektur und verwendet Classic/Custom mit Default-Maus; **E/Esc/B/X** schließen das Menü und stellen den vorherigen Snapshot wieder her.
- Modale Menüs und Pet-Sockel: `MenuInputClient` verwaltet Inventar, Marktplatz, Fusionslab, Rebirth, Pet-Index und Einstellungen mit einem gemeinsamen Kamera-/Maus-Snapshot. Die Layer `ColossusHatchModalInput` (35) blockiert zugrunde liegende Klick-Eingaben; Property-Listener korrigieren externe Maus-/Kameraänderungen ohne Frame-Loop und werden vor der Snapshot-Rückgabe getrennt. `ContextActionService` konsumiert **E/Esc/B** während der Menüöffnung; `TurretClient` pausiert Sitzkamera, Fadenkreuz, Feuern und Absteigen. Input-Zustände und Korrekturen werden für die Studio-Diagnose protokolliert. Eigene Pet-Sockel öffnen über `PetSlotPrompt` und `PetStationOpened` das Inventar mit Slotvorgabe. Details stehen in `contracts/remotes_and_schemas.md` und `contracts/asset_anchors.md`.
- Auto-Turret: `cannon.autoFire = 0/1` ist persistent und im State enthalten. Die einmalige Testfreischaltung kostet `0` Coins (`MaxLevels.AutoFire = 1`). `CannonConfig.shouldAutoFire(autoFire, seated)` erlaubt die Automatik nur bei gekauftem Upgrade und nicht sitzendem Spieler; Heartbeat und `fire` prüfen beide über `TeamService.isPlayerSeated(player)`. Während der eigenen Sitzbelegung pausiert die Automatik vollständig und setzt nach dem Absteigen auf `target.layerPosition` wieder ein, mit denselben Ziel-, Distanz- und Sichtlinienprüfungen wie manuell. `AutoFireStatMultiplier = 0.8` multipliziert Grundschaden und Feuerrate; der Cooldown wird durch `0.8` geteilt. `lastAutoShots` ist vom manuellen Cooldown getrennt und Automatikschüsse haben keinen Weakspot-Bonus. Manuelle Schüsse im Sitz behalten volle Stats, eigenen Cooldown und Weakspot-Treffer ohne gleichzeitige Automatikschüsse. Das HUD zeigt während der Pause **AUTO-TURRET · PAUSIERT**.
- Main-HUD im UIverse-Stil: `GameHudClient` ergänzt eine eigenständige animierte Ebene mit Branding, Coins, Boss-HP, linker Navigation, Auto-/Manuell-Vorteilen, Einstellungen und Toasts. Inventar, Marktplatz, Fusionslab, Rebirth und Pet-Index verwenden dasselbe Design; Käufe und Inventar-Änderungen aktualisieren den Coin-Zähler. Einstellungen für Animationen, Pet-Tooltips und kompaktes HUD gelten sessionlokal. Es werden keine Originaldateien oder Skripte des Kits verwendet; Credit und Abgrenzung stehen in `docs/THIRD_PARTY_NOTICES.md` (UIverse Main HUD Kit Free by BeePlayz000).
- Down-Average-Ausgleich: 5 Shards pro fehlendem Tier und +1 Pity pro betroffenem Hatch.
- Zero-Damage-Pool: Damage Shares werden gleich verteilt, damit die Gewichte endlich und normiert bleiben.
- Hard Pity: Auswahl nur noch aus Legendary, Mythic und Godly mit ihren relativen Basisgewichten.
- Soft Pity/Luck: multiplikativer Bonus auf Nicht-Common-Gewichte; die genaue Balancing-Kurve ist ein Slice-Default.
- Hatch-Celebration im Slice: 3 Sekunden.

## Bewusst nicht im aktuellen Stand

Finale Assets, Audio-Mix, echte Geräte-/Studio-Tests, alternative Gruppen-/Quest-/Game-Pass-Freischaltungen, monetarisierte Products/Passes, das Fein-Balancing der Index-Beispiele und produktive Live-Ops-Konfiguration bleiben offen. Cross-Platform-Eingaben einschließlich Touch-Assist, Hotkeys 1–5, vier näheabhängigen D-pad-Weltaktionen, Compact-Navigation und Gamepad-Fokus, Inventar, automatisches Pet-Feuer, Co-op-Pool-Mathematik, Auto-Equip-Best, die Fusion-Station, die fünf Traits, das owner-freigegebene Rebirth-System, der Pet-Index, die Leaderboards, native Layer-Break-/Hatch-Effekte, gepoolte Projektile/Impact-Sparks/Damage-Zahlen, lokale Funnel-Telemetry, die Caliber-basierten Geschütz-Evolutionen und das zustandsgeschützte Join-Intro sind bereits enthalten; die zusätzlichen Fusions-, Trait-, Rebirth-, Index-, Leaderboard-, Juice-, Pooling-, Telemetry-, Evolutions-, Intro- und Cross-Platform-Regeln stehen oben ausdrücklich unter Slice-Defaults.

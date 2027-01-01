# GDD-Abdeckung und Release-Blocker v1

Verbindliche Quelle ist [`GDD.md`](GDD.md); dieser Abriss trennt implementierten Code von externer Abnahme. Historische Sprint-Abschnitte bleiben unverändert. Der aktuelle Stand ist **DataStore v9** mit **380 Standalone-Tests und 383/383 bestandenen Studio-Tests**, der owner-freigegebenen Reference-UI, der Combo-Rotation, des neuen ComboHudGui/ComboBar, der raycast-ausgerichteten Armor-Oberfläche, der einheitlichen Menü-Lesbarkeit, der korrigierten Portrait-Fehlerbehandlung, der FileMesh-korrigierten Porträts mit Gesichtsfokus, der sessionlokalen Musik-/SFX-Regler, der vergrößerten Podest-Pets mit begrenztem Überstand, lesbaren Leaderboards und des neuen Hauptinsel-/Stationslayouts.

## Automatische Boss-Runde und Rewards

- Jede neue Boss-Runde erhält serverseitig genau ein zufälliges Ei. `SubmitEgg`, Ei-Inventar, `submittedEggId`, Auto-Refill und der frühere Co-op-Pool-Durchschnitt sind entfernt.
- Die Tier-Wahrscheinlichkeiten stammen aus einer Level-Tabelle mit Stützstellen **1/5/10/20/40/60/80** und linearer Interpolation. Level 1 startet mit **90/8/2 %** für Tier 1–3, Level 80 mit **2/5/10/15/20/20/18/10 %** für Tier 1–8. `BossEggMath` und `scripts/validate_boss_egg_v7.py` prüfen Tabellen, Interpolation und Roll-Grenzen.
- Die Layer-Staffel umfasst jetzt **3 / 4 / 5 / 6 / 7 / 8 / 9 / 10** Layer. HP und Coins steigen pro Schicht, Shards erhalten einen Final-Bonus; Tier 1 zahlt **20 / 40 / 60 Coins**. Gesamt-HP sowie Coin-/Shard-Budgets bleiben unverändert. Die Skalierung folgt dem Matroschka-Prinzip: Tier 1 Layer 3 bleibt mit Scale **2,3** das kleinste Innen-Ei, bei nur noch **0,10** Größenabstand wachsen höhere Tiers ausschließlich außen.
- Jeder berechtigte Hatch gibt **10 XP** in derselben deduplizierten Reward-Mutation. Das nächste Level kostet `50 + 10 × (Level − 1)` XP, Maximum ist Level 80; fehlende XP wird beim ersten v7→v8-Load aus `totalHatches × 10` abgeleitet; vorhandene XP bleibt erhalten und XP/Level überleben Rebirth. Für den Lobby-Schnitt wird bei 1–2 Spielern gemittelt, bei 3 der Median verwendet und ab 4 je ein Mindest- und Höchstwert getrimmt.
- Nach dem Level-Roll verwirft ein **Safety-Reroll** unsichere Tiers, deren skalierte HP über **Lobby-DPS × 180 s** liegen, und rollt mit renormalisierten sicheren Wahrscheinlichkeiten erneut. Tier 1 bleibt Fallback. Die Startkanone hat **25 DPS**, Pets erhöhen Boss-HP um **10 %** statt 25 %. Nach zwei Runden über 240 Sekunden senkt Recovery den nächsten Spawn um eine Stufe. Eine grüne persönliche `/sec`-Anzeige und eine Level-/XP-Pill stehen unter GEMS.
- `ServerLuckBoost` addiert pro Kauf eine Stufe und 15 Minuten. Beim Spawn werden die aktiven Stacks aller verbundenen Spieler bis **+4** kombiniert; nur die interpolierten Gewichte der Tiers 2–8 werden anschließend erhöht. Änderungen während eines Bosses gelten erst für die nächste Runde.
- Nur Teilnehmer mit mehr als 0 Schaden erhalten ein Pet. Ab 10 % Schadensanteil bleibt der Boss-Tier erhalten; danach gelten die festen Abzüge **−1/−2/−3** bei 5–<10 %, 1–<5 % und >0–<1 %. Der Reward-Tier wird auf mindestens 1 begrenzt.
- `RarityLuckBoost` ist ein separates persönliches 15-Minuten-Product mit höchstens vier aktiven Stacks. Server-Luck beeinflusst die Pet-Rarity nicht. Pity und die sechs gestaffelten Rarity-Gewichte bleiben bestehen.
- Online-, Offline- und Rejoin-Rewards verwenden weiterhin dieselbe idempotente `pendingRewards`-Outbox; XP wird nur bei einer neuen Reward-UID vergeben. `updatePlayerAtomic` rollt kritische Reward-Teilmutationen zurück, Legacy-UIDs werden kollisionsgeprüft repariert oder vollständig quarantänisiert, und ab 4096 Markern bleiben neue Rewards fail-closed pending. `SessionActionMath` serialisiert Saves, Rewards und Release; beim Disconnect werden Pity und persönlicher Rarity-Luck am Pool-Eintrag gesichert. Details und UNVERIFIED-Grenzen stehen in [`audits/stability_followup_2026-12-31.md`](audits/stability_followup_2026-12-31.md).

## Slot-Progression und TeamSlot-Produkte

`GameConfig.Slots.UnlockRequirements` bleibt die autoritative Bedingungsliste. Sockel 2/3 akzeptieren ausschließlich Coins; bei den übrigen Sockeln haben erfüllte kostenlose Alternativen weiterhin Vorrang vor einer Coin-Zahlung.

| Sockel | Implementierte Bedingung(en) |
| --- | --- |
| 1 | Erster Hatch, automatisch belegt |
| 2 | Ausschließlich 250 Coins |
| 3 | Ausschließlich 750 Coins |
| 4–6 | 10/35/75 lebenslange Hatches **oder** Rebirth 1 |
| 7 | Rebirth 2 **oder** 1 Quest-Claim **oder** verifizierte Gruppenmitgliedschaft |
| 8 | Rebirth 2 **oder** 3 Quest-Claims **oder** verifizierte Gruppenmitgliedschaft |
| 9/10 | Rebirth 4/6 **oder** sequenzielle Käufe `TeamSlotI`/`TeamSlotII` |

- `TeamSlotI` und `TeamSlotII` sind einmalige Developer Products; der zweite Store-Preis muss höher sein. Gekaufte Stufen füllen nur noch gesperrte Zusatz-Sockel und verändern `slots.unlocked` nicht.
- `GroupId = 153704805` ist für **CrackTheEgg** von **BarschPB** eingetragen. Der echte Mitgliedschaftstest mit Mitglied und Nichtmitglied bleibt Live-QA.
- `UnlockSlot` und `UpgradeCannon` verlangen Marktplatznähe und prüfen Level, Kosten, Reihenfolge und Fortschritt erneut in der Servermutation.

## Store und Receipts

Aktiv sind genau acht Offers: `CombatBundle`, `CoinBoost`, `DamageBoost`, `TeamSlotI`, `TeamSlotII`, `AutoTurretMastery`, `ServerLuckBoost` und `RarityLuckBoost`.

- `CombatBundle` und Einzel-Pässe geben jeweils **+50 %** Layer-Break-Coins beziehungsweise Schaden und stapeln nicht. Redundante Käufe werden mit `IncludedInBundle` oder `BundleRedundant` abgelehnt.
- `AutoTurretMastery` hebt automatischen Schaden und Feuerrate von 80 % auf 100 % des manuellen Werts.
- TeamSlot-Kauf, Luck-Stack und Receipt-Marker werden atomar gespeichert; Save-Fehler rollen alle drei Bereiche zurück.
- Alle Store-IDs sind 0 und alle Robux-Preise unset. Echte IDs, Preise, Trial-/Refund-Regeln und Store-Tests bleiben externe Blocker.

## Rebirth, Index und Recycler

- Rebirth erzeugt keine Eier mehr und erhält die neuen Pass-, TeamSlot- und Luck-Felder.
- Die R1–R10-Archivfunktion ist vollständig entfernt: keine History-Tabs, kein Snapshot-`history`, kein Archiv-Callback und keine neuen Archive beim Rebirth. Vorhandene `petIndex.history`-Legacy-Rohdaten bleiben auch mit DataStore v9 wertgleich stored-only erhalten, werden aber nicht repliziert oder angezeigt.
- Die ehemaligen Index-Eier wurden in **90/180/360 Coins** umgewandelt. Bereits abgelohte Meilensteine werden nicht nachträglich vergütet.
- Der Recycler steht bei **X = 50 / Z = 136** mit `RotationY = 0` und seiner Front bei **Z = 114** direkt an der mittleren Querstraße im vorderen Stationsbereich. Der Marktplatz bei **−65/65** zeigt nur **TURRET** und **PET-SOCKEL** und besitzt drei Stände mit genau einem funktionalen mittleren Stand; Recycling öffnet ausschließlich an der eigenen Station.
- Der Bag enthält nur noch **PETS** und **ITEMS**. Alte Ei-Bestände werden bei der v7-Migration ausdrücklich gelöscht; Pets und Pending-Rewards bleiben erhalten.

## Boss und Verträge

- Der Ei-Boss rotiert mit **25°/s Basis** und `math.lerp`-Glättung. Fünf halb große, flache manuelle Weakspots sind über das Ei verteilt und bauen mit skaliertem Radius eine persönliche Combo mit 3-Sekunden-Reset auf. Nach dem zweiten Treffer erfolgt ein globaler Respawn nach 0,65 Sekunden an einer freien anderen Position; Layer- und Ei-Wechsel setzen die Zähler zurück; die höchste aktive Lobby-Combo steuert `Spin = min(1 + 0.08 × Combo, 3.5)`. Nur manuelle Cannon-Schüsse erhalten `Damage = min(1 + 0.125 × Combo, 3.5)`, Auto und Pets erhalten keinen Combo-Bonus. Acht halb große Armor-Schuppen ohne aufbauenden Bevel sind vorbereitet; aktiv sind **min(3 + höchste aktive Lobby-Combo, 8)** gültig ausgerichtete Platten. Nach Scaling und World-Parenting folgen sie einem echten Shell-Raycast mit Normale und **0,05 Welt-Studs Lift**, behalten aber die separate 10-%-Kappe. Dieselbe logische Platte und Server-Trefferbox werden gemeinsam ausgerichtet; Size und Spielregeln bleiben unverändert, das Placement-`CFrame` wird korrigiert. Ihre GUI erhält Gold-Weiß-Glow, 1,45× Präsentation, Pop/Puls und Hit-Flash. Aktive Armor hat Vorrang: Ein erneut serverseitig validierter Cannon-Treffer verursacht 0 Schaden, zeigt **BLOCKED** und löscht die persönliche Combo. Bestätigte Weakspot-Treffer zeigen goldene **CRIT!**-Popups. Goldene Speed-Ringe erscheinen strikt über 1,2×; das separate **`ComboHudGui`/`ComboBar`** zeigt einzeilige RichText-Combo/DMG/SPIN, einen geclippten Timer mit sieben Ticks und RenderStepped-Smoothing, goldenen Doppel-Bevel, vier prozedurale Sparkles, Hit-Pop und Low-Time-Warnung. Es ist nur bei **Combo > 0 und Restzeit > 0** sichtbar und blendet bei Combo x0 oder Timer 0 sanft aus. `ComboBar` verwendet wieder `AnchorPoint = (0.5, 1)` und `Position = (0.5, 0, 1, -28)`; die Breite bleibt 46 % des ScreenGui mit Limits 340–640 Pixel. Die späteren Absolute-Fit-/`GetInsetArea`-Erweiterungen und `Fit*`-Diagnoseattribute sind entfernt. Der Owner-Befund zeigte, dass der angedockte Studio **Asset Manager** die Leiste überdeckte; nach dem Schließen war sie vollständig sichtbar. Für Studio-QA müssen untere angedockte Fenster geschlossen oder seitlich verschoben werden. Pet-Ziele liegen im unteren Ei-Drittel. Combo-Audio verwendet separat ab 2,0× **Engine Loop** (`141268701`) und **PowerDown** (`162611968`) mit dokumentierten Quellen und Credits; die echte Wiedergabe und der Mix bleiben Studio-/Geräte-QA. Details stehen in [`combo_rotation_v1.md`](combo_rotation_v1.md).
- `RemoteSchemas.lua`, `contracts/remotes_and_schemas.md`, Server-Snapshots und Clients sind synchron. Nach dem Entfernen von `SubmitEgg` bleiben **40 Remotes: 24 eingehend, 24 Guards, 16 ausgehend und 24 Client-Referenzen**.
- `scripts/validate_boss_egg_v7.py` prüft Offer-Liste, Level-Tabelle, Damage-Schwellen, Luck-Caps, Safety/Recovery, die 3–10-Layer-Staffel mit unveränderten Budgets, v8-XP-Migration, v9-Reward-Migration und nach dem Build den Place-Inhalt.
- `scripts/validate_combo_rotation.py` prüft Source und Built-Place auf genau ein Rotations-Heartbeat/Pivot, manuelle Damage-Begrenzung, Lobby-Spin, 3-Sekunden-Reset, High-Speed-VFX, untere Pet-Zielzone, Combo-HUD, State-Felder und die freigegebenen Nicht-PSE-Audio-IDs. `scripts/validate_combo_hud.py` sichert zusätzlich `ComboHudGui`/`ComboBar`, exakte Geometrie/Farben, RichText, ClipFrame, sieben Ticks, vier prozedurale Sparkles, Smoothing, Hit-Pop, Low-Time-Warnung, öffentliche API, `zero_hidden=true` und die einfache Bottom-Anchor-Position. `scripts/validate_boss_visuals.py` sichert außerdem fünf Weakspots mit Zwei-Treffer-Respawn, acht vorbereitete Armor-Platten mit 3–8 aktiven Stufen, Positionsabstände, halb große flache Träger ohne Neon-/Bevel-Aufbau, skalierten Radius, Server-Revalidierung, 0-Schaden-Block, CRIT/BLOCKED, `combo_zero_hidden=true` und getrennte 1,2×-/2,0×-Schwellen. Derselbe Validator prüft Armor-Glow, Presentation-/Pulse-Scales und Pop/Puls/Hit ohne `Size`-, `CFrame`- oder `CanQuery`-Mutationen im Animationspfad sowie separat den Post-Parenting-Raycast, die Armor-Kappe, 0,05-Lift, Weld-Erneuerung, unveränderte Size, Server-Target-Folge und den Fail-safe; Details stehen in [`armor_presentation_v1.md`](armor_presentation_v1.md). CI führt alle Prüfungen vor und nach dem Build aus.
- Akzeptierte manuelle und automatische Cannon-Schüsse verwenden **Short laser gun shot** (`134876319507428`) erst nach gemeinsamem `shotAccepted` aus `recordShot` oder regelkonformem `recordArmorBlock`; pro Muzzle wird höchstens ein Sound wiederverwendet. `scripts/validate_cannon_audio.py` prüft diesen Scope, das Acht-Instanzen-Cap, Fail-Safe-Verhalten und den Built-Place in CI. Mixkit-Herkunft, Credits und das owner-akzeptierte Reupload-Risiko stehen in [`cannon_audio_v1.md`](cannon_audio_v1.md) und [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
- `scripts/validate_leaderboard_display.py` prüft die **54 × 1 × 26 Studs** Basis mit **54 × 38** Full-Footprint, **15 × 16 Studs** Panels, **512 × 512 CanvasSize**, `TextWrapped = false`, explizite Ein-Zeile-Formatierung und dieselben Eigenschaften im Built-Place. `scripts/validate_main_layout.py` prüft zusätzlich den rechteckigen **266 × 134** Hof, acht Pads mit **56 Studs Durchmesser**, 50 Fliesen, 43 eindeutige Rail-Pfosten, 18 Steps, sieben verbundene Wegesegmente mit exakten Positionen/Größen und verifizierten CFrame-Rotationen, den Brunnenplatz mit Radius **26**, Brunnen bei **Z = 110**, Spawn, sechs Stationsmodelle, genau drei Fusions-Eingänge, einen funktionalen Marktstand, das Buch ohne Pet-Wand und sieben PrimaryParts in Source und Built-Place.

## Reference-UI

- `UIThemeConfig` und `UIStyleClient` setzen die exakten Owner-Farbwerte, BottomBevel, doppelten Rahmen, TopHighlights, FredokaOne/GothamBlack, Floating-Header und runden Close-Buttons um. Dynamische Gradienten folgen Auswahl- und Statusänderungen.
- Die Navigation umfasst vier **76 × 76 Pixel** Buttons mit 10 Pixeln Abstand und 16 Pixeln Außenabstand. Coins/Gems verwenden Pills; der Boss nutzt eine Layer-Pill und pinken HP-Verlauf.
- Zentrale Fenster werden über `InterfaceShellMath.getPanelSize` und `UIStyleClient.fitPanelToViewport` auf 16 Pixel seitliche sowie 40/20 Pixel obere/untere Reserve begrenzt. Sichtbare Fenster werden zusätzlich pro `RenderStepped` nachgemessen; ungültige Viewports fallen auf 0 statt auf Übergröße zurück. BAG trennt Liste, AUTO-EQUIP, Unlock und Footer mit 8/14/38 Pixeln. Der Gamepad-Fokus nutzt einen eigenen Stroke. Quests erhalten Fortschritte über serverseitige `QuestChanged`-Pushes statt generischem `StateChanged`-Polling.
- `UIAssetClient` erzeugt **28 prozedurale 128×128-EditableImage-Icons**. Weil Roblox diese APIs in veröffentlichten Spielen standardmäßig blockiert, gibt es acht Berry-`PackFallbacks` und für alle 28 Namen sichtbare `GlyphFallbacks`; Close nutzt bei Blockierung direkt `×`. Tabs und Claims verwenden dauerhaft weiße Schrift sowie `TextScaled`. Buttons ohne eigenen fachlichen Inhalt erhalten ein synchronisiertes weißes `ReferenceButtonLabel` in GothamBlack; der native Text wird mit Reentrancy-Guard geleert und spätere Textwechsel übernommen. Close- und Custom-Content-Buttons erhalten keine Doppelbeschriftung. Es gibt keine neuen Asset-IDs oder kopierten Referenzpixel.
- `UIPetCardClient` liefert Rarity-Karten und Animal-Viewports für Bag, Fusion, Pet-Items, Recycling und Index. Explizite ZIndex-Ebenen halten Header, Viewport, Badges und Info-Bar über dem Kartenhintergrund; `PetCardRoot` nimmt die Karte von generischer Nachbearbeitung aus und ein `pcall`-Fallback verhindert leere halbe Karten bei Portrait-Fehlern. Der UI-only-`SpecialMesh` erhält `Scale = SourceScale` und den originalen `PivotOffset`; die Kamera nutzt einen konservativen Gesichtsfokus und projiziert die verschobenen Bounding-Box-Ecken. `PortraitFocusOffset`, `PortraitMeshScale` und `PortraitMeshOffset` replizieren die Diagnose. Der Shop nutzt ein zweispaltiges Grid. Übrige Remotes und Server-Guards bleiben unverändert; DataStore ist jetzt v9; das PetIndex-Snapshot enthält weder `history` noch die stored-only Reward-Quarantäne.
- **QUESTS** führt **DAILY / WEEKLY / NORMAL / REBIRTH**; der vierte Tab enthält die aktuellen Meilensteine und Claims über die vorhandenen PetIndex-Remotes und Guards. **PET INDEX** zeigt ausschließlich die aktuelle **PETS**-Sammlung ohne R1–R10- oder History-Tabs.
- `scripts/validate_reference_ui.py` prüft Source und Built-Place und läuft in CI vor und nach dem Rojo-Build. Echte EditableImage-Darstellung, Layouts, Viewport-Kameras und Performance bleiben Studio-/Geräte-QA; Details stehen in [`reference_ui_v1.md`](reference_ui_v1.md).

## Gesamtabdeckung der GDD

| GDD-Bereich | Code-Stand | Noch externe Abnahme/Entscheidung |
| --- | --- | --- |
| 1–4 Vision, Welt, Core Loop | Turret, automatische Zufalls-Eier, 42 Animals, zehn Sockel, Stationen, Reveal, Fusion, Rebirth, Index und Leaderboards | FTUE, Sichtachsen, Kamera, Kollisionen und Balancing in Studio/auf Geräten |
| 5 Automatische Co-op-Runde | Level-basierter Tier-Roll, getrimmter Lobby-Schnitt, Safety-Reroll, Recovery, Lobby-Luck, Damage-Rewards, Disconnect-Sicherung und Reward-Outbox vorhanden | Echte 1/2/4/8-Spieler-Läufe, Disconnect/Rejoin, produktive DataStores und Balance-Playtests |
| 6 Geschütz | Schaden, Feuerrate, ShellBreaker, Weakspots, Team-Mark, Auto-Fire/Mastery, Evolutionen, Server-Raycasts und akzeptierter Schusssound | Aim-Gefühl, Sichtlinien, Projektile, Audio-Mix und Balance auf echter Hardware |
| 7 Ei-Boss | 3–10 Layers, Matroschka-Skalierung mit unverändertem Innen-Ei und außen wachsenden Tiers, HP-Skalierung, Armor Crack, Original-Meshes, Juice, fünf Weakspots mit Zwei-Treffer-Respawn, 3–8 comboabhängige blockierende Armor-Platten, Crit/BLOCKED, Combo-Rotation, manueller Damage-Scope, High-Speed-VFX und ComboHudGui/ComboBar mit RichText, Clip-Timer sowie Ausblenden bei x0/Timeout | Sichtprüfung aller Layers/VFX, Respawns, Okklusion, Treffergefühl, Combo-Feeling, tatsächliche Audio-Wiedergabe und Mix, echte Multiplayer-Resets und FPS/Speicher |
| 8 Team, Rarity, Traits, Fusion | Sechs Rarities, vier Varianten, fünf Traits, Elemente, Trait-Items, Shards, Recycling und Auto-Equip | Live-Economy und vollständige Geräte-/Mehrspieler-Abnahme |
| 9 Monetarisierung | Acht Config-first Offers, Ownership, atomare Receipts und Gameplay-Effekte | **Blocker:** Store-IDs, Preise, Trial-/Refund-Regeln und Store-Tests |
| 10 Architektur | Shared-Logik, Schema-Guards, Session-Lock, Retry, BindToClose, Pooling und Telemetry | Echte DataStore-Fehlerfälle, Replikation, Instance Count und FPS |
| 11 Release | Sprint-Code, statische CI, eigene Store-Artwork-Drafts, Store-Texte und automatisches Release-Gate vorbereitet; Launch ohne Promo-Codes entschieden | **Blocker:** Store-Freigabe/-Upload, externe Nachweise und Produktivfreigabe |
| 3.11 Audio-Raumplanung | Combo-Loop/Power-Down und akzeptierter Turret-Schusssound konfiguriert; Quellen, Caps und Reupload-Risiko dokumentiert; Mix-Vorschlag owner-akzeptiert | **Blocker:** übrige Effekt-Sounds und Rechte, Verdrahtung, Geräte-Abnahme sowie erneute Rechteprüfung des Mixkit-Reuploads vor Release |
| Reference-UI | Exakte Theme-Daten, Glossy-Layer, 76×76-Navigation, viewport-geclampte Fenster, 28 Icons mit Fallbacks, entkoppelte Fokus-Rahmen, Rarity-Karten und Quest-Pushes | EditableImage-/Glyph-, Textmetrik-, Bevel-, Grid-, Viewport-, Rahmenstabilität-, Geräte- und Performance-Abnahme |
| Galerie-Satelliten | Acht Graybox-Inseln mit je einer kollidierenden Brücke; Eier-Sektor 220–320° frei; keine Ownership oder Galerien; Graybox als optionaler Launch-Erkundungsumfang owner-akzeptiert | Studio-Begehung aller Brücken, Kamera, Kollisionen, Mehrspieler und FPS; spätere Spieler-Galerien als separater Post-Launch-Scope |
| Hauptinsel und Stationen | Layout **v7**: rechteckiger Hof mit 8 kleineren Pads/18 Steps/Brunnen, zwei Viererreihen, sechs prozedurale Stationsmodelle und **sieben Wege**; Index/Recycler zur Querstraße gedreht, Fusion/Rebirth zur Mitte ausgerichtet, Leaderboard bei X = 55; eindeutige PrimaryParts, verifizierte CFrame-Rotationen und positive Full-Footprint-Clearance | Optische Vorlagenabnahme, Begehbarkeit, Schilder, Kamera, Kollisionen, Prompts, Mehrspieler, Instance Count und FPS |
| Animal-Animationen | Export ohne Animation-Tracks; prozedurales Idle für den Launch owner-akzeptiert | Visuelle Idle-/Skinning-/VFX-Abnahme und Performance; echte Tracks optional als späterer Scope |
| Asset-Rechte | Herkunft und bisherige Hinweise dokumentiert | **Blocker:** kommerzielle Nutzung/Weitergabe des Animals Pack und abgeleiteter Templates |

## Verifikation und nicht ersetzbare Abnahme

Lokal prüfen:

```bash
luau scripts/standalone-tests.lua
python3 scripts/validate_remote_wiring.py
python3 scripts/validate_combo_rotation.py
python3 scripts/validate_combo_hud.py
python3 scripts/validate_boss_visuals.py
python3 scripts/validate_cannon_audio.py
python3 scripts/validate_english_game_text.py
python3 scripts/validate_reference_ui.py
python3 scripts/validate_inventory_auto_turret.py
python3 scripts/validate_boss_egg_v7.py
python3 scripts/validate_leaderboard_display.py
python3 scripts/validate_animal_scaling.py
python3 assets/blender/create_static_stations.py
python3 assets/blender/create_runtime_platform.py
python3 assets/blender/create_nature_decor.py
python3 scripts/validate_gallery_islands.py
python3 scripts/validate_main_layout.py
rojo build default.project.json -o /tmp/ColossusHatch.rbxlx
python3 scripts/validate_english_game_text.py --place /tmp/ColossusHatch.rbxlx
python3 scripts/validate_reference_ui.py --place /tmp/ColossusHatch.rbxlx
python3 scripts/validate_inventory_auto_turret.py --place /tmp/ColossusHatch.rbxlx
python3 scripts/validate_leaderboard_display.py --place /tmp/ColossusHatch.rbxlx
python3 scripts/validate_boss_egg_v7.py --place /tmp/ColossusHatch.rbxlx
python3 scripts/validate_gdd_completion.py --place /tmp/ColossusHatch.rbxlx
python3 scripts/validate_combo_rotation.py --place /tmp/ColossusHatch.rbxlx
python3 scripts/validate_combo_hud.py --place /tmp/ColossusHatch.rbxlx
python3 scripts/validate_boss_visuals.py --place /tmp/ColossusHatch.rbxlx
python3 scripts/validate_cannon_audio.py --place /tmp/ColossusHatch.rbxlx
python3 scripts/validate_animal_scaling.py --place /tmp/ColossusHatch.rbxlx
python3 scripts/validate_gallery_islands.py --place /tmp/ColossusHatch.rbxlx
python3 scripts/validate_main_layout.py --place /tmp/ColossusHatch.rbxlx
```

Aktuell am Fix-Branch `91aa5bd` gemessen: **380 Standalone-Tests**, **383/383 Studio-Tests**, **154 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **3.060 erlaubten Warnungen** und **0 Parse Errors**, StyLua Exit `0` und Remote-Wiring **40 Registry / 24 incoming / 24 Guards / 16 outgoing / 24 Client**. Der Rojo-Build umfasst **12.141.221 Bytes** mit SHA-256 `beec09a7a6884f3ec0365fd89f3e5ee4d9a01947097c9229509ff2457a1e2833`. Alle **22 Source-Validatoren** und alle **19 place-fähigen Repository-Validatoren** sowie der vollständige GitHub-Actions-Lauf `53148076698` sind grün; `validate_remote_wiring.py` bleibt bewusst ein reiner Source-Validator. `COMBO_HUD_OK hierarchy=ComboHudGui/ComboBar rich_text=true clip_timer=true smooth=true hit_pop=true low_time=true zero_hidden=true api=true ticks=7 sparkles=4 procedural=true built=true`, `COMBO_ROTATION_OK ... manual_only=true pet_lower_third=true audio_ids=approved_non_pse built=true` und `BOSS_VISUALS_OK ... combo_zero_hidden=true ... built=true` bestätigen denselben Place wie die übrigen Reference-UI-, Inventory-/Auto-Turret-, English-, Leaderboard-, Boss-Egg-, GDD-Completion-, Cannon-Audio-, Music-, Weakspot-Presentation-, Armor-Presentation- und Animal-Scaling-Prüfungen. `AUDIO_SETTINGS_OK groups=2 default_volume=1 step=0.05 independent_toggles=true session_local=true sound_service=true workspace=true descendant_sounds=true scrollable_options=true init_order=true built=true` sichert die neuen Audio-Kanäle. `REFERENCE_UI_OK ... content_safe=true external_labels=true static_portrait=true mesh_scale=true face_focus=true built=true` und `INVENTORY_AUTO_TURRET_OK ... mesh_scale=true face_focus=true content_safe=true static_portrait=true templates=goldfish+owl built=true` sichern zusätzlich den content-abhängigen Tab-Highlight, synchronisierte externe Button-Labels, `ZIndex ≥ 4`, FileMesh-Scale/PivotOffset, Gesichtsfokus und die unveränderten Goldfish-/Owl-Skinned-Mesh-Templates mit Bones. `ANIMAL_SCALING_OK ... socket_scale=2.25 tier1=3.6 tier8=6.435 overhang_limit=1.1275 actual_overhang=0.9625 width_limit=6.765 neighbor_min=7.694538 reveal_independent=true` bestätigt die Podestgrenzen. Nicht durch statische Tests ersetzbar sind physische Geräte, die verbleibende Roblox-Studio-Abnahme, echte DataStores/Receipts, echte Gruppen- und Store-Aufrufe, tatsächliche Audio-Wiedergabe und Mix in Studio, die visuelle Reference-UI-/EditableImage- und ComboBar-Abnahme einschließlich RichText, Timer, Ticks, Sparkles, Hit-Pop, Low-Time-Puls und Fade sowie 1/2/4/8-Spieler-Läufe mit Combo-Reset und Disconnect. Offen bleibt insbesondere die sichtbare Abnahme der FileMesh-Skalierung und Gesichtsfokusse ohne einfarbige oder abgeschnittene Ausschnitte, die unabhängigen Musik-/SFX-Regler einschließlich ON/OFF ohne Musik-Neustart, die vergrößerten Podest-Pets mit ihrem zulässigen Überstand sowie externe Tabs/Buttons mit weißer Schrift und synchronisierten Textwechseln. Die ComboBar ist bei **geschlossenem oder seitlich verschobenem Asset Manager** zu prüfen; dieser Dock überdeckte sie zuvor. Die entfernten `Fit*`-Attribute sind nicht mehr verfügbar; statische Prüfungen beweisen die Engine-Darstellung nicht. `GALLERY_ISLANDS_OK islands=8 bridges=8 orbit=270 platform_radius=45 bridge_length=61 egg_gap=100 clear_egg_gap=100.811864 min_island_gap=3.770016 min_boss_clearance=169.466747 built=true` bestätigt zusätzlich die acht Graybox-Satelliten und ihre Brücken im selben Place; ihre echte Begehung bleibt Studio-QA. `MAIN_LAYOUT_OK terrace=266x134 rectangular=true pads=8 pad_diameter=56 rail_posts=43 unique_posts=true steps=18 paths=7 plaza=26 cross=26 stations=6 fusion_inputs=3 market_stands=3 functional_stands=1 index_book=true primary_parts=7 layout_version=7 rotations=verified built=true` bestätigt zusätzlich Terrasse, Stationen und eindeutige PrimaryParts im selben Place; die drei Generatoren sind bei Wiederholung byteidentisch.

# Owner-Bereitstellungs-Checkliste v1

Ziel: Du lieferst nur Dinge, die technisch oder rechtlich von außen kommen müssen. **Code, Layouts, UI, Config-Strukturen, Migrationen, prozedurale Modelle/Animationen aus vorhandenen Assets, Tests, CI, Doku, Testpläne und Textentwürfe übernehme ich.** Ich erfinde keine Roblox-IDs, Lizenzen oder Asset-Rechte.

## Deine To-dos in Prioritätenreihenfolge

### P0 – Blocker für die produktive Fertigstellung

- [x] **1a. Roblox-Group-ID bereitstellen und eintragen.** Die bestätigte Community ist **CrackTheEgg** von **BarschPB** mit `GroupId = 153704805`. Die Gruppenalternative für Sockel 7/8 ist konfiguriert.
- [ ] **1b. Live-Gruppentest durchführen.** Prüfe in Roblox mit einem Gruppenmitglied und einem Nichtmitglied, ob Sockel 7/8 über die Gruppenalternative freigeschaltet beziehungsweise abgelehnt werden. Dieser echte `Player:IsInGroup`-Test ist noch offen und Teil der QA unter Schritt 6.
- [ ] **2. Products und Game Passes im Roblox Creator Dashboard anlegen und die Store-IDs liefern.** Verwende genau diese acht Offer-IDs, damit ich die Zuordnung ohne Umbau eintragen kann:

| Offer-ID | Typ | Wirkung / Preisregel |
| --- | --- | --- |
| `CombatBundle` | Game Pass | +50 % Layer-Break-Coins und +50 % eigener Kanonen-/Pet-Schaden; stapelt nicht mit Einzel-Pässen |
| `CoinBoost` | Game Pass | +50 % Layer-Break-Coins; stapelt nicht mit Combat Bundle |
| `DamageBoost` | Game Pass | +50 % eigener Kanonen-/Pet-Schaden; stapelt nicht mit Combat Bundle |
| `TeamSlotI` | Developer Product | erster noch gesperrter Zusatz-Sockel von 9/10; einmalig, sequenziell |
| `TeamSlotII` | Developer Product | zweiter noch gesperrter Zusatz-Sockel; **muss teurer als TeamSlotI sein** |
| `AutoTurretMastery` | Game Pass | automatischer Schaden und Feuerrate von 80 % auf 100 % |
| `ServerLuckBoost` | Developer Product | pro Kauf +1 Boss-Ei-Luck und +15 Minuten; Lobby-Cap +4 |
| `RarityLuckBoost` | Developer Product | pro Kauf +1 persönliche Rarity-Luck und +15 Minuten; Cap +4 |

  Liefer mir pro Offer die numerische **StoreId**, den tatsächlich im Store eingestellten Preis und deine Trial-/Refund-Regel. Fehlende Preise darfst du mit „noch nicht freigegeben“ kennzeichnen; ich erfinde sie nicht. Alle konfigurierten IDs sind bis dahin **0** und die Shop-Buttons bleiben deaktiviert.
- [ ] **3. Weitere freigegebene Audio-Dateien oder Roblox-Audio-Asset-IDs bereitstellen.** **Combo-Rotation-Loop und Combo-Power-Down sind bereits ausgewählt, mit Quellen dokumentiert und als `141268701` beziehungsweise `162611968` eingetragen.** Der Loop startet ab 2,0× Spin, sein `PlaybackSpeed` folgt dem Spin bis 3,5 und Power-Down ertönt beim Verlust der letzten Lobby-Combo; Credits stehen in `THIRD_PARTY_NOTICES.md`. **Auch der Turret-Schusssound `134876319507428` ist mit Lautstärke 0,30, Reichweite 150 Studs und höchstens acht wiederverwendeten Instanzen eingetragen.** Das ausdrücklich akzeptierte Mixkit-Reupload-Risiko ist dort und in `cannon_audio_v1.md` dokumentiert. Offen bleiben **Schalen-Aufprall, Kristall-Ping, Weakspot-Chime und Hatch-Fanfare** einschließlich Nutzungsrecht. Du musst keinen Mix entwerfen: Mein Implementierungsvorschlag ist **Impact 0,35 Lautstärke/maximal 6 gleichzeitige Sounds, Kristall 0,45/maximal 4, Weakspot 0,55/maximal 4, Hatch 0,70/maximal 1, Combo-Loop 0,18, Power-Down 0,25, Turret-Shot 0,30/maximal 8**. Antworte mit „Mix-Vorschlag akzeptieren“ oder mit deinen Abweichungswerten; Verdrahtung, Caps und Tests übernehme ich.
- [ ] **4. Asset-Rechte schriftlich bestätigen.** Das betrifft insbesondere kommerzielle Nutzung und Weitergabe des Animals Pack und abgeleiteter Templates sowie die übrigen verwendeten Packs. Lade die Lizenz oder eine ausdrückliche Rechtebestätigung hoch. Vorhandene Pack-Herkunft ist dokumentiert; eine fehlende Weitergaberegel darf ich nicht annehmen.

### P1 – Abnahme und Veröffentlichung

- [ ] **5. Die vorbereitete QA unten in Roblox Studio und auf echten Geräten ausführen.** Du musst keinen Testplan erstellen. Melde nur Schritt, Soll-/Ist-Ergebnis, Gerät, Place-Version und relevante Output-Fehler; Fehleranalyse und Fixes übernehme ich.
- [ ] **6. Store-Präsenz hochladen und freigeben.** Icon, Thumbnails und die endgültige Veröffentlichung liegen in deinem Roblox-Account. Den folgenden Text habe ich bereits vorbereitet; Icon-/Thumbnail-Entwürfe und kurze Promo-Texte erstelle ich ebenfalls, du lädst nur die freigegebenen Ergebnisse hoch:

> **COLOSSUS HATCH – Eier knacken. Pets sammeln. Im Team stark werden.**
>
> Zerbrich automatisch gespawnte Mehrschicht-Eier allein oder mit bis zu acht Spielern, sammle 42 Animals und entwickle sie über Base, Gold, Diamond und Rainbow weiter. Nutze Traits, Rarity-Shards, Kanonen-Upgrades, Quests, Pet-Index und Rebirths, um deine Formation zu verbessern.
>
> Der konkrete Store-Umfang wird erst nach abgeschlossener Store- und Geräte-QA veröffentlicht.

- [ ] **7. Promo-/Live-Ops-Umfang entscheiden.** Mein Vorschlag für den Launch ist `HATCH100` für einmalig 100 Coins pro Spieler und `TEAM250` für einmalig 250 allgemeine Shards pro Spieler. Bei Zustimmung implementiere ich serverseitige Einlösung, Schema, Contracts, Missbrauchsschutz und Tests. Du kannst auch „ohne Promo-Codes starten“ wählen.
- [ ] **8. Erst nach grüner CI und abgeschlossener QA selbst mergen und veröffentlichen.** Den finalen Rojo-Build und die Freigabecheckliste liefere ich dir. Den Merge nach `main` und die produktive Veröffentlichung führe ich nicht stillschweigend aus.

## Vorbereitete QA für dich

Build vorher neu erzeugen:

```bash
rojo build default.project.json -o ColossusHatch.rbxlx
```

1. **Hauptinsel und Stationen:** Prüfe den rechteckigen erhöhten Hof mit **266 × 134 Studs**, Zentrum **Z = −49** und Oberkante **Y = 6**, die acht kleineren Pads mit **56 Studs Durchmesser** in zwei Viererreihen bei **Z = −87/−12**, 50 Fliesen, alle drei Treppen mit insgesamt **18 Steps**, sieben Rail-Segmente mit 43 eindeutigen Pfosten ohne flackernde Doppelpfosten, neun Wegesegmente als lückenlosen Steinplatz mit zwei Querachsen und sichtbarem Brunnenplatz, den Brunnen bei **Z = 110** und den Spawn bei **Y = 6,5 / Z = 10**. Der Hof darf die Main-Insel nicht mehr dominieren; der vordere Bereich muss offen bleiben. Begehe Marketplace **−65/65**, Fusion **−140/50**, Recycle **50/136**, Rebirth **140/50**, Pet Index **−50/136** und Leaderboard **65/65**. Der Marketplace muss drei Stände mit nur einem funktionalen mittleren Stand zeigen, Fusion genau drei Input-Pylone plus Kessel, der Recycler Hopper/Förderband/Zahnräder, Rebirth ein Portal und der Index ein aufgeschlagenes Buch ohne physische Pet-Sockel oder Weltfortschritt. Prüfe Schilder, Prompt-Reichweiten, Kollisionen, Kamera und Sichtachsen auf Desktop, Mobile und Gamepad. Der Eier-Sektor und die acht äußeren Galerie-Brücken dürfen nicht blockiert werden.
2. **Getrennte UI:** Der Marktplatz zeigt ausschließlich **TURRET** und **PET-SOCKEL**. Am Recycler öffnet E/Gamepad X das Panel **RECYCLING STATION**. BAG zeigt nur **PETS / ITEMS**, keinen Eggs-Tab. Der SHOP listet genau die acht neuen Offers. **QUESTS** zeigt **DAILY / WEEKLY / NORMAL / REBIRTH**; der vierte Tab enthält die aktuellen Meilensteine und Claims. **PET INDEX** zeigt **PETS / R1–R10** ohne aktuellen Rebirth-Tab. Prüfe in allen Menüarten aktive, inaktive, gesperrte und Claim-Buttons auf lesbaren Kontrast, vollständige Pet-Karten mit Tier/Name/Stats sowie nicht abgeschnittene Fenster und Footer auf Desktop, Mobile und Gamepad. Kontrolliere ausdrücklich, dass kein grauer `ReferenceTopHighlight`-Schleier Titel, Status oder Tabs überdeckt und dass Tabs durchgehend weiß lesbar bleiben. In **PET BAG** müssen die realen Hamster- und Goldfish-Karten mit Variante Base echte Tier-Portraits statt eines großen `?` zeigen; derselbe statische `Part + SpecialMesh`-Pfad gilt für alle übrigen Pet-Karten. Welt-Pets und ihre Skinned Meshes/Bones dürfen dabei nicht verändert aussehen.
3. **Recycling:** Ein nicht ausgerüstetes Pet wird nach Bestätigung zerstört und zahlt 10/20/40/80/160/320 Shards seiner eigenen Rarity. Ausgerüstete Pets werden abgelehnt; Pet-Index und UID anderer Pets bleiben unverändert. Nach Rejoin stimmen Bestand und Shards.
4. **DataStore v6 → v7:** Sichere zuerst eine Testkopie. Alte `eggs`, `submittedEggId`, `autoRefill` und Felder entfernter Products müssen gelöscht werden; Pets, Slots, Währungen, Quests, Index/Historie, Trait-Items, Rarity-Shards, Receipts und Pending-Rewards bleiben erhalten. Prüfe Offline-Pending-Rewards genau einmal, Daily-/Weekly-Resets, lebenslange Zähler und R1–R10 nach Rebirth/Rejoin. Alte Index-Runden vor v6 dürfen ausdrücklich „nicht aufgezeichnet“ bleiben; bereits abgelohte Index-Meilensteine werden nicht nachträglich vergütet.
5. **Automatische Boss-Eier:** Jede Runde spawnt ohne Submit genau ein gemeinsames Ei. Prüfe die Basisverteilung und mit aktiven Server-Luck-Stacks die nächsten Spawns, Cap +4 sowie dass Änderungen während eines laufenden Bosses erst danach wirken. Kontrolliere Reward-Tiers an den Grenzen 10/5/1/0 % Schadensanteil, 0-Schaden ohne Reward und Minimum Tier 1.
6. **Mehrspieler:** Wiederhole Hatch, Layer-Break, Recycling, Fusion und Rebirth mit 1/2/4/8 Spielern. Prüfe Lobby-Luck-Summe, getrennte persönliche Rarity-Luck-Stacks, Disconnect/Rejoin, doppelte Klicks, Reward-Duplikate, Prompt-Nähe, FPS, Speicher und Instance Count.
7. **Gruppe und Store nach ID-Bereitstellung:** Teste Gruppenmitglied/Nichtmitglied, jeden Product-/Pass-Typ, Ownership-Refresh, genau eine Receipt-Verarbeitung, Cooldowns, Trial-/Refund-Fälle und Rejoin. Prüfe Bundle-/Einzelpass-Nichtstacking, sequenzielle TeamSlots trotz bereits freier Rebirth-Sockel, AutoTurretMastery 100/100 % sowie beide Luck-Produkte getrennt. Ein geöffneter Kaufdialog allein gilt nicht als Kauf; TeamSlotII muss teurer als TeamSlotI sein.
8. **Geräte und Audio:** Prüfe Desktop, Mobile und Gamepad inklusive Maus/Kamera, Touch, Fokus und schmalen Viewports. Kontrolliere den Mix der konfigurierten Combo-Sounds und des Turret-Schusssounds: nur akzeptierte manuelle/automatische Schüsse, schneller Auto-Retrigger, 150-Studs-Reichweite, höchstens acht Instanzen und Clipping. Prüfe nach Bereitstellung der übrigen Sounds deren Caps.
9. **Leaderboard:** Prüfe die Station bei **65/65** mit **54 × 1 × 26 Studs** Basis, **54 × 38** Full-Footprint, Treppen, Geländer, Sign, Crown, Podest und ihren **15 × 16 Studs** Panels mit leeren Listen, einem sowie acht Einträgen und langen DisplayNames. Jeder Eintrag muss vollständig in **einer Zeile** stehen, ohne automatischen Umbruch oder Abschneiden; Tafeln, Podest, Sockel, Natur und Sichtachsen dürfen sich nicht überdecken.
10. **DPS-Cap und Turret:** Prüfe mit niedriger, mittlerer und hoher DPS, dass kein Ei über Tier 1 hinaus die Grenze `Lobby-DPS × 60 s` an skalierten HP überschreitet; Tier 1 darf als Minimum auch über diesem Budget liegen und bleibt immer möglich. Teste 1/2/4/8 Spieler mit unterschiedlichen Pets, Equip- und Pass-Änderungen vor sowie während einer Runde. Die grüne `/sec`-Anzeige unter GEMS muss deinen eigenen Serverwert zeigen. Kontrolliere außerdem das doppelte Schusstempo bei halbem Schaden und die unveränderte nominale DPS auf mehreren Upgrade-Leveln.
11. **Combo-Rotation und Boss-Ziele:** Triff manuell alle fünf sichtbaren Weakspots und prüfe den Layer-skalierten Radius, +8 % Spin beziehungsweise +12,5 % Damage pro Stufe bis maximal 3,5×, weiches Beschleunigen/Abbremsen und den Reset nach 3 Sekunden. Triff denselben Weakspot zweimal: Er muss global für 0,65 Sekunden verschwinden und danach an einer freien anderen Ei-Position mit Zähler 0 wieder erscheinen; Layer- und Ei-Wechsel setzen alle Zähler zurück. Normale manuelle Schüsse dürfen den persönlichen Damage-Bonus erhalten; Auto- und Pet-Schüsse dürfen weder Combo aufbauen noch diesen Bonus erhalten. Prüfe die Armor-Staffel bei Lobby-Combo 0/1/4/5 mit jeweils 3/4/7/8 sichtbaren und treffbaren Platten; höhere Combos bleiben bei 8, inaktive Platten dürfen nicht treffen. Prüfe zusätzlich, dass jede Armor-Platte wie ein Weakspot flach auf der realen Ei-Schale aufliegt und keine Kante als Flosse absteht; kontrolliere Gold-Weiß-Glow, 1,45× GUI-Präsentation, Pop/Puls, weißen Hit-Flash und Okklusion auf der Rückseite. Size und Spielregeln bleiben unverändert, während Placement-CFrame und Server-Trefferbox gemeinsam dem Raycast folgen. Prüfe in Studio außerdem die Attribute `ArmorSurfaceSource`, `ArmorSurfaceValid`, `ArmorSurfacePosition` und `ArmorSurfaceNormal`: erfolgreiche Platten melden `Raycast`, fehlgeschlagene oder kap-excluded Platten bleiben mit `RaycastFailed` unsichtbar und nicht treffbar. Aktive Armor verursacht 0 Schaden, **BLOCKED** und persönlichen Combo-Reset, während Pet-Schüsse unverändert bleiben. Prüfe goldene CRIT-Popups, die höchste aktive Lobby-Combo mit zwei Spielern, Disconnect und Layer-Wechsel. Goldene Speed-Ringe erscheinen strikt über 1,2×; der separate Audio-Loop startet ab 2,0×. Prüfe Pet-Treffer im unteren Ei-Drittel sowie die **`ComboHudGui`/`ComboBar`**: RichText und Timer müssen auf Desktop, Mobile und Gamepad einzeilig lesbar bleiben; sieben Ticks, vier Sparkles, goldener Doppelrahmen, Hit-Pop bei jedem Combo-Anstieg und der Low-Time-Puls unter 25 % müssen sichtbar sein. Die Leiste darf erst bei **Combo > 0 und Restzeit > 0** erscheinen und muss bei **Combo x0 oder Timer 0** sanft ausblenden; Menü-Interface-Protection darf sie nicht überschreiben. Die Leiste verwendet wieder `AnchorPoint = (0.5, 1)` und `Position = (0.5, 0, 1, -28)`; ihre Unterkante liegt damit 28 Pixel über der Unterkante des ScreenGui. **Schließe vor dem Test den Studio Asset Manager oder verschiebe ihn nach rechts**: Er überdeckte die Leiste nachweislich, nach dem Schließen war sie vollständig sichtbar. First Person war nicht die Ursache. Die späteren Absolute-Fit-Formeln und `Fit*`-Attribute existieren nicht mehr. Falls weiterhin nur eine Kante sichtbar ist, melde Screenshot, Gerät, Viewport-Größe und den Zustand des Asset Managers. Prüfe während einer vollständigen Rotation die Verteilung, Okklusion durch die Ei-Rückseite, Welds/Mitrotation, das Pitch-Verhalten bis 3,5 und den Power-Down beim Combo-Abbruch.

12. **Galerie-Satelliten und Brücken:** Begehe alle acht unverändert übernommenen Inseln `GalleryIsland_01` bis `GalleryIsland_08` über ihre Brücken in beide Richtungen. Prüfe insbesondere die beiden vorderen Inseln bei 80°/100°, die seitlichen Brücken und die ei zugewandten Inseln bei 210°/330°. Es darf keine Lücke oder unsichtbare Kante beim Plattformwechsel geben. Der Sektor **220–320° Richtung Ei** muss frei bleiben; Ei und Boss-Plattform dürfen nicht berührt oder verdeckt werden. Prüfe die Übergänge zusätzlich gegen die neue Terrasse, die sechs Stationen und Nature; die statisch gemessene minimale Brücken-Clearance beträgt **2,311011 Studs** zu Nature und **14,456369 Studs** zwischen Terrasse und GalleryBridge_08. Galerien, Besitzzuordnung und Pet-Showcases sind in diesem Stand noch nicht vorhanden und nicht zu testen.

13. **Options, Podest-Pets und Pet-Porträts:** Öffne **OPTIONS** auf Desktop, Mobile und Gamepad. **Music Volume** und **Sound Effects Volume** müssen getrennt per Slider, Prozentanzeige, −/+ in 5-%-Schritten und ON/OFF bedienbar sein; Standard ist jeweils 100 %/ON und gilt nur für die aktuelle Session. Bei Music OFF darf die Sequenz nicht neu starten, beim erneuten ON muss sie an der weitergelaufenen Position hörbar werden. Combo- und Turret-Schusssound müssen zum SFX-Kanal gehören, einschließlich des Sounds am Muzzle in `Workspace`. Auf kleinen Viewports müssen alle Optionen über den scrollbaren Inhaltsbereich erreichbar bleiben. Prüfe anschließend Owl und weitere Tiere aller vier Varianten in Bag, Fusion, Recycler und Index: Das komplette Tier soll zentriert und ohne abgeschnittenen Ausschnitt sichtbar sein; `PortraitBounds`, `PortraitDistance`, `PortraitAspectRatio` und `PortraitMargin` helfen bei einer Fehlermeldung. Die Podest-Pets sind jetzt um weitere 5 % vergrößert (`0,51975`); sie dürfen weder Ring noch Nachbarpodest überragen, ihre Unterkante bleibt bei 1,65 Studs und die Hatch-Reveal-Größe darf sich nicht verändern.

## Was du nicht vorbereiten musst

- [x] Luau-/Server-/Client-Code, Remote-Schemas, Server-Guards und DataStore-Migrationen.
- [x] Stationspositionen, Footprint-Prüfungen, Marktplatz-Tabs und Recycler-Panel.
- [x] Vorhandene Modell-/Textur-/VFX-Integration sowie technisch mögliche prozedurale Ergänzungen und Idle-Bewegung.
- [x] Unit-Tests, statische Validatoren, CI, Rojo-Build, Diff- und Secret-Scans.
- [x] GDD-/Contract-Dokumentation, QA-Plan, Audio-Mix-Vorschlag, Promo-Vorschlag und Store-Textentwurf.
- [x] Fehleranalyse und anschließend erforderliche Code-, Test- und Doku-Fixes.

## Antwortformat für den nächsten Implementierungsschritt

Du kannst die Punkte einfach so zurückschicken:

```text
GroupId: 153704805 (eingetragen; Live-Gruppentest noch offen)
StoreIds: CombatBundle=..., CoinBoost=..., DamageBoost=..., TeamSlotI=..., TeamSlotII=..., AutoTurretMastery=..., ServerLuckBoost=..., RarityLuckBoost=...
Store-Preise/Trial/Refund: ... (TeamSlotII > TeamSlotI)
Audio: Dateien oder Asset-IDs ...; Mix-Vorschlag akzeptieren/abweichend ...
Asset-Rechte: Lizenz/Bestätigung ...
Promo: Vorschlag akzeptieren / ohne Promo-Codes
QA: Schritt, Erwartung, Ist-Zustand, Gerät, Place-Version, Output
```

Sobald ein Punkt vorliegt, setze ich den dazugehörigen Code-, Config-, Test- und Dokumentationsteil selbst um.

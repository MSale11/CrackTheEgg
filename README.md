# COLOSSUS HATCH

Server-autoritärer Roblox-Vertical-Slice in Luau auf Basis des Master-GDD v1.0. Der Slice umfasst den 0-Pet-Start, eine fadenkreuzgesteuerte Kanone, acht echte Ei-Meshes von Commun bis Galaxie, 42 Tierarten in größenbasierten Lootpols, Solo-Hatch, Pet-Inventar und Equip/Unequip, automatische Pet-Projektile, die Fusion-Station mit Normal/Shiny/Void, fünf serverseitig vergebene Traits, das owner-freigegebene Rebirth-System mit permanenten Boni, den Pet-Index mit wiederholbaren Beispiel-Meilensteinen, die Damage- und Hatch-Leaderboards, native Layer-Break-/Hatch-Effekte mit dynamischer Schichtbeleuchtung, gepoolte Projektile, Impact-Sparks und Damage-Zahlen, lokale Funnel-Telemetry, Caliber-basierte Geschütz-Evolutionen, additiven Join-Intro-Kameraschwenk, Cross-Platform-UI/UX mit Touch-Assist, D-pad-Schnellzugriffen und Gamepad-Fokus, Co-op-Pool-Mathematik, eine migrierte DataStore-Basis v2 und die Config-first-Monetarisierung aus Sprint 7. Die Präsentation nutzt eine separate Bossbühne, einen 20× skalierten Boss und 5,5× größere Pet-Slots mit automatischen Tooltips.

## Start mit Roblox Studio

Voraussetzungen: ein aktuelles Roblox Studio mit `AssetService:CreateMeshPartAsync`/`CreateSurfaceAppearanceAsync` und [Rojo](https://rojo.space/) 7.

```bash
rojo serve
```

In Studio das Rojo-Plugin öffnen und mit dem laufenden Server verbinden. Alternativ eine Platzhalter-Place-Datei erzeugen:

```bash
rojo build -o build/ColossusHatch.rbxlx
```

Danach die **neu erzeugte** `build/ColossusHatch.rbxlx` in Studio öffnen und mit **F5** starten. Die runde `StarterPlatform` mit 360 Studs Durchmesser, `PlatformTop` und neutralem `StarterSpawn` sowie die separate `BossPlatform` mit 180 Studs Durchmesser bei Z = −330 liegen statisch unter `Workspace/ColossusHatch-World` und sind bereits **vor dem Start** im Explorer sichtbar. Die Hauptoberfläche liegt bei Y = 0; der Spawn bei Y = 0,5. Der Boss erscheint beim Zyklusstart auf der eigenen Bühne und verwendet den zwanzigfachen bisherigen Layer-Maßstab bei einer Ei-Mitte auf Y = 99,5. Nach jeder Änderung am Projekt zuerst neu bauen und die neue Place-Datei öffnen; eine ältere Place-Datei enthält die Korrektur nicht. Die übrigen nativen Modelle werden beim Start erzeugt; für Eier und Animals müssen die referenzierten Roblox-Mesh-/Textur-Assets verfügbar sein, ein manueller FBX-Import ist nicht erforderlich.

## Blender-Starterpack und native Integration

Unter [`assets/generated/`](assets/generated/README.md) liegen die originalen P0-Quellen mit **14 Low-Poly-Assets**. Kanone und Stationen verwenden ihre nativen Roblox-Part-Umsetzungen aus `src/server/AssetFactory.lua`; Eier und Animals verwenden jetzt die Mesh-/Textur-IDs aus [`assets/studio-import/`](assets/studio-import/). Ein manueller FBX-Import oder `InsertService` ist nicht erforderlich. Die FBX-/Blend-Dateien und RBXM-Exporte bleiben Quellen und werden nicht vollständig in die Laufzeitwelt geladen.

## Acht Egg-Tiers und Animal-Lootpols

Die Owner-freigegebene Reihenfolge lautet jetzt **Commun (1), Rare (2), Glace (3), Epique (4), Lave (5), Legendaire (6), Mythique (7) und Galaxie (8)**. Jedes Ei verwendet das echte Mesh und die Textur aus `assets/studio-import/EGG.rbxm` und besitzt eigene HP-, Layer-, Coin-/Shard-Werte und einen Tier-Lootpool. Das HUD zeigt den aktiven Exportnamen an.

Die internen Save-IDs bleiben stabil: Die alten IDs `CommonEgg`, `RareEgg`, `EpicEgg`, `LegendaryEgg` und `MythicEgg` werden weiterhin verlustfrei migriert; `BasicEgg` ist technischer Starter und Free-Fallback für **Commun**. Details und die vollständige Wertetabelle stehen in [`docs/egg_tiers_v1.md`](docs/egg_tiers_v1.md).

Das Animals Pack ist ebenfalls aus dem Studio-Export integriert: **42 Tierarten** sind anhand ihres Bounding-Volumes auf acht disjunkte Lootpols verteilt (fünf Arten pro Tier 1–7, sieben in Tier 8). Rare/Epic verwenden bevorzugt Gold, Legendary Diamond, Mythic/Godly Rainbow und Common Base. Pro sichtbarem Tier wird über die offiziellen AssetService-APIs nur ein gecachtes MeshPart mit SurfaceAppearance erzeugt, nicht das vollständige Rig. Die elf bisherigen Pup-Pets bleiben als Legacy-Bestand für alte Inventare erhalten und sind aus allen Egg-Lootpols entfernt. Die vollständige Tabelle steht in [`docs/animal_catalog_v1.md`](docs/animal_catalog_v1.md).

## Steuerung und Inventar

- **Turret setzen/absteigen**: **E** am `TurretSeat` setzt dich auf den Turret; im Sitz schaltet die Kamera auf **First-Person** (`LockFirstPerson`), richtet sich zunächst auf das Ei aus und zeigt das Fadenkreuz. **E** steigt über denselben serverseitig geprüften Remote wieder ab; der Debug-Button bleibt als Alternative erhalten. Der E-Absteig ist entprellt und der Sitz-Prompt wird während der Belegung deaktiviert, damit keine doppelten Toggle-Aufrufe entstehen.
- **Kamera und Maus**: Vor jedem Aufsetzen speichert der Client `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` und `MouseIconEnabled`. Sitzend werden First-Person, `LockCenter`, ein ausgeblendeter Mauszeiger und das Fadenkreuz verwendet. Beim Absteigen werden `SeatWeld`, `SeatPart` und `Occupant` geprüft; erst danach werden Position, Physik und WASD-Steuerung wieder freigegeben und **exakt der gespeicherte Kamera-/Maus-Zustand vor dem Sitzen** wiederhergestellt. Property-Listener verwenden denselben Snapshot, damit Roblox ihn nicht anschließend überschreibt; eine spätere Rechtsklick-Kamera mit `LockCurrentPosition` bleibt möglich.
- **Marktplatz**: Zum beschilderten Upgrade-Stand bei **Z = 70** gehen und **E** oder **2** drücken. Das Menü ist in **TURRET**, **PET-SOCKEL** und **ROBUX & PASSES** geteilt. Der Turret-Tab zeigt für **Kaliber**, **Feuerrate**, **Schalenbrecher** und **Auto-Turret** aktuelles Level, Maximallevel, Kosten und aktuellen/nächsten Wirkungswert. Beim Kaliber kommen die aktuelle Evolutionsstufe, ihre Glow-Farbe und beim Stufenwechsel die nächste Optik mit Freischalt-Level hinzu. Die Kauf-Buttons verwenden den serverseitig geprüften `UpgradeCannon`-Remote; nach jedem Kauf wird die Übersicht aktualisiert. Der Offers-Tab zeigt den Server-Katalog und Status-Refresh. Alle Store-IDs sind aktuell **0**: Buttons bleiben mit **ID FEHLT / NotConfigured** deaktiviert. Ein geöffneter Roblox-Dialog ist keine Kaufbestätigung; der Client sendet nur `offerId`, während der Server Distanz, Kontext, Store-ID, Ownership und Receipts prüft. Beim Öffnen übernimmt `MenuInputClient` Kamera und Maus, pausiert die Turret-Korrektur und schaltet auf **Classic/Custom + Default-Maus** mit frei beweglichem Cursor. **E**, **Esc**, Gamepad **B** oder **X** schließen das Menü; dabei wird der vorherige Kamera-/Maus-Zustand wiederhergestellt.
- **Fusionslab**: Zum beschilderten Stand bei **X = 145 / Z = 40** gehen und **E**, **3**, **Gamepad X** oder den Touch-Prompt verwenden. Links liegt das Inventar, rechts die Fusionsvorschau mit drei Ablageplätzen. **Ziehe** genau drei nicht ausgerüstete Pets mit gleicher Pet-ID, Variante und gleichem Trait (auch „kein Trait“ zählt als gemeinsamer Wert) in die Vorschau oder **klicke** sie beziehungsweise wähle sie am Gamepad aus. Die Vorschau zeigt nächste Variante, Multiplikator, höchstes Tier, höchste Seltenheit und Trait; der Server prüft Nähe, Besitz, Ausrüstung und Trait-Kompatibilität endgültig. Rezept: `3× Normal → Shiny` oder `3× Shiny → Void`, kostenlos, `Void` als Endstufe. Das Ergebnis erbt den gemeinsamen Trait, erhält eine neue serverseitige UID und bleibt zunächst im Inventar. **E**, **X**, **Esc** oder Gamepad **B** schließen das Fenster und stellen den vorherigen Kamera-/Maus-Zustand wieder her.
- **Rebirth-Station**: Zum beschilderten Stand bei **X = −145 / Z = 40** gehen und **E**, **4**, **Gamepad X** oder den Touch-Prompt verwenden. Das Fenster zeigt lebenslange Hatches, Coin-Kosten, aktuelle/nächste Boni sowie alle Reset- und Behalten-Werte. Der erste Klick bereitet den Reset vor, erst der zweite führt ihn serverseitig aus. Voraussetzung sind `10 × (rebirths + 1)` lebenslange Hatches und `500 × (rebirths + 1)` Coins, maximal zehn Rebirths. Die Aktion ist nur zwischen Ei-Zyklen und ohne offene Belohnungen; die Celebration nach der Reward-Verteilung bildet das Fenster vor dem automatischen nächsten Zyklus. **E**, **Esc**, Gamepad **B** oder **X** schließen das Menü über denselben modalen Input-Manager. Details stehen in [`docs/rebirth_v1.md`](docs/rebirth_v1.md).
- **Pet-Index / IndexWall**: Zur Wand bei **Z = 145** gehen und **E**, **5**, **Gamepad X** oder den Touch-Prompt verwenden. Erfasst wird jede Pet-Art erst beim berechtigten Boss-Ei-Hatch; Equip und Fusion zählen nicht. Duplikate bleiben für Fusionen im Inventar und erhöhen nur den Hatch-Zähler der Art. Das Fenster zeigt „???“ für unentdeckte Pets, die persistente Gesamtsammlung und den separaten Rebirth-Fortschritt. Bei **1 / 3 / 5 / 8 / 42** verschiedenen aktiven Animals pro Rebirth können die Beispiel-Belohnungen aus [`docs/pet_index_v1.md`](docs/pet_index_v1.md) abgeholt werden. Die persistente Sammlung umfasst 42 Animals und elf Legacy-Pets (53 Einträge) und bleibt bei Rebirth erhalten; nur der aktive Animal-Fortschritt und die Claims starten neu. **E**, **Esc**, Gamepad **B** oder **X** schließen das Fenster über den modalen Input-Manager.
- **Pet-Sockel**: Der Tab **PET-SOCKEL** zeigt alle Sockel 2–10 mit Coins, Freischaltstatus und der tatsächlich implementierten Bedingung. **Sockel 2 = 250 Coins**, **Sockel 3 = 750 Coins**, **Sockel 4–6 = 10/35/75 lebenslange Hatches oder Rebirth 1**, **Sockel 7/8 = Rebirth 2**, **Sockel 9/10 = Rebirth 4/6**. Für den Gratisweg darf nur der nächste Sockel freigeschaltet werden; Buttons und Status zeigen **FREISCHALTEN**, **ZU TEUER**, **GESPERRT**, **FORTSCHRITT** oder **AKTIV**. Ein verifizierter TeamSlots-Pass stellt zusätzlich 9/10 über `availableSlots` bereit, ohne `unlockedSlots` zu verändern; dadurch sind auch nicht zusammenhängende Verfügbarkeiten wie 1/9/10 möglich. Der `UnlockSlot`-Remote prüft Reihenfolge, Coins, Fortschritt und Pass-Status serverseitig und aktualisiert Inventar, 3D-Sockel und HUD.
- **Auto-Turret**: Die Testfreischaltung kostet **0 Coins** und ist einmalig. Danach feuert der eigene Turret serverseitig auf die aktive Ei-Schicht, **sobald niemand auf ihm sitzt**. Während der Sitzbelegung pausiert die Automatik vollständig; nach dem Absteigen setzt sie mit **80 % Grundschaden und 80 % Feuerrate** (1,25× Cooldown) sowie ohne Weakspot-Bonus wieder ein. Manuelle Schüsse im Sitz bleiben mit vollen Stats, eigenem Cooldown und Weakspot-Treffern unverändert, ohne gleichzeitige Automatikschüsse.
- **Feuern**: Das Ei mit der Bildmitte treffen und **linke Maustaste** drücken oder halten. Alternativen sind **R2** am Gamepad, **F** auf der Tastatur und der mobile **FEUER**-Button. Auf Touch-Geräten unterstützt ein bildschirmzentrierter Assist mit Radius **35 % der kleineren Viewport-Dimension** beim Treffer des replizierten Weakspots; außerhalb gelten Raycast und Layer-Projektion wie bisher. Der Server prüft jeden Treffer weiterhin gegen aktive Schicht, Ellipsoid, Distanz, Sichtlinie und Weakspot-Abstand. Ablehnungen wie „Ei nicht getroffen“, „außer Reichweite“ oder „Sichtlinie blockiert“ erscheinen unter dem Fadenkreuz.
- **Inventar**: **1**, **I**, **Y** am Gamepad, den Button **Inventar** in der unteren Aktionsleiste oder **E** an einem eigenen Pet-Sockel öffnen das Menü. Ein am Sockel gewählter Slot wird beim **Ausrüsten** direkt übergeben; ohne Sockelauswahl wählt der Server den ersten freien freigeschalteten Slot. **Ablegen** entfernt das Pet nur vom Podest. **E**, **Esc**, Gamepad **B** oder **X** schließen das Inventar und geben Maus/Kamera wieder frei. Der Button unter der Liste schaltet den nächsten Slot nach Coins, Hatch-Meilenstein oder Rebirth-Anforderung frei.
- **Auto-Equip-Best**: Der Button **AUTO-EQUIP BEST** sortiert eigene, gültige und eindeutige Pets nach `DPS × Element-Multiplikator der aktiven Ei-Schicht`. Tier, Rarity, Variante und Overclock fließen in die DPS ein; temporäre Armor-/Weakspot-Buffs sind für alle Pets gleich und verändern die Rangfolge nicht. Der Server belegt nur Einträge aus `availableSlots` (normal ab Slot 1, mit TeamSlots-Pass zusätzlich 9/10), bei Gleichstand entscheidet die UID. Formation, 3D-Pets, Inventar und Persistenz werden über `AutoEquipBest` und `InventoryChanged` aktualisiert; der Client liefert keine Stats oder Ziel-Elemente.
- **Pet-/Slot-Tooltip**: Einen eigenen Slot oder ein Pet in der Bildmitte ansehen. Bis 120 Studs Entfernung erscheinen Slotnummer, Status und die tatsächlich implementierte Freischaltbedingung. Leere freigeschaltete Slots verweisen auf das Inventar; besetzte Slots zeigen zusätzlich Name, Seltenheit, Tier, Variante, Element, tatsächlichen DPS sowie bei vorhandenem Trait dessen Namen und Wirkung. Fremde leere Slots sowie verdeckte Slots und Pets zeigen keinen Tooltip.

- **Cross-Platform UI/UX**: Die Slice-Hotkeys sind **1 Inventar, 2 Marktplatz, 3 Fusion, 4 Rebirth und 5 Pet-Index**; Stationsmenüs öffnen nur in ihrer bisherigen Nähe. Außerhalb geöffneter Menüs und außerhalb des Turret-Sitzes gilt am Gamepad **D-pad Up = Marktplatz, Right = Fusion, Down = Pet-Index, Left = Rebirth**, ebenfalls nur in Stationsreichweite. Inventar bleibt auf **1/I/Y**, **B** schließt Menüs und die bisherige `GuiService`-Navigation bleibt unverändert. **Kompaktes HUD** blendet die untere Aktionsleiste aus, der kleine **MENÜ**-Button holt sie zurück. `MenuInputClient` markiert den gewählten Gamepad-Button mit einem Cyan-Rahmen und stellt beim Wechsel oder Schließen den ursprünglichen `UIStroke` wieder her. Details stehen in [`docs/cross_platform_v1.md`](docs/cross_platform_v1.md).

**Modale Eingaben:** `MenuInputClient` verwaltet Inventar, Marktplatz, Fusionslab, Rebirth, Pet-Index und Einstellungen gemeinsam. Nur ein Menü besitzt jeweils die Eingabe; ein Wechsel schließt das vorherige Menü. Die eigene Layer `ColossusHatchModalInput` (**DisplayOrder 35**) blockiert Klick-Eingaben unter den Menüs. Property-Listener korrigieren während der Menüöffnung sofort externe Änderungen an `MouseBehavior`, `MouseIconEnabled`, `CameraMode` und `CameraType`, ohne eine Every-Frame-Schleife zu verwenden. Beim Schließen werden die Listener getrennt und der gespeicherte Snapshot wiederhergestellt. `ContextActionService` konsumiert zusätzlich **E/Esc/B**, und der Turret-Client pausiert Sitzkamera, Fadenkreuz, Feuern und Absteigen. Öffnen, Schließen und korrigierte Input-Werte erscheinen als `[ColossusHatch] Menu ...` beziehungsweise `[ColossusHatch] Modal input corrected ...` im Output.

Die acht Stationen stehen in einem 2×4-Raster. Die zehn Slots pro Station sind 5,5× skaliert und liegen jetzt in **einer zentrierten Reihe nebeneinander**. `FormationMath` berechnet die Positionen; bei 117,02 Studs Reihenbreite und 120 Studs Stationsabstand bleiben 2,98 Studs Zwischenraum. Das Fusionslab steht zur Vermeidung von Überschneidungen bei **X = 145 / Z = 40**, die Rebirth-Station symmetrisch bei **X = −145 / Z = 40** und die IndexWall bei **Z = 145** hinter dem Marktplatz; die Pet-Darstellung skaliert proportional mit.

## Reduziertes Main-HUD

`GameHudClient` ergänzt eine eigenständige, animierte HUD-Ebene im dunklen Neon-Design ohne permanente seitliche Fenster:

- **Oben:** ein kompakter Coin-Zähler rechts sowie Ei-Name und Boss-HP mit Tier, Schicht, aktueller Schicht-HP und Gesamt-HP in der Mitte.
- **Unten:** eine zentrale Aktionsleiste mit **Inventar**, **Marktplatz** und **Menü** sowie einer einzeiligen Auto-Turret-Statusanzeige. Der Marktplatz-Button öffnet das Menü in Stand-Nähe; andernfalls zeigt er den Weg zu **Z = 70 / E**.
- **Turret-Sitz:** Die Aktionsleiste wird ausgeblendet, damit First-Person, Fadenkreuz und Feuern freie Sicht behalten.
- **Einstellungen:** HUD-Animationen, Pet-Tooltips, kompaktes HUD, Kamera-Hinweis, Steuerungshilfe und Quellencredit erscheinen nur im geöffneten Menü.
- **Toasts:** Server-Notices, Schicht-Breaks, Hatch-Ergebnisse und erfolgreiche Upgrade-Käufe erscheinen temporär oberhalb der Aktionsleiste.

Die frühere linke Navigation, die rechte Vorteilskarte, das Branding-Panel und der separate Inventar-Button sind nicht mehr Bestandteil der Standardansicht. Inventar, Marktplatz, Fusionslab, Rebirth und Pet-Index verwenden weiterhin dieselbe Optik. Käufe und Inventar-Änderungen aktualisieren auch den Coin-Zähler. Die Umsetzung enthält **keine Originaldateien oder Skripte** des Kits; Quelle und Credit stehen in [`docs/THIRD_PARTY_NOTICES.md`](docs/THIRD_PARTY_NOTICES.md): **UIverse Main HUD Kit (Free) by BeePlayz000**.

## Pet-Kampf und Balancing

Jedes ausgerüstete Pet feuert nach seinem eigenen Angriffsintervall ein sichtbares, elementfarbiges Projektil. Basis-DPS, Tier, Seltenheit und Variante bestimmen DPS und Schaden pro Projektil; die genauen Formeln stehen in `docs/gdd_extract_v1.md`. Beim Aufprall prüft der Server erneut Zyklus, Schicht, Besitz, Slot und aktuelle Stats. Ein abgelegtes Pet oder ein veralteter Zyklus erzeugt keinen Schaden mehr.

### Traits

Jeder berechtigte Hatch hat **10 % Chance** auf einen gleichverteilten Trait: **Splitter, Shatter, Volt, Greed oder Overclock**. Fusion verlangt denselben Trait bei allen drei Eingangspets einschließlich „kein Trait“; das Ergebnis erbt ihn. Splitter und Volt erhalten im Single-Boss-Slice ohne Zusatzziel einen Primärziel-Bonus von +50 % beziehungsweise +60 %. Shatter gibt teamweit bis zu +24 % Kanonen- und Pet-Schaden, Greed nicht stapelbare +20 % Layer-Coins und Overclock +25 % Tempo/DPS. Inventar, Hatch-Toast, Fusionsfenster und Pet-Tooltips zeigen die serverseitig gespeicherten Werte. Details und Abgrenzungen stehen in [`docs/traits_v1.md`](docs/traits_v1.md).

### Rebirths

Der Rebirth kostet `10 × (rebirths + 1)` lebenslange Hatches und `500 × (rebirths + 1)` Coins, maximal zehnmal. Er setzt Coins und Kanonen-Upgrades zurück, löscht alle Pets und Equipment-Zuordnungen und ersetzt die Ei-Bestände durch drei Commun Eggs (`BasicEgg`); freigeschaltete Sockel, Shards/Gems, lebenslange Hatches, Tierrekord, Pity, Consumables, Server-Luck, Monetarisierungsfelder und Receipts bleiben erhalten. Danach gelten `1 + 0.10 × min(rebirths, 10)` für Kanonen-/Pet-Schaden und `1 + 0.05 × min(rebirths, 10)` für Layer-Coins, multiplikativ mit Traits und ohne Receipt-Schadensbonus. Die atomare Serverprüfung, der Zwischenzyklus und die Zwei-Klick-Bestätigung sind in [`docs/rebirth_v1.md`](docs/rebirth_v1.md) festgelegt. Die entdeckte Pet-Index-Sammlung bleibt zusätzlich erhalten, während Index-Fortschritt und abgeholte Meilensteine für eine neue Runde zurückgesetzt werden.

### Pet-Index

Der Index erfasst Pet-Arten ausschließlich beim berechtigten Boss-Ei-Hatch, auch bei offline nachgereichten Rewards genau einmal. Duplikate bleiben mit eigener UID für Fusionen im Inventar; sie erhöhen den persistenten Hatch-Zähler, aber nicht den Unique-Fortschritt der aktuellen Rebirth-Runde. Die fünf Beispiel-Meilensteine bei **1 / 3 / 5 / 8 / 42** verschiedenen aktiven Animals schalten 100 Coins, ein WaterEgg (Rare), 250 Coins + 100 Shards, ein IceEgg (Glace) + 2 Gems sowie 500 Coins + 250 Shards + 5 Gems + ein FireEgg (Epique) frei. Der Index enthält zusätzlich elf Legacy-Pets, insgesamt 53 Einträge; Legacy-Funde bleiben in der persistenten Sammlung, zählen aber nicht für den aktiven Rebirth-Fortschritt. Claims werden an der IndexWall manuell und atomar serverseitig geprüft. Regeln, Datenmodell und die ausdrücklich austauschbaren Beispielwerte stehen in [`docs/pet_index_v1.md`](docs/pet_index_v1.md).

### Leaderboards

Die passive Tafelstation bei **Z = −90** zeigt drei serverseitig berechnete Rankings mit jeweils maximal acht Einträgen: **Top Boss Damage** aus tatsächlich bestätigtem Schaden der aktuellen Server-Session, lebenslange **Total Hatches** und **Highest Egg Tier**. Kanonen-, Pet-, Receipt- und sekundäre Trait-Schäden verwenden dabei ausschließlich den serverseitigen `dealt`-Wert. Session-Schaden bleibt bei Rejoin im selben Server erhalten, wird bei Rebirth nicht gelöscht und beim Serverneustart zurückgesetzt; Hatch- und Tier-Wert bleiben persistent. Änderungen werden alle 0,5 Sekunden gebündelt. Details und Tie-Regeln stehen in [`docs/leaderboards_v1.md`](docs/leaderboards_v1.md).

### Layer-Break- und Hatch-Juice

Gebrochene Schalen erzeugen jetzt native Debris-Bursts mit 0,15 Sekunden Debris-Hitstop und anschließendem Trümmerflug. Ein additiver Kamera-Shake und ein kurzer Hatch-Zoom verändern keine Kamera- oder Maus-Properties; geöffnete Menüs verwerfen laufende Effekte. Der Hatch erhält einen Lichtstrahl und persönliche, schwebende Pet-Projektionen nur für aktuelle Online-Teilnehmer – offline abgeholte Rewards lösen keine nachträgliche Celebration aus. Neutral, Cryo, Volt, Pyro und Void besitzen eigene PointLight-Farben und Helligkeiten. Debris-, Reveal- und Beam-Caps sowie Fail-Safe-Wrapper sind in [`docs/juice_v1.md`](docs/juice_v1.md) dokumentiert. Der Audio-Mix bleibt wegen fehlender Sound-Assets separat offen.

### Object Pooling und Damage-Zahlen

Projektile, Tracer, Debris-Fragmente, Impact-Sparks und Damage-Zahlen verwenden jetzt getrennte Pools mit **96 / 64 / 8×10 / 32 / 24** maximal angelegten Instanzen. Releases brechen alte Tweens ab und deaktivieren mit `Parent = nil` statt zu zerstören; Generation-Tokens verhindern, dass späte Callbacks einen bereits wiederverwendeten Eintrag freigeben. Pet-Impacts laufen unabhängig vom visuellen Reuse weiter und revalidieren Zyklus, Layer, Besitz und Equipment serverseitig. Impact-Sparks und Damage-Zahlen entstehen erst aus bestätigtem `dealt` beziehungsweise `totalDealt`; Präsentationsfehler verändern keinen Schaden. Details und Caps stehen in [`docs/pooling_v1.md`](docs/pooling_v1.md).

### Lokale Logging & Funnel-Telemetry

`TelemetryService` schreibt strukturierte JSON-Events ausschließlich mit **`[HatchPool]`**, **`[Cannon]`** und **`[Receipt]`** in die Server-Ausgabe. Der typische Funnel misst Join, Ei bereit, ersten Cannon-Schuss, ersten Layer-Break, ersten Hatch und ersten gefüllten Pet-Slot; neue Spieler werden gegen **120 Sekunden** ausgewertet. First-Events werden erst nach erfolgreicher Ausgabe markiert, Offline-Rewards erzeugen keine Hatch-Events und das Logging bleibt mit `pcall` fail-safe. Es gibt keine DisplayNames, Receipt-IDs, Secrets, externen Aufrufe oder Schema-Änderungen. Details stehen in [`docs/telemetry_v1.md`](docs/telemetry_v1.md).

### Monetarisierung & Receipts (Config-first)

Sprint 7 ist als serverseitige Config-first-Mechanik umgesetzt, aber **nicht als produktiver Store-Verkauf freigegeben**. Sämtliche Product-/Pass-IDs in `src/shared/MonetizationConfig.lua` sind **0** und liefern `NotConfigured`. Der Offers-Tab zeigt diesen Zustand mit deaktivierten **ID FEHLT**-Buttons. Echte IDs, weitere Preise und Marketplace-Sandbox-Tests bleiben offen.

- Der Client sendet beim Kauf nur `offerId`. Der Server prüft Marktplatz-Nähe, Cooldown, In-Flight, Store-ID, Kontext und Ownership und dispatcht anschließend `MonetizationPrompt`; erst der Client öffnet den Roblox-Dialog für den lokalen Spieler. `prompted = true` granted nichts.
- Pässe werden beim Join/Refresh über `UserOwnsGamePassAsync` und nach `PromptGamePassPurchaseFinished` serverseitig aktualisiert. Products laufen idempotent über `ProcessReceipt` und `processedReceipts`; Save-Fehler rollen die erfassten Felder zurück. Receipt-IDs erscheinen nicht in Logs.
- TeamSlots ergänzt verifiziert die Sockel 9/10 in `availableSlots`, ohne den Gratisfortschritt zu verändern. Auto-Hatch legt vorhandene Eier auch bei `autoRefill = false` nach und überspringt nur persönliche Juice-Reveals; Online-Telemetry und Pet Index bleiben erhalten.
- Super Cannon bringt ×1,5 Weakspot-Radius, ×1,2 ShellBreaker und einen procedural Skin. DoubleDamage verdoppelt normale Kanonen-/Pet-Schäden, DoubleCoins die vorhandenen Layer-Break-Coins vor der einmaligen Rundung; Receipt-Schaden bleibt ausgenommen.
- Starter Pack ist einmalig und enthält StarterPup, Starter-Skin und 900 s Luck. Server-Luck wirkt 900 s session-weit. Luck-Quellen stapeln nicht additiv. Tier-Shield/Pity-Charm werden pro Online-Down-Average-Reward erneut geprüft und verbraucht; Instant Core-Crack verlangt einen aktiven Tier-Warning-Zyklus.

Details, Datenfelder und offene Trial-/Refund-/Live-Tests stehen in [`docs/monetization_v1.md`](docs/monetization_v1.md) und [`tasks/sprint-7-monetization.md`](tasks/sprint-7-monetization.md).

### Caliber-basierte Geschütz-Evolution

Die Kanonen-Evolutionsstufe und normale Tracer-Farbe verwenden ausschließlich das serverseitige Caliber-Level: **Bronze 1–4, Stahl 5–9, Plasma 10–14 und Void ab 15**. Diese kompakten Schwellen sind eine ausdrückliche Owner-Entscheidung für den Slice, weil das GDD gleichzeitig „alle 10 Stufen“ und ein Caliber-Maxlevel von 15 nennt. Schaden, Kosten und Maxlevel bleiben unverändert. Körperfarbe, Material, Glow, ein wiederverwendeter Muzzle-PointLight und normale Tracer wechseln mit der Stufe; Weakspot-Tracer bleiben rot. Verifizierte Starter-/Super-Cannon-Skins können als separates Overlay Körper und Glow überschreiben, ohne Stufe oder Tracer-Regel zu ändern. Join/Rejoin, Caliber-Käufe, Monetarisierungs-Refresh und der Rebirth-Reset synchronisieren die Darstellung. Details stehen in [`docs/cannon_evolution_v1.md`](docs/cannon_evolution_v1.md).

### Join-Intro

Beim ersten Client-Start schwenkt eine optionale **1,5-Sekunden-Kamera** vom eigenen `Cannon_Pivot` zum replizierten `Boss_CorePetAnchor`. Das Intro wird nach der Standardkamera ausschließlich additiv über `camera.CFrame:Lerp` eingeblendet und am Ende wieder ausgeblendet. Es schreibt keine Kamera-/Maus-Properties, verwendet kein `Scriptable` und verändert kein `Workspace.TimeScale`. Eigene Eingabe, Maus-/Thumbstick-Bewegung, Menüs, Sitzen, Juice-Effekte oder ein Respawn brechen es sofort ab; nach einem Abbruch startet es in derselben Session nicht erneut. Fehlen die Anker nach drei Sekunden, bleibt die Kamera unangetastet. Details stehen in [`docs/join_intro_v1.md`](docs/join_intro_v1.md).

Die Boss-HP werden **bei Zyklusstart** aus der GDD-Spielerformel, einem Slice-Faktor von **10** und **+25 % pro gültigem ausgerüstetem Pet** berechnet (maximal 80 Pets). Ein Solo-Commun-Ei hat damit 2.400 HP ohne Pets und 4.800 HP mit vier Pets. Ausrüstungsänderungen während eines laufenden Zyklus verändern dessen HP-Schwelle erst im nächsten Zyklus.

`SliceDebugClient` ist standardmäßig ausgeblendet, lässt sich mit **F3** ein- und ausblenden und besitzt zusätzlich ein **X** zum Schließen. Es behält die optionalen Buttons für Sitz, **Submit Commun Egg**, **Upgrade Caliber** und **Refresh**. Der Client darf weder Schaden noch Cooldowns, Freischaltungen oder Belohnungen festlegen. Ziel, Distanz, Sichtlinie, Cooldown, Pet-Stats, Slot-Rechte, Schaden und Hatch-Ergebnis werden auf dem Server geprüft bzw. berechnet.

## Tests

Unter Studio starten `ServerScriptService/Tests` die Specs für `EggTiers`, `AnimalCatalog`, `HatchMath`, `BossMath`, `CannonConfig`, `TurretMath`, `PetCombatMath`, `FusionMath`, `TraitMath`, `MenuInputMath`, `FormationMath`, `RebirthMath`, `PetIndexMath`, `LeaderboardMath`, `JuiceMath`, `JoinIntroMath`, `CrossPlatformMath`, `EffectPoolMath`, `TelemetryMath`, `MonetizationMath` und `InitGuard` automatisch; Ergebnisse erscheinen im Output. Der aktuelle Stand umfasst 148 Standalone-Tests. Mit installierter Luau-CLI laufen dieselben Specs ohne Roblox-Laufzeit:

```bash
luau scripts/standalone-tests.lua
```

### Startrobustheit

Der Core initialisiert auf Server und Client vor der optionalen Fusion. `InitGuard.runOptional` kapselt deren Require- und Init-Aufrufe mit `pcall`; ein Fusionsfehler wird mit Modulname und Originalfehler über `warn` protokolliert, ohne HatchPool, Cannon, PetCombat, Main-HUD oder Turret zu blockieren. `TeamService.ensureWorld` erzeugt die Fusionsstation nicht mehr mit, sondern erst `ensureFusionStation` bei der Fusions-Initialisierung. `RebirthClient`, `PetIndexClient`, `LeaderboardClient`, `JuiceClient` und `JoinIntroClient` verwenden denselben optionalen Client-Guard. Die zwei `InitGuard`-Tests sichern Erfolgsfall, Fehlerisolierung und anschließende Core-Initialisierung ab; das ersetzt keinen Studio-Laufzeittest.

### GitHub Actions

`.github/workflows/ci.yml` prüft Pull Requests, Pushes auf `main` und manuelle Workflow-Starts mit **Luau 0.751** und **Rojo 7.8.1**. Der Workflow kompiliert alle Lua-/Luau-Dateien, führt die Standalone-Tests aus und baut die Place-Datei. Er benötigt nur `contents: read`, lädt keine Artifacts hoch und ersetzt keine Roblox-Studio-, DataStore- oder Co-op-Integrationstests.

## Daten und Konfiguration

- `docs/GDD.md` ist die Single Source of Truth.
- `docs/gdd_extract_v1.md` trennt verbindliche GDD-Werte von Slice-Defaults.
- `docs/egg_tiers_v1.md` dokumentiert die acht echten Ei-Meshes, Migration und den Asset-Vertrag; `docs/animal_catalog_v1.md` enthält alle 42 Tierarten, Stats und Lootpols.
- `docs/traits_v1.md` dokumentiert die owner-freigegebenen Trait-Regeln und den Single-Boss-Fallback.
- `docs/rebirth_v1.md` dokumentiert Anforderungen, Reset, erhaltene Werte, Boni, Zyklus-Schutz und Slot-Alternativen.
- `docs/pet_index_v1.md` dokumentiert Hatch-Erfassung, Duplikate, Beispiel-Meilensteine, Claims und die Rebirth-Wiederholung.
- `docs/leaderboards_v1.md` dokumentiert Session-Schaden, persistente Rankings, Tie-Regeln und Aktualisierungsintervalle.
- `docs/juice_v1.md` dokumentiert Debris, Shake, Hatch-Reveals, Zoom, Schichtbeleuchtung, Caps und den offenen Audio-Mix.
- `docs/pooling_v1.md` dokumentiert Pool-Caps, Generation-Schutz, Tween-/Destroy-Cleanup, bestätigte Damage-Zahlen und die Trennung von Präsentation und Combat.
- `docs/telemetry_v1.md` dokumentiert lokale JSON-Logs, Funnel-Events, FTUE-Auswertung, Sanitizing und Fail-Safe-Verhalten ohne externe Anbieter.
- `docs/cannon_evolution_v1.md` dokumentiert die owner-freigegebenen Caliber-Schwellen, Optik-Styles, Aktualisierungspfade und die offene Studio-Abnahme.
- `docs/join_intro_v1.md` dokumentiert Intro-Timing, Anker, additive Kameraführung, Abbruchregeln und Zustandsschutz.
- `docs/cross_platform_v1.md` dokumentiert Touch-Assist, Hotkeys 1–5, Compact-Navigation, Gamepad-Fokus und die vier näheabhängigen D-pad-Weltaktionen.
- `docs/monetization_v1.md` dokumentiert Offers, Store-ID-0-Verhalten, Prompt-/Receipt-Autorität, Pass-Effekte, Datenfelder und offene Store-/Live-Abnahmen.
- `contracts/` definiert Asset-Anker, Remotes und das DataStore-Schema v2.
- `src/shared/` enthält seiteneffektfreie Konfiguration und Berechnungsmodule.
- `src/server/` enthält die server-autoritären Services.
- `src/client/` enthält ausschließlich Debug-Hooks und Präsentation.

In Studio wird standardmäßig ein flüchtiger In-Memory-DataStore verwendet. Für einen Live-Server ist `GameConfig.DataStore.EnabledInStudio` bzw. die produktive DataStore-Konfiguration zu prüfen. Vor produktiver Verwendung müssen Session-Lock, Retry-Verhalten und `BindToClose` mit echten DataStores getestet werden.

## Aktueller Scope

Enthalten sind der Vertical Slice, die Team-/Co-op-Funktionen aus Sprint 3, Fusion, Traits, Rebirths und Pet-Index aus Sprint 4, Leaderboards, Juice, Pooling, Telemetry, Caliber-Evolutionen und Join-Intro aus Sprint 5, die Cross-Platform-Verbesserungen aus Sprint 6 sowie die **Config-first-Mechanik aus Sprint 7** und die acht echten Eier mit 42 Animals in größenbasierten Lootpols. Dazu gehören Co-op-Pool-Mathematik, zehn Slot-Modelle mit passabhängiger `availableSlots`-Menge, Inventar und Auto-Equip, Normal/Shiny/Void-Fusionen, fünf Traits, permanente Rebirth-Boni, Index-Meilensteine, Rankings, lokale Telemetry, Kamera-/Layer-Effekte und die serverseitig geprüften Monetarisierungs-Remotes. Audio-Mix, Rig-Animationen der Animals, echte Geräte-/Studio-Tests, **echte Game-Pass-/Product-IDs und Store-Käufe**, Trial-/Refund-Regeln, alternative Gruppen-/Quest-Freischaltungen, das Fein-Balancing der Index-Beispiele sowie Produktiv-Testing bleiben offen. Offene Punkte stehen in `tasks/egg-pack-phase-1.md`, `tasks/sprint-1-vertical-slice.md`, `tasks/sprint-3-team-and-coop.md`, `tasks/sprint-4-progression.md`, `tasks/sprint-5-asset-polish.md`, `tasks/sprint-6-cross-platform.md` und `tasks/sprint-7-monetization.md`.

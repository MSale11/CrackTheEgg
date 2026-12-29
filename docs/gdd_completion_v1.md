# GDD-Abdeckung und Release-Blocker v1

Verbindliche Quelle ist [`GDD.md`](GDD.md); dieser Abriss trennt implementierten Code von externer Abnahme. Historische Sprint-Abschnitte bleiben unverändert. Der aktuelle Stand ist **DataStore v6** mit **240 Standalone-Tests**.

## In diesem Abschluss implementiert

### Slot-Progression nach GDD 8

`GameConfig.Slots.UnlockRequirements` ist die autoritative Alternativliste. `PetCombatMath.evaluateSlotUnlock` wertet Client-Anzeige und Servermutation gegen dieselben Regeln aus. Erfüllte kostenlose Alternativen haben Vorrang vor einer Coin-Zahlung.

| Sockel | Implementierte Alternativen |
| --- | --- |
| 1 | Erster Hatch, automatisch belegt |
| 2 | 250 Coins **oder** 1 Layer-Break |
| 3 | 750 Coins **oder** 3 Layer-Breaks |
| 4–6 | 10/35/75 lebenslange Hatches **oder** Rebirth 1 |
| 7 | Rebirth 2 **oder** 1 Quest-Claim **oder** verifizierte Gruppenmitgliedschaft |
| 8 | Rebirth 2 **oder** 3 Quest-Claims **oder** verifizierte Gruppenmitgliedschaft |
| 9/10 | Rebirth 4/6; verifizierter TeamSlots-Pass stellt 9/10 zusätzlich über `availableSlots` bereit |

- `totalLayerBreaks` wird in derselben Servermutation wie Layer-Coins, Shards und Questfortschritt erhöht.
- `totalQuestClaims` wird erst nach einem erfolgreichen, nicht doppelten Quest-Claim erhöht und bleibt bei Daily-/Weekly-Resets und Rebirth erhalten.
- Die Migration v5 → v6 übernimmt rekonstruierbare Normal-Layerwerte und vorhandene gültige Quest-Claims. Nicht rekonstruierbare ältere Werte starten bei 0.
- `GroupId = 153704805` ist für die bestätigte Community **CrackTheEgg** von **BarschPB** eingetragen und aktiviert die Gruppenalternative für Sockel 7/8. Der Server prüft die Mitgliedschaft ausschließlich über `Player:IsInGroup`; Client-Payloads können keine Mitgliedschaft vortäuschen. Der echte Mitgliedschaftstest mit Mitglied und Nichtmitglied bleibt als Live-QA offen.
- `UnlockSlot` und `UpgradeCannon` verlangen Marktplatznähe. Level, Kosten, Coins und Fortschritt werden innerhalb der Servermutation erneut gelesen.

### Reward-Outbox und Rejoin nach GDD 5.10

- Online-, Offline- und Rejoin-Rewards verwenden dieselbe `pendingRewards`-Warteschlange und `HatchRewardMath`.
- Ein Reward wird erst nach erfolgreicher Verarbeitung aus der Warteschlange entfernt; er wird nicht mehr vor der Verarbeitung gelöscht.
- `petIndex.processedRewards` verhindert doppelte Index-, Hatch- und Quest-Zählungen nach einem Abbruch. Marker und Pending-Eintrag werden atomar gemeinsam entfernt.
- `TeamService.addPet` bleibt als zweite UID-basierte Dublettensperre erhalten.
- Offline verarbeitete Rewards erhalten `skipReveal = true` und lösen keine nachträgliche Online-Celebration aus.
- Ein Fehler bei einem Teilnehmer blockiert nicht die Reward-Verarbeitung der übrigen Teilnehmer.

### Rebirth-Historie und Index

- Vor jedem erfolgreichen Reset archiviert `PetIndexMath.archiveRebirth` die abgeschlossene Runde in `petIndex.history`.
- Pro Runde werden Gesamt-Sammlung, Rundenfunde, Claims, `roundHatches` und `completedAt` gespeichert; maximal zehn Runden gemäß `RebirthConfig.MaxRebirths`.
- Archive sind idempotent und unveränderlich gegenüber späteren Hatches. Ein Archive-Fehler verhindert den gesamten Reset mit `ArchiveFailed`.
- `RequestPetIndex`/`PetIndexChanged` enthalten die typisierte `history`-Liste. R1–R10 zeigen echte Archive lesend ohne Claim-Buttons.
- Runden vor v6 ohne rekonstruierbare Daten werden als **nicht aufgezeichnet** angezeigt; es werden keine historischen Funde erfunden.

### Recycler im Service-Kreis

- Die `RecycleStation` liegt bei **135° / X = −42,43 / Z = 67,43** auf dem bestehenden 60-Stud-Ring zwischen Marktplatz und Rebirth. Alle sechs Service-Footprints bleiben kollisionsfrei; der Sektor **225°–315°** zum Ei bleibt frei.
- Der Marktplatz enthält nur noch **TURRET** und **PET-SOCKEL**. Das eigenständige Panel heißt **RECYCLING STATION**; `RecyclePet` akzeptiert ausschließlich Aufrufe in Recycler-Nähe, nicht mehr vom Marktplatz.
- `create_static_stations.py` akzeptiert Spaces und Tabs, erzeugt alle sechs Stationsmodelle reproduzierbar und wird in CI vor dem Rojo-Build geprüft.
- [`owner_checklist_v1.md`](owner_checklist_v1.md) listet nur externe Owner-Eingaben. Code, Layouts, prozedurale Ergänzungen, Tests, CI, Doku, Audio-/Promo-Vorschläge und QA-Plan übernehme ich.

### Boss und Verträge

- Der Ei-Boss rotiert mit `GameConfig.Boss.RotationSpeed = 0.08` Radiant/Sekunde um seinen gespeicherten Ausgangs-Pivot. Weakspot- und Layer-Positionen bleiben serverseitig authoritative und werden gebündelt repliziert. `BossMath.isAimOnLayer` transformiert den Treffer mit der optionalen `layerCFrame` in das lokale Layer-Koordinatensystem; Pet-Projektile verwenden denselben Frame für ihre Ziel-Offsets.
- `RemoteSchemas.lua`, `contracts/remotes_and_schemas.md`, Server-Snapshots und Clients enthalten dieselben neuen Felder. Die Zahl der Remotes bleibt **41**; es wurden keine neuen Remote-Namen eingeführt.

## Gesamtabdeckung der GDD

| GDD-Bereich | Code-Stand | Noch externe Abnahme/Entscheidung |
| --- | --- | --- |
| 1–4 Vision, Welt, Core Loop | Vorhanden: Turret, acht Eier, 42 Animals, zehn Sockel, Stationen, Hatch-Reveal, Fusion, Rebirth, Index und Leaderboards | FTUE, Sichtachsen, Kamera, Kollisionen und Balancing in Studio/auf Geräten |
| 5 Co-op-Brütslot | Pool-Mathematik, Gewichtung, Down-Average, Fallback, Auto-Refill und Reward-Outbox vorhanden | Echte 1/2/4/8-Spieler-Läufe, Disconnect/Rejoin und produktive DataStores |
| 6 Geschütz | Schaden, Feuerrate, ShellBreaker, Weakspots, Team-Mark, Auto-Fire, Evolutionen und Server-Raycasts vorhanden | Aim-Gefühl, Sichtlinien, Projektile und Balance auf echter Hardware |
| 7 Ei-Boss | 3–5 Layers, HP-Skalierung, Armor Crack, Original-Meshes, Juice und Rotation vorhanden | Sichtprüfung aller Layers/VFX, Audio und FPS/Speicher |
| 8 Team, Rarity, Traits, Fusion | Sechs Rarities, vier Varianten, fünf Traits, Elemente, Trait-Items, Shards, Recycling und Auto-Equip vorhanden | Live-Economy und vollständige Geräte-/Mehrspieler-Abnahme |
| 9 Monetarisierung | Config-first Offers, Ownership, Receipts und Gameplay-Effekte vorhanden | **Blocker:** alle Store-IDs sind 0; echte IDs, Preise, Trial-/Refund-Regeln und Store-Tests fehlen |
| 10 Architektur | Shared-Logik, Schema-Guards, Session-Lock, Retry, BindToClose, Pooling und Telemetry vorhanden | Echte DataStore-Fehlerfälle, Replikation, Instance Count und FPS mit 1/2/4/8 Spielern |
| 11 Release | Sprint-Code und statische CI vorhanden; [`owner_checklist_v1.md`](owner_checklist_v1.md) enthält Owner-To-dos und vorbereitete Texte/QA | **Blocker:** Store-Thumbnail/Icon-Upload, Promo-/Live-Ops-Entscheidung und Produktivfreigabe |
| 3.11 Audio-Raumplanung | Keine Sound-Assets im Owner-Export; keine Asset-IDs erfunden; Mix-/Cap-Vorschlag steht in [`owner_checklist_v1.md`](owner_checklist_v1.md) | **Blocker:** freigegebene Sounds und Freigabe des vorbereiteten Mixes für Impact, Kristall, Weakspot und Hatch |
| Animal-Animationen | Export nachweislich ohne Animation-Tracks; Bones und Skinning bleiben erhalten, Idle ist prozedural | Visuelle Idle-/Skinning-/VFX-Abnahme und Performance |
| Asset-Rechte | Herkunft und bisherige Hinweise dokumentiert | **Blocker:** kommerzielle Nutzung/Weitergabe des Animals Pack und abgeleiteter Templates klären |

## Verifikation und nicht ersetzbare Abnahme

Lokal prüfen:

```bash
luau scripts/standalone-tests.lua
python3 scripts/validate_remote_wiring.py
python3 scripts/validate_animal_scaling.py
python3 assets/blender/create_static_stations.py
rojo build default.project.json -o /tmp/ColossusHatch.rbxlx
python3 scripts/validate_gdd_completion.py --place /tmp/ColossusHatch.rbxlx
```

Aktuell gemessen: **240 Tests**, **119 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.544 erlaubten Warnungen, StyLua grün, **443 Requires ohne fehlende Referenz** und Rojo-Build mit **11.140.626 Bytes**. `STATIC_GENERATION_REPRODUCIBLE_OK` und `GDD_COMPLETION_OK ... recycle_ring=true marketplace_tabs=2 built=true` bestätigen die Recycler-Integration und die konfigurierte Group-ID **153704805**.

Nicht durch Linux-Tests ersetzbar sind Roblox Studio, physische Geräte, echte DataStores/Receipts, echte Gruppen- und Store-Aufrufe, Audio-Wiedergabe sowie 1/2/4/8-Spieler-Läufe. Diese Punkte bleiben offen, auch wenn Syntax, Analyzer, Selene, StyLua, Unit-Tests und Rojo-Build grün sind.

# Sprint 8 — QA & Exploit-Tests

GDD-Referenz: Abschnitt 11, Sprint 8 „QA & Exploit-Tests“. Der aktuelle Stand ist ein automatisierter Server-Härtungs-Slice. Details und Nachweise stehen in `docs/qa_exploit_v1.md`.

## Tickets

### CH-046 — Strikte Remote-Payloads und Spam-Schutz

- [x] Unbekannte Felder, falsche Typen, nicht-endliche Zahlen/Vektoren, leere oder zu lange Strings ablehnen.
- [x] `FusePets.petUids` als dichtes String-Array mit maximal drei Einträgen validieren; fachliche Fusionsprüfungen serverseitig behalten.
- [x] Alle 19 Client→Server-Remotes einschließlich `RequestState` über `Remotes.validateRequest` führen.
- [x] Pro UserId/Remote Token Buckets mit Cleanup bei `PlayerRemoving` ergänzen; Auto-Turret und bestehende Cooldowns nicht über das Client-Budget laufen lassen.
- [x] 8 `RemoteMath`-Tests und den CI-Source-Check `scripts/validate_sprint8.py` ergänzen.

### CH-047 — Atomare Mutationen und Turret-Sperre

- [x] Kanonen-Upgrade mit Level-, Maxlevel-, Kosten- und Coins-Revalidierung innerhalb derselben Datenmutation ausführen.
- [x] 5 `CannonMath`-Tests für Erfolg, sequenzielle Duplikate, fehlende Coins, Maxlevel/unbekannte Upgrades und ungültige gespeicherte Zahlen ergänzen.
- [x] Den gesamten Turret-Toggle einschließlich Wartezeiten und Fehlerpfad mit einer pro UserId gültigen In-Flight-Sperre schützen.
- [x] Nicht-endliche/negative Turret-Distanzen ablehnen; den vorher roten `NaN → sit`-Fall als Regressionstest grün führen.

### CH-048 — Serialisierte DataStore-Saves

- [x] Überlappende `UpdateAsync`-Save-Snapshots pro Session verhindern.
- [x] Mutationsrevisionen einführen und `dirty` nur bei unveränderter Snapshot-Revision löscht.
- [x] `releasePlayer` über denselben serialisierten Pfad mit Closing-Sperre führen.
- [x] 5 `DataStoreMath`-Tests ergänzen; Schema v2 und persistierte Felder unverändert lassen.

### CH-049 — Automatisierte Verifikation

- [x] 19 neue Tests registrieren; **172 Standalone-Tests** bestehen.
- [x] **92 Lua-/Luau-Dateien** syntaktisch prüfen.
- [x] Sprint-8-Source-Check in `.github/workflows/ci.yml` aufnehmen und lokal erfolgreich ausführen.
- [x] Require-Auflösung mit **320 Requires / 0 fehlend** prüfen.
- [x] Rojo-7.8.1-Build mit **1.051.669 Bytes** erfolgreich ausführen.
- [x] Bestehende Layout-, Static-World-, Font- und UI-Style-Validatoren erneut grün ausführen.
- [x] Vor Delivery vollständigen Diff, `git diff --check` sowie Working-/Staged-Secret-Scans durchführen und nur die intended Pfade stagen.

### CH-050 — Roblox Studio, echte Services und Hardware

- [ ] 1/2/4/8 Spieler mit echten Clients und manipulierten Remote-Aufrufen testen.
- [ ] Disconnect/Rejoin während Hatch, Layer-Break, Fusion, Rebirth, Claim, Receipt und Save prüfen.
- [ ] Leeres Inventar, Payload-Fuzzing, doppelte Käufe/Fusionen und Turret-Setzen/Zielen/Feuern/Absteigen/Respawn in Studio abnehmen.
- [ ] Echte DataStore-v1→v2-Migration, gleichzeitige Saves, Retry, Session-Lock, `BindToClose` und Receipt-Rollback testen.
- [ ] Desktop/Mobile/Gamepad sowie Instance Count, Speicher und FPS auf physischer Hardware messen.

## DoD-Grenze

Der automatisierte Code-Slice ist umgesetzt und lokal grün. Sprint 8 ist erst nach den offenen Studio-, DataStore-, Mehrspieler- und Hardware-Abnahmen vollständig abgenommen.

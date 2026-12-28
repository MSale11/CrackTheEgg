# Sprint 5 — Asset-Polish & Juice

GDD-Referenz: Sprint 5 „Asset-Polish & Juice“ sowie Welt-Anforderung 3.8. Dieser Abschnitt beginnt mit dem eindeutig spezifizierten Damage- & Hatch-Leaderboard. Konkrete Partikel-, Audio- und Shader-Umsetzungen werden separat freigegeben und nicht still als vorhandene Assets angenommen.

## Tickets

### CH-030 — Damage- & Hatch-Leaderboards

- [x] GDD-Kategorien umsetzen: **Top Boss Damage (Session)**, **Total Hatches** und **Highest Egg Tier**.
- [x] Session-Schaden ausschließlich aus serverseitig bestätigtem `dealt` für Kanonen-, Pet-, Receipt- sowie Splitter-/Volt-Sekundärschaden berechnen; Client-Werte werden nicht akzeptiert.
- [x] Session-Werte flüchtig und ohne DataStore-Schema halten, bei Rejoin im selben Serverprozess erhalten und bei Rebirth nicht zurücksetzen; nur verbundene Spieler mit positivem Wert anzeigen.
- [x] `totalHatches` und `highestEggTier` aus den persistenten Spielerdaten übernehmen; beide Werte bleiben durch den vorhandenen Rebirth-Reset erhalten.
- [x] `LeaderboardMath.rank` mit maximal acht Einträgen, deterministischen Tie-Breakern, Filterung ungültiger Werte und ohne Input-Mutation implementieren.
- [x] Tie-Regeln festlegen: Damage → Total Hatches, Hatches → Highest Egg Tier, Highest Egg Tier → Total Hatches, danach DisplayName und userId.
- [x] `LeaderboardService` mit Dirty-Flag und 0,5-Sekunden-Broadcast-Bündelung sowie frischem `RequestLeaderboards`-Snapshot implementieren.
- [x] Hatch-Rewards invalidieren die persistenten Rankings erst nach der Aktualisierung von `totalHatches` und `highestEggTier`.
- [x] Passive native `Leaderboard`-Station bei Z = −90 mit `DamageBoard`, `HatchBoard`, `TierBoard`, eigenen SurfaceGuis und Listen-Labels ohne Interaktions-Prompt ergänzen.
- [x] `LeaderboardClient` aktualisiert die drei Tafeln ausschließlich aus `RequestLeaderboards` und `LeaderboardChanged`; keine clientseitige Damage-/Hatch-Berechnung oder Mutation.
- [x] Vier neue Unit-Tests decken Wertreihenfolge, Limits, Sekundär-/Name-/UserId-Tie-Breaker, ungültige Eingaben und fehlende Input-Mutation ab.
- [ ] Studio-Sichtprüfung für Lesbarkeit, Blickwinkel, Text-Skalierung und 0,5-Sekunden-Aktualisierung.
- [ ] 1/2/4/8-Spieler-Tests für Ranking, Gleichstände, Disconnect/Rejoin und Remote-Spam.

**DoD für Code und statische Verifikation:** Alle drei GDD-Kategorien sind serverseitig verdrahtet, Session- und Persistenzverhalten sind getrennt, Ranking und Broadcasts sind deterministisch, native Tafeln und Client-Anzeige sind vorhanden, und Tests/Syntax/Rojo/Layout-Prüfungen bestehen. Studio- und Mehrspieler-Abnahme bleibt ausdrücklich offen.

### CH-031 — Layer-Break- und Hatch-Juice

- [x] Native Debris-Bursts vor dem Schalen-Löschen mit 10 Fragmenten, deterministischen Flugvektoren, 0,15 s Debris-Hitstop und maximal 8 aktiven Bursts beziehungsweise 80 Fragmenten umsetzen.
- [x] Additiven Client-Shake über 0,15 s ohne Änderungen an CameraMode, CameraType, CameraSubject, MouseBehavior, MouseIconEnabled oder Workspace.TimeScale implementieren; Menüs verwerfen Effekte und effektfreie Frames kehren sofort zurück.
- [x] Genau einen 100-Studs-Hatch-Strahl sowie maximal 8 schwebende/rotierende Pet-Projektionen über 3 Sekunden mit Cleanup und Caps ergänzen.
- [x] Nur aktuelle Online-Hatches erhalten `revealPosition`, Pet-Projektion und 0,9-s-Zoom; offline abgeholte Rewards erzeugen keine nachträglichen Effekte.
- [x] Dynamische PointLight-Wechsel für Neutral/Cryo/Volt/Pyro/Void mit Flash und Generation-Token beim Zyklusstart und Layer-Wechsel implementieren.
- [x] Alle VFX-Aufrufe mit `pcall` kapseln, damit Presentation-Fehler weder Schaden noch Rewards oder Next-Cycle abbrechen.
- [x] Fünf neue `JuiceMath`-Tests für Styles, Shake, Zoom, Debris-Vektoren und Modal-/Ablaufsperren ergänzen; Regeln und Caps in `docs/juice_v1.md` dokumentieren.
- [ ] Studio-Sichtprüfung für Debris, Shake, Strahl, Projektion, Zoom, Lichtwechsel und Menü-/Turret-Rückgabe.
- [ ] Performance-Messung mit 1/2/4/8 Spielern gegen 60 FPS Desktop und 30–45 FPS mobil.

### CH-032 — Audio-Mix

- [ ] Echte Audio-Assets oder freigegebene Roblox-Asset-IDs für Schalen-Aufprall, Kristall-Ping, Weakspot-Chime und Hatch-Fanfare bereitstellen; das Starterpack enthält keine Sounds.
- [ ] Lautstärke, Abstände, gleichzeitige Wiedergabe-Caps und Mix-Regeln mit dem Owner festlegen und erst danach `Sound`-Instanzen implementieren.
- [ ] Studio-Audio- und Performance-Test mit mehreren gleichzeitigen Layer-Breaks und Hatches.

### CH-033 — Geschütz-Stufen und Join-Intro

- [ ] Owner-Metrik für „alle 10 Stufen“ festlegen: Caliber allein oder Summe der Upgrade-Level; aktuelle Maxima sind Caliber 15, FireRate 15 und ShellBreaker 5.
- [ ] Erst nach dieser Entscheidung Bronze → Stahl → Plasma → Void mit erreichbaren Schwellen, Optik/Glow und Performance-Messung implementieren.
- [ ] Den optionalen 1,5-s-Join-Schwenk separat gegen den bestätigten Kamera-/Maus-/Turret-State abstimmen und im Studio abnehmen.

## Verifikation CH-030

- [x] 94 Standalone-Tests mit der Luau-CLI, davon vier neue `LeaderboardMath`-Tests.
- [x] Luau-Syntaxcheck für 58 Source-/Testdateien und `git diff --check`.
- [x] Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx`; gebaute Place 502.433 Bytes.
- [x] 167 Requires in Source/Tests auflösbar, davon 68 skriptrelative Requires; 11 Client-Module und 10 direkte Client-Init-Requires.
- [x] Leaderboard-Static-Check: zwei Remotes, bestätigter `dealt`-Schaden für Kanonen-/Pet-/Receipt-Pfade, flüchtige Session und Hatch-Invalidierung nach der persistenten Mutation.
- [x] Ranking-Prüfung: drei Kategorien, maximal acht Einträge, deterministische Tie-Breaker und 0,5-Sekunden-Dirty-Bündelung.
- [x] Rechnerische Layout-Prüfung: maximaler Radius 97,02 Studs auf der Hauptplattform, 16,99 Studs Abstand zur vorderen und 40,99 Studs zur hinteren Pet-Reihe.
- [x] Secret-Scan über alle 19 geänderten/neuen Dateien ohne Befund.
- [ ] Roblox-Studio-, echter DataStore- und Mehrspieler-Test; in der Linux-Sandbox nicht verfügbar.

## Verifikation CH-031

- [x] 99 Standalone-Tests mit der Luau-CLI, davon fünf neue `JuiceMath`-Tests.
- [x] Luau-Syntaxcheck für 63 Source-/Testdateien, Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx` und `git diff --check`.
- [x] 182 Requires in Source/Tests auflösbar, davon 75 skriptrelative Requires; 12 Client-Module und 11 direkte Client-Init-Requires; gebaute Place 522.457 Bytes.
- [x] Juice-Server-Check: maximal 8 Debris-Bursts à 10 Teile, maximal 8 Pet-Reveals, ein Hatch-Strahl, 0,15-s-Hitstop und fünf Schicht-Styles.
- [x] Ablauf-Prüfung: Debris vor dem Schalen-Löschen, Online-Reveal mit `revealPosition`, keine nachträglichen Offline-Effekte und fail-safe VFX-Wrapper.
- [x] Client-Prüfung: additiver CFrame-Shake/Zoom, Modal-Clear, Idle-Return sowie keine Kamera-/Maus-Property- oder TimeScale-Schreibzugriffe.
- [x] Secret-Scan über alle 18 geänderten/neuen Dateien ohne Befund; `docs/GDD.md` blieb unverändert.
- [ ] Roblox-Studio-Sicht-, Audio- und Performance-Test; in der Linux-Sandbox nicht verfügbar.

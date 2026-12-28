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

- [ ] Konkrete native Umsetzung für 0,15 s Hitstop/Shake, Trümmerflug, Hatch-Lichtstrahl, Pet-Projektion und Zoom-Fokus separat festlegen.
- [ ] Dynamische Schichtbeleuchtung und Audio-Mix mit tatsächlich verfügbaren Assets beziehungsweise Owner-freigegebenen Slice-Defaults umsetzen.
- [ ] Geschütz-Evolutionsstufen Bronze → Stahl → Plasma → Void und Performance-Budget mit Studio-Messungen abnehmen.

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

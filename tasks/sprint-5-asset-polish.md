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

### CH-033 — Caliber-basierte Geschütz-Evolutionsstufen

- [x] Owner-Metrik festlegen: ausschließlich Caliber; FireRate, ShellBreaker, AutoFire, Pets, Rebirths und Client-Angaben beeinflussen die Optik-Stufe nicht.
- [x] Wegen des GDD-Konflikts zwischen „alle 10 Stufen“ und Caliber-Maxlevel 15 kompakte Owner-Schwellen verwenden: Bronze 1–4, Stahl 5–9, Plasma 10–14, Void 15; Schaden, Kosten und Maxlevel bleiben unverändert.
- [x] `CannonConfig.EvolutionStages` und `getEvolutionStage` mit deterministischen Grenzen, Farben, Materialien und Lichtwerten sowie drei neuen Unit-Tests ergänzen.
- [x] Kanonen-Körper, Neon-Glow, normale Tracer und genau einen wiederverwendeten `CannonEvolutionLight` pro Station umsetzen; Weakspot-Tracer bleiben rot.
- [x] Optik beim Join/Rejoin, nach erfolgreichen Caliber-Käufen und nach dem Rebirth-Reset serverseitig synchronisieren; Upgrade-Präsentation mit Fail-Safe-Protokollierung kapseln.
- [x] Marktplatz um aktuelle Stufe, Glow-Farbe und nächste Optik-Schwelle ergänzen; Regeln und Anker in `docs/cannon_evolution_v1.md` und den Verträgen dokumentieren.
- [ ] Studio-Sichtprüfung aller vier Stufen, Wechsel bei Level 5/10/15, Rejoin/Rebirth und Marktplatz-Lesbarkeit.
- [ ] Performance-Messung mit 1/2/4/8 Spielern gegen 60 FPS Desktop und 30–45 FPS mobil.

### CH-034 — Optionales Join-Intro

- [x] Einen 1,5-s-Schwenk vom eigenen `Cannon_Pivot` zum replizierten `Boss_CorePetAnchor` mit Smoothstep, 0,25-s-Einblendung und 0,35-s-Ausblendung implementieren.
- [x] Ausschließlich additiven `camera.CFrame:Lerp` nach der Standardkamera-Priorität verwenden; keine CameraMode-/CameraType-/CameraSubject-/Maus- oder TimeScale-Schreibzugriffe und kein Scriptable.
- [x] Bei Tastatur, Maus, Touch, Gamepad, Menü, Sitz, Juice-Effekt, Respawn oder fehlender Kamera sofort abbrechen und die Render-Bindung lösen; nach Abbruch kein Neustart in derselben Client-Session.
- [x] Eigene Kanonen-/Boss-Anker maximal 3 Sekunden suchen, ohne Anker keinen Kamera-Eingriff ausführen und die Initialisierung über `InitGuard.runOptional` kapseln.
- [x] Fünf `JoinIntroMath`-Tests einschließlich Maus-Delta-/Thumbstick-Deadzone sowie Timing, Anker, Zustandsschutz und Performance-Regeln in `docs/join_intro_v1.md` dokumentieren.
- [ ] Studio-Test für Join/Rejoin, natürliche Rückkehr, alle Abbruchpfade und unveränderten Menü-/Turret-/Maus-State.
- [ ] Desktop-/Mobil-/Gamepad-Sichtprüfung und Performance-Messung mit 1/2/4/8 Spielern.

### CH-038 — Object Pooling und bestätigte Hit-Präsentation

- [x] GDD 10.8 mit getrennten Pools für **96 Pet-Projektile, 64 Cannon-Tracer, 8×10 Debris-Fragmente, 32 Impact-Sparks und 24 Damage-Zahlen** umsetzen; Regeln in `docs/pooling_v1.md` dokumentieren.
- [x] `EffectPoolMath` und `EffectPoolService` mit Active-/Available-Listen, Oldest-Active-Recycling, Tween-Cancel, `Parent = nil`-Release, externem Destroy-Handling und Generation-Tokens gegen späte Callbacks implementieren.
- [x] Gepoolte Visuals nicht mehr über `Debris:AddItem` oder direkte Destroy-Pfade freigeben; nicht gepoolte Hatch-Reveals und der eine Hatch-Strahl bleiben unverändert.
- [x] Pet-Impacts unabhängig von visuellem Setup/Reuse weiter serverseitig revalidieren; Cannon-Tracer und Juice-Präsentation fail-safe kapseln, ohne Schaden oder Rewards zu verändern.
- [x] Impact-Sparks und Damage-Zahlen erst aus bestätigtem `dealt`/`totalDealt` erzeugen; abgelehnte Null-Treffer bleiben ohne Effekt und es gibt keine neuen Remotes oder DataStore-Felder.
- [x] Drei neue `EffectPoolMath`-Tests für Reuse, Oldest-Active-Cap, Generation-Schutz, Discard und ungültige Limits sowie statische Pooling-Prüfungen ergänzen.
- [ ] Studio-Sichtprüfung für Reuse unter Last, Damage-Zahlen, Impact-Sparks, Tracer und Debris sowie echte FPS-/Speicher-Messungen mit 1/2/4/8 Spielern.

### CH-039 — Lokale Logging & Funnel-Telemetry

- [x] Owner-Entscheidung umsetzen: ausschließlich lokale strukturierte Server-Logs mit **`[HatchPool]`**, **`[Cannon]`** und **`[Receipt]`**, kein externer Anbieter und keine Netzwerkaufrufe.
- [x] Sechs First-Occurrence-Funnel-Schritte von Join bis erstem Pet-Slot sowie Cycle-, Submit-, Layer-, Hatch-, Upgrade-, Receipt-, Leave- und FTUE-Events an bestätigten Server-Übergängen verdrahten.
- [x] FTUE für neue Spieler (`totalHatches <= 0`, `#pets == 0`) mit **120-Sekunden**-Grenze, Completion/Incompletion und Funnel-Fortschritt implementieren; Offline-Rewards lösen keine Hatch-Events aus.
- [x] JSON-Payloads mit `TelemetryMath` sanitizen; keine DisplayNames, Receipt-IDs, Roh-Payloads, Tokens, Cookies oder Secrets. First-Events erst nach erfolgreicher Ausgabe markieren und Logging mit `pcall` fail-safe kapseln.
- [x] Vier neue `TelemetryMath`-Tests für Sanitizing, First-Markierung, FTUE-Grenzen und Funnel-Fortschritt sowie statische Event-/Ablaufprüfungen ergänzen; Regeln in `docs/telemetry_v1.md` dokumentieren.
- [ ] Studio-Logprüfung für Neuer-Spieler-FTUE innerhalb/außerhalb von 120 Sekunden, Rejoin sowie Log-Volumen und Performance mit 1/2/4/8 Spielern.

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

## Verifikation CH-033

- [x] 102 Standalone-Tests mit der Luau-CLI, davon drei neue `CannonConfig`-Evolutionstests für Grenzen, Clamping/Maxlevel und zusammenhängende Optik-Styles.
- [x] Luau-Syntaxcheck für 63 Source-/Testdateien, Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx`, `git diff --check` und unverändertes `docs/GDD.md`.
- [x] 184 Requires in Source/Tests auflösbar, davon 76 skriptrelative Requires; 12 Client-Module und 11 direkte Client-Init-Requires; gebaute Place 529.289 Bytes.
- [x] Evolution-Static-Check: vier Stufen mit Schwellen 1–4/5–9/10–14/15, ausschließlich Caliber-Verdrahtung sowie Join-/Upgrade-/Rebirth-Aktualisierung.
- [x] Visual-Static-Check: sechs Körper- und drei Glow-Part-Namen, ein wiederverwendeter PointLight-Erzeugungspfad, drei Diagnose-Attribute, keine Frame-Schleife und unveränderte Weakspot-Farbe.
- [x] Alle bisherigen Interaktions-, Layout-, Modal-, Rebirth-, Pet-Index-, Leaderboard- und Juice-Prüfungen bestanden.
- [x] Secret-Scan über alle 13 geänderten/neuen Dateien ohne Befund.
- [ ] Roblox-Studio-Sicht-, Rejoin-/Rebirth- und Performance-Test mit 1/2/4/8 Spielern; in der Linux-Sandbox nicht verfügbar.

## Verifikation CH-034

- [x] 107 Standalone-Tests mit der Luau-CLI, davon fünf neue `JoinIntroMath`-Tests für Kurven, Blend-Endpunkte, Konfigurationen, Abbruchzustände und Blick-Schwellen.
- [x] Luau-Syntaxcheck für 67 Source-/Testdateien, Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx`, `git diff --check` und unverändertes `docs/GDD.md`.
- [x] 192 Requires in Source/Tests auflösbar, davon 80 skriptrelative Requires; 13 Client-Module und 12 direkte Client-Init-Requires; gebaute Place 541.716 Bytes.
- [x] Intro-Static-Check: 1,5 s Dauer, 0,25/0,35-s-Blending, Kamera-Priorität +20, genau ein additiver CFrame-Lerp sowie Completion-/Anchor-Timeout-Pfade.
- [x] Zustandsschutz: keine CameraMode-/CameraType-/CameraSubject-/Maus-/TimeScale-Schreibzugriffe, kein Scriptable; Menü-, Sitz-, Juice-, Eingabe-, Look-Deadzone- und Respawn-Abbrüche vorhanden.
- [x] Alle bisherigen Interaktions-, Layout-, Modal-, Rebirth-, Pet-Index-, Leaderboard-, Juice- und Evolution-Prüfungen bestanden.
- [x] Secret-Scan über alle 15 geänderten/neuen Dateien ohne Befund.
- [ ] Roblox-Studio-Join-/Rejoin-, Cross-Platform-Input-, Menü-/Turret-State- und Performance-Test; in der Linux-Sandbox nicht verfügbar.

## Verifikation CH-038

- [x] 116 Standalone-Tests mit der Luau-CLI, davon drei neue `EffectPoolMath`-Tests.
- [x] Luau-Syntaxcheck für 73 Source-/Testdateien, Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx` mit 570.200 Bytes und `git diff --check`.
- [x] 211 Requires in Source/Tests auflösbar, davon 93 skriptrelative Requires; 14 Client-Module und 14 direkte Client-Init-Requires.
- [x] Pooling-Static-Check: fünf Caps, Oldest-Active-Recycling, Generation-Guards, Tween-/Destroy-Cleanup, getrennte Combat-Pfade und bestätigte `dealt`-Werte.
- [x] Alle bisherigen Interaktions-, Layout-, Modal-, Rebirth-, Pet-Index-, Leaderboard-, Juice-, Evolutions-, Join-Intro-, Cross-Platform- und Trait-Prüfungen bestanden; `docs/GDD.md` blieb unverändert.
- [x] Secret-Scan über alle 21 geänderten/neuen CH-038-Dateien ohne Befund.
- [ ] Roblox-Studio-Sicht-, Reuse-, Speicher- und Performance-Test mit 1/2/4/8 Spielern; in der Linux-Sandbox nicht verfügbar.

## Verifikation CH-039

- [x] 120 Standalone-Tests mit der Luau-CLI, davon vier neue `TelemetryMath`-Tests für Sanitizing, First-Markierung, FTUE-Grenzen und Funnel-Fortschritt.
- [x] Luau-Syntaxcheck für 77 Source-/Testdateien, Rojo-7.8.1-Build nach `/tmp/ColossusHatch.rbxlx` mit 585.340 Bytes und `git diff --check`.
- [x] 220 Requires in Source/Tests auflösbar, davon 99 skriptrelative Requires; 14 Client-Module und 14 direkte Client-Init-Requires.
- [x] Telemetry-Static-Check: drei lokale Präfixe, sechs Funnel-Schritte, 120-s-FTUE, JSON-Ausgabe, First-Event-Guards, sensitive Felder blockiert und keine externen Aufrufe.
- [x] Alle bisherigen Interaktions-, Layout-, Modal-, Rebirth-, Pet-Index-, Leaderboard-, Juice-, Pooling-, Evolutions-, Join-Intro-, Cross-Platform- und Trait-Prüfungen bestanden; `docs/GDD.md` blieb unverändert.
- [x] Vollständiges Diff-Review und Secret-Scan über alle 21 geänderten/neuen CH-039-Dateien ohne Befund.
- [ ] Roblox-Studio-Logprüfung für Neuer-Spieler-FTUE innerhalb/außerhalb von 120 Sekunden, Rejoin sowie Log-Volumen und Performance mit 1/2/4/8 Spielern; in der Linux-Sandbox nicht verfügbar.

## Verifikation Main-HUD Simulator-Stil

- [x] Owner-Umfang auf das Main-HUD begrenzt: Coins, Boss-HP/Schicht, ActionDock, Einstellungen und Toasts; alle anderen Client-Menüs bleiben unverändert.
- [x] Eigenständige COLOSSUS-HATCH-Palette mit Navy-Panels, off-white Rahmen, `AccentHeader`, Akzent-Buttons, Textkonturen und prozeduralem `CoinBadge` umgesetzt.
- [x] HP-Verlauf folgt weiterhin Cyan/Gold/Rot; Toasts blenden Panel, Rahmen, Kopfleiste, Text und Textkontur gemeinsam ein und aus.
- [x] Öffentliche Store-Beschreibung und Vorschaubild von Simulator GUI Pack nur als Stilreferenz ausgewertet; keine Pack-Dateien, Decals, Skripte, exakten Layouts oder Runtime-Asset-IDs übernommen.
- [x] 148 Standalone-Tests, Syntaxprüfung für 83 Luau-Dateien und 291 Requires ohne fehlende Ziele erfolgreich.
- [x] Statische HUD-Prüfung für Stil-Helper, bestehende Events, Schichtanzeige, fehlende Pack-Runtime-ID und Client-Scope bestanden; Merge-/Export-Validierung ebenfalls grün.
- [x] Rojo-Build erfolgreich mit 705.305 Bytes und `git diff --check` ohne Befund.
- [ ] Roblox-Studio-Sichtprüfung auf Desktop, Mobile und Gamepad: Lesbarkeit, Coin-Badge, HP-/Schichtanzeige, ActionDock, Einstellungen, Toast-Fades, kompaktes HUD und unveränderte Turret-Sicht.

## Verifikation gemeinsames 3/4-Stationslayout

- [x] Owner-Entscheid „Gemeinsames Layout“ umgesetzt: fünf Service-Stationen auf einem 3/4-Kreis mit 90 Studs Radius um Z = 20; der Viertelkreis zwischen 225° und 315° bleibt zum Ei nach −Z frei.
- [x] Leaderboard vorn rechts, Fusion rechts, Marktplatz hinten, Rebirth links und IndexWall vorn links; `StationLayoutMath` berechnet Kreis- und Spieler-Origins testbar.
- [x] Acht Spieler-Stationen auf angepassten Reihen Z = −130, −90, 5 und 85 verteilt; alter RowSpacing-/CenterZ-Fallback bleibt getestet.
- [x] Fünf neue `StationLayoutMath`-Tests für Ringpositionen, Ei-Sektor, Spieler-Reihen, Legacy-Fallback und Plattformgrenzen registriert; Gesamtstand 153 Tests.
- [x] Orientierte Grundrissprüfung einschließlich IndexWall-Konsole: keine Überschneidungen, 4,99 Studs minimaler Service-/Spieler-Abstand, 57,39 Studs minimaler Service-Abstand und 2,98 Studs zwischen benachbarten Spieler-Stationen.
- [x] Maximaler tatsächlicher Flächenradius 170,45 Studs bei 180 Studs Plattformradius; alle aktuellen Positionshinweise und der Marktplatz-Wegweiser aktualisiert, historische Sprint-Dokumente und `docs/GDD.prev.md` unverändert.
- [x] 85 Luau-Dateien syntaxgeprüft, 296 Requires ohne fehlende Ziele, gezielter Analyzer und Merge-/Export-Validierung erfolgreich; Rojo-Build mit 711.753 Bytes.
- [ ] Roblox-Studio-Abnahme mit 1/2/4/8 Spielern: Kreiswirkung, freier Ei-Blick, Laufwege, Prompt-Erreichbarkeit, Sichtlinien, Pet-Tooltips sowie Turret- und Projektile-Verhalten an allen Stationen.

# Leaderboards v1 — GDD 3.8 und Slice-Defaults

Dieses Dokument ergänzt `docs/GDD.md` um die technische Umsetzung der in Abschnitt 3.8 geforderten **Damage- & Hatch-Leaderboards**. Die drei Kategorien stammen aus dem GDD; Position, Aktualisierungsintervall, Tie-Breaker und die genaue Session-Abgrenzung sind dokumentierte Slice-Defaults.

## Kategorien und Datenquellen

| Tafel | Wert | Datenquelle und Reset |
| --- | --- | --- |
| **Top Boss Damage** | Tatsächlich verursachter Boss-Schaden in der aktuellen Server-Session | Flüchtige Server-Session, kein DataStore-Feld |
| **Total Hatches** | Lebenslange berechtigte Hatch-Rewards | Persistentes `totalHatches`; bleibt bei Rebirth erhalten |
| **Highest Egg Tier** | Höchster jemals gehatchter Egg-Tier | Persistentes `highestEggTier`; bleibt bei Rebirth erhalten |

Für die Session-Tafel zählen Kanonen- und Pet-Schaden einschließlich tatsächlicher Splitter-/Volt-Sekundärschaden. Ausschlaggebend ist jeweils der vom Server mit `BossMath.damageLayer` bestätigte `dealt`-Wert, niemals eine Client-Angabe oder der rechnerische Rohschaden vor HP-Begrenzung. Die Session-Werte bleiben bei einem Rejoin im selben Serverprozess erhalten und werden bei Rebirth nicht gelöscht. Ein Serverneustart setzt sie zurück. Es werden nur aktuell verbundene Spieler mit einem Wert größer als 0 angezeigt.

## Ranking und Aktualisierung

- Maximal **8 Einträge pro Tafel** (`GameConfig.Leaderboards.MaxEntries`).
- Absteigend nach dem jeweiligen Hauptwert. Bei Gleichstand entscheiden die dokumentierten Sekundärwerte, danach `DisplayName` aufsteigend und schließlich die `userId` aufsteigend.
- Damage-Gleichstand: `totalHatches` absteigend.
- Hatch-Gleichstand: `highestEggTier` absteigend.
- Tier-Gleichstand: `totalHatches` absteigend.
- Änderungen werden mit einer Dirty-Flag höchstens alle **0,5 Sekunden** gebündelt (`RefreshInterval`). `RequestLeaderboards` liefert zusätzlich jederzeit einen frischen Snapshot auf Abruf.
- `LeaderboardMath.rank` filtert ungültige oder nicht positive Werte, verändert die Eingabe nicht und sortiert deterministisch. Die Unit-Tests decken Wertreihenfolge, Limits, Tie-Breaker und ungültige Eingaben ab.

## Native Tafeln und einzeilige Einträge

- Eine passive `Leaderboard`-Station bei `GameConfig.Leaderboards.Position = { X = 55, Y = 0, Z = 65 }` mit `RotationY = 180` im Hauptinsel-Layout **v7**, um 10 Studs zur Mitte gerückt. Es gibt bewusst keinen Interaktions-Prompt.
- Die Basis misst **54 × 1 × 26 Studs**; Treppen, Geländer, Podest und Interaktionsfläche bilden einen **54 × 38 Studs** großen Full-Footprint bei Zentrum **Z = 71**. `DamageBoard`, `HatchBoard` und `TierBoard` messen jeweils **15 × 16 Studs**, ihre leuchtenden Signs **14,2 × 15,2 Studs**. Die Station besitzt zusätzlich Steinplattform, Treppen, Geländer, Sign, Crown und ein dreiteiliges Podest.
- Jede der drei SurfaceGuis verwendet **`SizingMode = FixedSize` und CanvasSize = 512 × 512**. Die gegenüber 2048 × 2048 reduzierte Pixeldichte vergrößert die Welttext-Darstellung statt sie winzig zu rendern. `LightInfluence = 0` macht die Schrift unabhängig von der Weltbeleuchtung, `ZOffset = 1` reduziert Z-Fighting und `AlwaysOnTop = false` erhält die normale geometrische Okklusion. Titel und Listen verwenden weiße Schrift mit vollständig deckender Navy-Kontur und `ZIndex = 2`. `DamageBoardList`, `HatchBoardList` und `TierBoardList` verwenden `TextScaled = true` und ausdrücklich **`TextWrapped = false`**. Dadurch erzeugt Roblox keinen automatischen Zeilenumbruch mehr.
- `LeaderboardMath.formatEntries` verbindet die Einträge mit genau **einem expliziten `\n` pro Eintrag**. Auch CR/LF-Zeichen in einem DisplayName werden zu Leerzeichen normalisiert, damit ein Datensatz niemals ungeplant auf mehrere Zeilen verteilt wird. Leere Listen zeigen weiterhin **„No entries yet“** in einer Zeile.
- `LeaderboardService` erstellt den gemeinsamen, öffentlichen Ranking-Snapshot. `LeaderboardClient` aktualisiert daraus ausschließlich die lokalen Textlabels über die Shared-Formatierung; das Ranking verwendet die vollen Serverwerte. Es gibt keine Client-seitige Schadens- oder Hatch-Berechnung.
- Statisches JSON-Modell und `AssetFactory.createLeaderboard` verwenden dieselben Maße und Text-Eigenschaften. `scripts/validate_leaderboard_display.py` prüft Generator, Fallback, Footprint, Formatierung und nach dem Rojo-Build auch die tatsächlich serialisierten SurfaceGuis und Textlabels.

## Layout-Abstand

Die Station überdeckt keine Spielerformation, andere Service-Station, Main Structure oder Nature-Deko. Der kleinste Service-/Spielerabstand beträgt **41,524774 Studs** zwischen **Rebirth und `Player_7_Slot_6`**, der kleinste Service-/Service-Abstand **12 Studs** zwischen Fusion und Marketplace und der kleinste Service-/Nature-Abstand **2,950000 Studs** zwischen Fusion und Bush_West. Verschiedene Spieler bleiben mindestens **9,994415 Studs** getrennt; der maximale Service-/Spieleradius beträgt **165,604952 Studs** bei 180 Studs Plattformradius.

## Persistenz und Verifikation

Die Session-Schadenstabelle liegt ausschließlich in `LeaderboardService` und erzeugt keine Schema-Erweiterung. `totalHatches` und `highestEggTier` verwenden die vorhandenen Felder des **DataStore-Schemas v9** und den vorhandenen Save-Prozess.

> **Historischer Messstand vor dem Live-QA-Fix-Paket:** Die folgenden globalen Gesamtwerte bleiben unverändert als Verlauf erhalten. Aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md).

Damals lokal verifiziert: **336 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 3.040 erlaubten Warnungen, StyLua und **517 Requires ohne fehlende Referenz**. Der Rojo-Build umfasste **11.967.835 Bytes**; `LEADERBOARD_DISPLAY_OK width=54 depth=38 panel=15x16 canvas=512 wrapped=false explicit_lines=true built=true` und `MAIN_LAYOUT_OK ... primary_parts=7 layout_version=7 rotations=verified built=true` bestätigten den gebauten Stand.

Gezielte Studio-QA über MCP ist teilweise erfolgt; statische Prüfungen ersetzen die vollständige visuelle Abnahme nicht. Diese umfasst Lesbarkeit, Blickwinkel, lange DisplayNames, volle Acht-Einträge-Listen und Aktualisierungssichtbarkeit in Roblox Studio. Physische Geräte sowie echte 1/2/4/8-Spieler-Tests für Ranking, Disconnect/Rejoin, Remote-Spam und Gleichstände bleiben offen.

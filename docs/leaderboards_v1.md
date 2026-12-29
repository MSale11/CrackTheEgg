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

- Eine passive `Leaderboard`-Station bei `GameConfig.Leaderboards.Position = { X = 42.43, Y = 0, Z = -17.43 }` am rechten vorderen Ende des 3/4-Service-Kreises. Es gibt bewusst keinen Interaktions-Prompt.
- Die Station ist jetzt **60 × 8 Studs** groß statt bisher 48 × 8 Studs. `DamageBoard`, `HatchBoard` und `TierBoard` messen jeweils **19 × 18 Studs** statt 15,2 × 12 Studs; ihre sichtbare Panel-Fläche ist damit um **87,5 %** größer. Die leuchtenden Signs messen **18,2 × 17,2 Studs**.
- Jede der drei SurfaceGuis verwendet **`SizingMode = FixedSize` und CanvasSize = 512 × 512**. Die gegenüber 2048 × 2048 reduzierte Pixeldichte vergrößert die Welttext-Darstellung statt sie winzig zu rendern. `LightInfluence = 0` macht die Schrift unabhängig von der Weltbeleuchtung, `ZOffset = 1` reduziert Z-Fighting und `AlwaysOnTop = false` erhält die normale geometrische Okklusion. Titel und Listen verwenden weiße Schrift mit vollständig deckender Navy-Kontur und `ZIndex = 2`. `DamageBoardList`, `HatchBoardList` und `TierBoardList` verwenden `TextScaled = true` und ausdrücklich **`TextWrapped = false`**. Dadurch erzeugt Roblox keinen automatischen Zeilenumbruch mehr.
- `LeaderboardMath.formatEntries` verbindet die Einträge mit genau **einem expliziten `\n` pro Eintrag**. Auch CR/LF-Zeichen in einem DisplayName werden zu Leerzeichen normalisiert, damit ein Datensatz niemals ungeplant auf mehrere Zeilen verteilt wird. Leere Listen zeigen weiterhin **„Noch keine Einträge“** in einer Zeile.
- `LeaderboardService` erstellt den gemeinsamen, öffentlichen Ranking-Snapshot. `LeaderboardClient` aktualisiert daraus ausschließlich die lokalen Textlabels über die Shared-Formatierung; das Ranking verwendet die vollen Serverwerte. Es gibt keine Client-seitige Schadens- oder Hatch-Berechnung.
- Statisches JSON-Modell und `AssetFactory.createLeaderboard` verwenden dieselben Maße und Text-Eigenschaften. `scripts/validate_leaderboard_display.py` prüft Generator, Fallback, Footprint, Formatierung und nach dem Rojo-Build auch die tatsächlich serialisierten SurfaceGuis und Textlabels.

## Layout-Abstand

Die vergrößerte Station überdeckt keine Spielerformation, andere Service-Station oder Nature-Deko. Der kleinste Service-/Spielerabstand beträgt jetzt **2,491070 Studs** zwischen **Leaderboard und `Player_5_Slot_8`**. Eine Breite von 66 Studs wurde verworfen, weil sie diesen Sockel überdecken würde. Die übrigen Minima bleiben **8,417349 Studs** zwischen verschiedenen Spielern, **6,0760 Studs** zwischen Recycle und Rebirth sowie **2,60875 Studs** zu Nature-Deko; der maximale Flächenradius bleibt **167,768994 Studs** bei 180 Studs Plattformradius.

## Persistenz und Verifikation

Die Session-Schadenstabelle liegt ausschließlich in `LeaderboardService` und erzeugt keine Schema-Erweiterung. `totalHatches` und `highestEggTier` verwenden die vorhandenen Felder des **DataStore-Schemas v7** und den vorhandenen Save-Prozess.

Aktuell lokal verifiziert: **301 Standalone-Tests**, **135 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei 2.971 erlaubten Warnungen, StyLua und **499 Requires ohne fehlende Referenz**. Der Rojo-Build umfasst **11.338.494 Bytes**; `LEADERBOARD_DISPLAY_OK width=60 depth=8 panel=19x18 canvas=512 wrapped=false explicit_lines=true built=true` bestätigt den gebauten Stand.

Offen bleiben der echte Roblox-Studio-Test für Lesbarkeit, Blickwinkel, lange DisplayNames, volle Acht-Einträge-Listen und Aktualisierungssichtbarkeit sowie 1/2/4/8-Spieler-Tests für Ranking, Disconnect/Rejoin, Remote-Spam und Gleichstände. Die Linux-Sandbox ersetzt diese visuelle Abnahme nicht.

# Leaderboards v1 — GDD 3.8 und Slice-Defaults

Dieses Dokument ergänzt `docs/GDD.md` um die technische Umsetzung der in Abschnitt 3.8 geforderten **Damage- & Hatch-Leaderboards**. Die drei Kategorien stammen aus dem GDD; Position, Aktualisierungsintervall, Tie-Breaker und die genaue Session-Abgrenzung sind dokumentierte Slice-Defaults.

## Kategorien und Datenquellen

| Tafel | Wert | Datenquelle und Reset |
 | --- | --- | --- |
| **Top Boss Damage** | Tatsächlich verursachter Boss-Schaden in der aktuellen Server-Session | Flüchtige Server-Session, kein DataStore-Feld |
| **Total Hatches** | Lebenslange berechtigte Hatch-Rewards | Persistentes `totalHatches`; bleibt bei Rebirth erhalten |
| **Highest Egg Tier** | Höchster jemals gehatchter Egg-Tier | Persistentes `highestEggTier`; bleibt bei Rebirth erhalten |

Für die Session-Tafel zählen Kanonen-, Pet- und Receipt-Schaden einschließlich tatsächlicher Splitter-/Volt-Sekundärschaden. Ausschlaggebend ist jeweils der vom Server mit `BossMath.damageLayer` bestätigte `dealt`-Wert, niemals eine Client-Angabe oder der rechnerische Rohschaden vor HP-Begrenzung. Die Session-Werte bleiben bei einem Rejoin im selben Serverprozess erhalten und werden bei Rebirth nicht gelöscht. Ein Serverneustart setzt sie zurück. Es werden nur aktuell verbundene Spieler mit einem Wert größer als 0 angezeigt.

## Ranking und Aktualisierung

- Maximal **8 Einträge pro Tafel** (`GameConfig.Leaderboards.MaxEntries`).
- Absteigend nach dem jeweiligen Hauptwert. Bei Gleichstand entscheiden die dokumentierten Sekundärwerte, danach `DisplayName` aufsteigend und schließlich die `userId` aufsteigend.
- Damage-Gleichstand: `totalHatches` absteigend.
- Hatch-Gleichstand: `highestEggTier` absteigend.
- Tier-Gleichstand: `totalHatches` absteigend.
- Änderungen werden mit einer Dirty-Flag höchstens alle **0,5 Sekunden** gebündelt (`RefreshInterval`). `RequestLeaderboards` liefert zusätzlich jederzeit einen frischen Snapshot auf Abruf.
- `LeaderboardMath.rank` filtert ungültige oder nicht positive Werte, verändert die Eingabe nicht und sortiert deterministisch. Die Unit-Tests decken Wertreihenfolge, Limits, Tie-Breaker und ungültige Eingaben ab.

## Native Tafeln und Client

- Eine passive `Leaderboard`-Station bei `GameConfig.Leaderboards.Position = { X = 42.43, Y = 0, Z = -17.43 }` am rechten vorderen Ende des 3/4-Service-Kreises. Es gibt bewusst keinen Interaktions-Prompt.
- Drei große Panels: `DamageBoard`, `HatchBoard` und `TierBoard` mit eigenen SurfaceGuis und `DamageBoardList`, `HatchBoardList` sowie `TierBoardList`.
- `LeaderboardService` erstellt den gemeinsamen, öffentlichen Ranking-Snapshot. `LeaderboardClient` aktualisiert daraus ausschließlich die lokalen Textlabels und rundet nur die Anzeige; das Ranking verwendet die vollen Serverwerte. Es gibt keine Client-seitige Schadens- oder Hatch-Berechnung.
- Die gemeinsame orientierte Layout-Prüfung einzelner Turrets, Konsolen und Podeste ergibt **5,266229 Studs** minimalen Service-/Spielerabstand, **8,417349 Studs** zwischen verschiedenen Spielern, **6,0760 Studs** minimalen Abstand zwischen Service-Stationen (Recycle/Rebirth) und einen maximalen Flächenradius von **167,768994 Studs** bei 180 Studs Plattformradius. Jeder Spieler besitzt zehn Podeste auf einer lokalen 30 × 10 Studs Ellipse um seinen Turret; separate Spielerplattformen sind nicht erforderlich.

## Persistenz und offene Tests

Die Session-Schadenstabelle liegt ausschließlich in `LeaderboardService` und erzeugt keine Schema-Erweiterung. `totalHatches` und `highestEggTier` verwenden die vorhandenen Felder des DataStore-Schemas v6 und den vorhandenen Save-Prozess.

Offen bleiben der echte Roblox-Studio-Test für Lesbarkeit, Blickwinkel und Aktualisierungssichtbarkeit sowie 1/2/4/8-Spieler-Tests für Ranking, Disconnect/Rejoin, Remote-Spam und Gleichstände.

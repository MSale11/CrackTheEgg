# Combo-Rotation, Weakspots und Armor v1

Verbindliche Quelle ist [`GDD.md`](GDD.md), Abschnitt 28. Dieser Vertrag ersetzt für die aktuelle Runde die frühere konstante Boss-Rotation. DataStore **v7**, Rewards, Rarity, Fusion, Traits und die übrigen Server-Guards bleiben unverändert.

## 1. Owner-bestätigte Werte

| Wert | Verbindliche Regel |
| --- | --- |
| Basisrotation | **25°/s** = `math.rad(25)` ≈ 0,436332 Radiant/s |
| Spin pro Combo | **+8 %**, zielgerichtet `min(1 + 0.08 × Combo, 3.5)` |
| Damage pro Combo | **+12,5 %**, `min(1 + 0.125 × Combo, 3.5)` |
| Maximaler Multiplikator | **3,5×** für Spin und Damage |
| Reset | **3 Sekunden** ohne manuellen Weakspot-Treffer; bei genau 3 Sekunden ist die Combo abgelaufen |
| Glättung | `alpha = 1 - exp(-10 × deltaTime)`, danach `math.lerp(aktuell, ziel, alpha)` |
| Speed-Trails | strikt über **1,2× Spin**, nur am aktiven Layer |
| Combo-Audio-Loop | weiterhin ab tatsächlichem **2,0× Spin** |

Bei Combo 14 betragen die Zielwerte **2,12× Spin** und **2,75× Damage**. Das HUD rundet auf eine Nachkommastelle und zeigt daher **2,1× SPIN** und **2,8× DMG**. Die Werte aus dem Referenzscreenshot waren Beispiele; die oben bestätigten Formeln sind maßgeblich.

## 2. Combo-Aufbau und Damage-Scope

- Ausschließlich **manuelle Cannon-Treffer auf einen der fünf aktiven Weakspots** erhöhen die persönliche Combo und refreshen ihren Timer. Der Server nimmt den kürzesten Abstand zu allen aktiven replizierten Positionen und validiert das Ziel in `recordShot` erneut; der Trefferadius skaliert mit dem jeweiligen Layer.
- **Aktive Armor-Platten haben Vorrang vor Weakspot- und Layer-Treffern.** Ein regelkonformer Cannon-Treffer auf eine der comboabhängig aktivierten `ArmorPlate_1`–`ArmorPlate_8` wird in `recordArmorBlock` erneut serverseitig validiert, verursacht **0 Schaden**, zeigt `BLOCKED` und löscht die persönliche Combo. Pet-Schüsse und Reward-Berechnung bleiben unverändert.
- Der treffende Weakspot-Schuss erhöht die Combo zuerst; der neue Multiplikator gilt bereits für diesen Schuss.
- **Alle manuellen Cannon-Schüsse** desselben Spielers erhalten während seiner aktiven Combo den Damage-Multiplikator, auch normale Ei-Treffer.
- **Auto-Schüsse** bauen keine Combo auf, refreshen keinen Timer und erhalten keinen Combo-Damage.
- **Pet-Schüsse** bauen keine Combo auf und erhalten keinen Combo-Damage. Der separate bisherige `WeakspotTeamCritBonus` bleibt als eigenständige Bestandsmechanik unverändert.
- Aufrufe mit `applyTeamTraits = false` sind ebenfalls vom Combo-Aufbau und Combo-Damage ausgenommen.
- Der Combo-Multiplikator ist multiplikativ mit den vorhandenen Weakspot-, Armor-Crack-, Rebirth-, Shatter- und Monetarisierungs-Multiplikatoren. Tatsächlich bestätigter `dealt`-Schaden fließt wie bisher in Leaderboard und Reward-Anteil ein.
- Die nominale DPS-Anzeige und der DPS-Tier-Cap enthalten diesen situativen Bonus nicht.

Die reinen Funktionen `ComboMath.canBuildCombo` und `ComboMath.canBenefitFromDamage` sichern diesen Scope. `CannonService` übergibt das serverseitig erkannte `automatic`-Flag an `HatchPoolService.recordShot`; der Client kann weder Combo noch Multiplikator übermitteln.

## 3. Persönliche Combo und gemeinsame Rotation

Jeder Spieler besitzt einen eigenen Server-Eintrag `{ count, lastHitAt }` im aktuellen Boss-Zyklus.

- `combo`, `comboDamageMultiplier` und `comboTimeRemaining` im `StateSnapshot` sind **persönlich**.
- `lobbyCombo` ist die höchste aktive Combo aller verbundenen Spieler.
- Die gemeinsame Zielgeschwindigkeit verwendet ausschließlich `lobbyCombo`.
- `comboSpinMultiplier` ist der geglättete tatsächliche Wert und wird zusätzlich als **`EggBoss:SetAttribute("ComboSpeedMult", value)`** repliziert.
- Verlässt ein Spieler den Server, wird sein Combo-Eintrag entfernt. Ein Layer-Wechsel löscht eine noch aktive Combo nicht; der normale 3-Sekunden-Timer läuft weiter. Finaler Hatch und neuer Zyklus leeren alle Combo-Einträge.

Dadurch profitiert kein anderer Spieler ungewollt vom persönlichen Damage-Bonus, während alle Clients dieselbe Ei-Rotation sehen.

## 4. Integration in die vorhandene Rotation

Es gibt weiterhin genau **ein** `RunService.Heartbeat:Connect(rotateBoss)` in `src/server/HatchPoolService.lua`. Die bisherige `rotateBoss`-Funktion wurde erweitert; es gibt kein paralleles Zweitskript und keinen zweiten Writer für denselben Modell-Pivot.

Pro Heartbeat:

1. abgelaufene Combos über die reine Mathematik ignorieren und `lobbyCombo` bestimmen,
2. Zielmultiplikator berechnen und den Ist-Wert mit `math.lerp` glätten,
3. `deltaTime` auf 0–0,25 Sekunden begrenzen,
4. den vorhandenen `bossRotation`-Winkel mit `Basis × Ist-Multiplikator` fortschreiben,
5. genau einmal `model:PivotTo(...)` mit dem gespeicherten `basePivot` ausführen,
6. den gerundeten Ist-Wert bei Änderung als `ComboSpeedMult` setzen und den vorhandenen gebündelten State-Broadcast anstoßen.

Layer, `ArmorPlate_1`–`ArmorPlate_8`, `WeakspotVisual_1`–`WeakspotVisual_5`, alle fünf `Boss_WeakspotAnchor`-Positionen und die `ComboSpeedSegment`-Ringe sind Kinder desselben Modells und über WeldConstraints mit der Schale verbunden. Sie rotieren dadurch automatisch mit. Es gibt keine separate Weakspot- oder Armor-Rotation.

## 5. Pet-Ziele im unteren Ei-Drittel

`BossMath.getPetTargetOffset` erzeugt den lokalen Pet-Ziel-Offset. Die Y-Komponente ist auf **−1/6 bis −1/2 der Layer-Höhe** begrenzt; alle Pet-Projektile zielen damit in das untere Ei-Drittel statt in den zentrierten Weakspot-Bereich. X-Streuung und positive Z-Tiefe bleiben erhalten. `PetCombatService` transformiert diesen Offset wie bisher mit dem aktuellen `layerCFrame`, sodass das Ziel der rotierenden Schale folgt.

## 5.1 Sichtbare Weakspots, Armor und Crit-Feedback

Jeder Layer erzeugt **fünf echte Weakspots** über vordere, hintere, obere und untere Schalenbereiche. `BossMath.getEllipsoidSurface` projiziert ihre Richtungsvektoren auf das Ellipsoid der tatsächlichen `ShellSize` und liefert die nach außen zeigenden Normalen für die tangentiale Ausrichtung. `WeakspotVisual_1`–`WeakspotVisual_5` sind mit **0,45 × 0,45 × 0,004 nativen Studs** halb so breit und deutlich dünner als zuvor. Ihre Träger sind vollständig transparent, sodass nur die prozeduralen goldenen SurfaceGui-Fadenkreuze sichtbar sind; `ZOffset = 0` und `AlwaysOnTop = false` bleiben erhalten. Träger und Anker sind gegen Mesh-Verdeckung um **0,02 native Studs** nach außen versetzt. Die Ei-Geometrie verdeckt Ringe auf der Rückseite. `WeakspotTimerRing` folgt lokal geglättet dem persönlichen Combo-Timer. `BossMath.getWeakspotRadius` berechnet den halbierten Trefferadius aus `WeakspotNativeRadius = 0.275 × LayerScale`.

Nach dem **zweiten Treffer** wird derselbe Weakspot global für **0,65 Sekunden** ausgeblendet. `WeakspotMath.recordHit` zählt pro Weakspot und Layer; `WeakspotMath.chooseRespawnDirection` wählt aus zwölf Directions eine andere freie Position mit maximalem Abstand zu anderen aktiven Weakspots und aktiven Armor-Platten. `AssetFactory.relocateWeakspot` bewegt Visual und Anker unter Berücksichtigung von Layer-Skalierung und Rotation, erneuert ihre Welds und reaktiviert sie anschließend mit Zähler 0. Layer-Wechsel und neue Eier initialisieren fünf frische Zähler. Während der Ausblendzeit repliziert `weakspotPositions` nur die verbleibenden **0–5 aktiven** Ziele; unsichtbare Ziele sind nicht raycast-fähig und werden serverseitig nicht als Weakspot akzeptiert.

Acht dunkelgraue Metallschuppen mit Nieten und gelb-schwarzen Warnstreifen sind vorbereitet. Aktiv sind **min(3 + höchste aktive Lobby-Combo, 8)**: bei Combo 0 also drei, ab Combo 5 acht. Nur aktive Platten sind sichtbar, raycast-fähig und in `target.armorPlates` enthalten. Sie sind mit **0,36 × 0,475 × 0,008 nativen Studs** halb so groß und flach eingelassen; der separate `ArmorPlateBevel` wurde entfernt. Der Client zeigt beim Anvisieren `ARMOR • BLOCKED`, entscheidet aber nicht über den Treffer. `CannonService` prüft die orientierte Platten-Box vor dem Layer und `recordArmorBlock` validiert sie nochmals. Bestätigte Weakspot-Treffer erzeugen über den vorhandenen Damage-Number-Pool ein goldenes **CRIT!** mit Tausendertrennung und orangefarbenem `CritBurst`; Armor-Blocks verwenden denselben Pool für **BLOCKED**. Es entstehen keine unbegrenzten Popup-Instanzen.

### 5.2 Spawn-Sperre für obere und untere Ei-Kappen

Weakspot- und Armor-Zentren dürfen seit der Owner-Rückmeldung nicht mehr in den oberen oder unteren **10 % der lokalen Ei-Höhe** spawnen. `GameConfig.Boss.SpawnCapExclusionFraction = 0.1` definiert die Sperre. Nach der Projektion auf das tatsächliche Ellipsoid gilt bei voller Ei-Höhe `H` und lokalem Zentrum `Y`: **|Y| ≥ H × (0,5 − 0,1) = 0,4 × H** liegt in einer gesperrten Kap. Erlaubt ist damit das mittlere 80-%-Band mit **|Y| < 0,4 × H**; die Grenze selbst gehört zur Sperre. Die Regel bezieht sich auf die lokalen Layer-Koordinaten und rotiert mit dem Ei, nicht auf einen festen Welt- oder Bildschirmbereich.

`BossMath.isInSpawnCap` prüft die projizierte Position und `BossMath.getSpawnSurface` liefert für ungültige oder kap-exkludierte Richtungen `nil`. Dieselbe Spawn-Projektion wird in `AssetFactory.surfaceFrame` für initiale Weakspots und sämtliche acht Armor-Platten, in `AssetFactory.relocateWeakspot` sowie im Projektor von `WeakspotMath.chooseRespawnDirection` verwendet. Dadurch sind Initialplacement und Respawns gleichermaßen abgesichert. Die zuvor betroffene Weakspot-Richtung 5 und Armor-Richtung 2 wurden durch freistehende Richtungen außerhalb der Kappen ersetzt; alle zwölf Weakspot- und acht Armor-Richtungen bleiben erhalten und werden gegen die importierte **2,5559523 × 3,2999997 × 2,5559518** sowie die Fallback-Geometrie **2,5 × 4,1 × 2,5** geprüft.

Nach drei fehlgeschlagenen Respawn-Versuchen wird nur eine weiterhin gültige aktuelle Position reaktiviert. Eine kap-exkludierte oder anderweitig ungültige Position bleibt dagegen ausgeblendet und wird mit `[HatchPool] Weakspot respawn failed; keeping cap-excluded or invalid position inactive` protokolliert. `tests/BossMath.spec.lua` prüft die exakte 10-%-Grenze, beide Pole, den Äquator und alle konfigurierten Richtungen; `tests/WeakspotMath.spec.lua` stellt sicher, dass Respawns obere und untere Kap-Kandidaten überspringen und bei ausschließlich ungültigen Kandidaten `nil` liefern. `scripts/validate_boss_visuals.py` rechnet dieselben Kappen und die bisherigen Mindestabstände in Source und Built-Place nach.

## 6. Glossy-Combo-HUD

`TurretClient` erweitert das vorhandene `TurretHud` um:

```text
COMBO x14  •  2.8x DMG  •  ⚡ 2.1x SPIN
COMBO TIMER  •  2.4s
```

- Kompakte Bottom-Pill mit `AnchorPoint = (0.5, 1)`, `Position = (0.5, 0, 0.96, 0)`, **42 % Breite und 68 Pixeln Höhe** statt des früheren großen DarkWindow-Kastens.
- Gold-Orange-Violett-`UIGradient`, hellgoldener **2,5-Pixel-UIStroke**, dunkler `ComboPanelBevel` und weiße FredokaOne-Schrift mit dunkler Kontur.
- Der gold-orange Timer-Balken liegt direkt unter der Combo-Zeile, besitzt elf feine Segment-Striche und enthält das Label **`COMBO TIMER` einschließlich Restsekunden** integriert statt als loses Label.
- `TextScaled`, `TextWrapped = false` und TextSize-Constraints verhindern umbrechende Combo-Zeilen. Der Timer-Balken und die Weakspot-Timer-Ringe interpolieren zwischen Server-Snapshots lokal weiter.
- Die Pill ist auch bei **Combo x0** sichtbar. Beim Betreten des Turrets bei aktivem Boss erscheint sie mit einem kurzen Back/Out-Pop-Tween und folgt weiterhin der Interface-Protection; bei x0 zeigt sie neutrale 1,0×-Werte und einen leeren Timer.

## 7. High-Speed-VFX

Jeder Ei-Layer besitzt einen prozeduralen `ParticleEmitter` namens `ComboSpeedTrails` und zwei Ringe aus je **24 `ComboSpeedSegment`-Parteien**. Nur der aktuelle Layer zeigt die Effects, nur während eines aktiven Bosses und strikt über **1,2× Spin**. Die goldenen Segmente rotieren mit dem Boss; die Partikel verwenden kurze Lifetime, abnehmende Size und steigende Transparency, ihre Rate folgt dem Spin. Es werden keine neuen Roblox-Asset-IDs erzeugt. Beim Abbremsen auf höchstens 1,2×, beim Layer-Wechsel und beim Hatch werden Emitter und Segmente deaktiviert. Die Segmente werden pro Layer einmal in `boss.speedSegments` gecacht, nicht in jedem Heartbeat neu gesucht. Der **Audio-Loop bleibt unabhängig davon bei 2,0×**.

## 8. Konfiguriertes Combo-Audio und Quellen

`GameConfig.Boss.Combo` enthält:

```lua
RotationSoundId = "rbxassetid://141268701"
PowerDownSoundId = "rbxassetid://162611968"
MaxPlaybackSpeed = 3.5
RotationSoundVolume = 0.18
PowerDownSoundVolume = 0.25
```

`TurretClient` erstellt jetzt die beiden Sound-Instanzen aus den vom Owner angehörten und ausgewählten IDs. Der **Engine Loop** startet ab 2,0× Spin und folgt mit `PlaybackSpeed` bis 3,5; **PowerDown** ertönt einmal beim Übergang der letzten Lobby-Combo auf 0. Die Lautstärken bleiben bei 0,18 beziehungsweise 0,25.

Die Herkunft und die Rechtehinweise beider Assets sind in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) dokumentiert: iiSiv beschreibt den Loop als selbst synthetisch erzeugt; FlyScript gibt seine Audio-Assets ausdrücklich auch für kommerzielle Nutzung unter Creative Commons frei, sofern kein Ausnahmevermerk vorliegt. **PowerDown enthält keinen solchen Vermerk.** Die tatsächliche Wiedergabe, der Loop-Übergang, Lautstärke, Clipping und Pitch müssen trotzdem noch in Roblox Studio und auf echten Geräten geprüft werden.

## 9. Remote-Vertrag

Die Remote-Anzahl bleibt **40: 24 Client→Server und 16 Server→Client**. Es gibt kein neues Remote und keine Client-Autorität. `StateSnapshot` enthält die fünf Combo-Pflichtfelder sowie diese Weakspot-Erweiterungen:

| Feld | Bedeutung |
| --- | --- |
| `combo` | persönliche aktive Combo, integer ≥ 0 |
| `lobbyCombo` | höchste aktive Lobby-Combo, integer ≥ 0 |
| `comboDamageMultiplier` | persönlicher Damage-Faktor, 1–3,5 |
| `comboSpinMultiplier` | geglätteter gemeinsamer Spin-Ist-Wert, 1–3,5 |
| `comboTimeRemaining` | persönliche Restzeit in Sekunden, ≥ 0 |
| `weakspotPositions` | optionale Liste mit **0–5 aktiven** Weakspot-`Vector3`-Positionen |
| `weakspotRadius` | Layer-skalierter Trefferadius für alle aktiven Positionen |

`weakspotPosition` bleibt als erste aktive Position für ältere Clients erhalten. Die Liste ist optional und wird durch `MinItems = 0` und `MaxItems = 5` validiert; leere und teilweise aktive Listen während Respawns sind ausdrücklich gültig. Armor-Geometrie wird nicht als Client-Trefferauthorität akzeptiert; aktive Platten werden serverseitig aus den Layer Parts gelesen und erneut geprüft.

`src/shared/RemoteSchemas.lua`, [`contracts/remotes_and_schemas.md`](../contracts/remotes_and_schemas.md), Server und Client sind synchron.

## 10. Tests und offene Abnahme

`tests/ComboMath.spec.lua` prüft Formeln, Caps, 3-Sekunden-Grenze, Refresh, Lobby-Maximum, Disconnect-Ausschluss, Timer, `math.lerp`, getrennte Trail-/Audio-Schwellen, PlaybackSpeed, Damage-Scope, HUD-Text und die Armor-Staffel 3–8. `tests/BossMath.spec.lua` prüft orientierte Armor-Boxen, First-Hit-Auswahl, den halbierten Layer-skalierten Weakspot-Radius sowie Ellipsoid-Oberflächenpunkte und ungültige Geometrie. `tests/WeakspotMath.spec.lua` sichert fünf Anfangszustände, den Respawn erst beim zweiten Treffer und die Auswahl einer anderen freien Direction mit Armor-Abstand. `tests/JuiceMath.spec.lua` sichert Crit- und Tausenderformatierung; `tests/RemoteSchemas.spec.lua` prüft leere, vier und fünf Positionen als gültig sowie sechs als ungültig.

`scripts/validate_combo_rotation.py` prüft weiterhin genau ein Rotations-Heartbeat und ein `PivotTo`, manuellen Damage-Scope, Pet-Ziele, HUD-/VFX-/Schema-Verdrahtung und Audio-IDs. `scripts/validate_boss_visuals.py` prüft zusätzlich Source und Built-Place auf fünf Weakspots mit Zwei-Treffer-Respawn, zwölf Richtungen, acht vorbereitete Armor-Platten mit 3–8 aktiven Stufen, Überschneidungsgrenzen, halb große flache Träger ohne Neon-/Bevel-Aufbau, 0-Schaden-Blocks mit Combo-Reset und erneuter Servervalidierung, `AlwaysOnTop = false`, WeldConstraints, Crit-/BLOCKED-Popups, Bottom-Combo-Pill mit sichtbarer x0-Anzeige und 1,2×-Trails. CI führt beide Validatoren vor und nach dem Rojo-Build aus.

Aktuell lokal verifiziert: **291 Standalone-Tests**, **132 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 0 Parse Errors** bei 2.881 erlaubten Warnungen, StyLua, **492 Requires ohne fehlende Referenz**, Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.290.842 Bytes**. `COMBO_ROTATION_OK ... built=true`, `BOSS_VISUALS_OK weakspots=5 armor_plates=3-8 respawn_hits=2 combo_zero_visible=true distributed=true half_size=true flat=true weakspot_lift=0.02 trail_threshold=1.2 audio_threshold=2 combo_bottom=true crit=true blocked=true cap_exclusion=0.1 built=true` sowie alle vorhandenen Built-Place-Validatoren sind grün.

Nicht durch Linux-Prüfungen ersetzbar sind die visuelle und akustische Abnahme in Roblox Studio, SurfaceGui-Okklusion auf der Ei-Rückseite, Weakspot-/Armor-Treffergefühl, Crit- und BLOCKED-Lesbarkeit, Partikel-Dichte, Instance Count und Performance, Combo-Pill-Textmetriken auf Desktop/Mobile/Gamepad sowie echte 1/2/4/8-Spieler-Läufe mit Combo-Reset, Armor-Block, Layer-Wechsel und Disconnect.

Lokaler Build:

```bash
rojo build default.project.json -o ColossusHatch.rbxlx
```

# Combo-Rotation, Weakspots und Armor v1

Verbindliche Quelle ist [`GDD.md`](GDD.md), Abschnitte 28, 31, 32 und 41. Dieser Vertrag ersetzt für die aktuelle Runde die frühere konstante Boss-Rotation. DataStore ist jetzt **v9**; die v9-Änderungen betreffen ausschließlich Reward-/Session-Stability. Rarity, Fusion, Traits, Balancing und die übrigen Server-Guards bleiben unverändert.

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

Jeder Layer erzeugt **fünf echte Weakspots** in der Äquator-Zone. Der finale Spawn verwendet einen Workspace-Raycast auf die tatsächliche Schale und übernimmt dessen Position und Normale; die Ellipsoid-Projektion dient nur noch der Kandidatenvorauswahl. `WeakspotVisual_1`–`WeakspotVisual_5` sind mit **0,6525 × 0,6525 × 0,004 nativen Studs** vor dem Layer-Scaling **45 % größer** als zuvor. Ihre Träger sind vollständig transparent, sodass nur die prozeduralen goldenen SurfaceGui-Fadenkreuze mit Füllung und Glow sichtbar sind; `ZOffset = 0` und `AlwaysOnTop = false` bleiben erhalten. Träger und Anker liegen **0,05 Welt-Studs** über der Raycast-Oberfläche. Die Ei-Geometrie verdeckt Ringe auf der Rückseite. `WeakspotTimerRing` folgt lokal geglättet dem persönlichen Combo-Timer, der separate innere `WeakspotLifetimeRing` der 8-Sekunden-Lebensdauer. `BossMath.getWeakspotRadius` berechnet den Trefferadius aus `WeakspotNativeRadius = 0.4 × LayerScale`.

Nach dem **zweiten Treffer oder nach 8 Sekunden** wird derselbe Weakspot global für **0,65 Sekunden** ausgeblendet. `WeakspotMath.recordHit` zählt pro Weakspot und Layer; `WeakspotMath.chooseRespawnDirection` wählt aus zwölf Directions eine andere freie Äquator-Position mit maximalem Abstand zu anderen aktiven Weakspots und aktiven Armor-Platten. `AssetFactory.relocateWeakspot` führt den finalen Raycast aus, bewegt Visual und Anker, erneuert ihre Welds und reaktiviert sie anschließend mit Zähler 0 und frischen 8 Sekunden. Layer-Wechsel und neue Eier initialisieren fünf frische Zähler und Countdowns. Während der Ausblendzeit repliziert `weakspotPositions` nur die verbleibenden **0–5 aktiven** Ziele; unsichtbare Ziele sind nicht raycast-fähig und werden serverseitig nicht als Weakspot akzeptiert.

Acht dunkelgraue Metallschuppen mit Nieten und gelb-schwarzen Warnstreifen sind vorbereitet. Aktiv sind **min(3 + höchste aktive Lobby-Combo, 8)** gültig ausgerichtete Platten: bei Combo 0 also drei, ab Combo 5 acht. Nur aktive Platten mit gültigem Oberflächen-Raycast sind sichtbar, raycast-fähig und in `target.armorPlates` enthalten. Ihre logischen Trefferboxen behalten **0,36 × 0,475 × 0,008 native Studs**; der separate `ArmorPlateBevel` wurde entfernt. Nach Scaling und World-Parenting richtet `AssetFactory.alignArmorPlates` dieselbe logische Platte über einen echten Shell-Raycast, dessen Position und Normale sowie **0,05 Welt-Studs Lift** aus. Das Placement-`CFrame` ändert sich dadurch bewusst; Size und Spielregeln bleiben unverändert, und der Server-Target liest genau diesen aktualisierten Frame. Armor behält seine separate 10-%-Kappensperre statt der Weakspot-Äquatorzone. Die `ArmorGui` erhält Gold-Weiß-Glow, 6-/3-px-Rahmen, eine 1,45× UI-Präsentation, Pop/Puls und weißen Hit-Flash. Diese Grafik skaliert ausschließlich über verschachtelte `UIScale`-Instanzen; der Animationspfad verändert weder `Size`, `CFrame` noch `CanQuery`. Der Client zeigt beim Anvisieren `ARMOR • BLOCKED`, entscheidet aber nicht über den Treffer. `CannonService` prüft die orientierte Platten-Box vor dem Layer und `recordArmorBlock` validiert sie nochmals. Bestätigte Weakspot-Treffer erzeugen über den vorhandenen Damage-Number-Pool ein goldenes **CRIT!** mit Tausendertrennung und orangefarbenem `CritBurst`; Armor-Blocks verwenden denselben Pool für **BLOCKED**. Es entstehen keine unbegrenzten Popup-Instanzen.

### 5.2 Spawn-Sperren für Weakspots und Armor

Weakspot-Zentren liegen ausschließlich bei **25–75 % der lokalen Ei-Höhe**. Bei voller Höhe `H` und lokalem Zentrum `Y` gilt **|Y| ≤ 0,25 × H**. `BossMath.isOutsideWeakspotEquator` und `BossMath.getWeakspotSpawnSurface` prüfen diese Zone bei der Kandidatenvorauswahl; der tatsächliche Raycast-Treffer wird in `AssetFactory.raycastWeakspotSurface` nochmals dagegen geprüft. Die Regel bezieht sich auf die lokalen Layer-Koordinaten und rotiert mit dem Ei.

Armor behält separat die zuvor vereinbarte Sperre der oberen und unteren **10 %**. `GameConfig.Boss.SpawnCapExclusionFraction = 0.1`, `BossMath.isInSpawnCap`, `BossMath.getSpawnSurface` und `AssetFactory.surfaceFrame` gelten nur noch für die acht Armor-Platten. Alle zwölf Weakspot- und acht Armor-Richtungen werden gegen die importierte **2,5559523 × 3,2999997 × 2,5559518** sowie die Fallback-Geometrie **2,5 × 4,1 × 2,5** geprüft.

Nach drei fehlgeschlagenen Respawn-Versuchen wird die aktuelle Position nur nach einem erneuten erfolgreichen Oberflächen-Raycast reaktiviert. Eine äquator-exkludierte oder anderweitig ungültige Position bleibt ausgeblendet und wird mit `[HatchPool] Weakspot respawn failed; keeping equator-excluded or invalid position inactive` protokolliert. `tests/BossMath.spec.lua` prüft die exakten Höhengrenzen und alle konfigurierten Richtungen; `tests/WeakspotMath.spec.lua` stellt sicher, dass Respawns Kandidaten außerhalb der Äquator-Zone überspringen und bei ausschließlich ungültigen Kandidaten `nil` liefern. `scripts/validate_boss_visuals.py` und `scripts/validate_weakspot_presentation.py` prüfen die Geometrie und Mindestabstände in Source und Built-Place.

### 5.3 Aktuelle Weakspot-Präsentation, Raycast und 8-Sekunden-Timer

Dieser Abschnitt bündelt die aktuellen Weakspot-Details aus den Abschnitten 5.1 und 5.2. Armor behält seine zuvor dokumentierte Geometrie und die separate 10-%-Kappensperre.

- **Optik und Größe:** `WeakspotVisualScale = 1.45` und `WeakspotNativeRadius = 0.4` vergrößern Sicht- und Trefferdurchmesser um 45 %. Die native Trägergröße beträgt 0,6525 × 0,6525 × 0,004 Studs. Ringe verwenden 4–6 px, Fadenkreuze 5 px. Eine runde Goldfüllung mit **0,65 Transparency**, konzentrische Glow-Ebenen in **Color3.fromRGB(255, 235, 110)** und ein heller Core-Glow ersetzen die dünne Linienoptik. `AlwaysOnTop = false` bleibt verbindlich.
- **Höhenzone und Raycast:** `WeakspotEquatorHalfBandFraction = 0.25` erlaubt ausschließlich **25–75 % der lokalen Ei-Höhe** (**|Y| ≤ 0,25 × Gesamthöhe**). Nach dem Scaling und Workspace-Parenting startet ein Include-Raycast außerhalb der Shell Richtung Mittelpunkt. Verwendet werden die echte `RaycastResult.Position` und `RaycastResult.Normal`, **0,05 Welt-Studs** Lift und exakt `CFrame.lookAt(hitPos + hitNormal * 0.05, hitPos + hitNormal)`. Dieselbe Prüfung gilt für Relocations; die Ellipsoid-Projektion dient nur noch der Kandidatenvorauswahl.
- **Lebensdauer:** `WeakspotLifetime = 8` läuft nur auf dem aktiven Layer. Der erste Treffer setzt die Zeit nicht zurück; der zweite Treffer oder 0 Sekunden starten den bekannten 0,65-Sekunden-Respawn. Layer-Aktivierung und erfolgreicher Respawn setzen auf frische 8 Sekunden. `weakspotTimesRemaining` repliziert fest fünf Werte zwischen 0 und 8; der neue innere `WeakspotLifetimeRing` interpoliert sie klientseitig. Der äußere Combo-Timer bleibt separat.
- **Animationen:** Spawn verwendet Back/Out über 0,35 Sekunden ab 5 % Größe. Ein klientseitiges UIScale pulsiert mit 3,5 % bei 3 rad/s. Treffer blitzen über eine weiße Ebene auf und skalieren über 0,18 Sekunden auf das 1,35-Fache; der erste Treffer kehrt über 0,22 Sekunden zurück. Der Server sperrt den zweiten Treffer sofort logisch, während die Optik ausblendet und das vorhandene CRIT!-Popup erscheint.

Details und offene Roblox-Raycast-/Geräte-QA stehen in [`weakspot_presentation_v1.md`](weakspot_presentation_v1.md). `scripts/validate_weakspot_presentation.py` prüft diese Verträge in Source und Built-Place.

### 5.4 Aktuelle Armor-Präsentation

Die Armor-Platten erhalten die grafische Weakspot-Feedbacksprache, aber kein Weakspot-Fadenkreuz und keinen Lifetime-Timer. `ArmorPresentationScale = 1.45` vergrößert ausschließlich die GUI. Drei Glow-Ebenen in **255/235/110**, ein 6-px-Goldrahmen, ein 3-px-Innenrahmen, Armor-Core, Nieten und Hazard-Stripes bleiben als eigene Armor-Optik erhalten. Der Spawn-Pop dauert **0,35 Sekunden**, der klientseitige Puls verwendet **0,035 Amplitude bei 3 rad/s**. Ein bestätigter Block erzeugt einen **0,18-sekündigen** Hit auf **1,35×**, einen weißen Flash und eine **0,22-sekündige** Rückführung.

`ArmorPresentationScale` und `ArmorPulseScale` liegen auf verschachtelten Frames, damit Server-Tweens und Client-Puls sich nicht überschreiben. Der Animationspfad verändert keine logische Treffergeometrie; die einmalige Oberflächenplatzierung ist davon getrennt und bewegt sichtbares Part und Server-Trefferbox gemeinsam. `recordArmorBlock` erhält lediglich eine interne `Instance`-Referenz für den Flash; Remote-Schemas, 0 Schaden, BLOCKED und Combo-Reset bleiben unverändert. Details stehen in [`armor_presentation_v1.md`](armor_presentation_v1.md).

## 6. Glossy-Combo-HUD

`src/client/ComboHudClient.lua` besitzt ein eigenes **`ComboHudGui`** mit `ResetOnSpawn = false`, `IgnoreGuiInset = true`, `ZIndexBehavior = Sibling` und `DisplayOrder = 31`. `TurretClient` delegiert nur noch State, Sichtbarkeit und die öffentliche API an dieses Modul; Kamera, Crosshair, Eingabe und Combo-Audio bleiben dort. Das generische `UIStyleClient.styleTree`/`stylePanel` läuft nicht über das neue ScreenGui und überschreibt seine Farben oder Rahmen nicht mehr.

```text
COMBO x14 • 2.8x DMG • ⚡ 2.1x SPIN
COMBO TIMER • 2.4s
```

- **`ComboBar`:** Die Basisgröße bleibt `0.46 × 92 Pixel` mit Limits 340–640 × 78–104 Pixel, Hintergrund `Color3.fromRGB(42, 26, 66)`, `BorderSizePixel = 0`, `UICorner = 16` und `UIScale = 1`. Die Unterkante verwendet `AnchorPoint = (0.5, 1)` und `Position = (0.5, 0, 1, -28)`. Die Breite bleibt 46 % des ScreenGui mit Limits 340–640 Pixel. Die späteren Absolute-Fit-/`GetInsetArea`-Erweiterungen und `Fit*`-Diagnoseattribute sind entfernt. Der angedockte Studio **Asset Manager** überdeckte die Leiste nachweislich; nach dem Schließen war sie vollständig sichtbar. Untere angedockte Studio-Fenster müssen für die Sichtprüfung geschlossen oder seitlich verschoben werden.
- **Doppelter Goldrahmen:** `BgGradient` rotiert 90° von `#3B2954` zu `#221436`. `OuterGold` ist ein 3-Pixel-`UIStroke` in `#F7C948` mit Goldverlauf; `InnerBevel` besitzt 6 Pixel Innenabstand, Corner 13 und `InnerHighlight` mit 1,5 Pixel, 0,35 Transparency und `#FFF2B2`.
- **Layout:** Padding ist oben/unten 8 und links/rechts 14 Pixel; das zentrierte vertikale `UIListLayout` verwendet 6 Pixel Abstand. Padding und Layout liegen bewusst auf `InnerBevel`, damit Roblox den transparenten Overlay-Rahmen nicht selbst als Listeneintrag verschiebt. Stats und Timer bleiben dadurch zentriert und der Doppelrahmen bleibt über dem Inhalt liegen.
- **StatsLabel:** eine nicht umbrechende RichText-Zeile in FredokaOne mit abgesichertem GothamBlack-Fallback, `TextScaled = true`, 16–30 Pixel und dunkelblauer 3-Pixel-Kontur. `ComboMath.formatComboRichText` erzeugt exakt `<font color="#FFD84D">COMBO x%d</font>`, `#FFC93C` für DMG und `#FFE047` für SPIN; die Trennpunkte verwenden `#FFF3C4`.
- **Timer:** `TimerHolder` ist 26 Pixel hoch. `TimerTrack` verwendet 18 Pixel, `#1D1130`, einen runden Corner und einen 2-Pixel-Stroke in `#C9922A`. `ClipFrame.ClipsDescendants = true` clippt den runden `TimerFill`; dessen Gradient läuft von `#7C4DFF` über `#F59E0B` bei 0,55 zu `#FDE047`. `TicksOverlay` enthält **sieben** 2-Pixel-Ticks mit 0,72 Transparency. `TimerLabel` zeigt **`COMBO TIMER` einschließlich Restsekunden** in GothamBlack, `#FFF7D6` und dunkler 2-Pixel-Kontur.
- **Sparkles:** vier transparente `Frame`-Container an den Ecken enthalten jeweils vier sichtbare geometrische `SparkleRay`-Strahlen in `#FFF3B0` mit 0,15 Transparency. Vertikale, horizontale und diagonal rotierte Rechtecke bilden die Sterne ohne Font-Glyph, fehlendes Schriftzeichen, Asset-ID oder vorgetäuschtes importiertes Sprite.
- **Flüssiger Timer:** eine eigene `RunService.RenderStepped`-Verbindung berechnet die Restzeit weiter und glättet den Fortschrittswert über `ComboMath.smoothFraction` mit `SmoothingRate = 10`. Die Füllung wird als `UDim2.fromScale(comboDisplayProgress, 1)` innerhalb des ClipFrame gesetzt. Die vorhandenen `WeakspotGui`-/`WeakspotTimerRing`-Instanzen bleiben erhalten und folgen weiterhin der lokal weiterlaufenden Restzeit zwischen den Server-Snapshots.
- **Feedback:** Jeder Combo-Anstieg startet einen Hit-Pop auf **1,08 in 0,07 Sekunden** und zurück auf **1,0 in 0,14 Sekunden** mit Quad/Out. Unter **25 % Restzeit** pulsiert der Track-Stroke sanft zwischen `#C9922A` und `#FF5E5E`.
- **Sichtbarkeit:** `ComboMath.shouldShowHud` verlangt Combo > 0, Restzeit > 0, Turret-Sitz, aktiven Boss, kein Interface-Protection-Suspend und sichtbare HUD-Freigabe. Bei **Combo x0 oder Timer 0** skaliert die Leiste in 0,12 Sekunden auf 0,85 und wird danach ausgeblendet; beim erneuten aktiven Combo erscheint sie mit einem 0,18-Sekunden-Back/Out-Tween. Generation-Tokens verwerfen veraltete Tween-Callbacks. `TweenLifecycle` trennt abgeschlossene oder abgebrochene Tweens immer von ihrer Completed-Verbindung, entfernt sie identitätsbasiert aus dem Tracking und zerstört sie genau einmal; die Versionsprüfung steuert nur noch den fachlichen Follow-up-Callback.

Die wiederverwendbare Client-API verändert keine Server-Autorität:

```lua
ComboHudClient.updateCombo(combo, dmgMult, spinMult, timeLeft, maxTime)
```

`TurretClient.updateCombo` delegiert dieselben fünf Argumente. `maxTime` steuert nur die lokale Timer-Darstellung; Combo-Aufbau, Damage, Rotation und State-Replikation bleiben ausschließlich serverseitig.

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
| `weakspotTimesRemaining` | optionale feste Liste mit **5 Restzeiten** in Indexreihenfolge, jeweils **0–8 Sekunden**; 0 bei inaktiven Zielen |
| `weakspotRadius` | Layer-skalierter Trefferadius für alle aktiven Positionen |

`weakspotPosition` bleibt als erste aktive Position für ältere Clients erhalten. Die Liste ist optional und wird durch `MinItems = 0` und `MaxItems = 5` validiert; leere und teilweise aktive Listen während Respawns sind ausdrücklich gültig. Armor-Geometrie wird nicht als Client-Trefferauthorität akzeptiert; aktive Platten werden serverseitig aus den Layer Parts gelesen und erneut geprüft.

`src/shared/RemoteSchemas.lua`, [`contracts/remotes_and_schemas.md`](../contracts/remotes_and_schemas.md), Server und Client sind synchron.

## 10. Tests und offene Abnahme

`tests/ComboMath.spec.lua` prüft Formeln, Caps, 3-Sekunden-Grenze, Refresh, Lobby-Maximum, Disconnect-Ausschluss, Timer, `math.lerp`, getrennte Trail-/Audio-Schwellen, PlaybackSpeed, Damage-Scope, Plain-/RichText-HUD, optionale Timer-Dauer, Fraction-Smoothing ohne Overshoot, Sichtbarkeit bei Combo/Restzeit 0 sowie die Armor-Staffel 3–8. `tests/BossMath.spec.lua` prüft orientierte Armor-Boxen, First-Hit-Auswahl, den um 45 % vergrößerten Layer-skalierten Weakspot-Radius sowie Ellipsoid-Oberflächenpunkte und ungültige Geometrie. `tests/WeakspotMath.spec.lua` sichert fünf Anfangszustände, den Respawn erst beim zweiten Treffer und die Auswahl einer anderen freien Direction mit Armor-Abstand. `tests/WeakspotVisualMath.spec.lua` prüft zusätzlich die Armor-Präsentationswerte gegen die Weakspot-Feedbackwerte. `tests/JuiceMath.spec.lua` sichert Crit- und Tausenderformatierung; `tests/RemoteSchemas.spec.lua` prüft leere, vier und fünf Positionen als gültig sowie sechs als ungültig.

`scripts/validate_combo_rotation.py` prüft weiterhin genau ein Rotations-Heartbeat und ein `PivotTo`, manuellen Damage-Scope, Pet-Ziele, HUD-/VFX-/Schema-Verdrahtung und Audio-IDs. `scripts/validate_combo_hud.py` sichert in Source und Built-Place die `ComboHudGui`/`ComboBar`-Hierarchie, exakte Geometrie und Farben, RichText, ClipFrame, sieben Ticks, vier prozedurale Sparkles, RenderStepped-Smoothing, Hit-Pop, Low-Time-Warnung, öffentliche API, die einfache Bottom-Anchor-Position, Frame-Guard und das Ausblenden bei Combo/Restzeit 0. `scripts/validate_boss_visuals.py` prüft zusätzlich fünf Weakspots mit Zwei-Treffer-Respawn, zwölf Richtungen, acht vorbereitete Armor-Platten mit 3–8 aktiven Stufen, Überschneidungsgrenzen, flache Träger ohne Neon-/Bevel-Aufbau, 0-Schaden-Blocks mit Combo-Reset und erneuter Servervalidierung, `AlwaysOnTop = false`, WeldConstraints, Crit-/BLOCKED-Popups, `combo_zero_hidden=true` und 1,2×-Trails. Derselbe Validator sichert Armor-Glow, Presentation-/Pulse-Scales, Pop/Hit-Verdrahtung und verbietet Geometrie-Mutationen im Präsentationspfad. Separat prüft er den Armor-Raycast nach World-Parenting, die eigene 10-%-Kappe, Normalen-/0,05-Lift-Ausrichtung, Weld-Erneuerung, unveränderte Size, Server-Target-Folge und den Fail-safe; die Zusatzzeile lautet `ARMOR_PRESENTATION_OK ... hitbox_size_unchanged=true surface_raycast=true armor_lift=0.05 fail_safe=true`. CI führt alle drei Validatoren vor und nach dem Rojo-Build aus.

> **Historischer Messstand vor dem Live-QA-Fix-Paket:** Die folgenden globalen Gesamtwerte bleiben unverändert als Verlauf erhalten. Aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md); themenspezifische Contract-Beschreibungen bleiben erhalten.

Damals lokal verifiziert: **336 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors** bei **3.040 erlaubten Warnungen** und **0 Parse Errors**, StyLua Exit `0`, **517 Requires ohne fehlende Referenz** (`282` script-relative / `235` shared / `21` client-init) und Remote-Wiring **40 Registry / 24 incoming / 24 Guards / 16 outgoing / 24 Client**. Der Rojo-Build umfasste **11.967.835 Bytes**. Alle **17 Source-Validatoren** und alle **16 place-fähigen Repository-Validatoren** waren grün; `validate_remote_wiring.py` blieb bewusst ein reiner Source-Validator. `COMBO_HUD_OK hierarchy=ComboHudGui/ComboBar rich_text=true clip_timer=true smooth=true hit_pop=true low_time=true zero_hidden=true api=true ticks=7 sparkles=4 procedural=true built=true`, `COMBO_ROTATION_OK ... manual_only=true pet_lower_third=true audio_ids=approved_non_pse built=true` und `BOSS_VISUALS_OK ... combo_zero_hidden=true ... built=true` bestätigten denselben Place wie die übrigen Reference-UI-, Inventory-/Auto-Turret-, English-, Leaderboard-, Boss-Egg-, GDD-Completion-, Cannon-Audio-, Music-, Weakspot-Presentation-, Armor-Presentation- und Animal-Scaling-Prüfungen.

Gezielte Studio-QA über MCP ist teilweise erfolgt. Die vollständige visuelle und akustische Abnahme in Roblox Studio umfasst weiterhin die sichtbare Bottom-Ausrichtung bei geschlossenem oder seitlich verschobenem Asset Manager, SurfaceGui-Okklusion auf der Ei-Rückseite, Weakspot-/Armor-Treffergefühl, Crit- und BLOCKED-Lesbarkeit, Partikel-Dichte, Instance Count und Performance, ComboBar-RichText, Clip-Timer, Ticks, Sparkles, Fade-/Hit-Pop und Low-Time-Warnung auf Desktop/Mobile/Gamepad. Statische Prüfungen ersetzen diese Abnahme nicht. Physische Geräte sowie echte 1/2/4/8-Spieler-Läufe mit Combo-Reset, Armor-Block, Layer-Wechsel und Disconnect bleiben offen.

Lokaler Build:

```bash
rojo build default.project.json -o ColossusHatch.rbxlx
```

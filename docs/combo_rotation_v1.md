# Combo-Rotation und Weakspot-Minigame v1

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
| High-Speed-Feedback | ab tatsächlichem **2,0× Spin** |

Bei Combo 14 betragen die Zielwerte **2,12× Spin** und **2,75× Damage**. Das HUD rundet auf eine Nachkommastelle und zeigt daher **2,1× SPIN** und **2,8× DMG**. Die Werte aus dem Referenzscreenshot waren Beispiele; die oben bestätigten Formeln sind maßgeblich.

## 2. Combo-Aufbau und Damage-Scope

- Ausschließlich **manuelle Cannon-Treffer auf den aktuellen Weakspot** erhöhen die persönliche Combo und refreshen ihren Timer.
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

Layer, Armor-Teile und `Boss_WeakspotAnchor` sind bereits Kinder desselben Modells und rotieren dadurch automatisch mit. Es gibt keine separate Weakspot- oder Armor-Rotation.

## 5. Pet-Ziele im unteren Ei-Drittel

`BossMath.getPetTargetOffset` erzeugt den lokalen Pet-Ziel-Offset. Die Y-Komponente ist auf **−1/6 bis −1/2 der Layer-Höhe** begrenzt; alle Pet-Projektile zielen damit in das untere Ei-Drittel statt in den zentrierten Weakspot-Bereich. X-Streuung und positive Z-Tiefe bleiben erhalten. `PetCombatService` transformiert diesen Offset wie bisher mit dem aktuellen `layerCFrame`, sodass das Ziel der rotierenden Schale folgt.

## 6. Glossy-Combo-HUD

`TurretClient` erweitert das vorhandene `TurretHud` um:

```text
COMBO x14  •  2.8x DMG  •  2.1x SPIN
COMBO TIMER  2.4s
```

- DarkWindow-Panel mit ActionGold-Akzent, BottomBevel, doppeltem Rahmen, GothamBlack-Werten und lesbarer Textkontur.
- `TextScaled`, `TextWrapped = false` und TextSize-Constraints verhindern umbrechende Combo-Zeilen.
- Der Timer-Balken interpoliert zwischen den 10-Hz-Server-Snapshots lokal weiter; maßgeblich bleibt der Serverwert bei jedem Snapshot.
- Ab 560 Pixeln Viewport-Höhe steht das Panel 140 Pixel unter der Oberkante. Bei kürzeren Viewports dockt es 92 Pixel über der Unterkante an, damit Boss-Bar, Fadenkreuz, Control-Hint und FIRE-Button nicht überdeckt werden.
- Das Panel ist nur während des Turret-Sitzes und bei aktivem Boss sichtbar und folgt der vorhandenen Interface-Protection.

## 7. High-Speed-VFX

Jeder Ei-Layer besitzt einen prozeduralen `ParticleEmitter` namens `ComboSpeedTrails` an seiner `PrimaryPart`. Nur der aktuelle Layer emittiert, nur während eines aktiven Bosses und erst ab tatsächlichem **2,0× Spin**. Die goldenen Partikel verwenden kurze Lifetime, abnehmende Size und steigende Transparency. Es werden keine neuen Roblox-Asset-IDs erzeugt. Beim Abbremsen unter 2,0×, beim Layer-Wechsel und beim Hatch werden die Emitter deaktiviert.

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

Die Remote-Anzahl bleibt **40: 24 Client→Server und 16 Server→Client**. Es gibt kein neues Remote und keine Client-Autorität. `StateSnapshot` wurde um fünf Pflichtfelder erweitert:

| Feld | Bedeutung |
| --- | --- |
| `combo` | persönliche aktive Combo, integer ≥ 0 |
| `lobbyCombo` | höchste aktive Lobby-Combo, integer ≥ 0 |
| `comboDamageMultiplier` | persönlicher Damage-Faktor, 1–3,5 |
| `comboSpinMultiplier` | geglätteter gemeinsamer Spin-Ist-Wert, 1–3,5 |
| `comboTimeRemaining` | persönliche Restzeit in Sekunden, ≥ 0 |

`src/shared/RemoteSchemas.lua`, [`contracts/remotes_and_schemas.md`](../contracts/remotes_and_schemas.md), Server und Client sind synchron.

## 10. Tests und offene Abnahme

`tests/ComboMath.spec.lua` prüft Formeln, Caps, 3-Sekunden-Grenze, Refresh, Lobby-Maximum, Disconnect-Ausschluss, Timer, `math.lerp`, High-Speed, PlaybackSpeed, Damage-Scope und HUD-Text. `tests/BossMath.spec.lua` prüft 20 Slot-Offsets auf das untere Ei-Drittel. `tests/RemoteSchemas.spec.lua` prüft die neuen Pflichtfelder und ihre Grenzen. Beide Test-Registries enthalten die Suite.

`scripts/validate_combo_rotation.py` prüft Source und optional den Built-Place: genau ein Rotations-Heartbeat und ein `PivotTo`, manueller Damage-Scope, kein Combo-Damage in `recordPetShot`, Pet-Ziel-Offset, HUD-/VFX-/Schema-Verdrahtung und die freigegebenen Nicht-PSE-Audio-IDs. CI führt den Validator vor und nach dem Rojo-Build aus.

Aktuell lokal verifiziert: **276 Standalone-Tests**, **127 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 0 Parse Errors** bei 2.750 erlaubten Warnungen, StyLua, **478 Requires ohne fehlende Referenz**, Remote-Wiring **40/24/24/16/24** und ein Rojo-Build mit **11.238.301 Bytes**. `COMBO_ROTATION_OK ... built=true` sowie alle vorhandenen Built-Place-Validatoren sind grün.

Nicht durch Linux-Prüfungen ersetzbar sind die visuelle und akustische Abnahme in Roblox Studio, Partikel-Dichte und Performance, Textmetriken auf Desktop/Mobile/Gamepad sowie echte 1/2/4/8-Spieler-Läufe mit Combo-Reset, Layer-Wechsel und Disconnect.

Lokaler Build:

```bash
rojo build default.project.json -o ColossusHatch.rbxlx
```

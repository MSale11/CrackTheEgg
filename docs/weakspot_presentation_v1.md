# Weakspot-Präsentation und 8-Sekunden-Lebensdauer v1

## Owner-Vorgaben und Abgrenzung

Die beiden owner-bereitgestellten Bilder dienen als visuelle Referenz für dickere goldene Fadenkreuze, Goldfüllung, Innen-Glow, prominente Ziele auf der Ei-Oberfläche sowie Pop-/Crit-Feedback. Es werden keine Bildpixel, fremden UI-Assets oder neuen Asset-IDs übernommen. Alle Weakspot-Elemente entstehen prozedural aus Roblox-Parts, SurfaceGuis, Frames, UIStrokes, UICorners, UIGradients und UIScales.

Armor-Behälter, Schaden, Rewards, Combo-Regeln und die zuvor vereinbarte Armor-Kappensperre bleiben bestehen. Weakspots folgen jetzt einer strengeren eigenen Höhenregel.

## 1. Optik und Größe

- `WeakspotVisualScale = 1.45` vergrößert Durchmesser und Trefferradius um **45 %**. Die native Trägergröße beträgt **0,6525 × 0,6525 × 0,004 Studs** vor dem Layer-Scaling; `WeakspotNativeRadius = 0.4` ersetzt den bisherigen Radius 0,275.
- `WeakspotFill` ist eine runde gold-gelbe Fläche in `Color3.fromRGB(255, 215, 65)` mit ausdrücklich **BackgroundTransparency = 0.65**.
- `WeakspotGlowOuter`, `WeakspotGlowMiddle`, `WeakspotGlowInner` und `WeakspotCoreGlow` erzeugen den radialen Glow durch konzentrische runde Ebenen mit abnehmender Deckkraft. Ihre helle Gold-Weiß-Farbe ist **`Color3.fromRGB(255, 235, 110)`**. UIGradients ergänzen den Glanz; es wird kein nicht vorhandenes radiales Roblox-Gradient-Property oder Bild-Asset vorgetäuscht.
- Außenring **6 px**, Innenring und Lifetime-Ring **5 px**, Core-Stroke **4 px**. Sämtliche sechs Fadenkreuz-Striche verwenden bei der 128×128-Canvas eine Dicke von **5/128**, also **5 px**.
- Der Core besitzt eine zusätzliche helle Glow-Ebene. `WeakspotHitFlash` ist eine separate runde Weiß-Ebene für Treffer.
- `SurfaceGui.AlwaysOnTop = false` und `ZOffset = 0` bleiben verbindlich. Die Ei-Geometrie kann Ziele auf der Rückseite dadurch verdecken; es gibt kein Durchscheinen durch das Ei.

## 2. Äquator-Zone und echter Oberflächen-Raycast

`WeakspotEquatorHalfBandFraction = 0.25` erlaubt Weakspot-Zentren ausschließlich im Höhenbereich **25–75 % der gesamten lokalen Ei-Höhe**. Bei voller Höhe `H` und lokalem Zentrum `Y` gilt: **|Y| ≤ 0,25 × H**. Die Grenzen sind eingeschlossen; Spitze und Unterspitze sind ausgeschlossen. Dieselbe Regel wird bei der Richtungsvorauswahl und am tatsächlichen Raycast-Treffer geprüft. Armor behält separat die bisherige Sperre der oberen und unteren 10 %.

Die Weakspot-Erzeugung läuft erst, nachdem das skalierte und positionierte Layer-Modell in der Workspace steht:

1. Die konfigurierte lokale Richtung wird in Weltraum transformiert. Der Strahl startet außerhalb des Eies beim doppelten größten Shell-Maß und zeigt zum Shell-Mittelpunkt.
2. `RaycastParams` verwendet `Enum.RaycastFilterType.Include` und ausschließlich die Shell als Filter. Damit kann kein Weakspot, Armor-Teil oder anderes Weltobjekt den Spawn-Strahl verfälschen.
3. Verwendet werden die echten **`RaycastResult.Position` und `RaycastResult.Normal`**. Der Treffer wird erneut in lokale Shell-Koordinaten transformiert und gegen die 25–75-%-Zone geprüft.
4. Der Anker liegt bei `hit.Position + hit.Normal * 0.05`. Die **0,05 sind Welt-Studs und werden nicht mit dem Layer skaliert**. Die Ausrichtung folgt exakt `CFrame.lookAt(hitPos + hitNormal * 0.05, hitPos + hitNormal)`.
5. Visual und Anker werden mit dem neuen CFrame beziehungsweise der neuen Position erneut an die Shell geweldet. Dasselbe Raycast-Verfahren gilt für `relocateWeakspot` nach einem Respawn und während der Ei-Rotation.

Die Ellipsoid-Projektion dient nur noch der Vorauswahl und Abstandsbewertung von Respawn-Kandidaten. Sie ersetzt nicht den finalen Raycast. Schlägt der echte Raycast fehl oder liegt der Treffer außerhalb der Äquator-Zone, wird kein Weakspot an dieser Richtung erzeugt beziehungsweise reaktiviert; ein Warnlog und der gesicherte Inaktiv-Zustand verhindern ein unsichtbares oder abstehendes Ziel.

## 3. Serverseitige 8-Sekunden-Lebensdauer

- `WeakspotLifetime = 8` gilt pro Weakspot und aktivem Layer. Nur der aktuell sichtbare Layer verliert Zeit; beim Layer-Wechsel starten alle Ziele des neuen Layers mit frischen **8 Sekunden**.
- Der erste Treffer verändert die verbleibende Lebenszeit nicht. Der zweite Treffer oder das Erreichen von **0 Sekunden** blendet den Weakspot logisch sofort aus und startet den bekannten **0,65-Sekunden-Respawn**.
- Ein erfolgreicher Respawn und die Aktivierung eines Layers setzen Hits und Countdown zurück. Der Fail-safe reaktiviert die aktuelle Position nur nach einem erneuten erfolgreichen Oberflächen-Raycast und startet auch dort neue 8 Sekunden; eine ungültige Position bleibt inaktiv.
- `StateSnapshot.weakspotTimesRemaining` ist ein optionales Array mit fest **fünf** Zahlen in Weakspot-Indexreihenfolge, jede im Bereich **0–8**. Inaktive Ziele erhalten 0. Es gibt weiterhin **40 Remotes: 24 incoming / 16 outgoing** und keine Client-Autorität für Treffer oder Respawns.
- `WeakspotVisualClient` interpoliert die Restzeit zwischen den ohnehin etwa alle 0,1 Sekunden replizierten Snapshots. `WeakspotLifetimeRing` skaliert mit `remaining / 8` von 1 auf 0 und ist damit der neue innere schrumpfende Timer. Der vorhandene äußere `WeakspotTimerRing` bleibt der separate persönliche Combo-Timer.

## 4. Pop-, Puls- und Hit-Animationen

- Beim sichtbaren Spawn startet `AssetFactory.playWeakspotSpawnAnimation` bei **5 % Größe** und tweent mit **Back/Out über 0,35 Sekunden** auf die volle Größe. Versteckte Layer behalten ihren Pop bis zu ihrer Aktivierung.
- Ein klientseitiges `WeakspotPulseScale` pulsiert die GUI mit **3,5 % Amplitude und 3 rad/s**. Es verändert weder Part-Größe noch Trefferradius oder Server-Tweens.
- Bei jedem gültigen Weakspot-Treffer startet `AssetFactory.playWeakspotHitAnimation`: Die weiße Flash-Ebene geht von **0,05 auf 1 Transparency**, während der Träger über **0,18 Sekunden auf das 1,35-Fache** skaliert. Beim ersten Treffer folgt eine Back/Out-Rückkehr über 0,22 Sekunden; beim zweiten Treffer bleibt das Ziel nach der Animation ausgeblendet.
- Logische Trefferprüfung und Optik sind getrennt: Beim zweiten Treffer sperrt der Server Anker und State sofort, sodass die Flash-Animation keine Zusatztreffer ermöglicht. Das vorhandene goldene **CRIT!-Popup** und der Impact-Spark laufen über den bestehenden `presentHitEffect`-Pfad weiter.
- Animationsgenerationen und abgebrochene Tweens verhindern, dass späte Callbacks einen bereits respawnten oder zerstörten Weakspot überschreiben.

## 5. Tests, Verträge und offene Abnahme

`tests/BossMath.spec.lua` prüft die exakten Höhengrenzen und alle Richtungen für importierte und Fallback-Eier. `tests/WeakspotMath.spec.lua` prüft 8-Sekunden-Expiration, Restart und Respawn-Filter. `tests/WeakspotVisualMath.spec.lua` prüft Countdown-Fraktion und deterministischen Puls. `tests/RemoteSchemas.spec.lua` prüft fünf Zeitwerte sowie ungültige Längen und Werte außerhalb 0–8.

`scripts/validate_weakspot_presentation.py` prüft Source und Built-Place auf Raycast-Reihenfolge und -Formel, Geometrie und Abstände, Optikwerte, Lifetime-Schema, Client-Interpolation und Animationen. `scripts/validate_boss_visuals.py` bleibt für Combo, Armor, Crit und die bisherigen Boss-Verträge aktiv. CI führt beide Validatoren vor und nach dem Rojo-Build aus.

## Verifikationsstand

> **Historische Gesamtwerte vor dem Live-QA-Fix-Paket; aktuell verbindlich: [`gdd_completion_v1.md`](gdd_completion_v1.md).**

Damals lokal verifiziert: **295 Standalone-Tests**, **135 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 2.933 erlaubte Warnungen / 0 Parse Errors**, StyLua, **500 Requires ohne fehlende Referenz**, Remote-Wiring **40/24/24/16/24**, reproduzierbare statische Stationen und ein Rojo-Build mit **11.314.636 Bytes**. `WEAKSPOT_PRESENTATION_OK lifetime=8 equator=0.25 raycast=true scale=1.45 glow=255,235,110 fill=0.65 pop=true hit=true pulse=true built=true` sowie alle bisherigen Built-Place-Validatoren waren grün.

Nicht durch statische Prüfungen ersetzbar sind die echte Mesh-Raycast-Normale von Roblox, sichtbare Kantenabdichtung auf allen Ei-Meshes, Glow-/Füllwirkung, Pop-/Puls-/Hit-Timing, Countdown-Synchronisation und Treffergefühl in Studio und auf physischen Geräten. Diese Punkte bleiben ausdrückliche Studio-/Geräte-QA.

```bash
luau scripts/standalone-tests.lua
python3 scripts/validate_weakspot_presentation.py
rojo build default.project.json -o ColossusHatch.rbxlx
python3 scripts/validate_weakspot_presentation.py --place ColossusHatch.rbxlx
```

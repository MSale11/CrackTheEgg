# Join-Intro v1 — additiver Geschütz-zu-Ei-Kameraschwenk

Dieses Dokument ergänzt `docs/GDD.md` um den optionalen 1,5-Sekunden-Intro-Schwenk aus GDD 3.10. Das Master-GDD bleibt unverändert. Das Intro ist eine reine Client-Präsentation und verändert keine Serverdaten, Remotes oder DataStore-Felder.

## Start und Anker

`JoinIntroClient` wird nach `JuiceClient` über `InitGuard.runOptional` initialisiert. Ein Fehler bleibt dadurch auf das Intro begrenzt und blockiert weder Turret, HUD, Inventar noch Hatch-Pool. Pro Client-Session wird höchstens ein Intro gestartet.

Vor dem Start wartet der Client maximal **3 Sekunden** im 0,05-Sekunden-Raster auf:

- den eigenen Charakter,
- `Workspace.ColossusHatch-World.CannonPad_<userId>`,
- dessen `Cannon_Pivot`,
- `EggBoss` und dessen `Boss_CorePetAnchor`.

Fehlen die Anker nach dem Timeout, wird nichts gezeichnet und keine Kamera-Einstellung verändert. Der Boss-Anker liefert die tatsächliche replizierte Zielposition; es werden keine clientseitigen Boss- oder Reward-Daten berechnet.

## Kamera-Verlauf

Die Konfiguration steht zentral in `src/shared/JoinIntroConfig.lua`, die skalaren Kurven und Schutzregeln in `src/shared/JoinIntroMath.lua`.

- Die Gesamtlaufzeit beträgt **1,5 Sekunden**.
- Die Startposition liegt **14 Studs hinter**, **4 Studs seitlich** und **7 Studs über** dem eigenen `Cannon_Pivot`.
- Während des Schwenks bewegt sich die Position um **3 Studs vorwärts** und **1 Stud nach oben**.
- Das Blickziel interpoliert mit einer Smoothstep-Kurve vom `Cannon_Pivot` zum `Boss_CorePetAnchor`.
- Die ersten **0,25 Sekunden** blenden das Intro ein, die letzten **0,35 Sekunden** wieder aus. Die Gewichtung ist an beiden Enden exakt 0 und erreicht in der Mitte 1.
- Das Rendering wird mit `Enum.RenderPriority.Camera.Value + 20` nach der Standardkamera gebunden und ausschließlich mit `camera.CFrame = camera.CFrame:Lerp(introCFrame, weight)` angewendet.

Es werden **keine** Werte für `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior`, `MouseIconEnabled` oder `Workspace.TimeScale` geschrieben. Insbesondere wird kein `Enum.CameraType.Scriptable` verwendet. Beim natürlichen Ende wird die Bindung gelöst; durch die ausgeblendete Gewichtung kehrt die Standardkamera ohne harten Property-Wechsel zurück.

## Abbruch und Zustandsschutz

Das Intro bricht sofort ab und löst seine Render-Bindung, sobald eine der folgenden Bedingungen eintritt:

- eine Taste, Maustaste, Touch-Eingabe oder Gamepad-Eingabe über `InputBegan`,
- bewusste Blick-Eingaben über `InputChanged`: Maus-Delta ab **2** oder Gamepad-Thumbstick ab **0,25** Magnitude; kleineres Zittern löst keinen Abbruch aus,
- ein geöffnetes `MenuInputClient`-Menü,
- ein belegter `Humanoid.SeatPart`, auch außerhalb des eigenen Turrets,
- ein aktiver Shake oder Zoom über `JuiceClient.isEffectActive()`,
- ein `CharacterAdded`-Respawn,
- eine nicht mehr verfügbare Kamera.

Der erste `CharacterAdded` nach der Client-Initialisierung wird über `characterPresent` als initialer Spawn erkannt und unterdrückt das Intro nicht; erst ein späterer Charakterwechsel gilt als Respawn und bricht ab. Nach einem Abbruch wird das Intro in derselben Client-Session nicht neu gestartet. Die bestehende Turret-/Menü-Logik besitzt weiterhin allein die Kamera-/Maus-Properties; das Intro liest diese nicht und überschreibt sie nicht. `JuiceClient.isEffectActive` meldet nur, ob Shake oder Zoom aktiv sind, und verändert deren Verhalten nicht.

## Performance und Verifikation

Es existiert höchstens eine Render-Bindung namens `ColossusHatchJoinIntro`, und nur während des tatsächlichen 1,5-Sekunden-Intros. Das explizite `renderBound`-Flag wird erst nach erfolgreichem `BindToRenderStep` gesetzt und vor jedem `UnbindFromRenderStep` zurückgesetzt; Abschluss und Abbruch sind damit idempotent und verwenden nicht die nicht vorhandene API `RunService:IsBound`. Vor dem Start und nach Abschluss oder Abbruch gibt es keine Intro-Frame-Schleife. Während der maximal drei Sekunden langen Anker-Suche läuft nur ein 0,05-Sekunden-Polling-Task.

`tests/JoinIntroMath.spec.lua` enthält fünf Tests für Smoothstep und Clamping, Null-Gewichtung an beiden Enden, benutzerdefinierte/ungültige Konfigurationen, sämtliche Abbruchzustände sowie Maus-/Thumbstick-Schwellen. Statische Prüfungen kontrollieren Dauer, Kamera-Priorität, Additivität, Anker, Abbruchpfade, optionale Initialisierung und das Fehlen verbotener Kamera-/Maus-/TimeScale-Schreibzugriffe. Die folgenden Gesamtwerte sind historisch (vor dem Live-QA-Fix-Paket). Der damalige Stand umfasste **131 bestandene Standalone-Tests**, **81 fehlerfrei kompilierte Luau-Dateien**, **240 auflösbare Requires** und einen erfolgreichen Rojo-Build mit **645.968 Bytes**; alle bisherigen Regressionstests bestanden ebenfalls. Aktuell am Fix-Branch `91aa5bd` sind **380 Standalone-Tests**, **383/383 Studio-Tests**, **154 Syntaxdateien** und ein Rojo-Build mit **12.141.221 Bytes** verbindlich; die zentral gepflegten Gesamtwerte stehen in [`gdd_completion_v1.md`](gdd_completion_v1.md).

Die gezielte Studio-QA über MCP hat Start und `Completed` sowie Abbrüche durch reale Space-Eingabe (`Input`) und `CharacterChanged` ohne `IsBound`-Fehler bestätigt. Offen bleiben echte mobile Hardware, Gamepad, Rejoin-/Menü-/Turret-Übergänge und Framezeit-Messungen.

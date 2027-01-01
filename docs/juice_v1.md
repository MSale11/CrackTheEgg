# Juice v1 — native Layer-Break- und Hatch-Effekte

Dieses Dokument ergänzt `docs/GDD.md` um die native Slice-Umsetzung von Layer-Break-, Hatch- und Schichtbeleuchtungs-Effekten. Verbindlich aus dem GDD übernommen werden Trümmerflug, optischer Hitstop/Shake über 0,15 Sekunden, Hatch-Lichtstrahl und Pet-Projektion über 3 Sekunden, Mikro-Shake, Zoom-Fokus und der Lichtwechsel zwischen den Ei-Schichten. Die konkreten Caps, Farben und Bewegungskurven sind Slice-Defaults in `src/shared/JuiceConfig.lua`.

## Layer-Break: Debris und Hitstop

- Vor dem Löschen der gebrochenen Schale erzeugt `JuiceService` einen `LayerDebrisBurst` mit **10 nicht kollidierenden Fragmenten**. Farbe, Material und Position kommen von der serverseitigen Schale.
- Die Fragmente bleiben für **0,15 Sekunden anchored**. Danach erhalten sie deterministische radiale und aufwärts gerichtete Linear-/Angular-Geschwindigkeiten aus `JuiceMath.getDebrisVelocity` und fliegen für eine Sekunde.
- Maximal **8 Bursts beziehungsweise 80 Fragmente** sind gleichzeitig aktiv. Der älteste Burst wird beim Überschreiten zerstört; `Debris:AddItem` räumt zusätzlich zeitbasiert auf.
- Der optische Hitstop besteht aus diesem kurzen Debris-Stopp und einem additiven Kamera-Shake. `Workspace.TimeScale` und die server-seitige Kampfsimulation werden **nicht** angehalten; Schaden, Coins und Zykluslogik laufen unverändert weiter.

## Kamera-Shake und Hatch-Zoom

- `JuiceClient` berechnet den Shake über `JuiceMath.getShakeOffset` für genau **0,15 Sekunden**. Die Bewegung wird ausschließlich als additiver `CFrame`-Offset mit anschließendem Winkel-Offset angewendet.
- Es werden keine Änderungen an `CameraMode`, `CameraType`, `CameraSubject`, `MouseBehavior` oder `MouseIconEnabled` vorgenommen. Der bestätigte Turret- und Modal-State bleibt dadurch unangetastet.
- Bei geöffnetem `MenuInputClient`-Menü werden laufende Effekte verworfen. Ohne aktiven Shake oder Zoom kehrt die Render-Stepped-Funktion sofort zurück, bevor auf die Kamera zugegriffen wird.
- Ein aktueller Online-Hatch setzt über `HatchResult.revealPosition` einen Zoom-Fokus. Die sinusoidale Gewichtung läuft über **0,9 Sekunden** mit maximal **0,35** und endet wieder bei 0. Fehlt die Position oder ist ein Menü offen, gibt es keinen Zoom.

## Hatch-Strahl und persönliche Pet-Projektion

- `playHatchCelebration` erzeugt genau einen **100 Studs hohen Neon-Strahl** über dem Boss. Ein neuer Hatch ersetzt den vorherigen Strahl; die Laufzeit entspricht mit **3 Sekunden** der vorhandenen Celebration und dem automatischen Next-Cycle.
- `playPetReveal` erzeugt über dem `SubmittedEggAnchor` der eigenen HatchConsole eine neonfarbene, halbtransparente Pet-Projektion. Sie schwebt und rotiert für 3 Sekunden und wird danach zerstört.
- Maximal **8 persönliche Reveals** sind gleichzeitig aktiv. Die Projektion verwendet 50 % der normalen Pet-Visual-Skalierung und aktualisiert ihre Position alle 0,1 Sekunden.
- Nur aktuelle, verbundene Hatch-Teilnehmer erhalten eine Projektion und `revealPosition`. Offline-Rewards, die später über `claimPendingRewards` abgeholt werden, erzeugen **keine nachträgliche Celebration und keinen Zoom**.
- Es gibt kein Auto-Hatch mehr. Das persönliche Reveal wird ausschließlich bei Offline-Rewards über `skipReveal = true` übersprungen; aktuelle Online-Hatches behalten Celebration, Pet Index, Telemetry und `HatchResult`.

## Dynamische Schichtbeleuchtung

`JuiceService.setLayerElement` aktualisiert einen `PointLight` am Boss beim Zyklusstart und nach jedem Layer-Wechsel. Ein Generation-Token verhindert, dass ein alter Flash-Task eine neuere Schicht überschreibt.

| Element | Slice-Farbrichtung |
| --- | --- |
| Neutral / Kalk | warmes Gold |
| Cryo / Kristall | kühles Cyan |
| Volt | gelb |
| Pyro | orange-rot |
| Void / Core | violett |

Helligkeit und Reichweite stehen pro Element in `JuiceConfig.LayerStyles`. Ein Layer-Break verstärkt das Licht für 0,15 Sekunden mit dem konfigurierten Flash-Multiplikator und stellt danach den Basiswert wieder her.

## Fail-Safe und Performance

- Alle Presentation-Aufrufe aus `HatchPoolService` sind mit `pcall` gekapselt. Ein VFX-Fehler wird mit `[Juice]` protokolliert und bricht weder Schaden noch Reward oder Next-Cycle ab.
- Debris- und Reveal-Caps begrenzen Partikel beziehungsweise Modelle. Es gibt keine globale TimeScale-Änderung und keine Kamera-Arbeit in effektfreien Frames.
- Die tatsächlichen **60 FPS auf Mittelklasse-Desktops und 30–45 FPS auf Mobilgeräten** müssen weiterhin in Roblox Studio mit 1/2/4/8 Spielern gemessen werden; eine entsprechende FPS-Messung liegt noch nicht vor.

## Object Pooling und Hit-Effekte

Debris-Bursts verwenden jetzt einen Pool aus maximal **8 Models à 10 Fragmenten** statt eines Destroy-Pfads über `Debris:AddItem`. Getrennte Pools halten außerdem **96 Pet-Projektile, 64 Cannon-Tracer, 32 Impact-Sparks und 24 Damage-Zahlen**. Freigaben brechen Tweens ab und setzen `Parent = nil`; Generation-Tokens verhindern veraltete Freigaben nach Oldest-Active-Recycling. Impact-Sparks und Damage-Zahlen entstehen erst aus bestätigtem `dealt`/`totalDealt` und bleiben von der Combat-Berechnung getrennt. Bestätigte Weakspot-Treffer verwenden denselben Damage-Number-Pool für goldene **CRIT!**-Texte mit Tausendertrennung und `CritBurst`; regelkonforme Armor-Treffer zeigen **BLOCKED** ohne Damage. Vollständige Lifecycle-Regeln stehen in [`pooling_v1.md`](pooling_v1.md).

## Bewusst offene Folgepunkte

- **Audio-Mix:** `assets/generated/README.md` bestätigt, dass das Starterpack keine Sounds und keine Roblox-Asset-IDs enthält. Combo-Loop, Power-Down und der serverseitig akzeptierte Turret-Schusssound sind separat konfiguriert und dokumentiert. Für Schalen-Aufprall, Kristall-Ping, Weakspot-Chime und Hatch-Fanfare werden weiterhin echte Audio-Assets beziehungsweise freigegebene Asset-IDs und Mix-Regeln benötigt; es werden keine stummen oder vorgetäuschten `Sound`-Instanzen erzeugt.

## Verifikation

`tests/JuiceMath.spec.lua` enthält fünf Tests für Schicht-Styles und Fallback, deterministischen und abklingenden Shake, Zoom-Kurve, Debris-Vektoren sowie Modal-/Ablaufsperren. Der historische Gesamtstand vor dem Live-QA-Fix-Paket (aktuell verbindlich: [`gdd_completion_v1.md`](gdd_completion_v1.md)) umfasste 148 Tests einschließlich der drei `CannonConfig`-Evolutionstests, fünf `JoinIntroMath`-Tests, sechs `CrossPlatformMath`-Tests, drei `EffectPoolMath`-Tests, vier `TelemetryMath`-Tests und elf `MonetizationMath`-Tests. Statische Prüfungen kontrollieren Caps, Debris-vor-Schalen-Löschung, Online-/Offline-Trennung, Fail-Safe-Wrapper, Lighting-Generationen, additive Kamera-Arbeit und fehlende Kamera-/Maus-/TimeScale-Schreibzugriffe.

## Audio-Nachtrag 2027-01-01 – integrierter Gameplay-Mix

Dieser Nachtrag ersetzt den oben genannten offenen Audio-Punkt für die vier neuen Effekte. `JuiceConfig.Audio` konfiguriert Impact `9118628948` mit 0,35/maximal 6, Crystal `9126073011` mit 0,45/maximal 4, Weakspot `9126072433` mit 0,55/maximal 4 und Hatch `1836370118` mit 0,70/maximal 1 bei 250 Studs Reichweite.

`HatchPoolService.presentHitEffect` spielt erst nach bestätigtem positivem `dealt`/`totalDealt` genau einen Sound. `JuiceMath.getHitSoundKind` gibt **Weakspot hat Vorrang** vor `Cryo`; normale Cannon-, Receipt- und Pet-Treffer verwenden Impact, Cryo-Treffer Crystal. Abgelehnte oder durch DataStore-Sperren blockierte Schüsse erreichen diesen Presentation-Pfad nicht. `presentHatchCelebration` spielt die Fanfare genau einmal pro abgeschlossenem Boss-Zyklus, nicht pro Reward. Ein eigener Audio-`pcall` verhindert Rückwirkungen auf Combat und Rewards.

`AudioService` verwendet getrennte `EffectPoolService`-Pools und transparente, nicht kollidierende/nicht abfragbare/nicht berührbare Anker. `Ended` gibt Einträge frei; beim Recycle stoppt `EffectPoolService.resetEntry` alle descendant Sounds vor `Parent = nil`. Generation-Tokens verhindern veraltete Freigaben. Die Sounds heißen `GameplayAudio_…` und werden deshalb vom vorhandenen `AudioSettingsClient` dem SFX-Kanal zugeordnet. Es gibt keine neuen Remotes, DataStore-Felder oder Änderungen an Combo-/Turret-Audio.

Die neuen Tests belegen auf unveränderter Baseline **4/384 rote Standalone-Tests** und **5/63 rote Produktionsfälle**; nach der Implementierung sind **384/384** beziehungsweise **63/63** grün. `scripts/validate_gameplay_audio.py` prüft IDs, Caps, Trigger-Exklusivität, genau eine Fanfare, Pool-Reset und Built-Place. Reale Hörbarkeit, Asset-Ladefreigabe, Clipping und Geräte-Mix bleiben **UNVERIFIED**.

# Turret-Schusssound v1

## Owner-Auswahl und Asset

Der Owner hat nach ausdrücklichem Hinweis auf das Reupload-Risiko die verlinkte Roblox-Asset-ID **`134876319507428`** für den Turret-Schusssound ausgewählt. Es handelt sich um **mixkit-short-laser-gun-shot-1670**, den etwa eine Sekunde langen **Short laser gun shot** aus dem Mixkit-SFX-Katalog. Der Roblox-Uploader ist **WeezyNaye**, nicht Mixkit selbst.

Die [Mixkit Sound Effects Free License](https://mixkit.co/license/modal/sfxFree/) erlaubt kommerzielle und nichtkommerzielle Projekte ausdrücklich einschließlich Videospielen. Sie verbietet gleichzeitig die Weitergabe des einzelnen Items als Stock, in einem Tool oder Template sowie mit Quelldateien. Da der verwendete Roblox-Eintrag ein Dritt-Reupload ist, belegen `IsPublicDomain = true` und die Roblox-Nutzungsbedingungen nicht allein die zugrunde liegende Rechtekette. Die Owner-Entscheidung und dieses offene Risiko sind in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) dokumentiert; das ist keine Rechtsberatung oder abschließende Rechtsfreigabe.

## Verbindliches Laufzeitverhalten

- `GameConfig.Turret.ShotSoundId` enthält `rbxassetid://134876319507428`, `ShotSoundVolume` ist **0,30** und `ShotSoundMaxDistance` beträgt **150 Studs**.
- `playShotSound` in `CannonService` wird erst nach dem gemeinsamen `shotAccepted`-Abschluss aufgerufen: Ein Damage-Schuss benötigt `recordShot` mit `shotOk = true`; ein regelkonformer Armor-Treffer benötigt `recordArmorBlock = true` und verursacht 0 Schaden. Fehlende Ziele, ungültige Ziele, Cooldowns, blockierte Sichtlinien und sonstige abgelehnte Client-Versuche erzeugen keinen Sound.
- Manuelle und automatische Cannon-Schüsse verwenden denselben geprüften `fire`-Pfad und daher dieselbe Audio-Regel. Pet-Projektile werden nicht verändert und erhalten diesen Sound nicht.
- Pro `Cannon_Muzzle` existiert höchstens ein nicht loopender `Sound` namens `CannonShotSound`. Er wird lazy angelegt und bei jedem akzeptierten Schuss mit `Stop()` und `Play()` neu gestartet. Bei `GameConfig.MaxPlayers = 8` sind das maximal **acht** Schusssound-Instanzen; es gibt keine Sounds pro Schuss, keine Timer und keine zusätzlichen Event-Verbindungen.
- Der Sound ist am replizierten Muzzle positionsbezogen. Beim Entfernen der Spielerstation wird er zusammen mit dem Kanonenmodell zerstört. `AudioSettingsClient` scannt ausdrücklich auch `Workspace` und weist `CannonShotSound` lokal der SFX-`SoundGroup` zu; dadurch wirkt **Sound Effects Volume/ON/OFF**, ohne `ShotSoundVolume = 0,30`, die positionsbezogene Wiedergabe oder die Server-Logik zu verändern.
- Die Wiedergabe ist mit `pcall` gekapselt. Ein Audiofehler wird als `[Cannon] Shot audio failed` protokolliert und verändert weder Schaden noch Telemetry, Rewards oder den nächsten Zyklus.
- Es werden keine Remotes, Remote-Schemas, DataStore-Felder oder Client-Schussautorität hinzugefügt. Der Client spielt insbesondere keinen Sound bei einem bloßen Feuer-Versuch ab.

## Verifikation und offene Abnahme

`tests/CannonConfig.spec.lua` sichert die owner-ausgewählte Asset-ID, Lautstärke, Reichweite und das Acht-Spieler-Cap. `scripts/validate_cannon_audio.py` prüft Source und optional den Built-Place auf die gemeinsame akzeptierte-Schuss-Verdrahtung, manuelle und automatische Pfade, genau eine wiederverwendete Sound-Instanz pro Muzzle, Fail-Safe-Verhalten, fehlende Client-Wiedergabe sowie Quellen- und Risikodokumentation. CI führt den Validator vor und nach dem Rojo-Build aus; das Remote-Wiring bleibt bei **40 Remotes**.

> **Historischer Messstand vor dem Live-QA-Fix-Paket:** Die folgenden globalen Gesamtwerte bleiben unverändert als Verlauf erhalten. Aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md).

Damals lokal verifiziert: **336 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.040 Warnungen / 0 Parse Errors**, StyLua, **517 Requires ohne fehlende Referenz**, Remote-Wiring **40/24/24/16/24** und Rojo-Build mit **11.967.835 Bytes**. `CANNON_AUDIO_OK ... accepted_only=true manual_and_auto=true one_sound_per_muzzle=true max_players=8 volume=0.3 max_distance=150 built=true` bestätigte denselben Place.

Gezielte Studio-QA über MCP ist teilweise erfolgt; statische Prüfungen ersetzen keine akustische Abnahme. Die vollständige Studio- und Geräteabnahme umfasst die tatsächliche Wiedergabe, positionsbezogene Reichweite, Lautstärke und Clipping bei gleichzeitigen Schüssen sowie das Neustartverhalten schneller Auto-Schüsse. Physische Geräte und echte 1/2/4/8-Spieler-Läufe bleiben offen. Vor einer Veröffentlichung sollen der Roblox-Eintrag und die Mixkit-Lizenz erneut geprüft werden; ein eigener Roblox-Upload desselben Mixkit-Sounds durch den Owner wäre die rechtlich eindeutigere Alternative.

```bash
luau scripts/standalone-tests.lua
python3 scripts/validate_cannon_audio.py
rojo build default.project.json -o /tmp/ColossusHatch.rbxlx
python3 scripts/validate_cannon_audio.py --place /tmp/ColossusHatch.rbxlx
```

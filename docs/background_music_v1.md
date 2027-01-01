# Hintergrundmusik v1

## Owner-Auswahl

Die Hintergrundmusik verwendet ausschließlich die beiden vom Owner verlinkten Roblox-Audio-Assets in dieser Reihenfolge:

1. [Marimba Street Celebrations](https://create.roblox.com/store/asset/129345637953330/Marimba-Street-Celebrations?keyword=marimba&pageNumber=0&pagePosition=11) — `rbxassetid://129345637953330`
2. [Marimba Sunshine](https://create.roblox.com/store/asset/86098854099019/Marimba-Sunshine?keyword=marimba&pageNumber=0&pagePosition=6) — `rbxassetid://86098854099019`

Die Asset-IDs wurden nicht aus anderen Assets abgeleitet oder erfunden. Es wurden keine Audiodateien heruntergeladen, umcodiert oder hochgeladen. Die Rechte wurden nicht unabhängig verifiziert; vor einer öffentlichen Veröffentlichung sind die verlinkten Asset-Seiten, Uploader und Nutzungsrechte erneut zu prüfen. Die Owner-Auswahl ist keine abschließende Rechtsfreigabe.

## Laufzeitverhalten

- `GameConfig.Music.Tracks` legt die verbindliche Reihenfolge und beide vollständigen `rbxassetid://`-URIs fest. `GameConfig.Music.Volume = 0.35` bleibt das individuelle Basis-Volume jedes Musik-Sounds.
- `AudioSettingsClient` initialisiert vor `MusicClient` und weist beide Tracks über ihren Namen `BackgroundMusic_…` einer lokalen Musik-`SoundGroup` zu. Deren Standard ist **100 % und Enabled = true**; die effektive Lautstärke ist daher zunächst weiterhin **0,35 × 1,0**. Der Options-Regler **Music Volume** verändert nur diesen Gruppenfaktor.
- `MusicClient` wird einmal über den vorhandenen optionalen `InitGuard` in `src/client/init.client.lua` initialisiert. Ein erneuter Init-Aufruf erzeugt keine zusätzlichen Sounds oder Event-Verbindungen.
- Pro konfiguriertem Track entsteht genau ein wiederverwendeter `Sound` namens `BackgroundMusic_1` beziehungsweise `BackgroundMusic_2` unter dem klientseitigen `SoundService`. Die Wiedergabe ist damit nicht an ein Workspace-Part oder eine Spielerposition gebunden.
- Beide Sounds besitzen ausdrücklich `Looped = false`. Der erste Track startet bei `TimePosition = 0`; sein natürliches `Ended`-Event startet den zweiten. Dessen `Ended`-Event springt über `MusicMath.getNextIndex` wieder zu Track 1. Dadurch lautet die Sequenz **Street Celebrations → Sunshine → Street Celebrations → …**.
- Vor jedem Trackwechsel werden die anderen Musik-Sounds gestoppt und die Position des nächsten Tracks auf 0 gesetzt. Die Prüfung `currentIndex ~= index` verwirft veraltete Events, sodass ein alter Track nicht unerwartet die Sequenz umschalten kann.
- **Music ON/OFF** setzt ausschließlich die effektive Musik-Gruppenlautstärke auf 0 beziehungsweise den gespeicherten Sliderwert. Es stoppt oder pausiert keinen Track, löscht weder Sliderwert noch `TimePosition` und unterbricht die `Ended`-Sequenz nicht. Music und SFX sind unabhängig und wie die übrigen Options nur für die aktuelle Client-Session gespeichert.
- Es gibt **kein neues Remote**, kein Server-Audio, keine Server-Autorität und keinen Timer, der Tracks abschneidet. Remote-Schemas, DataStore v9, Combo-Audio und Turret-Schusssound bleiben unverändert. Die Musik wird bei Menu-/State-Updates nicht neu gestartet.

## Tests und statische Verträge

`tests/MusicMath.spec.lua` prüft die Owner-IDs und ihre Reihenfolge, die Lautstärke, den Wechsel 1 → 2 → 1, mehrere aufeinanderfolgende Wrap-arounds, längere Playlists sowie ungültige Indizes und Track-Anzahlen. `tests/AudioSettingsMath.spec.lua` prüft zusätzlich Standard 100 %, Clamping, 5-%-Schritte, unabhängige Kanäle, ON/OFF ohne Sliderverlust und die Musik-/SFX-Klassifikation. Beide Specs sind in `scripts/standalone-tests.lua` und `tests/init.server.lua` registriert.

`scripts/validate_music.py` prüft Source und optional den Built-Place auf beide IDs in der richtigen Reihenfolge, genau eine wiederverwendete Sound-Factory, nicht loopende Sounds, die `Ended`-Kette, Wrap-around, optionalen Client-Init, Dokumentation und das Fehlen von Remotes, Timern und Server-Events. CI führt den Validator vor und nach dem Rojo-Build aus. `scripts/validate_audio_settings.py` prüft zusätzlich beide SoundGroups, die Erfassung in `SoundService` und `Workspace`, spätere Descendants, die Init-Reihenfolge, die scrollbaren Options-Regler und das Fehlen von Remotes/DataStore; auch dieser Validator läuft in beiden CI-Phasen. `validate_remote_wiring.py` bleibt zusätzlich bei **40 Remotes: 24 incoming / 16 outgoing**.

## Historischer Verifikationsstand

> **Historischer Messstand vor dem Live-QA-Fix-Paket:** Die folgenden globalen Gesamtwerte bleiben unverändert als Verlauf erhalten. Aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md).

Damals lokal verifiziert: **336 Standalone-Tests**, **143 Syntaxdateien**, Luau-LSP Exit `0`, Selene **0 Errors / 3.040 erlaubte Warnungen / 0 Parse Errors**, StyLua, **517 Requires ohne fehlende Referenz**, Remote-Wiring **40/24/24/16/24**, reproduzierbare statische Stationen und ein Rojo-Build mit **11.967.835 Bytes**. `MUSIC_OK tracks=129345637953330>86098854099019>129345637953330 client_only=true ended_sequenced=true looped=false volume=0.35 remotes=0 built=true` sowie alle vorhandenen Built-Place-Validatoren waren grün.

## Offene Abnahme

Gezielte Studio-QA über MCP ist teilweise erfolgt; statische Tests und der Rojo-Build ersetzen keine akustische Abnahme. Die vollständige Studio- und Geräteabnahme umfasst insbesondere Asset-Ladefreigabe, tatsächlichen Start, Lautstärke **0,35**, hörbare Übergänge ohne ungewollte Pause oder Überschneidung, den wiederholten Wrap-around sowie den Mix mit Combo-, Turret- und übrigen Effektaudio. Zusätzlich sind **Music Volume** und **Sound Effects Volume** getrennt bei 0/50/100 %, ihre ±5-%-Buttons und ON/OFF zu testen: Beim Stummschalten muss die Musikposition unsichtbar weiterlaufen und beim Einschalten ohne Neustart wieder hörbar werden; die Einstellungen dürfen nach einem Rejoin erwartungsgemäß auf ihre Session-Standardwerte zurücksetzen. Physische Geräte und die noch nicht durchgeführten Studio-/Multiplayer-Abnahmen bleiben offen. Ein von Roblox blockiertes oder nicht ladbares Audio-Asset kann durch statische Prüfungen nicht erkannt werden.

```bash
luau scripts/standalone-tests.lua
python3 scripts/validate_music.py
rojo build default.project.json -o ColossusHatch.rbxlx
python3 scripts/validate_music.py --place ColossusHatch.rbxlx
```

## Rechteprüfung 2027-01-01 – aktueller Rights-Hold

Die obigen Abschnitte beschreiben die ursprüngliche Owner-Auswahl und das technische Sequenzverhalten. Für den aktuellen Stand gilt zusätzlich: Die öffentliche Metadatenabfrage nennt für `129345637953330` und `86098854099019` den Creator **DistrokidOfficial** (`7135127272`), `AssetTypeId = 3`, `IsPublicDomain = true` und leere Descriptions. Eine zugrunde liegende Lizenz- oder Upload-Rechtekette ist damit nicht bewiesen.

Deshalb ist jetzt **`GameConfig.Music.Enabled = false`**. `MusicClient.init` kehrt vor `initialized = true` und vor der Sound-Erzeugung zurück, solange der Wert nicht ausdrücklich `true` ist. Beide Tracks und `Volume = 0.35` bleiben für eine spätere freigegebene Reaktivierung dokumentiert, werden aber nicht abgespielt. `tests/MusicMath.spec.lua` und `scripts/validate_music.py` erzwingen diesen Rights-Hold in Source und Built-Place.

Vor einer Reaktivierung muss der Owner die Rechtekette für beide konkreten Assets schriftlich nachweisen oder rechteklare Original-Uploads mit neuen IDs liefern. Danach sind Code, Tests, diese Doku und die akustische Studio-/Geräte-QA erneut durchzuführen. Bis dahin bleibt Musik stumm; echte Roblox-Audiowiedergabe ist **UNVERIFIED**.

## Aktueller Stand 2027-01-01 – APM-Ersatz und Reaktivierung

Dieser Abschnitt ersetzt den oben dokumentierten Rights-Hold **nur für die Hintergrundmusik**. Die früheren Owner-Auswahl und der Hold bleiben als historischer Verlauf erhalten.

1. [Simply Marimba](https://create.roblox.com/store/asset/1840485563/Simply-Marimba) — `rbxassetid://1840485563`, Creator `APMOfficial`.
2. [Happy Song](https://create.roblox.com/store/asset/1843403987/Happy-Song) — `rbxassetid://1843403987`, Creator `APMOfficial`.

`GameConfig.Music.Enabled = true` und `Volume = 0.35` sind jetzt konfiguriert. Die Sequenz lautet **Simply Marimba → Happy Song → Simply Marimba → …** über die vorhandenen natürlichen `Ended`-Events; `Looped = false`, genau ein Sound pro Track und kein neues Remote bleiben bestehen. Der Guard `GameConfig.Music.Enabled ~= true` bleibt als sicherer Default erhalten. Die alten DistroKid-IDs `129345637953330` und `86098854099019` sind aus der Konfiguration entfernt.

Die Rechtegrundlage ist [Using Licensed Music on Roblox](https://en.help.roblox.com/hc/en-us/articles/360000927163-Using-Licensed-Music-on-Roblox): Der APM-Katalog ist **royalty-free für die Nutzung auf der Roblox-Plattform**, mit dort genannten Bedingungen und höchstens 250 gleichzeitig lizenzierten Tracks pro Experience. Das ist keine CC0-Erklärung und keine Lizenz für separate Musikdateien oder eine Nutzung außerhalb der erlaubten Roblox-Spielverwendung.

`tests/MusicMath.spec.lua` und `scripts/validate_music.py` prüfen die neuen IDs, Reihenfolge, Aktivierung, Lautstärke und die unveränderte Client-Sequenz in Source und Built-Place. Reale Asset-Verfügbarkeit, tatsächliche Trackdauer, Start in Studio, hörbare Übergänge, Loop-Naht, Lautstärke und das Zusammenwirken mit den vier neuen Effekten sowie Combo-/Turret-Audio bleiben **UNVERIFIED** und sind Teil der Owner-QA unter Checkliste 3, 5 und 8.

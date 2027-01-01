# Third-Party-Hinweise

## UIverse Main HUD Kit (Free)

- **Asset:** [UIverse Main HUD Kit (Free)](https://create.roblox.com/store/asset/111515176976335/UIverse-Main-HUD-Kit-Free)
- **Asset-ID:** `111515176976335`
- **Ersteller laut Roblox-Seite:** `@BeePlayz000` / UIverse
- **Rechtehinweis auf der Asset-Seite:** Public Domain; „Free to use, credit appreciated“.
- **Öffentliche Beschreibung:** animiertes Main-HUD mit linkem Menü, Angeboten, Coin-Anzeige, Shop, Einstellungen und Toasts.

### Verwendung in diesem Projekt

`src/client/GameHudClient.lua` und `src/client/HudShellClient.lua` sind **eigenständige Luau-Umsetzungen**, die von der öffentlichen Produktbeschreibung und allgemeinen HUD-/Navigationsideen inspiriert sind. Es wurden **keine Originaldateien, Modelle, Texturen oder Skripte des Kits kopiert oder importiert**. Die sieben im Asset genannten Skripte, `HUDConfig`, Produkt-/Game-Pass-IDs und die fremde automatische Datenspeicherung werden nicht verwendet.

Übernommen als eigenständige Implementierung sind lediglich allgemeine UI-Ideen: Main-HUD, Coin-Anzeige, Boss-HP, linke Navigation, Toolbar, Shop-Darstellung, Einstellungen, Animationen und Toasts. Vorteilskarten sind nicht Bestandteil der Standardansicht. Lucky Wheel, Daily Rewards, Playtime Rewards, Group Rewards, Codes und Gifting sind nicht Bestandteil dieser Umsetzung; die Quest-Tabs und ihre neun Quests sind eine eigenständige Implementierung dieses Repositories und keine Übernahme fremder Reward-Systeme.

Alle Spielwerte, Käufe, Upgrades, Pets und Belohnungen bleiben über die vorhandenen server-autoritären Remotes und DataManager-Logik dieses Repositories abgesichert.

**Credit:** UIverse Main HUD Kit (Free) by **BeePlayz000 / UIverse**. Das HUD-Design ist inspiriert vom genannten Kit; die Implementierung in diesem Repository ist eigenständig.

## Simulator GUI Pack – ausschließlich öffentliche Stilreferenz

- **Asset:** [Simulator GUI Pack](https://create.roblox.com/store/asset/139192084980379/Simulator-GUI-Pack)
- **Asset-ID der Quellenreferenz:** `139192084980379`
- **Ersteller laut Roblox-Seite:** `@Vexyron_PluginDev`
- **Öffentlich sichtbare Referenzen:** Store-Beschreibung („clean and modern“) und öffentlich eingebettetes Vorschaubild.

### Abgrenzung und Verwendung

Für die Main-HUD- und Menü-Stilphasen wurden nur allgemeine, öffentlich sichtbare Merkmale betrachtet: kräftige Cartoon-Farben, dunkle Konturen, farbige Verläufe, große Icons, Tabs und Karten-Raster. Die Umsetzungen in `src/client/GameHudClient.lua`, `src/client/HudShellClient.lua`, `src/client/InventoryClient.lua`, `src/client/PetIndexClient.lua`, `src/client/QuestClient.lua` und `src/client/UIStyleClient.lua` verwenden eine eigene COLOSSUS-HATCH-Palette und eigene Roblox-UI-Instanzen. Echte Image-IDs werden ausschließlich aus dem separaten, owner-bereitgestellten Berry Basic UI Pack unterhalb verwendet; aus diesem Simulator-GUI-Pack werden weiterhin keine Icons oder Runtime-IDs übernommen.

Es wurden **keine kostenpflichtigen Pack-Dateien geladen oder kopiert**. Ebenso werden keine Original-Skripte, Decals, Icons, exakten Panel-Layouts, Texturen oder Runtime-Asset-IDs aus diesem Pack verwendet. Die oben genannte Asset-ID dokumentiert ausschließlich die Quelle der Stilreferenz und ist nicht Teil der Laufzeit. Inventar, Marktplatz, Fusion, Rebirth, Index, Quests, Tooltips, Turret-HUD und F3-Debug verwenden denselben eigenständigen Stil; keine Pack-Dateien oder Runtime-Asset-IDs werden dafür geladen.

**Credit:** Simulator GUI Pack by **Vexyron_PluginDev** als Stilreferenz; die Implementierung in diesem Repository ist eigenständig.

## Berry Basic UI 20 Icons Free Pack

- **Asset:** [Berry Basic UI 20 Icons Free Pack](https://create.roblox.com/store/asset/96940797507934/Berry-Basic-UI-20-Icons-Free-Pack)
- **Asset-ID:** `96940797507934`
- **Owner-Quelldatei:** `assets/studio-import/uiIcons.rbxm`
- **Im Modell eingebetteter Creator:** **AlgerDev**
- **Im Modell eingebettete Version:** `1.0.1`
- **Im Modell eingebetteter Rechtehinweis:** „Free for personal and commercial games. Attribution optional. No standalone paid redistribution.“

### Verifizierte Verwendung

Die acht verwendeten Image-IDs wurden direkt aus `Basic_UI_Pack/Templates/ImageLabels` und zusätzlich aus `AssetIds` gelesen, nicht aus der Store-Seiten-ID abgeleitet oder erfunden:

- `Inventory` → Bag, `Leaderboard` → Index, `Quests` → Quests, `Shop` → Shop.
- `Settings` → Options, `Coins` → Coins, `Gems` → echte Gems-Anzeige, `Close` → zentrale Schließen-Buttons.

`src/shared/UIAssetConfig.lua` enthält ausschließlich diese acht individuellen Image-IDs. `UIAssetClient` erzeugt primär **28 eigene prozedurale 128×128-Icons** zur Laufzeit über `AssetService:CreateEditableImage`, Draw-Methoden und `Content.fromObject`. Wenn Roblox die API in einem veröffentlichten Spiel blockiert, verwendet dasselbe nicht interaktive `ImageLabel` bei diesen acht Namen eine Berry-ID als `PackFallback`; alle 28 Namen besitzen außerdem eine eigene konfigurierte `GlyphFallback`, damit kein Icon leer bleibt. Die Pack-DemoGallery, ImageButtons, StringValues und Skripte werden nicht in die Laufzeit geladen. Es werden keine neuen Berry- oder sonstigen Roblox-Asset-IDs erfunden. Die vollständige Zuordnung steht in `docs/ui_shell_v1.md` und `docs/reference_ui_v1.md`.

**Credit:** Basic UI Pack by **AlgerDev**. Attribution ist laut Embedded-Lizenz optional und wird hier dennoch genannt. Eine eigenständige bezahlte Weiterverbreitung des Packs ist nicht Bestandteil dieses Tasks.

### Owner-Referenzen und prozedurale Ergänzung

Die drei zusätzlich owner-bereitgestellten Simulator-Referenzbilder und die danach gelieferte RGB-/Layout-Spezifikation dienen nur als visuelle Vorgabe. Es werden keine Referenzpixel, Screenshot-Hintergründe oder neuen Runtime-Asset-IDs in das Projekt kopiert. Fenster, BottomBevel, Rahmen, Glanzflächen, Icons und Pet-Karten werden aus eigenen Roblox-UI-Instanzen beziehungsweise prozeduralen Draw-Aufrufen erzeugt. Die Tier-Portraits clonen ausschließlich die bereits dokumentierten Owner-Animal-Templates; fehlende Varianten und Tints bleiben als prozedural gekennzeichnet. Die offene kommerzielle Rechteprüfung des Animals Packs bleibt davon unberührt.

## Stud Nature Starter Pack

- **Asset:** [Stud Nature Starter Pack](https://create.roblox.com/store/asset/97424713340885/Stud-Nature-Starter-Pack)
- **Asset-ID:** `97424713340885`
- **Owner-Quelldatei:** `assets/studio-import/NatureStarter.rbxm`
- **Laut Embedded-README:** **SYLINKTEN Studios**, Version `1.0.0-rc.1`
- **Im Embedded-README enthaltener Rechtehinweis:** „Free for your experiences, including commercial ones. Do not re-upload or resell the pack itself.“

### Verifizierte Verwendung

`assets/runtime/NatureTemplates.rbxmx` enthält 19 ausgewählte Originalmodelle. `assets/runtime/NatureDecor.rbxmx` platziert diese als 25 statische, in Studio editierbare Modelle mit 43 BaseParts und sieben Baum-Collidern unter `Workspace/ColossusHatch-World/NatureDecor`. Dieselben 19 Templates liegen für einen optionalen Fallback unter `ReplicatedStorage/AssetPacks/NatureTemplates`.

Nicht integriert sind das Showcase-Layout, `Trees/Alternatives`, `Editable_PartVersions`, Props/Fantasy und sämtliche Pack-Skripte einschließlich `SylinktenWind`. Meshes, Unions, Texturen und vorhandene individuelle Asset-Referenzen bleiben erhalten. `create_nature_decor.py` dokumentiert die Transformation und schreibt Source-/Conservative-Bounds sowie SHA-256-Hashes in `NatureDecor.manifest.json`.

**Credit:** Stud Nature Starter Pack by **SYLINKTEN Studios**. Die Nutzung erfolgt in diesem Spiel entsprechend der Embedded-README; ein erneutes Hochladen oder Verkaufen des Packs selbst ist nicht Bestandteil dieses Tasks.

## Animals Pack 100+ – Owner-Export und abgeleitete Laufzeit-Templates

- **Asset:** [Animals Pack 100+](https://create.roblox.com/store/asset/115938450122568/Animals-Pack-100)
- **Asset-ID:** `115938450122568`
- **Owner-Quelldatei:** `assets/studio-import/ANimals.rbxm`
- **Rechtehinweis:** In der bisher ausgewerteten Export-/Store-Information wurde keine eindeutige Lizenz für kommerzielle Nutzung oder Weitergaberechte bestätigt. Diese Rechte sind **nicht als geklärt angenommen**.

### Verifizierte Verwendung und Abgrenzung

`assets/blender/create_animal_templates.py` liest ausschließlich den Owner-Export und erzeugt `assets/runtime/AnimalTemplates.rbxmx`, ein Manifest und `src/shared/AnimalVariants.lua`. Die abgeleiteten Templates enthalten die 161 Original-MeshParts, SurfaceAppearances, vorhandenen VFX-Instanzen und alle 3.563 für Skinning benötigten Bones; alte Texture-Instanzen, leere Animationscontroller/Animators und nicht benötigte Editor-/Physics-Metadaten werden entfernt. Die individuellen Mesh-/Textur-Referenzen stammen aus dem Export und werden nicht erfunden. Hamster-/Crab-Fehlvarianten und die Idle-Bewegung sind als prozedurale Ergänzungen dokumentiert.

Die Nutzung erfolgt für den Owner in diesem Projekt. Vor einer öffentlichen Verteilung, einem Release oder einer eigenständigen Weitergabe des Packs beziehungsweise abgeleiteter Templates müssen Lizenz, kommerzielle Nutzung und Weitergaberechte mit dem Rechteinhaber geklärt werden. Die Store-Paket-ID wird nicht als einzelne Runtime-Mesh-ID verwendet und es gibt keinen `InsertService:LoadAsset`-Pfad.

## Combo-Audio – Engine Loop und PowerDown

### Engine Loop

- **Asset:** [Engine Loop](https://create.roblox.com/store/asset/141268701/Engine-Loop)
- **Asset-ID:** `141268701`
- **Creator:** [iiSiv](https://www.roblox.com/users/19674004/profile)
- **Technische Prüfung:** Die öffentliche [Roblox-Economy-API](https://economy.roblox.com/v2/assets/141268701/details) bestätigt `AssetTypeId = 3` für Audio und `IsPublicDomain = true`.
- **Herkunftsangabe des Creators:** iiSiv beschreibt im Asset-Text, dass der Sound nicht von einem Automotor aufgenommen, sondern mit Software aus Frequenz-Tönen und Tremolo **von Grund auf selbst erzeugt** wurde. Das Asset ist als `looped` getaggt.

### PowerDown

- **Asset:** [PowerDown](https://create.roblox.com/store/asset/162611968)
- **Asset-ID:** `162611968`
- **Creator:** [FlyScript](https://www.roblox.com/users/9509309/profile)
- **Technische Prüfung:** Die öffentliche [Roblox-Economy-API](https://economy.roblox.com/v2/assets/162611968/details) bestätigt `AssetTypeId = 3` für Audio und `IsPublicDomain = true`.
- **Lizenzhinweis des Creators:** FlyScripts öffentlich indexierter Profiltext erklärt alle seine Audio-Assets für nichtkommerzielle **und kommerzielle** Nutzung unter Creative Commons für frei verwendbar, sofern nichts Abweichendes angegeben ist. Die Beschreibung von `PowerDown` enthält keinen solchen Ausnahmevermerk.

### Roblox-Rahmen und Verwendung im Projekt

[Roblox erklärt zu Public Domain](https://en.help.roblox.com/hc/en-us/articles/203313230-How-Do-I-Make-Something-Public-Domain), dass Kopieren erlaubt ist und Creator-Store-Assets zur Verwendung in eigenen Experiences in Studio veröffentlicht werden. Die [Audio-Dokumentation](https://create.roblox.com/docs/audio/assets) bezeichnet Creator-Store-Audio als free-to-use für eigene Spiele; die [Creator Store Terms](https://en.help.roblox.com/hc/en-us/articles/21308223046932-Creator-Store-Terms) begrenzen die Asset-Nutzung auf Roblox Studio.

`GameConfig.Boss.Combo.RotationSoundId` verwendet `rbxassetid://141268701` und `PowerDownSoundId` verwendet `rbxassetid://162611968`. Die vorhandene `TurretClient`-Logik startet den Loop ab 2,0× Spin, folgt mit `PlaybackSpeed` und spielt Power-Down beim Verlust der letzten Lobby-Combo. Es wurden keine Audiodateien heruntergeladen oder hochgeladen und keine Pro-Sound-Effects-Assets verwendet.

**Credits:** Engine Loop by **iiSiv**; PowerDown by **FlyScript**. Die Quellen und Lizenzhinweise sind hier bewusst mit Links dokumentiert. Diese Zusammenstellung ist keine Rechtsberatung; vor einer Veröffentlichung sollen die verlinkten Asset- und Profilhinweise erneut geprüft werden.

## Turret-Schusssound – Short laser gun shot

- **Roblox-Asset:** [mixkit-short-laser-gun-shot-1670](https://create.roblox.com/store/asset/134876319507428/mixkitshortlasergunshot1670)
- **Asset-ID:** `134876319507428`
- **Roblox-Uploader:** [WeezyNaye](https://www.roblox.com/users/7890955903/profile), Creator-ID `7890955903`
- **Technische Prüfung:** Die öffentliche [Roblox-Economy-API](https://economy.roblox.com/v2/assets/134876319507428/details) bestätigt `AssetTypeId = 3` für Audio und `IsPublicDomain = true`.
- **Ursprüngliche Quelle:** [Mixkit – Laser Sound Effects](https://mixkit.co/free-sound-effects/laser/) führt **Short laser gun shot** mit einer Dauer von etwa einer Sekunde.
- **Lizenz:** Die [Mixkit Sound Effects Free License](https://mixkit.co/license/modal/sfxFree/) erlaubt kommerzielle und nichtkommerzielle Projekte ausdrücklich einschließlich Videospielen und die Verwendung als Bestandteil eines größeren Endprodukts. Sie verbietet die Weitergabe des einzelnen Items als Stock, in einem Tool oder Template sowie mit Quelldateien und das Ausgeben als eigenes Werk.

**Reupload-Risiko und Owner-Entscheidung:** Der verwendete Roblox-Eintrag ist ein Reupload durch WeezyNaye, nicht ein nachweislich direkter Upload von Mixkit. `IsPublicDomain = true` und das [Roblox Audio Upload License Agreement](https://en.help.roblox.com/hc/en-us/articles/23359485439124-Audio-Upload-License-Agreement) belegen nicht allein, dass der Uploader die zugrunde liegenden Rechte für diesen einzelnen Stock-Sound weitergeben durfte. Der Owner wurde auf dieses Risiko ausdrücklich hingewiesen und hat die Verwendung genau dieser verlinkten ID dennoch ausgewählt. Das ist eine dokumentierte Owner-Entscheidung, **keine abschließende Rechtsfreigabe**. Vor einer Veröffentlichung sollen Asset und Lizenz erneut geprüft werden; ein eigener Upload desselben Mixkit-Sounds durch den Owner wäre die eindeutigere Alternative.

`GameConfig.Turret.ShotSoundId` verwendet `rbxassetid://134876319507428` ausschließlich nach einem serverseitig akzeptierten manuellen oder automatischen Cannon-Schuss. Es wurden keine Audiodateien heruntergeladen oder hochgeladen. Details stehen in [`cannon_audio_v1.md`](cannon_audio_v1.md).

**Credits:** Short laser gun shot via **Mixkit**; Roblox-Uploader **WeezyNaye**. Die Nennung erfolgt zur transparenten Herkunftsdokumentation. Diese Zusammenstellung ist keine Rechtsberatung.

## Hintergrundmusik – Owner-ausgewählte Roblox-Audio-Assets

- **Track 1:** [Marimba Street Celebrations](https://create.roblox.com/store/asset/129345637953330/Marimba-Street-Celebrations?keyword=marimba&pageNumber=0&pagePosition=11), Asset-ID `129345637953330`.
- **Track 2:** [Marimba Sunshine](https://create.roblox.com/store/asset/86098854099019/Marimba-Sunshine?keyword=marimba&pageNumber=0&pagePosition=6), Asset-ID `86098854099019`.

Beide Links und IDs stammen ausdrücklich vom Owner. **Die Rechte wurden nicht unabhängig verifiziert**; aus der Owner-Auswahl allein werden weder Public Domain noch kommerzielle Nutzungs- oder Weitergaberechte abgeleitet. Vor einer Veröffentlichung sind Asset-Seiten, Uploader und Rechte erneut zu prüfen. Es wurden keine Audiodateien heruntergeladen, umcodiert oder hochgeladen und keine Creator-Angaben erfunden.

`GameConfig.Music` enthält beide URIs in der oben genannten Reihenfolge und `Volume = 0.35`. `MusicClient` spielt sie klientseitig unter `SoundService` mit `Looped = false` und verkettet ihre natürlichen `Ended`-Events zu **Track 1 → Track 2 → Track 1 → …**. Es gibt kein neues Remote und kein Server-Audio; Combo- und Turret-Sounds bleiben unverändert. Details und offene Audio-Abnahme stehen in [`background_music_v1.md`](background_music_v1.md).

## Rechteprüfung 2027-01-01 – aktueller Hold

Dieser neue Abschnitt präzisiert den aktuellen Stand, ohne die historische Herkunftsdokumentation umzuschreiben. Öffentliche Roblox-Metadaten und Quellen wurden geprüft; das ist keine Rechtsberatung und keine abschließende Rechtsfreigabe.

- **Schalen-Aufprall `131554175554758`:** Uploader `daon2000`, Audio und `IsPublicDomain = true`. Die namensgleiche [ZapSplat-Quelle](https://www.zapsplat.com/music/bullet-impact-concrete-brick-3/) verwendet eine Standard License; Dateiidentität und Upload-Rechtekette sind nicht bewiesen. **Nicht freigegeben und nicht integriert.**
- **Kristall-Ping `5226834046`:** Uploader `Unryzen`; die Description verweist ausdrücklich auf **Terraria** („20 robux wasted on another sound effect from Terraria…“). **Abgelehnt.**
- **Weakspot-Chime `76843646912123`:** Uploader `gamerkudbu`; namensgleiche [Envato-Quelle](https://elements.envato.com/crystal-chime-whoosh-DFA59G4), aber keine bewiesene Lizenz-/Upload-Kette. **Nicht freigegeben und nicht integriert.**
- **Hatch-Fanfare `79394794551747`:** Uploader `Azuritten`; Description ausdrücklich **„straight from the files“**. **Als unklarer Game-File-Rip abgelehnt.**
- **Musik `129345637953330` und `86098854099019`:** Creator **DistrokidOfficial** (`7135127272`), `IsPublicDomain = true`, leere Descriptions. Die Rechtekette ist nicht bewiesen; `Music.Enabled = false` deaktiviert beide Tracks fail-closed bis zum Nachweis.

Für Animals Pack `115938450122568` belegt `IsPublicDomain = true` ebenfalls nicht die Rechte des Uploaders oder die kommerzielle Nutzung abgeleiteter Templates. Schriftliche Klärung bleibt erforderlich. Als Ersatzweg sind die [Mixkit Sound Effects Free License](https://mixkit.co/license/modal/sfxFree/) und die im [Release-Audit](audits/release_decisions_2027-01-01.md) verlinkten Kategorien dokumentiert. Der Owner muss Originaldateien selbst herunterladen, die Lizenz sichern, selbst bei Roblox hochladen und neue IDs plus Nachweise liefern. Details und Entscheidungen stehen in [`audits/release_decisions_2027-01-01.md`](audits/release_decisions_2027-01-01.md).

## Audio-Aktualisierung 2027-01-01 – offizielle Roblox-Kataloge

Dieser Nachtrag ersetzt den vorherigen Hold **nur für die neu konfigurierten Audio-Assets**. Die frühere Prüfung der abgelehnten IDs bleibt als Verlauf erhalten. Rechtsgrundlage ist nicht allein `IsPublicDomain = true`, sondern Roblox’ Dokumentation des offiziellen lizenzierten Katalogs:

- [Action Needed – Upcoming Changes to Asset Privacy for Audio](https://devforum.roblox.com/t/action-needed-upcoming-changes-to-asset-privacy-for-audio/1701697): Roblox bezeichnet den offiziellen Katalog von Music und SFX einschließlich Pro Sound Effects als öffentlich und für Entwickler in ihren Experiences nutzbar.
- [Update – Changes to Asset Privacy for Audio](https://devforum.roblox.com/t/update-changes-to-asset-privacy-for-audio/1715717): bestätigt den professionellen SFX-Katalog in Partnerschaft mit Pro Sound Effects.
- [Using Licensed Music on Roblox](https://en.help.roblox.com/hc/en-us/articles/360000927163-Using-Licensed-Music-on-Roblox): APM-Musik ist **royalty-free für die Roblox-Plattform**, mit dort genannten Grenzen wie höchstens 250 gleichzeitig lizenzierten Tracks pro Experience. Separate Downloads oder eine Nutzung außerhalb der erlaubten Roblox-Spielverwendung sind nicht davon abgeleitet.

| Verwendung | Konfiguriertes Asset | Creator / Nachweisstand |
| --- | --- | --- |
| Schalen-Impact | [Rock Impacts 13 (SFX)](https://create.roblox.com/store/asset/9118628948/Rock-Impacts-13-SFX), `9118628948` | `ProSoundEffects`; öffentliche Metadaten: Audio, 0,5 s, „Rock Impacts, Hit Granite with Wood“, Category `Rocks - Hits`, „Courtesy of Pro Sound Effects.“ |
| Kristall-Ping | [Synth Sparkle Tone High Pitch Bell Tone Ding (SFX)](https://create.roblox.com/store/asset/9126073011/Synth-Sparkle-Tone-High-Pitch-Bell-Tone-Ding-SFX), `9126073011` | Store-Such-Snippets: `ProSoundEffects`, Full Name `... Ding 3`, 2,5 s, Category `User Interface`, „Courtesy of Pro Sound Effects.“ Der direkte Economy-Abruf war technisch nicht lesbar; Metadaten daher nur Snippet-Nachweis. |
| Weakspot-Chime | [Synth Sparkle Tone High Pitch Bell Tone Burst (SFX)](https://create.roblox.com/store/asset/9126072433/Synth-Sparkle-Tone-High-Pitch-Bell-Tone-Burst-SFX), `9126072433` | Store-Such-Snippets: `ProSoundEffects`, Full Name `... Burst 10`, 1,4 s, Category `User Interface`, echoey ring. Ebenfalls nur Snippet-Nachweis. |
| Hatch-Fanfare | [Show Fanfare 3](https://create.roblox.com/store/asset/1836370118/Show-Fanfare-3), `1836370118` | `APMOfficial`; öffentliche Metadaten: Audio, `IsPublicDomain = true`; Store-Snippet: etwa 0:10, Sound Effect. |
| Musik 1 | [Simply Marimba](https://create.roblox.com/store/asset/1840485563/Simply-Marimba), `1840485563` | `APMOfficial`; öffentliche Metadaten: Audio, `IsPublicDomain = true`; Suchkontext APM/Themes International. |
| Musik 2 | [Happy Song](https://create.roblox.com/store/asset/1843403987/Happy-Song), `1843403987` | `APMOfficial`; öffentliche Metadaten: Audio, `IsPublicDomain = true`; Suchkontext APM/Themes International. |

Die vier Effekte verwenden die Owner-Vorgaben **0,35/6**, **0,45/4**, **0,55/4** und **0,70/1** bei 250 Studs. Die Musik verwendet `1840485563 → 1843403987 → 1840485563` bei 0,35. Combo- und Turret-Audio bleiben unverändert. Diese Zusammenstellung ist eine plattformspezifische Lizenzdokumentation, **keine Behauptung weltweiter kommerzieller Freigabe und keine Rechtsberatung**. Reale Roblox-Verfügbarkeit, tatsächliche Dateidauer, Wiedergabe, Lautstärke und Geräte-Mix bleiben **UNVERIFIED**.

## Animals-Ersatzrecherche 2027-01-01

Der Owner hat einen **lizenzklaren visuellen Ersatz** für `115938450122568` gewählt. Bis zur konkreten Mapping- und Upload-Freigabe werden keine alten oder neuen Tierdateien verändert. Die Recherche findet geeignete Quellenarten, aber noch keine freigegebene endgültige 42-Art-Zuordnung:

- [Quaternius – Ultimate Animated Animal Pack](https://quaternius.com/packs/ultimateanimatedanimals.html): offiziell **CC0**, zwölf animierte Tiere in FBX/OBJ/Blend/glTF, ausdrücklich auch kommerziell. [Poly Pizza – Animated Animal Pack](https://poly.pizza/bundle/Animated-Animal-Pack-ILAPXeUYiS) listet Cow, Donkey, Deer, Alpaca, Bull, Fox, Shiba Inu, Stag, Husky, Wolf, White Horse und Horse jeweils mit CC0.
- [Poly Pizza – Farm Animal Pack](https://poly.pizza/bundle/Farm-Animal-Pack-1kUvRTPLzT): sieben Tiere einschließlich Llama, Horse, Cow und Zebra, jeweils CC0.
- [Poly Pizza – Animals](https://poly.pizza/bundle/Animals-ULEaWm7bsY): 64 Modelle mit je einzeln ausgewiesener Lizenz. Quaternius-Einträge sind CC0; Poly by Google und jeremy sind **Creative Commons Attribution**, also CC-BY 3.0. Die Liste enthält unter anderem Hamster, Owl, Crab, Turtle, Koala, Capybara, Gorilla, Parrot, Jellyfish, Ostrich und Kangaroo.
- [Offizielle Poly-Pizza-API-Dokumentation](https://poly.pizza/docs/api/v1.1): liefert pro Modell Download-Link und fertigen `Attribution`-Text; die API benötigt einen kostenlosen eigenen API-Key. Es wurde kein Key angefragt, kein Secret übermittelt und keine Cloudflare-Sperre umgangen.

CC-BY erfordert eine sichtbare Credits-Liste mit Modeltitel, Creator, Quelllink, Lizenz und Änderungsvermerk. Eine pauschale Nennung „Poly Pizza“ allein genügt nicht. Vor der Umsetzung müssen die Original-GLB-ZIPs technisch auf Artidentität, Mesh-/Rig-Umfang, Dreiecke, Animationen und eingebettete Texturen geprüft werden. Erst danach werden die 42 bestehenden Pet-IDs, Stats und UIDs nach Möglichkeit auf Ersatzmodelle abgebildet; DataStore v9 und `MaxProcessedRewards = 4096` bleiben unverändert.

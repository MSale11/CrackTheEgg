# Assets

## Generiertes P0-Starterpack

Unter [`generated/`](generated/README.md) liegt ein originales Blender-Starterpack mit **14 Low-Poly-Assets**: Kanone, drei Ei-Schalen, sechs Starter-Pets, CannonPad, PetSlot, HatchConsole und StarterPlatform. Es enthält FBX-Dateien, eine Blend-Datei, Vorschau-Bilder, Manifest und Validierung.

- [Fertiges ZIP-Paket](ColossusHatch_P0_Starterpack.zip)
- [Import- und Asset-Dokumentation](generated/README.md)
- [Kontaktblatt](generated/previews/Starterpack_ContactSheet.png)
- [Quellen und Nutzungsrechte](generated/SOURCES.md)
- [Blender-Generierung](blender/README.md)

Die FBX-/Blend-Dateien sind Quellen und werden **nicht automatisch durch Rojo synchronisiert**. Für den direkt startbaren Slice baut `src/server/AssetFactory.lua` native Roblox-Part-Modelle nach, die bereits in Welt, Boss und Pet-Darstellung integriert sind. Für eine spätere direkte FBX-Nutzung sind Import 3D, Roblox-Asset-IDs und gegebenenfalls die Mesh-/Image-APIs erforderlich.

## Studio-Exporte: Eier und Animals

Unter [`studio-import/`](studio-import/) liegen die Owner-bereitgestellten Dateien `EGG.rbxm` und `ANimals.rbxm`. Der Egg-Export enthält acht Modelle; der Animals-Export enthält 161 Modelle mit 42 unterschiedlichen Tiernamen in vier Optikordnern. Die tatsächlich enthaltenen Mesh-/Textur-IDs sind in `src/shared/EggTiers.lua` hinterlegt.

Zur Laufzeit werden die Packdateien nicht vollständig geladen. Eier verwenden ein MeshPart pro Boss-Layer; Animals verwenden ein MeshPart mit SurfaceAppearance pro sichtbarem Pet. Die Erzeugung erfolgt über die offiziellen AssetService-APIs mit lazy Template-Caches und prozeduralem beziehungsweise TextureContent-Fallback. Rig-, Bone-, Animations- und Particle-Instanzen des Animals-Exports bleiben ungenutzt. Zuordnungen, Stats und offene Studio-Abnahme stehen in [`docs/egg_tiers_v1.md`](../docs/egg_tiers_v1.md) und [`docs/animal_catalog_v1.md`](../docs/animal_catalog_v1.md).

## Studio-Exporte: Berry-Icons und Nature-Deko

`studio-import/uiIcons.rbxm` ist das owner-bereitgestellte Berry Basic UI Pack mit 20 Icons. Verwendet werden acht direkt aus `Templates/ImageLabels`/`AssetIds` verifizierte individuelle Image-IDs in `src/shared/UIAssetConfig.lua`; DemoGallery und Pack-Skripte werden nicht geladen.

`studio-import/NatureStarter.rbxm` ist das owner-bereitgestellte Stud Nature Starter Pack. `runtime/NatureTemplates.rbxmx` enthält nur die 19 verwendeten Originalmodelle. `python3 assets/blender/create_nature_decor.py` erzeugt daraus `runtime/NatureDecor.rbxmx` mit 25 statischen Platzierungen und `runtime/NatureDecor.manifest.json` mit Bounds und SHA-256-Hashes. Das vollständige Showcase-Pack, Alternatives und Wind-Skripte werden nicht in die Laufzeit geladen. Rechte und Credits stehen in [`docs/THIRD_PARTY_NOTICES.md`](../docs/THIRD_PARTY_NOTICES.md), die Platzierungen in [`docs/nature_decor_v1.md`](../docs/nature_decor_v1.md).

## Statische Laufzeit-Plattformen

`blender/create_runtime_platform.py` erzeugt reproduzierbar `runtime/StarterPlatform.model.json`, `runtime/BossPlatform.model.json` und `runtime/PlayerPlatforms.model.json` aus `src/shared/GameConfig.lua`. Rojo mappt alle drei Modelle in `Workspace/ColossusHatch-World`, sodass sie bereits vor dem Play-Test sichtbar und editierbar sind. Die Hauptplattform hat 360 Studs Durchmesser und einen neutralen Spawn; die separate Bossplattform hat 180 Studs Durchmesser und liegt bei Z = −330. `PlayerPlatforms` enthält acht Plattformen mit je 140 Studs Durchmesser auf einem 260-Studs-Ring sowie acht kollidierende Brücken mit je 14 × 8 Studs. Jede Plattform besitzt `PlatformTop` als PrimaryPart, einen `PlatformForward`-Marker und die Attribute `PlayerIndex`, `PlatformRadius`, `ForwardX`, `ForwardZ` und `StaticWorld`. `TeamService` liest Position und Richtungsattribute zur Runtime und erzeugt nur fehlende Plattformen oder Brücken als Fallback. Nach Config- oder Generatoränderungen alle drei JSON-Dateien neu erzeugen und anschließend den Rojo-Build wiederholen.

## UIverse-inspiriertes HUD

`src/client/GameHudClient.lua` enthält eine eigenständige Luau-Umsetzung eines dunklen, animierten Main-HUDs mit Coins, Boss-HP, Navigation, Vorteilskarten, Einstellungen und Toasts. Inventar, Marktplatz und Pet-Tooltips verwenden dasselbe Design. Es wurden keine Originaldateien oder Skripte des Kits importiert.

Quelle und Credit: [UIverse Main HUD Kit (Free) by BeePlayz000](../docs/THIRD_PARTY_NOTICES.md). Details zu Umfang und nicht übernommenen Fremd-Systemen stehen in der Third-Party-Notiz.

## Integrationsregeln

1. Namen und Hierarchie aus `contracts/asset_anchors.md` exakt übernehmen.
2. `Cannon_Muzzle`, `Cannon_Pivot`, `Slot_01`…`Slot_10`, `ShellLayer_1`…`ShellLayer_5`, `Boss_WeakspotAnchor` und `Boss_CorePetAnchor` nicht umbenennen.
3. Boss- und Reward-Logik serverseitig lassen; Client-Assets dürfen keine Autorität erhalten.
4. Fehlende optionale VFX/SFX nicht durch Fehler im Core Loop ersetzen; der Fail-Safe bleibt aktiv.
5. Bei externen Assets zuerst Lizenz, kommerzielle Nutzung und Weitergaberechte prüfen. Originaldateien nicht ungeprüft in ein öffentliches Repository committen.

Die nativen Layer-Break- und Hatch-Effekte sind bereits in `src/server/JuiceService.lua` und `src/client/JuiceClient.lua` integriert; Regeln und Caps stehen in [`docs/juice_v1.md`](../docs/juice_v1.md). Weitere finale VFX- und Audio-Assets sowie Rigging und Animationen bleiben für spätere Asset-Polish-Sprints offen. Das grundlegende UIverse-inspirierte HUD ist bereits in `src/client/` integriert.

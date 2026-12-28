# Assets

## Generiertes P0-Starterpack

Unter [`generated/`](generated/README.md) liegt ein originales Blender-Starterpack mit **14 Low-Poly-Assets**: Kanone, drei Ei-Schalen, sechs Starter-Pets, CannonPad, PetSlot, HatchConsole und StarterPlatform. Es enthält FBX-Dateien, eine Blend-Datei, Vorschau-Bilder, Manifest und Validierung.

- [Fertiges ZIP-Paket](ColossusHatch_P0_Starterpack.zip)
- [Import- und Asset-Dokumentation](generated/README.md)
- [Kontaktblatt](generated/previews/Starterpack_ContactSheet.png)
- [Quellen und Nutzungsrechte](generated/SOURCES.md)
- [Blender-Generierung](blender/README.md)

Die FBX-/Blend-Dateien sind Quellen und werden **nicht automatisch durch Rojo synchronisiert**. Für den direkt startbaren Slice baut `src/server/AssetFactory.lua` native Roblox-Part-Modelle nach, die bereits in Welt, Boss und Pet-Darstellung integriert sind. Für eine spätere direkte FBX-Nutzung sind Import 3D, Roblox-Asset-IDs und gegebenenfalls die Mesh-/Image-APIs erforderlich.

## Statische Laufzeit-Plattformen

`blender/create_runtime_platform.py` erzeugt reproduzierbar `runtime/StarterPlatform.model.json` und `runtime/BossPlatform.model.json`. Rojo mappt beide Modelle in `Workspace/ColossusHatch-World`, sodass sie bereits vor dem Play-Test sichtbar sind. Die Hauptplattform hat 360 Studs Durchmesser und einen neutralen Spawn; die separate Bossplattform hat 180 Studs Durchmesser und liegt bei Z = −330. Nach Änderungen am Generator beide JSON-Dateien neu erzeugen und anschließend den Rojo-Build wiederholen.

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

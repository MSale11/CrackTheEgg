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

## Integrationsregeln

1. Namen und Hierarchie aus `contracts/asset_anchors.md` exakt übernehmen.
2. `Cannon_Muzzle`, `Cannon_Pivot`, `Slot_01`…`Slot_10`, `ShellLayer_1`…`ShellLayer_5`, `Boss_WeakspotAnchor` und `Boss_CorePetAnchor` nicht umbenennen.
3. Boss- und Reward-Logik serverseitig lassen; Client-Assets dürfen keine Autorität erhalten.
4. Fehlende optionale VFX/SFX nicht durch Fehler im Core Loop ersetzen; der Fail-Safe bleibt aktiv.
5. Bei externen Assets zuerst Lizenz, kommerzielle Nutzung und Weitergaberechte prüfen. Originaldateien nicht ungeprüft in ein öffentliches Repository committen.

Finale UI-, VFX- und Audio-Assets sowie Rigging und Animationen sind für spätere Asset-Polish-Sprints vorgesehen.

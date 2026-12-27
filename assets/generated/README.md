# COLOSSUS HATCH – P0 Starterpack

![P0 Starterpack Kontaktblatt](previews/Starterpack_ContactSheet.png)

Dieses Paket enthält **14 originale, prozedural erstellte Low-Poly-Assets** für den Vertical Slice. Es wurden keine fremden Modelle, Texturen oder HDRI-Dateien verwendet. Generator und Quellen liegen unter [`assets/blender/`](../blender/README.md).

## Inhalt

| Gruppe | Dateien |
| --- | --- |
| Kanone | `fbx/Cannon.fbx` mit `Cannon_Pivot` und `Cannon_Muzzle` |
| Ei-Boss | `fbx/ShellLayer_1.fbx`, `ShellLayer_2.fbx`, `ShellLayer_3.fbx` |
| Starter-Pets | `StarterPup`, `EmberPup`, `FrostPup`, `VoltPup`, `CrownPup`, `VoidPup` als eigene FBX-Dateien |
| Stationen | `CannonPad.fbx`, `PetSlot.fbx`, `HatchConsole.fbx`, `StarterPlatform.fbx` |
| Gesamtpaket | `fbx/Starterpack_All_Meshes.fbx` und `ColossusHatch_P0_Starterpack.blend` |
| Vorschau | Einzelbilder sowie `previews/Starterpack_ContactSheet.png` und `Starterpack_Overview.png` |
| Prüfung | `manifest.json` und `validation.json` |

## Empfohlener Import in Roblox Studio

Für den echten Spieleinbau die **Einzeldateien** verwenden. Die gemeinsame `Starterpack_All_Meshes.fbx` ist für eine schnelle visuelle Prüfung praktischer, enthält die Modelle aber in einem Raster und **ohne die Anker-Empty-Objekte**.

1. In Roblox Studio den **Import 3D**-Dialog öffnen.
2. Eine FBX-Datei aus `fbx/` importieren. Falls der Dialog Mehrfachauswahl unterstützt, können mehrere Dateien gemeinsam ausgewählt werden.
3. Maßstab und Ausrichtung kontrollieren. Die Modelle sind für **1 Blender Unit = 1 Roblox Stud** ausgelegt; der Import-Dialog kann dennoch eine eigene Skalierung verwenden.
4. Die importierten Wurzeln exakt benennen. Die Pet-Namen entsprechen bereits `EggTiers.lua`.
5. `PetSlot.fbx` als `Slot_01` importieren und für `Slot_02` bis `Slot_10` duplizieren.
6. Die drei Ei-Dateien getrennt unter `EggBoss` einordnen und den aktiven Layer über den bestehenden Server-Code steuern.
7. Materialien prüfen: Basisfarben werden exportiert; Neon-/Emission-Effekte müssen in Roblox gegebenenfalls über `Material = Neon` und Transparenz nachgestellt werden.
8. Das Ergebnis in Studio testen. Der FBX-Reimport in Blender ersetzt keinen Roblox-Import- und Performance-Test.

## Anker

| Asset | Exportierte Anker |
| --- | --- |
| Cannon | `Cannon_Pivot`, `Cannon_Muzzle` |
| ShellLayer_1 / 2 / 3 | `Boss_WeakspotAnchor` |
| ShellLayer_3 | zusätzlich `Boss_CorePetAnchor` |
| CannonPad | `PadSpawn` |
| PetSlot | `PetAnchor` |
| HatchConsole | `SubmittedEggAnchor` |
| StarterPlatform | `SpawnAnchor` |

Blender-Empty-Objekte können je nach Importer als Null-Objekte erscheinen oder ignoriert werden. In diesem Fall die Anker als `Attachment` oder transparentes `BasePart` anhand der Blend-Datei ergänzen. Die verbindlichen Namen stehen in [`contracts/asset_anchors.md`](../../contracts/asset_anchors.md).

## Scope und Grenzen

- Originale Low-Poly-Basis für Prototyping und weiteren Asset-Polish, keine finalen AAA-Modelle.
- Keine Rigs, Skelett-Animationen, Skripte, Sounds oder Roblox-Asset-IDs enthalten.
- FBX- und Blend-Dateien werden **nicht automatisch von Rojo geladen**; der Import in Studio ist erforderlich.
- Die nativen Part-Umsetzungen in `src/server/AssetFactory.lua` sind bereits in den Slice integriert. Die FBX-Dateien bleiben alternative Quellen und sind nicht automatisch verbunden.

## Validierung

- **14 Einzel-FBX-Dateien** erfolgreich reimportiert.
- **Gemeinsame FBX** erfolgreich reimportiert: 15 Meshes, 18.463 Dreiecke.
- Exakte Anker-Namen, positive Bounding Boxes und plausible Abmessungen geprüft.
- Details stehen in [`validation.json`](validation.json) und [`manifest.json`](manifest.json).

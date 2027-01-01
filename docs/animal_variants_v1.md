# Animal-Varianten, Fusion und VFX

Status: **Base → Gold → Diamond → Rainbow ist implementiert**. Die Optik folgt der persistenten Fusionsvariante, nicht mehr der Rarity. Die sechs Rarities Common/Rare/Epic/Legendary/Mythic/Godly bleiben für Drop-Wahrscheinlichkeiten und ihren eigenen Stats-Multiplikator unverändert.

## Verbindliche Fusionsregeln

| Aktuelle Variante | Rezept | Ergebnis | Ergebnis-Stats |
| --- | --- | --- | ---: |
| Base | 3 × Base | Gold | ×1.6 |
| Gold | 3 × Gold | Diamond | ×2.8 |
| Diamond | 3 × Diamond | Rainbow | ×5.0 |
| Rainbow | — | Maximum | ×5.0 |

Base selbst hat den Multiplikator ×1. Es werden drei nicht ausgerüstete Pets mit gleicher `petId` und Variante verbraucht; unterschiedliche Traits blockieren die Fusion nicht mehr. Die Fusion bleibt kostenlos und wird innerhalb `DataManager.updatePlayer` serverseitig erneut geprüft. Das Ergebnis erbt das höchste Tier und die **niedrigste Input-Rarity**. Den Trait erbt es nur, wenn alle drei Pets denselben Wert einschließlich „kein Trait“ besitzen; bei gemischten Traits bleibt es ohne Trait. Es erhält eine neue Server-UID und `acquiredAt` und bleibt unausgerüstet. Die Auto-Auswahl gruppiert nicht mehr nach Trait, verwendet sonst exakt dieselben Verfügbarkeitsregeln und bietet an Variantenmaxima keine unmögliche Gruppe an. Trait-Items, Rarity-Upgrades und Recycling sind in [`pet_items_v1.md`](pet_items_v1.md) dokumentiert.

**Snail** besitzt real nur Base/Gold/Diamond. Diamond ist daher ihr Maximum; ein gespeicherter oder angefragter Rainbow-Wert wird auf Diamond normalisiert und nicht fusioniert. **Hamster und Crab** besitzen im Export nur Diamond. Für sie sind Base/Gold/Rainbow zusätzlich als vollständige spielbare Progressionskette freigegeben, aber ausdrücklich als prozedurale Varianten gekennzeichnet.

## DataStore-Migration (v4, aktuell v6)

`GameConfig.Version` ist jetzt **6**. Die Variantenmigration wurde in **v4** eingeführt; v5 ergänzte additiv `traitItems` und `rarityShards`, v6 ergänzt Lebenszeit-Zähler, Reward-Outbox-Marker und Rebirth-Historien. `EggTiers.migratePetVariants` migriert Inventar-Pets und `pendingRewards` idempotent:

| Alter Wert | Neuer Wert |
| --- | --- |
| Normal | Base |
| Shiny | Gold |
| Void | Diamond |
| fehlend/unbekannt | Base; Snail Rainbow wird zusätzlich auf Diamond gecappt |

Neue Hatches starten mit **Base**; das entfernte StarterPack gewährt kein StarterPet mehr. `DataManager.loadPlayer` fügt Offline-Rewards erst nach dem ersten `migrateData`-Aufruf in `pendingRewards` ein; deshalb läuft die Variantenmigration nach diesem Einfügen ein zweites Mal. Dadurch werden alte Offline-/Pending-Rewards nicht mit einem Legacy-Wert ausgegeben. Rarity, Tier, Trait, UID und übrige Save-Felder bleiben erhalten. Die echte Produktivmigration bis v9 und Rejoin bleiben eine offene DataStore-Abnahme.

## Original-Templates und Effekte

Die Owner-Datei [`assets/studio-import/ANimals.rbxm`](../assets/studio-import/ANimals.rbxm) bleibt unverändert. `python3 assets/blender/create_animal_templates.py` konvertiert sie mit Rojo und erzeugt reproduzierbar:

- [`assets/runtime/AnimalTemplates.rbxmx`](../assets/runtime/AnimalTemplates.rbxmx)
- [`assets/runtime/AnimalTemplates.manifest.json`](../assets/runtime/AnimalTemplates.manifest.json)
- [`src/shared/AnimalVariants.lua`](../src/shared/AnimalVariants.lua)

Die Laufzeit-Templates enthalten **161 Originalmodelle mit 161 MeshParts und SurfaceAppearances, 771 ParticleEmittern (692 enabled), 117 PointLights, 117 VFX-Parts/WeldConstraints, 179 Attachments und allen 3.563 Bones**. Alle 161 Meshes behalten `HasSkinnedMesh = true`; die Bones sind für die korrekte Skinned-Mesh-Darstellung und Skalierung erforderlich. Entfernt werden weiterhin 1.200 alte Texture-Instanzen, 161 leere AnimationController, 160 Animators sowie Kamera-/ObjectValue-/SharedString-/Physics-Metadaten. Alle verbleibenden Referenzen werden geprüft. `ReplicatedStorage.AssetPacks.AnimalTemplates` enthält nicht das vollständige Showcase-Rig und keine Pack-Animationen.

Die Originaldatei erfüllt bei jedem Mesh die Beziehung `size = InitialSize × ScaleFactor`. Diese Beziehung und der originale `ScaleFactor` bleiben jetzt unverändert erhalten, statt die Metadaten künstlich auf `1` umzuschreiben. `AnimalVariants.lua` enthält zusätzlich `SourceScale` je Variante; prozedurale Hamster-/Crab-Varianten erben den Wert ihres Diamond-Templates. Generator und `scripts/validate_animal_scaling.py` prüfen alle 161 Beziehungen, die Skinning-Flags und die 3.563 Bones.

`AssetFactory.createPet(petId, scale, variant)` clont das Template der gespeicherten Variante. Mesh, Bones und VFX behalten ihre relativen CFrames; `PrimaryPart` ist `AnimalMesh`. `ScaleTo` erhält einen **absoluten kanonischen Faktor**, deshalb berechnet `FormationMath.getCanonicalPetScale` ihn als `currentScale × importedScale`. Für Templates ist `currentScale` der autoritative `SourceScale`, für den neuen AssetService-Fallback `model:GetScale()`. Nach `ScaleTo(canonicalScale)` wird `AnimalMesh.Size` zusätzlich auf `nativeSize × importedScale` gesetzt. `SourceScale`, `CanonicalScale`, `NativeSize` und `FinalSize` werden repliziert, damit die tatsächlichen Werte in Studio direkt prüfbar sind. Die Positionierung erfolgt über die sichtbare PrimaryPart-Höhe über dem PetAnchor. VFX-Parts sind nicht kollidierend, nicht abfragbar und nicht berührbar. Der AssetService-Pfad bleibt als Mesh-Fallback mit `VFXStatus = "Unavailable"` erhalten. Prozedurale Varianten entfernen die geerbte Donor-`SurfaceAppearance` und verwenden ihre eigene ColorMap direkt als URI-`TextureContent`; ein falsches Diamond-Appearance bleibt nicht als Fallback erhalten.

### Reale Variantenverteilung

| Variante | Modelle | Modelle mit Particles | Particles | Enabled | PointLights |
| --- | ---: | ---: | ---: | ---: | ---: |
| Base | 40 | 5 | 49 | 37 | 5 |
| Gold | 40 | 31 | 163 | 152 | 35 |
| Diamond | 42 | 34 | 190 | 178 | 40 |
| Rainbow | 39 | 32 | 369 | 325 | 37 |

Die unterschiedlichen Original-Texturen und VFX werden nicht durch eine Rarity-Farbe ersetzt. Base-Effekte existieren nur bei Triceratops, Jellyfish, Unicorn, Seal und Owl. Tiere ohne ParticleEmitter oder PointLight bleiben bewusst ohne diese Effekte.

### Prozedurale Hamster-/Crab-Ergänzungen

Für fehlende Hamster-Varianten verwendet die Darstellung das reale Hamster-Diamond-Template und **Frog** als Farbdonor. Bei Crab ist der Farbdonor **Goldfish**. Mesh und VFX-Stammbaum stammen aus Diamond; die geerbte Donor-`SurfaceAppearance` wird entfernt und die varianten-eigene ColorMap direkt über `Content.fromUri` als `MeshPart.TextureContent` gesetzt. Varianten-Tint und Particle-/PointLight-Farben unterscheiden Base/Gold/Rainbow; Roughness-, Metalness- und TexturePack-Maps werden bei diesem direkten Pfad vorerst nicht verwendet. Rainbow verwendet eine prozedurale Farbsequenz. Diese sechs ergänzten Varianten tragen `Procedural = true` in `AnimalVariants` und `AssetStatus = "ProceduralVariant"` zur Laufzeit. Sie werden nicht als originale Pack-Modelle ausgegeben.

## Animationen

Der Export enthält **0 Animation-Instanzen/Tracks und 0 Pack-Skripte**, trotz 161 AnimationControllern und 160 Animators. Es werden daher keine nicht vorhandenen Pack-Animationen behauptet oder geladen.

`PetAnimationClient` ergänzt eine kleine **prozedurale Idle-Bewegung** für sichtbare `PetVisual_<uid>`-Modelle: deterministische Phase aus der UID, maximal 0,08 Studs Bob und 0,08 Radiant Sway. Der Server repliziert nach der Positionierung `PetAnimationBase` als CFrame; der Client wendet die Bewegung ausschließlich lokal und additiv an. Das gilt auch für Snail sowie die prozeduralen Hamster-/Crab-Varianten. `PetAnimationMath` und `GameConfig.PetAnimation` enthalten die prüfbaren Werte. Ob Bewegung, Effektstärke und Skalierung in Studio angenehm aussehen, bleibt eine visuelle Abnahme.

## Sockel-Skalierung und Positionierung

Sockel-Pets verwenden nach dem erneuten Owner-Feedback `SocketPetVisualScale = 2.25` und `SocketPetOverhang = 0.5`; die Hatch-Reveal-Größe über `PetVisualScale` bleibt unverändert. Die größte Mesh-Achse beträgt **3,6 Studs bei MinTier 1** und **6,435 Studs bei MinTier 8**. Der Podestradius beträgt **2,255 Studs**. `SocketPetOverhang = 0.5` erlaubt höchstens **1,1275 Studs Überstand pro Seite**, also eine volle Breitenbegrenzung von **6,765 Studs**. Tier 8 ragt rechnerisch **0,9625 Studs pro Seite** über das Podest und bleibt damit innerhalb des Owner-freigegebenen Limits. Der kleinste Abstand benachbarter Slot-Anker beträgt **7,694538 Studs**, ebenfalls mehr als die größte Tier-8-Achse. `FormationMath.getImportedPetScale`, `getCanonicalPetScale`, `getPetFinalMaximum`, `getPodiumRadius`, `getSocketOverhangLimit`, `getSocketWidthLimit`, `getSocketOverhang` und `getMinimumNeighborDistance` enthalten die testbaren Formeln.

Die Höhe wird nicht aus `Model:GetBoundingBox` abgeleitet, weil unsichtbare VFXShells diese verfälschen können. `TeamService` verwendet die sichtbare `PrimaryPart.Size.Y` und `FormationMath.getPetCenterOffset` mit `primaryHeight / 2 + SocketPetLift × VisualScale`. `SocketPetLift = 0.15` legt die Mesh-Unterkante konstant bei **1,65 Studs**; `PetLift = 0.60` bleibt für die anderen bisherigen Verwendungszwecke unverändert. Der Goldfisch hat jetzt **2,795631 Studs Höhe**, Zentrum **3,047815** und Oberkante **4,445631 Studs**; der Frosch erreicht als größte Mesh-Achse **3,6 Studs Höhe**. Das Hologramm hat bei leeren Sockeln weiterhin Transparenz **0,35** und wird bei besetzten Sockeln einschließlich `BaseTransparency` auf **1** gesetzt.

## Verifikation und offene Abnahme

`tests/AnimalCatalog.spec.lua` prüft Katalog/Lootpols, Variantenunabhängigkeit von Rarity, reale und prozedurale Verfügbarkeit, vollständige Asset-Referenzen, 161/771/692/117-VFX-Summen und die idempotente Inventar-/Pending-Migration. `tests/FusionMath.spec.lua` prüft die komplette Kette bis Rainbow, Rainbow-Maximum, Snail-Diamond-Cap, Auto-Auswahl, niedrigste Input-Rarity und Trait-Vererbung nur bei Übereinstimmung. `tests/PetCombatMath.spec.lua` prüft ×1/×1.6/×2.8/×5 unabhängig von der Rarity. `tests/PetAnimationMath.spec.lua` prüft deterministische Phase, Amplituden und Disable-Verhalten. `tests/FormationMath.spec.lua` sichert Sockel-Maxima, Podestradius, Überstand pro Seite, volle Breite, Nachbarabstand, PrimaryPart-Positionierung, Socket-Lift, Hologramm-Zustände und ungültige Eingaben. `tests/SocketScaleCatalog.spec.lua` rechnet zusätzlich **alle 42 Tiere mit 167 verfügbaren Varianten** gegen Breiten-, Überstands- und Nachbarlimits sowie die sichtbare Mesh-Unterkante und prüft ausdrücklich alle vier Hamster-Varianten gegen dieselbe native Diamond-Größe. `scripts/validate_animal_scaling.py` prüft die 161 originalen `ScaleFactor`-/`InitialSize`-Beziehungen, `HasSkinnedMesh`, alle 3.563 Bones, den Manifest-Hash, die relative kanonische Skalierung, die finale Mesh-Größenkorrektur, die Scale-Diagnoseattribute, die neuen Podestgrenzen und die unabhängige Reveal-Skalierung; der Validator läuft auch in CI. `tests/FormationMath.spec.lua` rechnet zusätzlich den originalen Hamster-Fall `InitialSize × (SourceScale × importedScale) = nativeSize × importedScale` nach.

> **Historischer Messstand vor dem Live-QA-Fix-Paket:** Die folgenden globalen Gesamtwerte bleiben unverändert als Verlauf erhalten. Aktuell verbindlich ist [`gdd_completion_v1.md`](gdd_completion_v1.md).

Damals waren **336 Standalone-Tests** bestanden, **143 Luau-Dateien** einschließlich Tests/Skripten kompiliert und **517 Requires** ohne fehlende Referenz auflösbar; der Animal-Scaling-Validator bestätigte `socket_scale=2.25`, `tier1=3.6`, `tier8=6.435`, `overhang_limit=1.1275`, `actual_overhang=0.9625`, `width_limit=6.765`, `neighbor_min=7.694538` und die unveränderte Reveal-Größe; der Rojo-Build umfasste **11.967.835 Bytes**.

Gezielte Studio-QA über MCP ist teilweise erfolgt, ersetzt aber nicht die vollständige Studio-Abnahme. Diese umfasst weiterhin die Sichtprüfung aller Varianten und Original-VFX, das Öffnen der gebauten Place-Datei, prozedurale Donor-Optik, Idle-Bewegung, PrimaryPart-/Anchor-Ausrichtung sowie Instance Count/Speicher/FPS. Statische Prüfungen ersetzen keine visuelle oder Performance-Abnahme. Physische Geräte, echte 1/2/4/8-Spieler-Läufe sowie die echte DataStore-Migration bis v9 und Rejoin bleiben offen.

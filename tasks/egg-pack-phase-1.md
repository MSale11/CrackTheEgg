# Studio-Asset-Integration – Eier und Animal-Lootpols

Owner-Entscheidungen: **acht echte Ei-Modelle mit den Exportnamen Commun/Rare/Glace/Epique/Lave/Legendaire/Mythique/Galaxie** sowie **42 Tierarten in größenbasierten, disjunkten Egg-Lootpols**. Die stabilen internen Egg-IDs und DataStore v2 bleiben erhalten. Details stehen in `docs/egg_tiers_v1.md` und `docs/animal_catalog_v1.md`; die vorherige GDD liegt unter `docs/GDD.prev.md`.

## Implementiert

- [x] GDD und `GameConfig.Coop` auf Tier 1–8 erweitert; HP, Layer und Rewards nicht neu balanciert.
- [x] Acht Mesh-/Textur-Paare aus `assets/studio-import/EGG.rbxm` ausgelesen und den stabilen Save-IDs zugeordnet.
- [x] Echte Ei-MeshParts mit `ShellSize`, PrimaryPart, Weakspot-/Core-Ankern und Layer-Sichtbarkeit integriert; prozedurale Muster nur noch als Fallback.
- [x] `eggId`, `eggName`, `EggModel` und `AssetStatus = "ImportedMesh"` repliziert; HUD und Debug-Submit auf Commun umgestellt.
- [x] DataStore-v2-Migration idempotent gehalten; keine zusätzliche Schema-Erhöhung durch Anzeigenamen oder Animal-IDs.
- [x] 161 Animal-Exportmodelle ausgewertet: 42 unterschiedliche Arten in Base/Gold/Diamond/Rainbow.
- [x] Arten anhand des Bounding-Volumes sortiert und disjunkt verteilt: fünf pro Tier 1–7, sieben in Tier 8.
- [x] 42 Animal-Definitionen mit Elementen, BaseDPS, AttackInterval, nativer Size und echten Asset-Referenzen ergänzt.
- [x] Elf bisherige Pup-Pets als `Legacy = true` für alte Inventare erhalten und aus allen aktiven Drop-Pools entfernt.
- [x] Rarity-basierte Optik Base/Gold/Diamond/Rainbow mit Fallbacks für Hamster, Crab und Snail umgesetzt.
- [x] Pro sichtbarem Animal nur ein MeshPart mit SurfaceAppearance statt des vollständigen Rigs geladen; offizielle AssetService-APIs, lazy Template-Caches, TextureContent-Fallback, größenbasierte Sockel-Normalisierung und Bounding-Box-Positionierung ergänzt.
- [x] Pet-Tier-Schaden auf `GameConfig.Coop.MaxTier = 8` korrigiert.
- [x] Turret-Sitz und Kamera entkoppelt: Der Server akzeptiert `SeatPart` oder `Occupant`, der Client Server- oder physischen Sitz; Absteigen, Feuern und First Person bleiben bei Replikationsverzögerungen nutzbar.
- [x] Sieben `EggTiers`-, sieben `AnimalCatalog`-, ein zusätzlicher Tier-8- und vier Turret-Sitz-/Kamera-Tests registriert; Gesamtstand 73 Tests.
- [x] 36 Luau-Dateien, gezielter Analyzer, 114 Requires, statischer RBXM-Abgleich und Rojo-Build mit 420.432 Bytes erfolgreich geprüft.

## Offene Abnahme

- [ ] Alle acht Ei-Meshes, Texturen, HUD-Namen, Layer-Unterkanten und Weakspots in Roblox Studio sichtprüfen.
- [ ] Alle 42 Animal-Meshes und Varianten auf Darstellung, Ausrichtung, Sockelgröße und Tooltip prüfen.
- [ ] Migration mit einem echten vorhandenen DataStore und Rejoin einschließlich Legacy-Pets testen.
- [ ] Echte Hatches aus jedem der acht Pools sowie Fusion und Auto-Equip mit Animal-IDs in Studio testen.
- [ ] Instance Count, Speicher und FPS mit 1/2/4/8 Spielern auf Desktop und Mobile messen.
- [ ] Rig-Animationen separat entscheiden und erst nach Performance-Freigabe integrieren; sie sind im aktuellen Stand bewusst nicht geladen.

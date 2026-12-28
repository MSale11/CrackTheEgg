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
- [x] Main-Merge integriert: Der neuere Main-`TurretClient`, die modalen Eingaben, HUD-, Monetarisierungs-, Rebirth-, Index-, Juice- und Cross-Platform-Systeme bleiben erhalten; der Server akzeptiert weiterhin `SeatPart` oder `Occupant`.
- [x] Boss-Core-Anker auf die importierte `ShellHeight` bei Main-`VisualMultiplier = 20` abgestimmt; keine weiteren spekulativen Client-Kamera-Patches.
- [x] IndexWall für 53 Einträge als kompaktes Raster mit maximal 18 Spalten und drei Reihen umgesetzt; aktive Meilensteine nutzen 42 Animals, die persistente Sammlung bleibt 53.
- [x] Die aktuelle Boss-Schicht steht als eigenes, zentriertes Label unabhängig vom HP-Füllstand direkt auf dem Healthbar; Ei-Name und Tier bleiben im Titel.
- [x] Die sieben dekorativen `Crack_…`-/`CrackBranch…`-Balken ab Schicht 2 entfernt; Weakspot-Anker, Energy-Nodes und echte Layer-Break-Debris-/Hitstop-Effekte bleiben erhalten.
- [x] Eingesetzte Pets und der Projektile-Fallback werden um `PetLift = 0.60 × VisualScale` (aktuell 3,30 Studs) angehoben; Hologram-, Podest- und Turret-Sichtbarkeit bleiben unverändert.
- [x] Sieben `EggTiers`-, sieben `AnimalCatalog`-, ein zusätzlicher Tier-8-, ein Turret-Server- und ein Legacy-Index-Test registriert; Gesamtstand 148 Tests.
- [x] 83 Luau-Dateien, gezielter Analyzer, 291 Requires ohne fehlende Ziele, statischer Merge-/Export-Abgleich und Rojo-Build mit 703.250 Bytes erfolgreich geprüft.

## Offene Abnahme

- [ ] Turret in Roblox Studio mit dem neuen Main-Client testen: setzen, First Person, Zielen, Feuern, mit E absteigen und Respawn; bei einem weiteren Fehler das tatsächliche Studio-Output protokollieren.
- [ ] Alle acht Ei-Meshes, Texturen, HUD-Namen, Layer-Unterkanten, Core-Anker und Weakspots in Roblox Studio sichtprüfen.
- [ ] IndexWall-Raster, Legacy-Kennzeichnung und Claims bei 42 aktiven Animals sowie die persistente 53er-Sammlung in Studio prüfen.
- [ ] Alle 42 Animal-Meshes und Varianten auf Darstellung, Ausrichtung, Sockelgröße und Tooltip prüfen.
- [ ] Nach `PetLift` in Studio prüfen: Pets über dem blauen Hologram ohne Überlappung, Podeste und Turret weiterhin sichtbar, Projektile treffen weiterhin sichtbar am Pet aus; Equip, Auto-Equip und Rejoin wiederholen.
- [ ] Migration mit einem echten vorhandenen DataStore und Rejoin einschließlich Legacy-Pets testen.
- [ ] Echte Hatches aus jedem der acht Pools sowie Fusion und Auto-Equip mit Animal-IDs in Studio testen.
- [ ] Instance Count, Speicher und FPS mit 1/2/4/8 Spielern auf Desktop und Mobile messen.
- [ ] Rig-Animationen separat entscheiden und erst nach Performance-Freigabe integrieren; sie sind im aktuellen Stand bewusst nicht geladen.

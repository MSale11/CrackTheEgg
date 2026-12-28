# Asset-Pack Phase 1 – Acht Egg-Tiers

Owner-Entscheidung: **Phase 1: 8 Egg-Tiers**. Die aktuellen elf Pets bleiben zunächst unverändert. Details und Wertetabelle stehen in `docs/egg_tiers_v1.md`; die vorherige GDD liegt unter `docs/GDD.prev.md`.

## Implementiert

- [x] GDD und `GameConfig.Coop` von Tier 1–5 auf Tier 1–8 erweitern.
- [x] Basic, Water, Ice, Fire, Magma, Heart, Star und Galaxy mit eindeutigen IDs, Namen, Styles, HP, Layern, Rewards und Drop-Tabellen konfigurieren.
- [x] Tier 1–5 nicht neu balancieren; Tier 6–8 mit verdoppelten HP-, Coin- und Shard-Werten ergänzen.
- [x] Acht prozedurale Platzhalter-Stile und replizierte Egg-Attribute in den Boss-Zyklus einbinden.
- [x] `eggId` und `eggName` im State sowie im HUD anzeigen; Debug-Submit auf `BasicEgg` umstellen.
- [x] DataStore v2 mit idempotenter Legacy-Migration und Basic-Fallback einführen.
- [x] Sieben `EggTiers`-Tests registrieren und Co-op-Solo-/Clamping-Tests auf Tier 1–8 erweitern; Gesamtstand 61 Tests.
- [x] 35 Luau-Dateien, Shared-Analyzer, 111 Requires, Egg-Tier-Static-Check und Rojo-Build mit 376.885 Bytes erfolgreich prüfen.
- [x] GDD, Extrakt, README, Asset-Anker, Remote-/DataStore-Vertrag und Import-Dokumentation aktualisieren.

## Offene Abnahme und Phase 2

- [ ] Alle acht Platzhalter-Stile und HUD-Namen in Roblox Studio auf Desktop und Mobile sichtprüfen.
- [ ] Migration mit einem echten vorhandenen DataStore und Rejoin testen.
- [ ] Egg-Pack in Studio importieren und einzelne Modellreferenzen/Namen für die acht IDs bereitstellen.
- [ ] Echte Modelle gegen PrimaryPart, Skalierung, Weakspot-/Core-Anker, Layer-Sichtbarkeit und FPS prüfen.
- [ ] Animals Pack importieren und Modellnamen sowie Stats-/Rarity-/Drop-Mapping für Phase 2 festlegen.
- [ ] Phase 2 mit 1/2/4/8 Spielern auf Instance Count, Speicher und FPS prüfen; nicht alle 100+ Modelle ungeprüft gleichzeitig laden.

# Sprint 7 — Monetarisierung & Receipts

GDD-Referenz: Abschnitt 9 und Sprint 7 „Monetarisierung & Receipts: Passes/Products verknüpft, Idempotenz verifiziert“. Owner-Entscheidung: **Config-first umsetzen**. Alle aktuellen Store-IDs bleiben 0; echte Store-Konfiguration und Sandbox-Käufe sind separate Abnahmen. Details stehen in `docs/monetization_v1.md`.

## Tickets

### CH-040 — Zentrale Offers und deaktivierte Store-IDs

- [x] Starter Pack, Team Slots, Auto-Hatch, Super Cannon, Double Coins, Double Damage, Tier-Shield, Pity-Charm, Server Luck Boost und Instant Core-Crack in `MonetizationConfig` zentral erfassen.
- [x] Sämtliche `StoreId`-Werte auf 0 setzen; keine Product-/Pass-IDs, Preise, Assets oder Credentials erfinden.
- [x] `NotConfigured` für nicht konfigurierte Offers serverseitig und in der UI anzeigen.
- [x] Nur den GDD-Starter-Pack-Preis von 39 Robux übernehmen; weitere Preise dem Roblox Store überlassen.

### CH-041 — Server-autoritative Catalog-, Prompt- und Ownership-Pfade

- [x] `RequestMonetizationCatalog`, `PromptMonetizationPurchase`, `RefreshMonetization`, `MonetizationChanged` und `MonetizationPrompt` zentral definieren.
- [x] Client sendet beim Prompt ausschließlich `offerId`; Server prüft Distanz, Cooldown, In-Flight, Store-ID, Kontext und Ownership.
- [x] Server validiert und dispatcht den Dialog; der Client öffnet Product-/Pass-Prompt für `Players.LocalPlayer`.
- [x] `prompted = true` wird nicht als Kauf oder Grant behandelt.
- [x] Pass-Ownership beim Join/Refresh über `UserOwnsGamePassAsync` und nach `PromptGamePassPurchaseFinished` aktualisieren; API-Fehler fail-closed.
- [x] Marketplace-Offers-Tab mit deaktivierten `ID FEHLT`-Buttons, Kontextstatus, Consumable-Bestand und manual Refresh ergänzen.

### CH-042 — Receipt-Idempotenz und Produkt-Grants

- [x] Alte `GameConfig.Products`/`ProductEffects`-Abhängigkeiten durch `MonetizationConfig`/`MonetizationService` ersetzen.
- [x] `ProcessReceipt` mit PlayerNotFound, UnknownProduct, AlreadyProcessed, SaveFailed und sanitized Receipt-Telemetry behalten.
- [x] Receipt-Markierung und Produktmutation gemeinsam speichern und bei Save-Fehler zurückrollen.
- [x] Starter Pack einmalig mit StarterPup, Skin und 900 s Luck vergeben; Pet-UID und `starterPackClaimed` gegen Duplikate prüfen.
- [x] Tier-Shield/Pity-Charm als persistente Consumables vergeben.
- [x] Server Luck Boost session-weit nach erfolgreichem Speichern aktivieren und generisches Dankes-Banner senden.
- [x] Instant Core-Crack nur bei aktivem Tier-Warning-Zyklus ausführen und Kontext vor/nach der Save-Phase prüfen.
- [x] Receipt-Schaden weiterhin über `recordShot(player, amount, 1, false, false)` ohne Rebirth-, Shatter- oder DoubleDamage-Boni leiten.

### CH-043 — Pass-Effekte in Gameplay und Präsentation

- [x] Team Slots als kanonische `availableSlots`-Logik in `PetCombatMath` führen; freien `slots.unlocked`-Fortschritt nicht verändern.
- [x] Nicht zusammenhängende Slots in Inventar, Visuals, Equip, Auto-Equip, Pet-Feuer, Traits, Greed, Shatter und Boss-Skalierung berücksichtigen.
- [x] Auto-Hatch mit vorhandenem Ei-Nachlegepfad auch bei `autoRefill = false`; keine Gratis-Eier erzeugen.
- [x] Nur persönliche Juice-Reveals überspringen; Pet Index, Online-Telemetry, Reward und HatchResult bleiben erhalten.
- [x] Super Cannon mit ×1,5 Weakspot-Radius, ×1,2 ShellBreaker und procedural Skin inklusive Refresh verdrahten.
- [x] DoubleDamage auf normale Kanonen-/Pet-Schäden und DoubleCoins vor der einmaligen Layer-Coin-Rundung anwenden.
- [x] Starter-/Server-Luck nicht additiv stapeln; Legacy-`serverLuckUntil` kompatibel halten.
- [x] Down-Average-Protection pro Online-Teilnehmer mit erneuter Consumption-Prüfung in der Reward-Mutation anwenden.
- [x] `availableSlots` und effektiven `weakspotRadius` in State-/Inventory-Snapshots replizieren.

### CH-044 — Tests und statische Verifikation

- [x] `tests/MonetizationMath.spec.lua` in Standalone- und Studio-Runner registrieren.
- [x] 11 neue Tests für IDs, Multiplikatoren, Luck, Auto-Refill, Starter Pack, Down-Average, Kontexte, Pass-Slots und Auto-Equip ergänzen; Gesamtstand 131 Tests.
- [x] Luau-Syntax für alle 81 Lua-/Luau-Dateien, 131 Standalone-Tests, Shared-Analyzer, Rojo-Build mit 645.633 Bytes, die 13 bestehenden statischen Validatoren und den neuen Monetarisierungsvalidator (14 insgesamt) ausführen.
- [x] Vor Commit vollständiger Diff, `git diff --check` und Working-/Staged-Secret-Scan durchführen.

### CH-045 — Roblox Store, Studio und Live-Abnahme

- [ ] Echte Product-/Pass-IDs und Store-Preise eintragen und anschließend jeden Offer-Kontext im Marketplace-Sandbox testen.
- [ ] Product-Prompt, Pass-Prompt, Abbruch, erfolgreiche Käufe und `prompted ≠ purchased` in Studio prüfen.
- [ ] Echte ProcessReceipt-Zustellung, Duplikate, Retry über Servergrenzen, Save-Fehler und Rollback mit DataStore testen.
- [ ] Free-Trial-, Refund- und `GetPassOwnershipAsync`-Verhalten vor Live-Gang entscheiden und prüfen.
- [ ] Starter-/Super-Cannon-Skins, Auto-Hatch-Reveal-Skip, Luck-Dauer, Down-Average-Consumables und Instant Core-Crack im Studio spielt testen.
- [ ] Desktop/Mobile/Gamepad, 1/2/4/8 Spieler, Disconnect/Rejoin, Memory und FPS auf physischer Hardware abnehmen.

## DoD für den Config-first-Codestand

Die Offer-Config, serverseitigen Prüfpfade, Gameplay-Effekte, UI-Zustände, Datenmigration und Unit-Tests sind verbunden. Keine echte Monetarisierung wird als produktiv abgenommen ausgegeben, solange IDs 0 sind und die oben offenen Roblox-/Studio-/Live-Tests nicht erfolgt sind.

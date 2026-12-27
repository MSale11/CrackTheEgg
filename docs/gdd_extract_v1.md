# GDD-Extrakt v1

Dieser Extrakt ist ein Arbeitsabriss für ENG/QA. Bei Abweichungen gilt ausschließlich `docs/GDD.md`.

## Verbindliche Werte und Formeln aus dem Master-GDD

### Egg-Tiers und Co-op-Durchschnitt

- Tier-Index: `T(e) ∈ {1, 2, 3, 4, 5}`.
- Solo: `T_eff = T(e_1)`.
- Basis-Durchschnitt: `T_avg = (1 / |P|) * Σ T(e_i)`.
- Damage Share: `DamageShare_i = Damage_i / Σ Damage`.
- Anti-Leech-Gewicht: `w_i = 0.7 * DamageShare_i + 0.3 * (1 / |P|)`, normiert auf `Σ w_i = 1`.
- Effektiver Tier: `T_eff = round(Σ w_i * T(e_i))`.
- Down-Average-Ausgleich: bei `T(e_i) - T_eff >= 1` gibt es Shards/Gems und +Pity.
- Loot-Mindestbeitrag: mindestens ein gültiger Geschütz-/Pet-Treffer **oder** ein aktiver Brütslot-Einsatz.
- Leerer Pool: automatischer gratis Tier-1-Fallback (Common Egg).
- Maximal skalierte Boss-Spielerzahl: `N = min(Anzahl, 8)`.

### Boss und Geschütz

- Boss-HP: `HP(T_eff, N) = BaseHP(T_eff) * (1 + 0.18 * max(0, N - 1))`, `N` gedeckelt auf 8.
- Low-Tier: 3 Schalen; High-Tier: bis zu 5 Schalen (`ShellLayer_1` bis `ShellLayer_5`).
- Armor Crack nach Layer-Break: +25 % Team-Schaden für 4 Sekunden.
- Weakspot-Schaden: 1.5× bis 2.5×.
- Weakspot-Team-Markierung: 3 Sekunden, +15 % Crit-Chance für eigene und verbündete Pets.
- ShellBreaker wirkt auf `ShellLayer_1` und `ShellLayer_2`.
- Basis-Feuerrate: Beispielkorridor 0.8 s bis 0.25 s; Caliber maximal Level 15.
- Layer-Break: sofortige Coin-Auszahlung; optischer Hitstop/Shake 0.15 s.
- Hatch-Celebration: 3–5 Sekunden.

### Rarities

| Rarity | Basiswahrscheinlichkeit |
| --- | ---: |
| Common | 60 % |
| Rare | 25 % |
| Epic | 10 % |
| Legendary | 4 % |
| Mythic | 0.9 % |
| Godly | 0.1 % |

- Soft Pity: ab 50 Rolls +2 % Luck pro Roll.
- Hard Pity: bei 150 Rolls mindestens Legendary.

### Fusionen und Traits

- `3× Normal -> Shiny`, Shiny-Multiplikator 1.6×.
- `3× Shiny -> Void`, Void-Multiplikator 2.8×.
- Maximal ein Trait pro Pet.
- Splitter: Splash; Shatter: +12 % Team-DMG, Cap 24 %; Volt: Chain; Greed: +20 % Coins; Overclock: +25 % Tempo.
- Element-Dreieck: `Pyro > Cryo > Volt > Pyro` mit 1.35×; Neutral/Void konstant 1.0×.

### Slots

| Slot | GDD-Freischaltung |
| --- | --- |
| 1 | Nach erstem Hatch automatisch frei und belegt |
| 2 | Frühe Layer-Breaks oder 250 Coins |
| 3 | Frühe Layer-Breaks oder 750 Coins |
| 4–6 | Hatch-Meilensteine 10 / 35 / 75 oder Rebirth 1 |
| 7–8 | Rebirth 2 bzw. Gruppenbeitritt/Quest |
| 9–10 | Rebirth 4 und 6 oder vorzeitig via Game Pass (+2 Team Slots) |

## Slice-Defaults (keine zusätzlichen GDD-Festlegungen)

Die folgenden Werte machen den Slice spielbar und sind in `GameConfig.lua`, `EggTiers.lua` und `CannonConfig.lua` zentral änderbar:

- Common Egg: Tier 1, 240 Basis-HP, drei Schichtgewichte 0.25 / 0.35 / 0.40.
- Tier-Basis-HP: 240 / 600 / 1500 / 3600 / 8000; Schichtanzahl 3 / 3 / 4 / 5 / 5.
- Kanone Level 1: 10 Schaden und 0.8 s Cooldown; Weakspot-Faktor 2.0×.
- Caliber-Wachstum: 1.18^(Level-1); FireRate-Reduktion: 0.04 s pro Level, Minimum 0.25 s.
- Aim-Toleranz: 10 Studs; Weakspot-Radius: 5 Studs; maximale Zieldistanz: 500 Studs.
- Down-Average-Ausgleich: 5 Shards pro fehlendem Tier und +1 Pity pro betroffenem Hatch.
- Zero-Damage-Pool: Damage Shares werden gleich verteilt, damit die Gewichte endlich und normiert bleiben.
- Hard Pity: Auswahl nur noch aus Legendary, Mythic und Godly mit ihren relativen Basisgewichten.
- Soft Pity/Luck: multiplikativer Bonus auf Nicht-Common-Gewichte; die genaue Balancing-Kurve ist ein Slice-Default.
- Hatch-Celebration im Slice: 3 Sekunden.

## Bewusst nicht im Vertical Slice

Finale Assets, vollständige Cross-Platform-UI, Pet-Auto-Fire, Fusion, Traits, Rebirths, Index, Leaderboards, monetarisierte Products/Passes und produktive Live-Ops-Konfiguration.

# Traits v1 — owner-freigegebener Slice-Stand

Dieses Dokument ergänzt `docs/GDD.md` um die für CH-022 ausdrücklich freigegebenen Slice-Regeln. Die grundlegend im GDD genannten Trait-Namen und einzelne Werte bleiben bestehen; Vergabe, Fusionsverhalten, Reichweiten und das Verhalten gegen nur ein aktives Boss-Ziel sind hier als Slice-Festlegungen dokumentiert und nicht als nachträgliche GDD-Zitate ausgegeben.

## Vergabe und Persistenz

- Jeder berechtigte Hatch-Roll hat serverseitig **10 % Chance** auf genau einen Trait.
- Bei einem erfolgreichen Wurf wird gleichverteilt einer der fünf Traits gewählt: **Splitter, Shatter, Volt, Greed, Overclock** (jeweils 2 % Gesamtchance pro Hatch).
- Ein Pet besitzt höchstens einen Trait. Das optionale Feld `pets[].trait` ist ein String oder fehlt bei keinem Trait; die Trait-Erweiterung erforderte zunächst Schema v2, das aktuelle Schema ist durch Quests **v3**, und ältere Pets bleiben durch die v1→v2→v3-Migration gültig.
- Hatch-Roll, Reward und Speicherung erfolgen ausschließlich auf dem Server. Auch Offline-Rewards in `pendingRewards` übernehmen das Feld.
- Es gibt in diesem Slice keinen Trait-Kauf, kein gezieltes Rollen und keine separate Entfernungsfunktion.

## Fusion

- Alle drei Eingangspets brauchen **denselben Trait**. Drei Pets ohne Trait dürfen fusionieren; ein Mix aus „kein Trait“ und einem beliebigen Trait wird abgelehnt.
- Unterschiedliche Traits werden mit `MixedTraits`, ein unbekannter gespeicherter Trait mit `InvalidTrait` abgelehnt.
- Das Ergebnis erbt den gemeinsamen Trait. Bei drei Pets ohne Trait bleibt das Feld weiterhin leer.
- Die Prüfung läuft innerhalb von `DataManager.updatePlayer` erneut, bevor die Eingangspets verbraucht werden. Der Client darf nur eine Vorschau anzeigen und ist nicht autoritär.

## Werte und Stacking

| Trait | Freigegebener Slice-Effekt |
| --- | --- |
| **Splitter** | 50 % Splash-Schaden in 4 Studs auf gültige Zusatzziele. |
| **Shatter** | +12 % Team-Schaden pro gültigem ausgerüstetem Shatter-Pet; maximal +24 % insgesamt. |
| **Volt** | Ein Kettenziel in 8 Studs mit 60 % Schaden; bei mehreren Zielen das nächstgelegene, bei Gleichstand die kleinere Ziel-ID. |
| **Greed** | +20 % Coins aus Layer-Breaks; pro Spieler nicht stapelbar, sobald mindestens ein gültiges Greed-Pet ausgerüstet ist. |
| **Overclock** | +25 % Tempo und DPS; `AttackInterval` wird durch 1,25 geteilt. |

- Gültig ausgerüstet bedeutet: Das Pet existiert, sein Slot ist freigeschaltet und die eindeutige UID ist tatsächlich diesem Slot zugeordnet. Gesperrte, verwaiste oder doppelte Zuordnungen zählen nicht.
- Shatter wird über alle verbundenen Spieler summiert und auf **Kanonen- und Pet-Schaden** angewandt. Der Cap gilt teamweit, nicht pro Spieler. Receipt-Schaden wie `InstantCoreCrack` erhält diesen Bonus nicht.
- Greed wird beim Layer-Break aus dem dann aktuellen eigenen Equipment berechnet und vor der Coin-Gutschrift gerundet. Beispiele: 40 → 48, 90 → 108, 180 → 216, 360 → 432 und 750 → 900 Coins.
- Overclock verändert bei den aktuellen Pet-Definitionen den Schaden pro Projektil nicht: DPS × 1,25 und Intervall ÷ 1,25 heben sich in `DamagePerProjectile = DPS × AttackInterval` auf. Die kürzeren serverseitigen Abstände erhöhen die tatsächliche DPS. Overclock fließt auch in das Auto-Equip-Ranking ein.

## Primärziel-Regel für den Single-Boss-Slice

Der aktuelle Slice besitzt nur **ein aktives Boss-Ziel** und noch keine Add-/Sekundärzielverwaltung. Deshalb gilt die ausdrücklich freigegebene Fallback-Regel:

- **Ohne gültiges Zusatzziel in Reichweite:** Splitter +50 % und Volt +60 % auf den Primärschaden desselben Treffers.
- **Mit gültigem Zusatzziel:** Es gibt stattdessen die normale Splash-/Kettenwirkung; kein zusätzlicher Primärziel-Bonus.
- Splitter-/Volt-Schaden wird dem Besitzer des auslösenden Pets gutgeschrieben und ebenfalls mit dem geltenden Shatter-Multiplikator berechnet.
- Bricht der Primärtreffer die Schicht, wird der Layer-Break sofort abgearbeitet und es folgen keine Sekundärboni mehr auf ein nächstes Layer.

## Anzeige und Verifikation

`InventoryChanged`, `HatchResult`, Fusionsantworten und das `PetVisual`-Attribut `PetTrait` replizieren den serverseitig gespeicherten Trait. Inventar, Fusionsvorschau, Hatch-Toast und Pet-Tooltip zeigen ihn; der Tooltip erklärt zusätzlich die Wirkung. Die Unit-Tests decken Rollgrenzen und Reihenfolge, Equip-Prüfung, Caps, Overclock, Auto-Equip, Splitter-/Volt-Zielwahl und Fallback sowie Fusionsvererbung und Ablehnungen ab. Roblox-Studio-, UI-, DataStore- und Mehrspieler-Tests bleiben separate Owner-Playtests.

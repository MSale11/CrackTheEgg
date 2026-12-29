# Traits v1 — owner-freigegebener Slice-Stand

Dieses Dokument ergänzt `docs/GDD.md` um die für CH-022 ausdrücklich freigegebenen Slice-Regeln. Die grundlegend im GDD genannten Trait-Namen und einzelne Werte bleiben bestehen; Vergabe, Fusionsverhalten, Reichweiten und das Verhalten gegen nur ein aktives Boss-Ziel sind hier als Slice-Festlegungen dokumentiert und nicht als nachträgliche GDD-Zitate ausgegeben.

## Vergabe und Persistenz

- Jeder berechtigte Hatch-Roll hat serverseitig **10 % Chance** auf genau einen Trait.
- Bei einem erfolgreichen Wurf wird gleichverteilt einer der fünf Traits gewählt: **Splitter, Shatter, Volt, Greed, Overclock** (jeweils 2 % Gesamtchance pro Hatch).
- Ein Pet besitzt höchstens einen Trait. Das optionale Feld `pets[].trait` ist ein String oder fehlt bei keinem Trait; das aktuelle Schema ist **v7**. `traitItems` speichert zusätzlich abgezogene Traits als stapelbare Items und ältere Pets bleiben durch die additive Migration gültig.
- Hatch-Roll, Reward und Speicherung erfolgen ausschließlich auf dem Server. Auch Offline-Rewards in `pendingRewards` übernehmen das Feld.
- Es gibt keinen Trait-Kauf und kein gezieltes Rollen. Im Fusionslab kann ein vorhandener Trait für 25 Gems als Item abgezogen und für 40 Gems plus Item an ein anderes Pet ohne Trait angelegt werden; Details stehen in [`pet_items_v1.md`](pet_items_v1.md).

## Fusion

- Unterschiedliche Traits blockieren die Fusion nicht mehr. Drei Pets ohne Trait sind ebenfalls kompatibel; ein unbekannter gespeicherter Trait wird mit `InvalidTrait` abgelehnt.
- Das Ergebnis erbt den Trait nur, wenn alle drei Eingangspets denselben Wert einschließlich „kein Trait“ besitzen. Bei gemischten Traits bleibt das Ergebnis ohne Trait; die Rarity des Ergebnisses ist die niedrigste Input-Rarity.
- Die Auto-Auswahl gruppiert nicht mehr nach Trait. Die Prüfung läuft innerhalb von `DataManager.updatePlayer` erneut, bevor die Eingangspets verbraucht werden. Der Client darf nur eine Vorschau anzeigen und ist nicht autoritär.

## Werte und Stacking

| Trait | Freigegebener Slice-Effekt |
| --- | --- |
| **Splitter** | 50 % Splash-Schaden in 4 Studs auf gültige Zusatzziele. |
| **Shatter** | +12 % Team-Schaden pro gültigem ausgerüstetem Shatter-Pet; maximal +24 % insgesamt. |
| **Volt** | Ein Kettenziel in 8 Studs mit 60 % Schaden; bei mehreren Zielen das nächstgelegene, bei Gleichstand die kleinere Ziel-ID. |
| **Greed** | +20 % Coins aus Layer-Breaks; pro Spieler nicht stapelbar, sobald mindestens ein gültiges Greed-Pet ausgerüstet ist. |
| **Overclock** | +25 % Tempo und DPS; `AttackInterval` wird durch 1,25 geteilt. |

- Gültig ausgerüstet bedeutet: Das Pet existiert, sein Slot ist freigeschaltet und die eindeutige UID ist tatsächlich diesem Slot zugeordnet. Gesperrte, verwaiste oder doppelte Zuordnungen zählen nicht.
- Shatter wird über alle verbundenen Spieler summiert und auf **Kanonen- und Pet-Schaden** angewandt. Der Cap gilt teamweit, nicht pro Spieler. Der entfernte `InstantCoreCrack`-Receipt-Schaden existiert nicht mehr; Shatter verändert ausschließlich die vorhandenen Kanonen- und Pet-Schadenspfade.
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

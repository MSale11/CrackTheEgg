# Owner-Vorlage: Retention „Messen + kompakt“ (eine Seite)

**Status:** nur Vorschlag auf Baseline `9762230da669ff40de25711f83f9643a376c9ea0`; nicht implementiert. **DataStore v9, `DeferredPlayer_` und `MaxProcessedRewards = 4096` bleiben unverändert.** Alle Größen sind lokale JSON-Schätzwerte; Messprotokoll: [`reward_retention_2026-12-31.md`](reward_retention_2026-12-31.md).

## Kodierung R2 und Kollisionssicherheit

Vorgeschlagen ist ausschließlich eine neue Repräsentation **innerhalb des vorhandenen Feldes** `petIndex.processedRewards`, kein neuer DataStore-Key:

```lua
processedRewards = {
  format = "r2",
  guid = { ["<22 Base64URL-Zeichen>"] = true },
  other = { ["<vollständige nicht-kanonische UID>"] = true },
}
processedRewardCount = Anzahl guid + Anzahl other
```

Eine kanonische Kleinbuchstaben-GUID (`8-4-4-4-12` Hex) wird als ihre vollen **16 Bytes/128 Bit**, Base64URL ohne Padding auf genau 22 Zeichen, in `guid` gespeichert. Großbuchstaben, Klammern, `legacy-v1-…`, Suffixe und jede andere UID bleiben unverändert als Full-UID-Schlüssel in `other`. Es gibt keine Hash-Kürzung: Base64URL ist umkehrbar, die kanonische Textform und 128 Bit sind eineindeutig, und die getrennten Namespaces verhindern Cross-Kollisionen. Die Rückwandlung zu Full-UIDs erfolgt nur bei Migration/Rollback; der normale Lookup kodiert nur die angefragte UID. Invalide Tokens, kanonische GUIDs in `other`, Duplikate oder mehrdeutige Envelopes brechen die Migration ab, statt zu überschreiben. Ein gekürzter Hash ohne vollen Fallback ist nicht zulässig.

## Verlustfreie Migration und Dedup

1. Vorher Testkopie/Backup; der neue Build liest Current und R2 dual. Zuerst die vorhandene Legacy-Reparatur/Quarantäne ausführen, danach jeden gültigen `string → true`-Marker verlustfrei umkodieren. `history`, Quarantänen und unbekannte Felder bleiben erhalten; invalide/mehrdeutige Bestände bleiben unangetastet und blockieren die Migration statt still zu verlieren.
2. Vor dem Save Full-UID-Menge und Count zwischen Alt und Neu vergleichen; Retry ist idempotent. Hauptkey und Version bleiben `Player_`/v9, Deferred-Daten werden nicht umkodiert.
3. Dedup bleibt über **alle vier** Bestände bestehen: Processed über R2-Lookup, Pending über `petUid`, Pets über `uid`, Deferred über `entitlementId`. Bestehende Retry-Überschneidungen werden nicht zusammengeführt oder gelöscht; neue Rolls und Handoffs prüfen weiterhin alle vier Quellen.

## Vorher/Nachher und Kapazität

| Lokale Schätzung, kanonische GUIDs | 3.476 Marker | 4.096 Marker | 5.120 Marker |
| --- | ---: | ---: | ---: |
| Nur Marker: current → R2 | 152.994 → 104.364 B | 180.274 → 122.964 B | 225.330 → 153.684 B |
| Reward-Teilmenge + Deferred: current → R2 | 159.392 → 110.762 B | 186.672 → 129.362 B | 231.728 → 160.082 B |

**Bedingte Empfehlung: 5120 Marker** (+1024/+25 %; 1644 über Level-80-Marke), nur wenn die echte Testkopien-Messung für denselben Bestand mindestens **10 % Byte-Reserve** gegenüber dem heutigen 4096er Payload bestätigt. Lokal beträgt diese Reserve 14,244 % bei kanonischen GUIDs und 11,197 % im synthetischen 90/10-Mix; bei nur Legacy-UIDs ist sie **−23,917 %** und 5120 damit nicht geeignet. Die 10 % sind eine Planungsmarge, kein Roblox-Limit. Finale Zahl erst nach ausdrücklicher Testkopien-Freigabe und echter Serialisierungsmessung; bis dahin bleibt **4096** maßgeblich.

## Tests und Rollback

Pflicht vor Implementierung: Current↔R2-Roundtrips bei 0/3476/4096/5120 und gemischten/Unicode-UIDs; Kollisions-Abbrüche und Abbrüche bei Mehrdeutigkeit; Count-/Full-UID-Gleichheit; Dedup und genau ein Grant über Pending/Processed/Pets/Deferred; Fehler vor/nach Save, Ack-Retry, Rejoin ohne Duplikat oder Pity-Regression; Luau-CPU-/Speichermessung; echte Testkopien-Migration. **Rollback:** Migration stoppen und mit dem neuen Build R2 vollständig zu Current-Full-UID-Maps expandieren, Menge/Count verifizieren und speichern; erst danach altes Binary einspielen. Ist die Expansion nicht vollständig bestätigt, bleibt der neue Build aktiv – kein Rollback auf einen alten Reader, der R2 nicht versteht.

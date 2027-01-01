# Reward-Retention-Messung 2026-12-31

## 1. Status, Baseline und Aussagegrenze

- Baseline: `9762230da669ff40de25711f83f9643a376c9ea0`, Draft-PR #15, Branch `vibe/technical-stability-audit-288d65`.
- Owner-Auswahl: **„Messen + kompakt“**. Die vorhandene `DeferredPlayer_`-Warteliste und **DataStore v9** bleiben unverändert.
- **Alle Bytegrößen in diesem Dokument sind lokale Schätzwerte, keine Roblox-DataStore-Messungen.** Es gab keine produktiven oder sonstigen externen DataStore-Zugriffe.
- `MaxProcessedRewards = 4096` bleibt unverändert. Die Zahl **5120** ist nur eine bedingte Empfehlung und nicht freigegeben. Es gibt keine Eviction, Legacy-Truncation, XP-Kappung, neuen DataStore-Keys oder Balancing-/Store-Änderungen.
- Maschinenlesbarer, deterministischer Nachweis: [`reward_retention_2026-12-31.json`](reward_retention_2026-12-31.json). Die konkrete Owner-Vorlage steht in [`reward_retention_proposal_2026-12-31.md`](reward_retention_proposal_2026-12-31.md).

## 2. Messprotokoll

Reproduktion ausschließlich mit Python-Stdlib:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 scripts/validate_reward_retention.py --write-generated
PYTHONDONTWRITEBYTECODE=1 python3 scripts/validate_reward_retention.py --check-generated
for run in 1 2 3 4 5; do
  PYTHONDONTWRITEBYTECODE=1 python3 scripts/validate_reward_retention.py --benchmark > "/tmp/reward-retention-benchmark-$run.json"
done
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest tests/test_reward_retention_measurement.py -v
```

Die Serialisierung ist deterministisches Compact-JSON: UTF-8, sortierte Objektschlüssel, Separatoren `,` und `:`, `ensure_ascii=false`, keine NaN/Infinity-Werte. Gemessen wird die Byte-Länge der JSON-Werte. **Nicht enthalten** sind DataStore-Keynamen, Roblox-interne Metadaten, Netzwerk-Overhead und unbezogene übrige Spielerfelder. Empty Objects und Arrays werden vom Modell ausdrücklich typisiert. `HttpService:JSONEncode`, die echte DataStore-Serialisierung, Number-Formatierung und Roblox-Luau-Table-Semantik können abweichen; daher sind die Werte keine Quota- oder Limit-Aussage.

UID-Populationen sind synthetisch und reproduzierbar:

- `canonicalGuid`: kanonische Kleinbuchstaben-GUIDs `8-4-4-4-12`, deterministisch aus SHA-256 mit gesetzten Version-/Variant-Bits;
- `legacyV1`: Form `legacy-v1-` plus 16 Hex-Zeichen;
- `mixed90Guid10Legacy`: jedes zehnte Element Legacy, übrigen kanonische GUIDs. Die 90/10-Mischung ist ein Sensitivitätsfall, **kein gemessener Bestand**.
- Roundtrip-Tests enthalten zusätzlich Großbuchstaben, geschweifte GUIDs, Legacy-Suffixe, bereits präfixierte und Unicode-UIDs.

Repräsentative Zusatzbestände sind ebenfalls Modellannahmen, keine Bestandsdaten:

| Bestand | Modell | Lokale JSON-Schätzgröße |
| --- | ---: | ---: |
| Pending | 8 vollständige Rewards | 2.014 Bytes |
| Vorhandene Pets | 8 Pets, 4 UID-Überschneidungen mit Pending für Grant-vor-Ack-Retry | 1.111 Bytes |
| Quarantäne-Rewards | 4 vollständige Datensätze mit echten Reason-Formen | 637 Bytes |
| Quarantäne-Pets | 4 vollständige Datensätze mit echten Reason-Formen | 694 Bytes |
| Deferred | 8 Entitlements im vorhandenen separaten `DeferredPlayer_`-Envelope | 1.862 Bytes |

## 3. Lokale Größenmessung

### 3.1 Nur `processedRewards` plus `processedRewardCount`

`current` ist die vorhandene Map `["full-uid"] = true`. `fullUidArray` speichert jede vollständige UID als Array-String. `r2` ist die in der verlinkten Owner-Vorlage spezifizierte versionierte Map mit vollwertigen 128-Bit-Base64URL-GUID-Schlüsseln und Full-UID-Fallback.

| Population / Marker | current | fullUidArray | r2 | r2 Ersparnis |
| --- | ---: | ---: | ---: | ---: |
| kanonische GUIDs / 0 | 48 | 48 | 82 | −70,833 % |
| kanonische GUIDs / 3.476 | 152.994 | 135.614 | 104.364 | 31,786 % |
| kanonische GUIDs / 4.096 | 180.274 | 159.794 | 122.964 | 31,790 % |
| kanonische GUIDs / 5.120 | 225.330 | 199.730 | 153.684 | 31,796 % |
| Legacy / 3.476 | 118.234 | 100.854 | 118.268 | −0,029 % |
| Legacy / 4.096 | 139.314 | 118.834 | 139.348 | −0,024 % |
| Legacy / 5.120 | 174.130 | 148.530 | 174.164 | −0,020 % |
| 90/10-Mix / 4.096 | 176.174 | 155.694 | 124.603 | 29,273 % |
| 90/10-Mix / 5.120 | 220.210 | 194.610 | 155.731 | 29,281 % |

Alle Werte sind **lokale Schätzwerte in Bytes**. Bei null Markern ist der R2-Envelope erwartungsgemäß größer. Bei ausschließlichen Legacy-UIDs bringt R2 keine Ersparnis; das Array spart dort nur Overhead durch `:true`.

### 3.2 Reward-Teilmengen mit repräsentativen Beständen

Die Main-Teilmenge enthält die obigen 8 Pending-, 8 Pet- und 4+4 Quarantäne-Datensätze plus Marker. Addiert wird der separate Deferred-Wert; andere Spielerfelder bleiben ausgeschlossen. Das ist **kein vollständiger `Player_`-DataStore-Wert**.

| Population / Marker | current Main + Deferred | fullUidArray Main + Deferred | r2 Main + Deferred | r2 Ersparnis |
| --- | ---: | ---: | ---: | ---: |
| kanonische GUIDs / 0 | 6.446 | 6.446 | 6.480 | −0,527 % |
| kanonische GUIDs / 3.476 | 159.392 | 142.012 | 110.762 | 30,510 % |
| kanonische GUIDs / 4.096 | 186.672 | 166.192 | 129.362 | 30,701 % |
| kanonische GUIDs / 5.120 | 231.728 | 206.128 | 160.082 | 30,918 % |
| Legacy / 4.096 | 145.712 | 125.232 | 145.746 | −0,023 % |
| Legacy / 5.120 | 180.528 | 154.928 | 180.562 | −0,019 % |
| 90/10-Mix / 4.096 | 182.572 | 162.092 | 131.001 | 28,247 % |
| 90/10-Mix / 5.120 | 226.608 | 201.008 | 162.129 | 28,454 % |

Wiederum gilt: **lokale Schätzwerte in Bytes**, keine echten DataStore-Größen.

## 4. Synthetische CPU-/Speicherkosten

Messung mit Python 3.12.16 auf Linux x86_64, 4.096 kanonischen GUIDs, fünf Prozesse mit jeweils sieben Wiederholungen; Lookup über 256 vorhandene UIDs pro Zeitmessung. Tabelliert sind Mediane der Prozess-Mediane. `tracemalloc`-Peaks enthalten Python-Objekte und JSON-Puffer.

| Darstellung | Encode | Decode | Encode-Peak | Decode-Peak | Lookup pro UID |
| --- | ---: | ---: | ---: | ---: | ---: |
| current | 1,563 ms | 0,520 ms | 408,4 KiB | 687,0 KiB | 0,066 µs |
| fullUidArray | 0,539 ms | 0,259 ms | 312,2 KiB | 497,7 KiB | 14,427 µs |
| r2 | 1,433 ms | 0,446 ms | 297,3 KiB | 575,2 KiB | 2,384 µs |

Die einmalige Current→R2-Migration maß im Median **8,420 ms** bei **487,9 KiB** Python-Peak; der Bereich über alle Einzelläufe lag bei 8,333–8,866 ms.

**Aussagegrenzen:** Das ist `SYNTHETIC_PYTHON_NOT_LUAU_NOT_ROBLOX`, keine Signifikanz- oder Produktionsmessung. R2 spart hier Dekodierzeit und Speicher, aber sein GUID-Parsing/Base64URL-Lookup ist deutlich teurer als der direkte Map-Zugriff. Das Array ist wegen linearer Suche am langsamsten. Luau-Implementierung, Normalisierung, Garbage Collector, DataStore-Yields, echte Speicher-FPS und Netto-Latenz sind **UNVERIFIED**. Eine produktive Umsetzung müsste R2 beim Normalisieren kompakt halten und nicht bei jedem Read zu Full-UIDs expandieren.

## 5. Prüfnachweis

`REWARD_RETENTION_OK selfTests=OK markerCases=9 combinedCases=9 maxProcessedRewards=4096 proposed=5120 reproducible=True`; zusätzlich **6/6 Python-Unittests**. Geprüft werden volle 128-Bit-Roundtrips, Full-UID-Fallback, Current→R2→Current-Migration und Rollback, Count-Gleichheit, abgelehnte Duplikate/mehrdeutige Envelopes und das Dedup-Modell über Processed, Pending, Pets und Deferred. Das sind Modelltests, keine produktive Migrations- oder Roblox-Laufzeitbestätigung.

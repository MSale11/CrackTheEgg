# Release Readiness v1

## Verbindlicher Grundsatz

Grüne Unit-Tests, statische Validatoren, CI und ein Rojo-Build sind notwendig, aber **keine Release-Freigabe**. Erst externe Owner-Nachweise, echte Roblox-/Geräte-/DataStore-/Store-Tests und ein finaler Place-Build entscheiden über die produktive Freigabe. Es werden keine Store-IDs, Preise, Lizenzen, QA-Ergebnisse oder Release-Termine erfunden.

## Automatisches Release-Gate

```bash
rojo build default.project.json -o /tmp/ColossusHatch.rbxlx
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest tests/test_release_gate.py -v
PYTHONDONTWRITEBYTECODE=1 python3 scripts/release_gate.py --place /tmp/ColossusHatch.rbxlx
```

Das Gate prüft:

- genau die acht bekannten Offers mit jeweils einem `StoreId`-Eintrag,
- ausschließlich positive und unter den konfigurierten Offers eindeutige IDs,
- die Owner-Nachweise für Live-Gruppentest, Store-Produkte/-Preise, Audio/Mix, Asset-Rechte, Studio-/Geräte-QA, Store-Upload und Promo-/Live-Ops-Entscheidung,
- eine vorhandene, nicht leere Place-Datei.

Aktuell endet der Gate-Aufruf absichtlich mit Exit `1` und `RELEASE_GATE_SUMMARY ready=false`. Erst `RELEASE_GATE_SUMMARY ready=true blocked=0` erlaubt den letzten Owner-Schritt. Der abschließende Merge und die Veröffentlichung selbst sind bewusst **keine** Vorbedingung des Gates, sondern der danach auszuführende Owner-Beschluss.

Die abgehakten Owner-Punkte sind eine Attestierung und ersetzen keine Belege. Zu jedem Haken müssen das QA-Ergebnis, Gerät, Place-Version, relevante Output-Fehler oder die Lizenz-/Store-Referenz vorliegen. Das Gate wird nicht als blockierender Standard-CI-Validator ausgeführt, solange externe Punkte offen sind; seine Unit-Tests laufen dagegen in CI.

## Aktueller Release-Stand

| Bereich | Vorbereitet | Noch erforderlich |
| --- | --- | --- |
| Code und statische QA | Vertical Slice, 332 Luau-Tests, Source-/Built-Validatoren, CI | Echte Roblox-Laufzeit-, Geräte- und Mehrspieler-Abnahme |
| Store-Grafiken | Eigene reproduzierbare Icon-/Thumbnail-Drafts mit DRAFT-Markierung | Owner-Freigabe oder echte Screenshots, Upload und Store-Seitenprüfung |
| Store-Texte | Englische Kurz-/Vollbeschreibung und Promo-Vorlagen | Freigabe erst nach bestätigtem Feature-Umfang |
| Monetarisierung | Acht Offers, Server-Logik, Receipts und deaktivierte ID-0-Buttons | Echte IDs, Preise, Trial-/Refund-Regeln und Live-Käufe |
| Audio | Musik, Combo- und Turret-Sounds sowie Mix-Vorschlag | Vier fehlende Effekt-Sounds, Rechte, finaler Mix und Geräte-Test |
| Rechte | Herkunft und vorhandene Lizenzhinweise dokumentiert | Schriftliche kommerzielle Freigabe insbesondere für Animals Pack und Musik |
| Daten und Co-op | Schema v7, Migrationen, Outbox, Guards und Pooling | Echte DataStores, Rejoin, 1/2/4/8 Spieler und Performance |
| Launch | Release-Gate, QA-Plan und Store-Entwürfe | Promo-Entscheidung, grüner Gate, Owner-Merge und Veröffentlichung |

Details stehen in der [Owner-Checkliste](owner_checklist_v1.md), der [GDD-Abdeckung](gdd_completion_v1.md) und den [Store-Texten](store_presence_v1.md).

## Scope-Entscheidungen vor dem Launch

Diese Punkte sind keine stillschweigend fertigen Features:

- Die acht Galerie-Inseln sind Graybox-Plattformen mit Brücken, aber ohne Ownership, Galerien oder Pet-Showcases.
- Der Animal-Export enthält keine Animation-Tracks; Idle wird prozedural erzeugt.
- Nicht rekonstruierbare Pet-Index-Runden vor DataStore v6 bleiben als `NOT RECORDED` gekennzeichnet.
- Fein-Balancing, FTUE und Store-Preise benötigen echte Playtests beziehungsweise Owner-Entscheidungen.

Der Owner muss diese Grenzen für den Launch akzeptieren oder einen erweiterten Scope ausdrücklich beauftragen.

## Release-Reihenfolge

1. Fehlende Store-, Audio-, Rechte- und Scope-Angaben liefern.
2. Daraus resultierende Code-, Config-, Test- und Doku-Änderungen über normale Branches/PRs umsetzen.
3. Vollständige CI und finalen Rojo-Build ausführen.
4. Studio-, Geräte-, DataStore-, Mehrspieler-, Gruppen- und Store-QA mit Belegen abschließen.
5. Store-Grafiken/Texte freigeben und hochladen; Promo-/Live-Ops-Entscheidung umsetzen oder ausdrücklich verwerfen.
6. Release-Gate mit dem finalen Place auf `ready=true blocked=0` bringen.
7. Erst danach ausdrückliche Owner-Freigabe für Merge und produktive Veröffentlichung einholen.

## Anpassungen nach dem Launch

Spätere Balancing-, UI-, Content- oder Live-Ops-Anpassungen werden über denselben Branch-/PR-, Test- und Freigabeprozess geliefert. Keine direkte stille Produktionsänderung und kein Überschreiben ohne nachvollziehbaren Change. Ein Release macht die offene visuelle oder technische Abnahme nicht nachträglich gültig.

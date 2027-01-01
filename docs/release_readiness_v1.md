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
- die Owner-Nachweise für Live-Gruppentest, Store-Produkte/-Preise, Audio/Mix, Asset-Rechte, Studio-/Geräte-QA, Store-Upload, Promo-/Live-Ops-Entscheidung und die umgesetzte Entfernung der Legacy-Index-Archivfunktion,
- eine vorhandene, nicht leere Place-Datei.

Aktuell endet der Gate-Aufruf absichtlich mit Exit `1` und `RELEASE_GATE_SUMMARY ready=false blocked=7`. Enthalten sind die nicht konfigurierten Store-IDs sowie die offenen Nachweise für Live-Gruppentest, Store-Produkte/-Preise, Audio-Assets/Rechte, Asset-Rechte, Studio-/Geräte-QA und Store-Upload. Die Promo-/Live-Ops-Entscheidung ist mit **„ohne Promo-Codes starten“** dokumentiert und blockiert nicht mehr. Auch Owner-Punkt 7b blockiert nicht mehr: Die R1–R10-Archivfunktion ist vollständig entfernt und durch Tests sowie Source-/Built-Validatoren verifiziert; vorhandene Legacy-Rohdaten bleiben wertgleich stored-only erhalten. Erst `RELEASE_GATE_SUMMARY ready=true blocked=0` erlaubt den letzten Owner-Schritt. Der abschließende Merge und die Veröffentlichung selbst sind bewusst **keine** Vorbedingung des Gates, sondern der danach auszuführende Owner-Beschluss.

Die abgehakten Owner-Punkte sind eine Attestierung und ersetzen keine Belege. Zu jedem Haken müssen das QA-Ergebnis, Gerät, Place-Version, relevante Output-Fehler oder die Lizenz-/Store-Referenz vorliegen. Das Gate wird nicht als blockierender Standard-CI-Validator ausgeführt, solange externe Punkte offen sind; seine Unit-Tests laufen dagegen in CI.

## Aktueller Release-Stand

| Bereich | Vorbereitet | Noch erforderlich |
| --- | --- | --- |
| Code und statische QA | 380 Standalone-/383 Studio-Tests, 154 Syntaxdateien, 22 Source-/19 Built-Validatoren; vollständiger CI-Lauf 53148076698 für 91aa5bd grün | Echte Geräte-, verbleibende Studio-, DataStore- und Mehrspieler-Abnahme; PR #17 weiterhin Draft |
| Store-Grafiken | Eigene reproduzierbare Icon-/Thumbnail-Drafts mit DRAFT-Markierung | Owner-Freigabe oder echte Screenshots, Upload und Store-Seitenprüfung |
| Store-Texte | Englische Kurz-/Vollbeschreibung und Promo-Vorlagen | Freigabe erst nach bestätigtem Feature-Umfang |
| Monetarisierung | Acht Offers, Server-Logik, Receipts und deaktivierte ID-0-Buttons | Echte IDs, Preise, Trial-/Refund-Regeln und Live-Käufe |
| Audio | Musik, Combo- und Turret-Sounds sowie owner-akzeptierter Mix-Vorschlag | Vier fehlende Effekt-Sounds und Rechte, Verdrahtung mit den akzeptierten Werten sowie Geräte-Test |
| Rechte | Herkunft und vorhandene Lizenzhinweise dokumentiert | Schriftliche kommerzielle Freigabe insbesondere für Animals Pack und Musik |
| Daten und Co-op | Schema v9, atomare Reward-Mutationen, Legacy-UID-Reparatur/Quarantäne, 4096-Marker-Fail-closed, serielle Save-/Release-Queue, Level-Roll, Safety/Recovery und Guards | Echte DataStores, Migration mit Bestandsdaten, Save-/Release-Races, Rejoin, 1/2/4/8 Spieler, Level-Balance und Performance |
| Launch | Release-Gate, QA-Plan, Store-Entwürfe, dokumentierter Verzicht auf Promo-Codes und entfernte Index-Archivfunktion bei erhaltenen Legacy-Rohdaten | Externe Nachweise, grüner Gate, Owner-Merge und Veröffentlichung |

Details stehen in der [Owner-Checkliste](owner_checklist_v1.md), der [GDD-Abdeckung](gdd_completion_v1.md) und den [Store-Texten](store_presence_v1.md).

## Verbindliche Launch-Scope-Entscheidungen

- **Graybox-Inseln akzeptiert:** Die acht äußeren Inseln bleiben optionale Erkundungspunkte mit Brücken, aber ohne Ownership, Galerien oder Pet-Showcases. Diese nicht vorhandenen Features werden nicht im Store versprochen; spätere Galerien sind ein separater Post-Launch-Scope.
- **Prozedurales Animal-Idle akzeptiert:** Der Export enthält weiterhin keine Animation-Tracks. Der prozedurale Idle-Stand wird nach visueller und Performance-QA für den Launch verwendet; echte Tracks sind optional für später.
- **Audio-Mix akzeptiert:** Impact 0,35/maximal 6, Kristall 0,45/maximal 4, Weakspot 0,55/maximal 4 und Hatch 0,70/maximal 1 sind verbindliche Vorgaben. Assets, Rechte, Verdrahtung und Geräte-Abnahme bleiben offen.
- **Promo-Verzicht entschieden:** Der Launch startet ohne `HATCH100`, `TEAM250` oder andere Codes.
- **Archivfunktion entfernt:** R1–R10-Tabs, History-Darstellung, Snapshot-`history`, Archiv-Callbacks und neue Rebirth-Archive sind entfernt. Vorhandene `petIndex.history`-Rohdaten bleiben wertgleich stored-only erhalten und werden nicht repliziert oder angezeigt. Fein-Balancing, FTUE und Store-Preise benötigen weiterhin echte Playtests beziehungsweise Owner-Entscheidungen.

## Release-Reihenfolge

1. Fehlende Store-, Audio-, Rechte- und verbleibende Scope-Angaben liefern.
2. Daraus resultierende Code-, Config-, Test- und Doku-Änderungen über normale Branches/PRs umsetzen.
3. Vollständige CI und finalen Rojo-Build ausführen.
4. Studio-, Geräte-, DataStore-, Mehrspieler-, Gruppen- und Store-QA mit Belegen abschließen.
5. Store-Grafiken/Texte freigeben und hochladen; der Promo-Verzicht ist bereits dokumentiert und erfordert keine Code-Umsetzung.
6. Release-Gate mit dem finalen Place auf `ready=true blocked=0` bringen.
7. Erst danach ausdrückliche Owner-Freigabe für Merge und produktive Veröffentlichung einholen.

## Anpassungen nach dem Launch

Spätere Balancing-, UI-, Content- oder Live-Ops-Anpassungen werden über denselben Branch-/PR-, Test- und Freigabeprozess geliefert. Keine direkte stille Produktionsänderung und kein Überschreiben ohne nachvollziehbaren Change. Ein Release macht die offene visuelle oder technische Abnahme nicht nachträglich gültig.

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
| Code und statische QA | 382 Standalone-Tests, 57/57 Production-Fälle in fünf Läufen, 7 Gate-/6 Retention-Unit-Tests, 154 Syntaxdateien, 23 Source-/20 Built-Validatoren; zwei byteidentische Rojo-Builds | CI für den neuen Head, echte Geräte-, verbleibende Studio-, DataStore- und Mehrspieler-Abnahme; PR #17 weiterhin Draft |
| Store-Grafiken | Eigene reproduzierbare Icon-/Thumbnail-Drafts mit DRAFT-Markierung | Owner-Freigabe oder echte Screenshots, Upload und Store-Seitenprüfung |
| Store-Texte | Englische Kurz-/Vollbeschreibung und Promo-Vorlagen | Freigabe erst nach bestätigtem Feature-Umfang |
| Monetarisierung | Acht Offers, Server-Logik, Receipts und deaktivierte ID-0-Buttons | Echte IDs, Preise, Trial-/Refund-Regeln und Live-Käufe |
| Audio | Combo- und Turret-Sounds sowie owner-akzeptierter Mix-Vorschlag; Musik durch `Music.Enabled = false` fail-closed deaktiviert | Vier rechteklare Original-Audio-Uploads, Rechte, Verdrahtung mit den akzeptierten Werten sowie Geräte-Test; die vier am 2027-01-01 gelieferten IDs sind nicht freigegeben |
| Rechte | Herkunft, öffentliche Metadaten und vorhandene Lizenzhinweise dokumentiert | Schriftliche kommerzielle Freigabe insbesondere für Animals Pack, abgeleitete Templates und DistroKid-Musik; `IsPublicDomain = true` allein genügt nicht |
| Daten und Co-op | Schema v9, atomare Reward-Mutationen, Legacy-UID-Reparatur/Quarantäne, 4096-Marker-Fail-closed, serielle Save-/Release-Queue, Level-Roll, Safety/Recovery und Guards | Echte DataStores, Migration mit Bestandsdaten, Save-/Release-Races, Rejoin, 1/2/4/8 Spieler, Level-Balance und Performance |
| Launch | Release-Gate, QA-Plan, Store-Entwürfe, dokumentierter Verzicht auf Promo-Codes und entfernte Index-Archivfunktion bei erhaltenen Legacy-Rohdaten | Externe Nachweise, grüner Gate, Owner-Merge und Veröffentlichung |

Details stehen in der [Owner-Checkliste](owner_checklist_v1.md), der [GDD-Abdeckung](gdd_completion_v1.md) und den [Store-Texten](store_presence_v1.md).

## Verbindliche Launch-Scope-Entscheidungen

- **Graybox-Inseln akzeptiert:** Die acht äußeren Inseln bleiben optionale Erkundungspunkte mit Brücken, aber ohne Ownership, Galerien oder Pet-Showcases. Diese nicht vorhandenen Features werden nicht im Store versprochen; spätere Galerien sind ein separater Post-Launch-Scope.
- **Prozedurales Animal-Idle akzeptiert:** Der Export enthält weiterhin keine Animation-Tracks. Der prozedurale Idle-Stand wird nach visueller und Performance-QA für den Launch verwendet; echte Tracks sind optional für später.
- **Audio-Mix akzeptiert:** Impact 0,35/maximal 6, Kristall 0,45/maximal 4, Weakspot 0,55/maximal 4 und Hatch 0,70/maximal 1 sind verbindliche Vorgaben. Assets, Rechte, Verdrahtung und Geräte-Abnahme bleiben offen.
- **Promo-Verzicht entschieden:** Der Launch startet ohne `HATCH100`, `TEAM250` oder andere Codes.
- **Archivfunktion entfernt:** R1–R10-Tabs, History-Darstellung, Snapshot-`history`, Archiv-Callbacks und neue Rebirth-Archive sind entfernt. Vorhandene `petIndex.history`-Rohdaten bleiben wertgleich stored-only erhalten und werden nicht repliziert oder angezeigt. Fein-Balancing, FTUE und Store-Preise benötigen weiterhin echte Playtests beziehungsweise Owner-Entscheidungen.
- **Lighting:** `Voxel` ist ausdrücklich in `default.project.json` gesetzt; die visuelle Studio-/Geräte-QA bleibt offen.
- **Precision:** Nicht endliches `totalHatches` oder nicht endliche Legacy-XP-Ableitung wird mit `InvalidLegacyXpOverflow` fail-safe abgelehnt und der Originalbestand erhalten. Echte Migrations-QA auf einer Testkopie bleibt offen.
- **Retention:** R2 ist nur Zielkandidat. `MaxProcessedRewards = 4096` bleibt bis zur Messung echter Testkopien und einer konkreten Owner-Freigabe unverändert; keine Eviction oder neue Keys.
- **Geschlossener Test zuerst:** Der Owner hat einen privaten, begrenzten Test nach minimalen kritischen Smoke-Tests gewählt. Er liefert Feedback und Patches vor dem öffentlichen Release, ersetzt aber weder vollständige QA noch das Release-Gate.

## Release-Reihenfolge

1. Fehlende rechteklare Audio-Originale, Animals-/Musik-Rechte und weitere Scope-Nachweise liefern. Die am 2027-01-01 geprüften unsicheren IDs werden nicht verwendet; Musik bleibt bis dahin deaktiviert.
2. Daraus resultierende Code-, Config-, Test- und Doku-Änderungen über normale Branches/PRs umsetzen. Retention bleibt bei 4096, bis echte Testkopien und eine konkrete Kapazitätsentscheidung vorliegen.
3. Vollständige CI und finalen Rojo-Build für den exakten Head ausführen.
4. Minimale kritische Smoke-Tests bestehen: Voxel-Visualcheck, Precision-Migration auf ausdrücklicher Testkopie, DataStore-Save/Load/Rejoin und Zwei-Spieler-Reward-Test. Shop bleibt deaktiviert, keine echten Käufe.
5. **Geschlossener Test zuerst:** Benannte Tester erhalten genau dieses Head-Artefakt, einen Feedback-Kanal und einen Rollback-Plan. Feedback wird als `Schritt / Soll / Ist / Gerät / Place-Version / Output` erfasst; Fixes durchlaufen neue PRs und CI. Dieser Test ersetzt Owner-Punkt 5 nicht.
6. Vollständige Studio-, Geräte-, DataStore-, Mehrspieler-, Deferred- und Precision-QA mit Belegen abschließen. Live-Gruppentest sowie Store-IDs, Preise und Trial-/Refund-Regeln kurz vor dem öffentlichen Release erledigen.
7. Store-Grafiken/Texte freigeben und hochladen; finale Retention-Kapazität und Kodierung nach realer Messung entscheiden.
8. Release-Gate mit dem finalen Place auf **`ready=true blocked=0`** bringen und erst danach die ausdrückliche Owner-Freigabe für Merge und produktive Veröffentlichung einholen.

## Anpassungen nach dem Launch

Spätere Balancing-, UI-, Content- oder Live-Ops-Anpassungen werden über denselben Branch-/PR-, Test- und Freigabeprozess geliefert. Keine direkte stille Produktionsänderung und kein Überschreiben ohne nachvollziehbaren Change. Ein Release macht die offene visuelle oder technische Abnahme nicht nachträglich gültig.

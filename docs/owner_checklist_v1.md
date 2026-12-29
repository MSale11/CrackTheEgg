# Owner-Bereitstellungs-Checkliste v1

Ziel: Du lieferst nur Dinge, die technisch oder rechtlich von außen kommen müssen. **Code, Layouts, UI, Config-Strukturen, Migrationen, prozedurale Modelle/Animationen aus vorhandenen Assets, Tests, CI, Doku, Testpläne und Textentwürfe übernehme ich.** Ich erfinde keine Roblox-IDs, Lizenzen oder Asset-Rechte.

## Deine To-dos in Prioritätenreihenfolge

### P0 – Blocker für die produktive Fertigstellung

- [x] **1a. Roblox-Group-ID bereitstellen und eintragen.** Die bestätigte Community ist **CrackTheEgg** von **BarschPB** mit `GroupId = 153704805`. Die ID ist in `GameConfig.Slots.GroupId` eingetragen; die Gruppenalternative für Sockel 7/8 ist damit konfiguriert.
- [ ] **1b. Live-Gruppentest durchführen.** Prüfe in Roblox mit einem Gruppenmitglied und einem Nichtmitglied, ob Sockel 7/8 über die Gruppenalternative freigeschaltet werden beziehungsweise abgelehnt werden. Dieser echte `Player:IsInGroup`-Test ist noch offen und Teil der QA unter Schritt 6.
- [ ] **2. Products und Game Passes im Roblox Creator Dashboard anlegen und die Store-IDs liefern.** Verwende genau diese vorhandenen Offer-IDs, damit ich die Zuordnung ohne Umbau eintragen kann:

| Offer-ID | Typ | Vorhandener Config-Hinweis |
| --- | --- | --- |
| `StarterPack` | Product | Config-Preisvorschlag: 39 Robux, einmalig pro Spieler |
| `TeamSlots` | Pass | Sockel 9/10, Gratisfortschritt bleibt erhalten |
| `AutoHatch` | Pass | Auto-Hatch und Auto-Refill |
| `SuperCannon` | Pass | Skin, Weakspot-Radius und ShellBreaker |
| `DoubleCoins` | Pass | 2× Layer-Break-Coins |
| `DoubleDamage` | Pass | 2× eigener Kanonen-/Pet-Schaden |
| `TierShield` | Product | Down-Average-Tier-Schutz |
| `PityCharm` | Product | Down-Average und +25 Pity |
| `ServerLuckBoost` | Product | 15 Minuten 2× Luck für die Server-Session |
| `InstantCoreCrack` | Product | Nur im Tier-Warning-Zyklus |

  Liefer mir pro Offer die numerische **StoreId**, den tatsächlich im Store eingestellten Preis und deine Trial-/Refund-Regel. Fehlende Preise darfst du mit „noch nicht freigegeben“ kennzeichnen; ich erfinde sie nicht.
- [ ] **3. Freigegebene Audio-Dateien oder Roblox-Audio-Asset-IDs bereitstellen.** Benötigt werden Schalen-Aufprall, Kristall-Ping, Weakspot-Chime und Hatch-Fanfare einschließlich Nutzungsrecht. Du musst keinen Mix entwerfen: Mein Implementierungsvorschlag ist **Impact 0,35 Lautstärke/maximal 6 gleichzeitige Sounds, Kristall 0,45/maximal 4, Weakspot 0,55/maximal 4, Hatch 0,70/maximal 1**. Antworte mit „Mix-Vorschlag akzeptieren“ oder mit deinen Abweichungswerten; die Verdrahtung, Caps und Tests übernehme ich.
- [ ] **4. Asset-Rechte schriftlich bestätigen.** Das betrifft insbesondere kommerzielle Nutzung und Weitergabe des Animals Pack und abgeleiteter Templates sowie die übrigen verwendeten Packs. Lade die Lizenz oder eine ausdrückliche Rechtebestätigung hoch. Vorhandene Pack-Herkunft ist dokumentiert; eine fehlende Weitergaberegel darf ich nicht annehmen.

### P1 – Abnahme und Veröffentlichung

- [ ] **5. Die vorbereitete QA unten in Roblox Studio und auf echten Geräten ausführen.** Du musst keinen Testplan erstellen. Melde nur Schritt, Soll-/Ist-Ergebnis, Gerät, Place-Version und relevante Output-Fehler; die Fehleranalyse und Fixes übernehme ich.
- [ ] **6. Store-Präsenz hochladen und freigeben.** Icon, Thumbnails und die endgültige Veröffentlichung liegen in deinem Roblox-Account. Den folgenden Text habe ich bereits vorbereitet; Icon-/Thumbnail-Entwürfe und kurze Promo-Texte erstelle ich ebenfalls, du lädst nur die freigegebenen Ergebnisse hoch:

> **COLOSSUS HATCH – Eier knacken. Pets sammeln. Im Team stark werden.**
>
> Zerbrich mehrschichtige Eier allein oder mit bis zu acht Spielern, sammle 42 Animals und entwickle sie über Base, Gold, Diamond und Rainbow weiter. Nutze Traits, Rarity-Shards, Kanonen-Upgrades, Quests, Pet-Index und Rebirths, um deine Formation zu verbessern.
>
> Der konkrete Store-Umfang wird erst nach abgeschlossener Store- und Geräte-QA veröffentlicht.

- [ ] **7. Promo-/Live-Ops-Umfang entscheiden.** Mein Vorschlag für den Launch ist `HATCH100` für einmalig 100 Coins pro Spieler und `TEAM250` für einmalig 250 allgemeine Shards pro Spieler. Bei Zustimmung implementiere ich serverseitige Einlösung, Schema, Contracts, Missbrauchsschutz und Tests. Du kannst auch „ohne Promo-Codes starten“ wählen.
- [ ] **8. Erst nach grüner CI und abgeschlossener QA selbst mergen und veröffentlichen.** Den finalen Rojo-Build und die Freigabecheckliste liefere ich dir. Den Merge nach `main` und die produktive Veröffentlichung führe ich nicht stillschweigend aus.

## Vorbereitete QA für dich

Build vorher neu erzeugen:

```bash
rojo build default.project.json -o ColossusHatch.rbxlx
```

1. **Stationskreis:** Prüfe sechs Service-Stationen auf dem 60-Stud-Ring um Z = 25. Der Recycler steht zwischen Marktplatz und Rebirth bei **X = −42,43 / Z = 67,43**. Der Sektor **225°–315°** zum Ei bleibt frei; keine Station, Deko oder Spielerformation blockiert Sicht oder Bewegung.
2. **Getrennte UI:** Der Marktplatz zeigt ausschließlich **TURRET** und **PET-SOCKEL**. Am Recycler öffnet E/Gamepad X das Panel **RECYCLING STATION**. Es gibt keinen Recycling-Tab im Marktplatz.
3. **Recycling:** Ein nicht ausgerüstetes Pet wird nach Bestätigung zerstört und zahlt 10/20/40/80/160/320 Shards seiner eigenen Rarity. Ausgerüstete Pets werden abgelehnt; Pet-Index und UID anderer Pets bleiben unverändert. Nach Rejoin stimmen Bestand und Shards.
4. **DataStore:** Sichere zuerst eine Testkopie. Prüfe v5 → v6, Offline-Pending-Rewards genau einmal, Daily-/Weekly-Resets, lebenslange Zähler und R1–R10 nach Rebirth/Rejoin. Alte Index-Runden vor v6 dürfen ausdrücklich „nicht aufgezeichnet“ bleiben.
5. **Mehrspieler:** Wiederhole Hatch, Layer-Break, Recycling, Fusion und Rebirth mit 1/2/4/8 Spielern. Prüfe Disconnect/Rejoin, doppelte Klicks, Reward-Duplikate, Prompt-Nähe, FPS, Speicher und Instance Count.
6. **Gruppe und Store nach ID-Bereitstellung:** Teste Gruppenmitglied/Nichtmitglied, jeden Product-/Pass-Typ, Ownership-Refresh, genau eine Receipt-Verarbeitung, Cooldowns, Trial-/Refund-Fälle und Rejoin. Ein geöffneter Kaufdialog allein gilt nicht als Kauf.
7. **Geräte und Audio:** Prüfe Desktop, Mobile und Gamepad inklusive Maus/Kamera, Touch, Fokus und schmalen Viewports. Nach Audio-Bereitstellung kontrolliert der Mix Clipping und die oben genannten Caps.

## Was du nicht vorbereiten musst

- [x] Luau-/Server-/Client-Code, Remote-Schemas, Server-Guards und DataStore-Migrationen.
- [x] Stationspositionen, Footprint-Prüfungen, Marktplatz-Tabs und Recycler-Panel.
- [x] Vorhandene Modell-/Textur-/VFX-Integration sowie technisch mögliche prozedurale Ergänzungen und Idle-Bewegung.
- [x] Unit-Tests, statische Validatoren, CI, Rojo-Build, Diff- und Secret-Scans.
- [x] GDD-/Contract-Dokumentation, QA-Plan, Audio-Mix-Vorschlag, Promo-Vorschlag und Store-Textentwurf.
- [x] Fehleranalyse und anschließend erforderliche Code-, Test- und Doku-Fixes.

## Antwortformat für den nächsten Implementierungsschritt

Du kannst die Punkte einfach so zurückschicken:

```text
GroupId: 153704805 (eingetragen; Live-Gruppentest noch offen)
StoreIds: StarterPack=..., TeamSlots=..., ...
Store-Preise/Trial/Refund: ...
Audio: Dateien oder Asset-IDs ...; Mix-Vorschlag akzeptieren/abweichend ...
Asset-Rechte: Lizenz/Bestätigung ...
Promo: Vorschlag akzeptieren / ohne Promo-Codes
QA: Schritt, Erwartung, Ist-Zustand, Gerät, Place-Version, Output
```

Sobald ein Punkt vorliegt, setze ich den dazugehörigen Code-, Config-, Test- und Dokumentationsteil selbst um.

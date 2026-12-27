# Assets

Der Vertical Slice enthält keine externen Models, Texturen oder Sounds. `TeamService` und `HatchPoolService` erzeugen bei fehlenden Assets abgefragte Platzhalter, damit der Loop in Roblox Studio lauffähig bleibt.

Vor der Integration finaler Assets verbindlich prüfen:

1. Namen und Hierarchie aus `contracts/asset_anchors.md` exakt übernehmen.
2. `Cannon_Muzzle`, `Cannon_Pivot`, `Slot_01`…`Slot_10`, `ShellLayer_1`…`ShellLayer_5`, `Boss_WeakspotAnchor` und `Boss_CorePetAnchor` nicht umbenennen.
3. Boss- und Reward-Logik serverseitig lassen; Client-Assets dürfen keine Autorität erhalten.
4. Fehlende optionale VFX/SFX nicht durch Fehler im Core Loop ersetzen; der Fail-Safe bleibt aktiv.

Finale Pet-, Kanonen-, Schalen-, UI-, VFX- und Audio-Assets sind für einen späteren Asset-Polish-Sprint vorgesehen.

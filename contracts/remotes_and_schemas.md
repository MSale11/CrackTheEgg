# Remotes und DataStore-Schema v1

Alle Remotes liegen unter `ReplicatedStorage.ColossusRemotes`. Namen und Payload-Schlüssel werden zentral in `src/shared/Remotes.lua` definiert. Unbekannte oder falsch typisierte Payloads werden serverseitig verworfen.

## Client -> Server

### `FireCannon` — RemoteEvent

```lua
{
    aimPosition = Vector3, -- Pflicht; keine Damage-, Tier- oder Reward-Felder
    clientShotId = string, -- optional, nur Debug/Korrelation
}
```

Der Server ignoriert Client-Schaden vollständig. Geprüft werden Payload, aktiver Turret-Sitz, aktiver Zyklus, Cooldown, maximale Distanz, Aim-Toleranz und eine Raycast-Sichtlinie. Vor dem Schuss richtet der Server die Kanone auf das Ziel aus. Ein Weakspot-Treffer wird ausschließlich aus der Distanz zum server-eigenen `Boss_WeakspotAnchor` bestimmt.

### `SubmitEgg` — RemoteFunction

```lua
-- Request
{ eggId = string }
-- Response
{ ok = boolean, reason = string? }
```

Das Ei muss zum Inventar gehören oder der konfigurierte freie Common-Egg-Fallback sein. Während eines aktiven Zyklus ist ein Wechsel für den nächsten Zyklus vorgesehen; der Slice akzeptiert den Wechsel nur zwischen Zyklen.

### `UpgradeCannon` — RemoteFunction

```lua
-- Request
{ upgrade = "Caliber" | "FireRate" | "ShellBreaker" }
-- Response
{ ok = boolean, reason = string?, level = number? }
```

Kosten und Level werden serverseitig aus `CannonConfig` und den gespeicherten Daten berechnet.

### `ToggleTurretSeat` — RemoteFunction

```lua
-- Request: {}
-- Response
{ ok = boolean, seated = boolean?, reason = string? }
```

Der Server prüft Charakter, Distanz, fremde Belegung und den aktuellen Sitz. Das eigentliche Sitzen erfolgt über `Seat:Sit`; Aufstehen über `Humanoid.Sit = false` und Springen. Roblox-eigene Sitz-Cooldowns können eine erneute Aktivierung kurzzeitig ablehnen (`SeatCooldown`).

### `RequestState` — RemoteFunction

```lua
-- Request: {}
-- Response: StateSnapshot, siehe unten
```

## Server -> Client

### `StateChanged` — RemoteEvent

```lua
{
    cycleId = number,
    active = boolean,
    tier = number,
    layer = number,
    layerCount = number,
    hp = number,
    maxHP = number,
    averageTier = number,
    effectiveTier = number,
    aimPosition = Vector3?,
    weakspotPosition = Vector3?,
    coins = number,
    shards = number,
    pity = number,
    totalHatches = number,
    caliber = number,
    fireRate = number,
    seated = boolean,
}
```

Snapshots enthalten keine vollständigen Inventare und keine sicherheitsrelevanten Serversecrets.

### `LayerBroken` — RemoteEvent

```lua
{ cycleId = number, layer = number, nextLayer = number?, coinsAwarded = number }
```

### `HatchResult` — RemoteEvent

```lua
{
    cycleId = number,
    petUid = string?,
    petId = string,
    rarity = string,
    tier = number,
    slot = number?,
    variant = "Normal" | "Shiny" | "Void",
    acquiredAt = number,
    compensationShards = number,
    compensationPity = number,
    pityAfter = number,
}
```

### `Notice` — RemoteEvent

```lua
{ code = string, message = string }
```

## Receipt-Verarbeitung

`ReceiptHandler` nutzt ausschließlich `MarketplaceService.ProcessReceipt`. `receiptId` wird zusammen mit der Mutation in `ProcessedReceipts` persisted. Bei unbekannter `productId`, fehlendem Spieler oder bereits verarbeitetem Receipt wird keine doppelte Belohnung vergeben.

## DataStore v1

Key: `Player_<userId>`; DataStore-Name und Retry-/Lock-Werte stehen in `GameConfig.DataStore`.

```lua
{
    version = 1,
    coins = number,
    shards = number,
    gems = number,
    cannon = {
        caliber = number,
        fireRate = number,
        shellBreaker = number,
    },
    eggs = { [eggId] = number },
    pets = {
        {
            uid = string,
            petId = string,
            rarity = string,
            tier = number,
            variant = "Normal" | "Shiny" | "Void",
            acquiredAt = number,
        },
    },
    slots = {
        unlocked = number,
        equipped = { [slotNumber] = petUid },
    },
    submittedEggId = string,
    autoRefill = boolean,
    pity = number,
    totalHatches = number,
    highestEggTier = number,
    rebirths = number,
    tierShield = number,
    pityCharm = number,
    serverLuckUntil = number,
    processedReceipts = { [receiptId] = true },
    pendingRewards = { HatchResult },
    session = {
        id = string,
        updatedAt = number,
    },
}
```

`session` ist ein Lock-/Heartbeat-Feld und kein Client-Snapshot. Beim Laden migriert `DataManager` fehlende Felder auf v1. Ein fremder, noch gültiger Session-Lock wird nicht überschrieben. Nach Timeout darf die neue Session übernehmen; beim Speichern wird die eigene Session-ID erneut geprüft.

## Fail-Safe und Rejoin

- Studio nutzt defaultmäßig In-Memory-Daten; ein DataStore-Fehler darf den Slice nicht stoppen.
- Offene Hatch-Rewards werden in `pendingRewards` gepuffert und beim nächsten Join vom Server angewendet.
- Autosave, `PlayerRemoving` und `BindToClose` verwenden denselben Speichervorgang.
- Vor produktivem Launch sind DataStore-Retry, Lock-Timeout und Receipt-Idempotenz mit echten Services zu testen.

local stringField = { Type = "string" }
local numberField = { Type = "number" }
local booleanField = { Type = "boolean" }
local optionalString = { Type = "string", Optional = true }
local optionalNumber = { Type = "number", Optional = true }
local optionalBoolean = { Type = "boolean", Optional = true }
local optionalVector3 = { Type = "Vector3", Optional = true }
local optionalVector3Array = {
  Type = "table",
  Items = { Type = "Vector3" },
  MinItems = 0,
  MaxItems = 5,
  Optional = true,
}
local optionalWeakspotTimeArray = {
  Type = "table",
  Items = { Type = "number", Min = 0, Max = 8 },
  MinItems = 5,
  MaxItems = 5,
  Optional = true,
}
local emptyPayload = { Type = "table", Fields = {} }
local noReturn = { Type = "nil" }
local stringArray = { Type = "table", Items = stringField }
local numberArray = { Type = "table", Items = numberField }
local rarityValues = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Godly" }
local variantValues = { "Base", "Gold", "Diamond", "Rainbow" }
local offerKindValues = { "Product", "Pass" }
local currencyFields = {
  coins = numberField,
  shards = numberField,
  gems = numberField,
}
local rarityShardFields = {
  Common = numberField,
  Rare = numberField,
  Epic = numberField,
  Legendary = numberField,
  Mythic = numberField,
  Godly = numberField,
}
local rewardMap = {
  Type = "table",
  KeySchema = stringField,
  ValueSchema = numberField,
}
local basicResponse = {
  Type = "table",
  Fields = {
    ok = booleanField,
    reason = optionalString,
  },
}

local slotRequirementStatus = {
  Type = "table",
  Fields = {
    type = stringField,
    current = numberField,
    required = numberField,
    met = booleanField,
    text = stringField,
  },
}

local leaderboardEntry = {
  Type = "table",
  Fields = {
    rank = numberField,
    userId = numberField,
    displayName = stringField,
    value = numberField,
  },
}
local leaderboardSnapshot = {
  Type = "table",
  Fields = {
    ok = optionalBoolean,
    reason = optionalString,
    sessionDamage = { Type = "table", Items = leaderboardEntry },
    totalHatches = { Type = "table", Items = leaderboardEntry },
    highestEggTier = { Type = "table", Items = leaderboardEntry },
  },
}

local petIndexEntry = {
  Type = "table",
  Fields = {
    petId = stringField,
    displayName = stringField,
    element = stringField,
    discovered = booleanField,
    firstAcquiredAt = optionalNumber,
    hatchCount = numberField,
    progressDiscovered = booleanField,
    legacy = booleanField,
  },
}
local petIndexMilestone = {
  Type = "table",
  Fields = {
    id = stringField,
    name = stringField,
    requiredUnique = numberField,
    rewardText = stringField,
    unlocked = booleanField,
    claimed = booleanField,
    canClaim = booleanField,
  },
}
local petIndexHistoryEntry = {
  Type = "table",
  Fields = {
    rebirth = numberField,
    completedAt = numberField,
    roundHatches = numberField,
    collectionCount = numberField,
    collectionTotal = numberField,
    collectionPercent = numberField,
    progressCount = numberField,
    progressTotal = numberField,
    progressPercent = numberField,
    pets = { Type = "table", Items = petIndexEntry },
    milestones = { Type = "table", Items = petIndexMilestone },
  },
}
local petIndexSnapshot = {
  Type = "table",
  Fields = {
    ok = booleanField,
    reason = optionalString,
    rebirths = numberField,
    roundHatches = numberField,
    history = { Type = "table", Items = petIndexHistoryEntry },
    collectionCount = numberField,
    collectionTotal = numberField,
    collectionPercent = numberField,
    progressCount = numberField,
    progressTotal = numberField,
    progressPercent = numberField,
    pets = { Type = "table", Items = petIndexEntry },
    milestones = { Type = "table", Items = petIndexMilestone },
  },
}

local questEntry = {
  Type = "table",
  Fields = {
    id = stringField,
    name = stringField,
    description = stringField,
    metric = stringField,
    target = numberField,
    progress = numberField,
    rawProgress = numberField,
    completed = booleanField,
    claimed = booleanField,
    claimable = booleanField,
    rewards = rewardMap,
    rewardText = stringField,
  },
}
local questGroup = {
  Type = "table",
  Fields = {
    id = stringField,
    label = stringField,
    resetLabel = stringField,
    quests = { Type = "table", Items = questEntry },
  },
}
local questSnapshot = {
  Type = "table",
  Fields = {
    ok = booleanField,
    reason = optionalString,
    serverTime = numberField,
    dailyResetAt = numberField,
    weeklyResetAt = numberField,
    periods = {
      Type = "table",
      Fields = {
        Daily = stringField,
        Weekly = stringField,
      },
    },
    currencies = { Type = "table", Fields = currencyFields },
    groupOrder = stringArray,
    groups = {
      Type = "table",
      KeySchema = stringField,
      ValueSchema = questGroup,
    },
  },
}

local inventoryPet = {
  Type = "table",
  Fields = {
    uid = stringField,
    petId = stringField,
    displayName = stringField,
    element = stringField,
    rarity = { Type = "string", Values = rarityValues },
    tier = numberField,
    variant = { Type = "string", Values = variantValues },
    trait = optionalString,
    acquiredAt = numberField,
    slotIndex = optionalNumber,
    dps = numberField,
    damage = numberField,
    attackInterval = numberField,
  },
}
local traitItem = {
  Type = "table",
  Fields = {
    traitId = stringField,
    displayName = stringField,
    description = stringField,
    count = numberField,
  },
}
local inventorySnapshot = {
  Type = "table",
  Fields = {
    pets = { Type = "table", Items = inventoryPet },
    unlockedSlots = numberField,
    availableSlots = numberArray,
    maxSlots = numberField,
    equippedCount = numberField,
    inventoryCount = numberField,
    coins = numberField,
    shards = numberField,
    gems = numberField,
    traitItems = { Type = "table", Items = traitItem },
    rarityShards = { Type = "table", Fields = rarityShardFields },
    teamSlotsPurchased = numberField,
    totalHatches = numberField,
    totalLayerBreaks = numberField,
    totalQuestClaims = numberField,
    rebirths = numberField,
    groupConfigured = booleanField,
    groupMember = booleanField,
  },
}

local stateSnapshot = {
  Type = "table",
  Fields = {
    cycleId = numberField,
    active = booleanField,
    eggId = stringField,
    eggName = stringField,
    tier = numberField,
    layer = numberField,
    layerCount = numberField,
    hp = numberField,
    maxHP = numberField,
    totalHP = numberField,
    petCount = numberField,
    dps = numberField,
    lobbyDps = numberField,
    dpsTierCap = numberField,
    dpsTargetSeconds = numberField,
    bossLuck = numberField,
    bossLuckCap = numberField,
    damageShare = numberField,
    rewardTier = optionalNumber,
    rewardTierPenalty = numberField,
    aimPosition = optionalVector3,
    layerSize = optionalVector3,
    weakspotPosition = optionalVector3,
    weakspotPositions = optionalVector3Array,
    weakspotTimesRemaining = optionalWeakspotTimeArray,
    coins = numberField,
    shards = numberField,
    gems = numberField,
    pity = numberField,
    totalHatches = numberField,
    totalLayerBreaks = numberField,
    totalQuestClaims = numberField,
    rebirths = numberField,
    groupConfigured = booleanField,
    groupMember = booleanField,
    rebirthDamageMultiplier = numberField,
    rebirthCoinMultiplier = numberField,
    unlockedSlots = numberField,
    availableSlots = numberArray,
    weakspotRadius = numberField,
    caliber = numberField,
    fireRate = numberField,
    shellBreaker = numberField,
    autoFire = numberField,
    autoFireMultiplier = numberField,
    autoFireSpeed = numberField,
    autoFireSpeedMultiplier = numberField,
    teamSlotsPurchased = numberField,
    seated = booleanField,
    armorCrackActive = booleanField,
    weakspotMarkActive = booleanField,
    combo = { Type = "number", Integer = true, Min = 0 },
    lobbyCombo = { Type = "number", Integer = true, Min = 0 },
    comboDamageMultiplier = { Type = "number", Min = 1, Max = 3.5 },
    comboSpinMultiplier = { Type = "number", Min = 1, Max = 3.5 },
    comboTimeRemaining = { Type = "number", Min = 0 },
  },
}

local monetizationOffer = {
  Type = "table",
  Fields = {
    id = stringField,
    kind = { Type = "string", Values = offerKindValues },
    name = stringField,
    description = stringField,
    priceRobux = optionalNumber,
    configured = booleanField,
    owned = booleanField,
    visible = booleanField,
    available = booleanField,
    reason = optionalString,
    context = optionalString,
    count = optionalNumber,
  },
}
local monetizationCatalog = {
  Type = "table",
  Fields = {
    ok = booleanField,
    reason = optionalString,
    offers = { Type = "table", Items = monetizationOffer },
    context = { Type = "table", Optional = true },
    serverLuckRemaining = optionalNumber,
    serverLuckStacks = optionalNumber,
    serverLuckCap = optionalNumber,
    rarityLuckRemaining = optionalNumber,
    rarityLuckStacks = optionalNumber,
    rarityLuckCap = optionalNumber,
  },
}

local hatchIndex = {
  Type = "table",
  Fields = {
    ok = booleanField,
    petId = stringField,
    duplicate = optionalBoolean,
    newCollectionEntry = booleanField,
    newProgressEntry = booleanField,
    hatchCount = numberField,
    collectionCount = numberField,
    progressCount = numberField,
    collectionTotal = numberField,
    progressTotal = numberField,
  },
}
local hatchResult = {
  Type = "table",
  Fields = {
    cycleId = numberField,
    petUid = optionalString,
    petId = stringField,
    rarity = { Type = "string", Values = rarityValues },
    tier = numberField,
    bossTier = optionalNumber,
    damageShare = optionalNumber,
    tierPenalty = optionalNumber,
    submittedTier = optionalNumber,
    effectiveTier = optionalNumber,
    downAverageProtected = optionalBoolean,
    protectionPity = optionalNumber,
    skipReveal = optionalBoolean,
    slot = optionalNumber,
    variant = { Type = "string", Values = variantValues },
    trait = optionalString,
    acquiredAt = numberField,
    compensationShards = optionalNumber,
    compensationPity = optionalNumber,
    pityAfter = numberField,
    index = { Type = "table", Fields = hatchIndex.Fields, Optional = true },
    revealPosition = optionalVector3,
  },
}
local fusionResult = {
  Type = "table",
  Fields = {
    uid = stringField,
    petId = stringField,
    rarity = { Type = "string", Values = rarityValues },
    tier = numberField,
    variant = { Type = "string", Values = { "Gold", "Diamond", "Rainbow" } },
    trait = optionalString,
    acquiredAt = numberField,
  },
}

local RemoteSchemas = {
  Direction = {
    ClientToServer = "ClientToServer",
    ServerToClient = "ServerToClient",
  },
  Snapshots = {
    Leaderboard = leaderboardSnapshot,
    PetIndex = petIndexSnapshot,
    Quest = questSnapshot,
    Inventory = inventorySnapshot,
    State = stateSnapshot,
    MonetizationCatalog = monetizationCatalog,
    HatchResult = hatchResult,
  },
  Definitions = {
    {
      Name = "FireCannon",
      Kind = "RemoteEvent",
      Direction = "ClientToServer",
      Arguments = {
        Type = "table",
        Fields = {
          aimPosition = { Type = "Vector3" },
          clientShotId = optionalString,
        },
      },
      Returns = noReturn,
    },
    {
      Name = "UpgradeCannon",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = {
        Type = "table",
        Fields = {
          upgrade = {
            Type = "string",
            Values = { "Caliber", "FireRate", "ShellBreaker", "AutoFire", "AutoFireSpeed" },
          },
        },
      },
      Returns = {
        Type = "table",
        Fields = { ok = booleanField, reason = optionalString, level = optionalNumber, cost = optionalNumber },
      },
    },
    {
      Name = "ToggleTurretSeat",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = emptyPayload,
      Returns = {
        Type = "table",
        Fields = { ok = booleanField, seated = optionalBoolean, reason = optionalString },
      },
    },
    {
      Name = "EquipPet",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = {
        Type = "table",
        Fields = {
          petUid = stringField,
          slotIndex = { Type = "number", Optional = true, Integer = true, Min = 1 },
        },
      },
      Returns = {
        Type = "table",
        Fields = { ok = booleanField, slotIndex = optionalNumber, reason = optionalString },
      },
    },
    {
      Name = "UnequipPet",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = { Type = "table", Fields = { petUid = stringField } },
      Returns = basicResponse,
    },
    {
      Name = "AutoEquipBest",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = emptyPayload,
      Returns = {
        Type = "table",
        Fields = {
          ok = booleanField,
          equippedCount = optionalNumber,
          targetElement = optionalString,
          reason = optionalString,
        },
      },
    },
    {
      Name = "UnlockSlot",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = {
        Type = "table",
        Fields = {
          slotIndex = { Type = "number", Integer = true, Min = 1 },
        },
      },
      Returns = {
        Type = "table",
        Fields = {
          ok = booleanField,
          slotIndex = optionalNumber,
          cost = optionalNumber,
          coinCost = optionalNumber,
          passUnlocked = optionalBoolean,
          requirementType = optionalString,
          requirements = { Type = "table", Items = slotRequirementStatus, Optional = true },
          reason = optionalString,
          required = optionalNumber,
          rebirthRequired = optionalNumber,
        },
      },
    },
    {
      Name = "RequestInventory",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = emptyPayload,
      Returns = {
        Type = "table",
        Fields = {
          ok = booleanField,
          inventory = { Type = "table", Fields = inventorySnapshot.Fields, Optional = true },
          reason = optionalString,
        },
      },
    },
    {
      Name = "RequestState",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = emptyPayload,
      Returns = stateSnapshot,
    },
    {
      Name = "RequestRebirthStatus",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = emptyPayload,
      Returns = {
        Type = "table",
        Fields = {
          ok = booleanField,
          reason = optionalString,
          rebirths = optionalNumber,
          totalHatches = optionalNumber,
          coins = optionalNumber,
          requiredHatches = optionalNumber,
          coinCost = optionalNumber,
          damageMultiplier = optionalNumber,
          coinMultiplier = optionalNumber,
          nextDamageMultiplier = optionalNumber,
          nextCoinMultiplier = optionalNumber,
          cycleInProgress = optionalBoolean,
          hasPendingRewards = optionalBoolean,
          maxReached = optionalBoolean,
          canRebirth = optionalBoolean,
        },
      },
    },
    {
      Name = "Rebirth",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = emptyPayload,
      Returns = {
        Type = "table",
        Fields = {
          ok = booleanField,
          reason = optionalString,
          applied = optionalBoolean,
          rebirths = optionalNumber,
          damageMultiplier = optionalNumber,
          coinMultiplier = optionalNumber,
          requiredHatches = optionalNumber,
          coinCost = optionalNumber,
        },
      },
    },
    {
      Name = "RequestPetIndex",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = emptyPayload,
      Returns = petIndexSnapshot,
    },
    {
      Name = "RequestLeaderboards",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = emptyPayload,
      Returns = leaderboardSnapshot,
    },
    {
      Name = "ClaimPetIndexReward",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = { Type = "table", Fields = { milestoneId = stringField } },
      Returns = {
        Type = "table",
        Fields = {
          ok = booleanField,
          reason = optionalString,
          milestoneId = optionalString,
          rewardText = optionalString,
          coins = optionalNumber,
          shards = optionalNumber,
          gems = optionalNumber,
          progressCount = optionalNumber,
          requiredUnique = optionalNumber,
          snapshot = { Type = "table", Fields = petIndexSnapshot.Fields, Optional = true },
        },
      },
    },
    {
      Name = "RequestQuests",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = emptyPayload,
      Returns = questSnapshot,
    },
    {
      Name = "ClaimQuestReward",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = { Type = "table", Fields = { questId = stringField } },
      Returns = {
        Type = "table",
        Fields = {
          ok = booleanField,
          reason = optionalString,
          questId = optionalString,
          group = optionalString,
          name = optionalString,
          rewards = { Type = "table", KeySchema = stringField, ValueSchema = numberField, Optional = true },
          rewardText = optionalString,
          currencies = { Type = "table", Fields = currencyFields, Optional = true },
          snapshot = { Type = "table", Fields = questSnapshot.Fields, Optional = true },
          progress = optionalNumber,
          target = optionalNumber,
        },
      },
    },
    {
      Name = "FusePets",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = {
        Type = "table",
        Fields = {
          petUids = { Type = "table", Items = stringField, MinItems = 3, MaxItems = 3 },
        },
      },
      Returns = {
        Type = "table",
        Fields = {
          ok = booleanField,
          reason = optionalString,
          result = { Type = "table", Fields = fusionResult.Fields, Optional = true },
        },
      },
    },
    {
      Name = "ExtractTrait",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = { Type = "table", Fields = { petUid = stringField } },
      Returns = {
        Type = "table",
        Fields = {
          ok = booleanField,
          reason = optionalString,
          petUid = optionalString,
          traitId = optionalString,
          cost = optionalNumber,
        },
      },
    },
    {
      Name = "ApplyTrait",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = {
        Type = "table",
        Fields = { petUid = stringField, traitId = stringField },
      },
      Returns = {
        Type = "table",
        Fields = {
          ok = booleanField,
          reason = optionalString,
          petUid = optionalString,
          traitId = optionalString,
          cost = optionalNumber,
        },
      },
    },
    {
      Name = "UpgradeRarity",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = { Type = "table", Fields = { petUid = stringField } },
      Returns = {
        Type = "table",
        Fields = {
          ok = booleanField,
          reason = optionalString,
          petUid = optionalString,
          currentRarity = optionalString,
          rarity = optionalString,
          cost = optionalNumber,
        },
      },
    },
    {
      Name = "RecyclePet",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = { Type = "table", Fields = { petUid = stringField } },
      Returns = {
        Type = "table",
        Fields = {
          ok = booleanField,
          reason = optionalString,
          petUid = optionalString,
          rarity = optionalString,
          yield = optionalNumber,
        },
      },
    },
    {
      Name = "RequestMonetizationCatalog",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = emptyPayload,
      Returns = monetizationCatalog,
    },
    {
      Name = "PromptMonetizationPurchase",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = { Type = "table", Fields = { offerId = stringField } },
      Returns = {
        Type = "table",
        Fields = {
          ok = booleanField,
          reason = optionalString,
          prompted = optionalBoolean,
          offerId = optionalString,
          kind = optionalString,
        },
      },
    },
    {
      Name = "RefreshMonetization",
      Kind = "RemoteFunction",
      Direction = "ClientToServer",
      Arguments = emptyPayload,
      Returns = monetizationCatalog,
    },
    {
      Name = "RecycleStationOpened",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = emptyPayload,
      Returns = noReturn,
    },
    {
      Name = "MarketplaceOpened",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = emptyPayload,
      Returns = noReturn,
    },
    {
      Name = "MonetizationChanged",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = emptyPayload,
      Returns = noReturn,
    },
    {
      Name = "MonetizationPrompt",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = {
        Type = "table",
        Fields = {
          offerId = stringField,
          kind = { Type = "string", Values = offerKindValues },
          storeId = { Type = "number", Integer = true, Min = 0 },
        },
      },
      Returns = noReturn,
    },
    {
      Name = "FusionStationOpened",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = emptyPayload,
      Returns = noReturn,
    },
    {
      Name = "RebirthStationOpened",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = emptyPayload,
      Returns = noReturn,
    },
    {
      Name = "PetIndexStationOpened",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = emptyPayload,
      Returns = noReturn,
    },
    {
      Name = "PetIndexChanged",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = petIndexSnapshot,
      Returns = noReturn,
    },
    {
      Name = "QuestChanged",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = questSnapshot,
      Returns = noReturn,
    },
    {
      Name = "LeaderboardChanged",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = leaderboardSnapshot,
      Returns = noReturn,
    },
    {
      Name = "PetStationOpened",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = {
        Type = "table",
        Fields = {
          slotIndex = { Type = "number", Integer = true, Min = 1 },
        },
      },
      Returns = noReturn,
    },
    {
      Name = "InventoryChanged",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = inventorySnapshot,
      Returns = noReturn,
    },
    {
      Name = "StateChanged",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = stateSnapshot,
      Returns = noReturn,
    },
    {
      Name = "LayerBroken",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = {
        Type = "table",
        Fields = {
          cycleId = numberField,
          layer = numberField,
          nextLayer = optionalNumber,
          coinsAwarded = numberField,
        },
      },
      Returns = noReturn,
    },
    {
      Name = "HatchResult",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = hatchResult,
      Returns = noReturn,
    },
    {
      Name = "Notice",
      Kind = "RemoteEvent",
      Direction = "ServerToClient",
      Arguments = {
        Type = "table",
        Fields = { code = stringField, message = stringField },
      },
      Returns = noReturn,
    },
  },
}

return RemoteSchemas

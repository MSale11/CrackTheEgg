local GameConfig = {
  Version = 7,
  MaxPlayers = 8,
  World = {
    MainPlatformRadius = 180,
  },
  StarterEggId = "BasicEgg",

  Boss = {
    PlayerScale = 0.18,
    MaxPlayerCount = 8,
    HPMultiplier = 10,
    PetHPScale = 0.25,
    MaxPetCount = 80,
    LayerElements = { "Neutral", "Cryo", "Volt", "Pyro", "Void" },
    ArmorCrackMultiplier = 1.25,
    ArmorCrackDuration = 4,
    WeakspotMarkDuration = 3,
    WeakspotTeamCritBonus = 0.15,
    WeakspotCount = 5,
    WeakspotHitsToRespawn = 2,
    WeakspotRespawnDelay = 0.65,
    WeakspotLifetime = 8,
    WeakspotEquatorHalfBandFraction = 0.25,
    WeakspotVisualScale = 1.45,
    WeakspotNativeRadius = 0.4,
    WeakspotSurfaceLift = 0.05,
    WeakspotPopDuration = 0.35,
    WeakspotHitDuration = 0.18,
    WeakspotHitScale = 1.35,
    WeakspotPulseAmplitude = 0.035,
    WeakspotPulseSpeed = 3,
    SpawnCapExclusionFraction = 0.1,
    WeakspotDirections = {
      { X = 0, Y = 0.25, Z = 1 },
      { X = -0.85, Y = -0.32, Z = -0.55 },
      { X = 0.85, Y = 0.32, Z = -0.55 },
      { X = 0.534, Y = -0.297, Z = 0.792 },
      { X = -0.659, Y = 0.201, Z = 0.725 },
      { X = -1, Y = 0.05, Z = 0.25 },
      { X = 1, Y = -0.15, Z = 0.25 },
      { X = -0.606, Y = 0.296, Z = -0.739 },
      { X = -0.235, Y = -0.297, Z = 0.925 },
      { X = 0.534, Y = -0.022, Z = -0.845 },
      { X = -0.937, Y = 0.171, Z = -0.304 },
      { X = 0, Y = -0.1, Z = -1 },
    },
    ArmorBaseCount = 3,
    ArmorMaxCount = 8,
    ArmorDirections = {
      { X = -1, Y = 0.55, Z = 0.15 },
      { X = -0.1, Y = -0.74, Z = -0.67 },
      { X = 1, Y = -0.55, Z = 0.15 },
      { X = -0.35, Y = 0.85, Z = 0.45 },
      { X = 0.75, Y = -0.55, Z = -0.65 },
      { X = -0.75, Y = -0.55, Z = 0.65 },
      { X = 0.75, Y = 0.55, Z = 0.65 },
      { X = 0, Y = 0.1, Z = -1 },
    },
    RotationSpeed = math.rad(25),
    Combo = {
      ResetSeconds = 3,
      SpinPerCombo = 0.08,
      DamagePerCombo = 0.125,
      MaxMultiplier = 3.5,
      SmoothingRate = 10,
      HighSpeedThreshold = 2,
      TrailSpeedThreshold = 1.2,
      TrailRate = 18,
      RotationSoundId = "rbxassetid://141268701",
      PowerDownSoundId = "rbxassetid://162611968",
      MaxPlaybackSpeed = 3.5,
      RotationSoundVolume = 0.18,
      PowerDownSoundVolume = 0.25,
    },
    HatchCelebrationDuration = 3,
    AimTolerance = 10,
    WeakspotRadius = 2.5,
    ArmorAimTolerance = 2,
    MaxAimDistance = 500,
    Position = { X = 0, Y = 99.5, Z = -330 },
    PlatformPosition = { X = 0, Y = 0, Z = -330 },
    PlatformRadius = 90,
    BaseLayerScale = 3,
    LayerScaleStep = 0.35,
    MinLayerScale = 0.8,
    VisualMultiplier = 20,
  },

  Station = {
    ColumnSpacing = 120,
    ColumnSpacings = { 120, 120, 180, 120 },
    RowOffsets = { -130, -90, 5, 90 },
    ServiceRing = {
      Radius = 60,
      CenterZ = 25,
    },
    ServiceAngles = {
      Leaderboard = -45,
      Fusion = 22.5,
      Marketplace = 90,
      Recycle = 135,
      Rebirth = 157.5,
      PetIndex = 225,
    },
  },

  Gamepad = {
    DpadWorldActions = {
      Up = "Marketplace",
      Right = "Fusion",
      Down = "PetIndex",
      Left = "Rebirth",
    },
  },

  Turret = {
    VisualScale = 2,
    ConsoleVisualScale = 3,
    ConsoleForwardOffset = 6,
    FootprintHalfWidth = 3.2,
    FootprintHalfDepth = 6.5,
    SeatDistance = 16,
    RequireSeatToFire = true,
    AimRayDistance = 1000,
    ClientFireInterval = 0.1,
    TouchWeakspotAssistRadius = 0.35,
    TracerPoolSize = 64,
    TracerLifetime = 0.15,
    AutoFireStatMultiplier = 0.8,
    AutoFireTickInterval = 0.1,
    ShotSoundId = "rbxassetid://134876319507428",
    ShotSoundVolume = 0.3,
    ShotSoundMaxDistance = 150,
  },

  Music = {
    Volume = 0.35,
    Tracks = {
      { Name = "Marimba Street Celebrations", SoundId = "rbxassetid://129345637953330" },
      { Name = "Marimba Sunshine", SoundId = "rbxassetid://86098854099019" },
    },
  },

  Marketplace = {
    Position = { X = 0, Y = 0, Z = 85 },
    VisualScale = 2,
    PromptDistance = 16,
  },

  RecycleStation = {
    Position = { X = -42.43, Y = 0, Z = 67.43 },
    PromptDistance = 8,
  },

  FusionStation = {
    Position = { X = 55.43, Y = 0, Z = 47.96 },
    PromptDistance = 8,
  },

  RebirthStation = {
    Position = { X = -55.43, Y = 0, Z = 47.96 },
    PromptDistance = 8,
  },

  PetIndexStation = {
    Position = { X = -42.43, Y = 0, Z = -17.43 },
    PromptDistance = 8,
  },

  Leaderboards = {
    Position = { X = 42.43, Y = 0, Z = -17.43 },
    RefreshInterval = 0.5,
    MaxEntries = 8,
  },

  PetCombat = {
    TierDamageStep = 0.15,
    TickInterval = 0.1,
    ProjectileSpeed = 180,
    ProjectileBaseSize = 0.35,
    ProjectilePoolSize = 96,
    ProjectileDPSScale = 0.025,
    MaxProjectileSize = 1.4,
    TargetLowerThird = {
      CenterY = 0.30,
      SpreadY = 0.06,
      RadiusX = 0.18,
      DepthZ = 0.20,
    },
    RarityMultipliers = {
      Common = 1,
      Rare = 1.15,
      Epic = 1.35,
      Legendary = 1.6,
      Mythic = 2,
      Godly = 2.5,
    },
  },

  Coop = {
    MinTier = 1,
    MaxTier = 8,
  },

  Hatch = {
    SoftPityStart = 50,
    SoftPityLuckPerRoll = 0.02,
    HardPity = 150,
    HardPityRarity = "Legendary",
    Fusion = {
      BaseToGoldCount = 3,
      GoldToDiamondCount = 3,
      DiamondToRainbowCount = 3,
      BaseMultiplier = 1,
      GoldMultiplier = 1.6,
      DiamondMultiplier = 2.8,
      RainbowMultiplier = 5,
    },
    Elements = {
      AdvantageMultiplier = 1.35,
      StrongAgainst = {
        Pyro = "Cryo",
        Cryo = "Volt",
        Volt = "Pyro",
      },
    },
  },

  PetAnimation = {
    Enabled = true,
    BobHeight = 0.08,
    Speed = 1.6,
    SwayRadians = 0.08,
    SwaySpeed = 0.8,
  },

  Slots = {
    MaxSlots = 10,
    PassSlots = { 9, 10 },
    GroupId = 153704805,
    UnlockRequirements = {
      [2] = {
        { Type = "Coins", Value = 250 },
        { Type = "LayerBreaks", Value = 1 },
      },
      [3] = {
        { Type = "Coins", Value = 750 },
        { Type = "LayerBreaks", Value = 3 },
      },
      [4] = {
        { Type = "Hatches", Value = 10 },
        { Type = "Rebirths", Value = 1 },
      },
      [5] = {
        { Type = "Hatches", Value = 35 },
        { Type = "Rebirths", Value = 1 },
      },
      [6] = {
        { Type = "Hatches", Value = 75 },
        { Type = "Rebirths", Value = 1 },
      },
      [7] = {
        { Type = "Rebirths", Value = 2 },
        { Type = "QuestClaims", Value = 1 },
        { Type = "Group" },
      },
      [8] = {
        { Type = "Rebirths", Value = 2 },
        { Type = "QuestClaims", Value = 3 },
        { Type = "Group" },
      },
      [9] = {
        { Type = "Rebirths", Value = 4 },
      },
      [10] = {
        { Type = "Rebirths", Value = 6 },
      },
    },
    VisualScale = 2.75,
    PetVisualScale = 0.85 * 2.75,
    SocketPetVisualScale = 0.18 * 2.75,
    SocketPetLift = 0.15,
    PetLift = 0.60,
    FormationRadiusX = 30,
    FormationRadiusZ = 10,
    TooltipDistance = 120,
    InteractionDistance = 8,
    UnlockCosts = {
      [2] = 250,
      [3] = 750,
    },
    HatchMilestones = {
      [4] = 10,
      [5] = 35,
      [6] = 75,
    },
    RebirthRequirements = {
      [4] = 1,
      [5] = 1,
      [6] = 1,
      [7] = 2,
      [8] = 2,
      [9] = 4,
      [10] = 6,
    },
  },

  DataStore = {
    Name = "ColossusHatch.PlayerData",
    KeyPrefix = "Player_",
    EnabledInStudio = false,
    SaveInterval = 30,
    MaxRetries = 3,
    RetryBaseDelay = 2,
    SessionTimeout = 300,
    BindToCloseTimeout = 20,
  },
}

return GameConfig

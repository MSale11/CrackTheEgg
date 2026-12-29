local PetIndexConfig = {
  MaxHistory = 10,
  Milestones = {
    {
      Id = "Discover1",
      Name = "Erster Fund",
      RequiredUnique = 1,
      Coins = 100,
      Shards = 0,
      Gems = 0,
      EggRewards = {},
    },
    {
      Id = "Discover3",
      Name = "Kleiner Schwarm",
      RequiredUnique = 3,
      Coins = 0,
      Shards = 0,
      Gems = 0,
      EggRewards = {
        { Id = "WaterEgg", Count = 1 },
      },
    },
    {
      Id = "Discover5",
      Name = "Wachsende Sammlung",
      RequiredUnique = 5,
      Coins = 250,
      Shards = 100,
      Gems = 0,
      EggRewards = {},
    },
    {
      Id = "Discover8",
      Name = "Seltene Runde",
      RequiredUnique = 8,
      Coins = 0,
      Shards = 0,
      Gems = 2,
      EggRewards = {
        { Id = "IceEgg", Count = 1 },
      },
    },
    {
      Id = "Discover11",
      Name = "Vollständige Tier-Sammlung",
      RequiredUnique = 42,
      Coins = 500,
      Shards = 250,
      Gems = 5,
      EggRewards = {
        { Id = "FireEgg", Count = 1 },
      },
    },
  },
}

return PetIndexConfig

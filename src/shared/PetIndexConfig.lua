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
    },
    {
      Id = "Discover3",
      Name = "Kleiner Schwarm",
      RequiredUnique = 3,
      Coins = 90,
      Shards = 0,
      Gems = 0,
    },
    {
      Id = "Discover5",
      Name = "Wachsende Sammlung",
      RequiredUnique = 5,
      Coins = 250,
      Shards = 100,
      Gems = 0,
    },
    {
      Id = "Discover8",
      Name = "Seltene Runde",
      RequiredUnique = 8,
      Coins = 180,
      Shards = 0,
      Gems = 2,
    },
    {
      Id = "Discover11",
      Name = "Vollständige Tier-Sammlung",
      RequiredUnique = 42,
      Coins = 860,
      Shards = 250,
      Gems = 5,
    },
  },
}

return PetIndexConfig

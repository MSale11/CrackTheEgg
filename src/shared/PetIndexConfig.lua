local PetIndexConfig = {
  MaxProcessedRewards = 4096,
  LegacyUidPrefix = "legacy-v1",
  Milestones = {
    {
      Id = "Discover1",
      Name = "First Discovery",
      RequiredUnique = 1,
      Coins = 100,
      Shards = 0,
      Gems = 0,
    },
    {
      Id = "Discover3",
      Name = "Small Swarm",
      RequiredUnique = 3,
      Coins = 90,
      Shards = 0,
      Gems = 0,
    },
    {
      Id = "Discover5",
      Name = "Growing Collection",
      RequiredUnique = 5,
      Coins = 250,
      Shards = 100,
      Gems = 0,
    },
    {
      Id = "Discover8",
      Name = "Rare Round",
      RequiredUnique = 8,
      Coins = 180,
      Shards = 0,
      Gems = 2,
    },
    {
      Id = "Discover11",
      Name = "Complete Tier Collection",
      RequiredUnique = 42,
      Coins = 860,
      Shards = 250,
      Gems = 5,
    },
  },
}

return PetIndexConfig

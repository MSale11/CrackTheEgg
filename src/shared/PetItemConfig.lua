local PetItemConfig = {
  ExtractGems = 25,
  ApplyGems = 40,
  RarityOrder = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Godly" },
  RecycleYields = { Common = 10, Rare = 20, Epic = 40, Legendary = 80, Mythic = 160, Godly = 320 },
  UpgradeCosts = { Common = 25, Rare = 50, Epic = 75, Legendary = 100, Mythic = 150 },
  Tabs = {
    { Id = "Fusion", Label = "FUSION" },
    { Id = "Extract", Label = "TRAIT ABZIEHEN" },
    { Id = "Apply", Label = "TRAIT ANLEGEN" },
    { Id = "Rarity", Label = "RARITY" },
  },
}

function PetItemConfig.getNextRarity(rarity)
  for index, candidate in ipairs(PetItemConfig.RarityOrder) do
    if candidate == rarity then
      return PetItemConfig.RarityOrder[index + 1]
    end
  end
  return nil
end

return PetItemConfig

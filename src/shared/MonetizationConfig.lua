local MonetizationConfig = {
  Version = 2,
  PromptCooldownSeconds = 1,
  OwnershipCacheSeconds = 30,
  OfferOrder = {
    "CombatBundle",
    "CoinBoost",
    "DamageBoost",
    "TeamSlotI",
    "TeamSlotII",
    "AutoTurretMastery",
    "ServerLuckBoost",
    "RarityLuckBoost",
  },
  Offers = {
    CombatBundle = {
      Id = "CombatBundle",
      Kind = "Pass",
      StoreId = 0,
      Name = "Combat Bundle",
      Description = "+50% Layer Coins and +50% personal Cannon/Pet damage. Does not stack with the individual passes.",
    },
    CoinBoost = {
      Id = "CoinBoost",
      Kind = "Pass",
      StoreId = 0,
      Name = "+50 % Coins",
      Description = "+50% Layer Break Coins. Does not stack with Combat Bundle.",
      BundleCategory = "Coin",
    },
    DamageBoost = {
      Id = "DamageBoost",
      Kind = "Pass",
      StoreId = 0,
      Name = "+50 % Damage",
      Description = "+50% personal Cannon and Pet damage. Does not stack with Combat Bundle.",
      BundleCategory = "Damage",
    },
    TeamSlotI = {
      Id = "TeamSlotI",
      Kind = "Product",
      StoreId = 0,
      Name = "Team Slot I",
      Description = "Unlocks the first locked bonus slot from 9/10. Free progression is preserved.",
      TeamSlotIndex = 1,
      PriceOrder = 1,
    },
    TeamSlotII = {
      Id = "TeamSlotII",
      Kind = "Product",
      StoreId = 0,
      Name = "Team Slot II",
      Description = "Unlocks the second locked bonus slot after Team Slot I. Higher Store price.",
      TeamSlotIndex = 2,
      PriceOrder = 2,
    },
    AutoTurretMastery = {
      Id = "AutoTurretMastery",
      Kind = "Pass",
      StoreId = 0,
      Name = "Auto-Turret Mastery",
      Description = "Automatic shots with 100% damage instead of 50–80%; purchased Auto-Speed is unchanged.",
    },
    ServerLuckBoost = {
      Id = "ServerLuckBoost",
      Kind = "Product",
      StoreId = 0,
      Name = "Server Luck Boost",
      Description = "+1 Boss Egg Luck and +15 minutes per purchase. Lobby stacks up to +4; applies on the next Egg spawn.",
    },
    RarityLuckBoost = {
      Id = "RarityLuckBoost",
      Kind = "Product",
      StoreId = 0,
      Name = "Rarity Luck Boost",
      Description = "+1 personal Rarity Luck and +15 minutes per purchase, up to +4 active. For Pet Rarity only.",
    },
  },
  Effects = {
    CoinMultiplier = 1.5,
    DamageMultiplier = 1.5,
    AutoTurretMasteryMultiplier = 1,
    ServerLuckDuration = 900,
    RarityLuckDuration = 900,
    ServerLuckCap = 4,
    RarityLuckCap = 4,
    TeamSlotCount = 2,
  },
}

function MonetizationConfig.getOffer(offerId)
  return MonetizationConfig.Offers[offerId]
end

function MonetizationConfig.getProductByStoreId(storeId)
  for _, offer in pairs(MonetizationConfig.Offers) do
    if offer.Kind == "Product" and offer.StoreId > 0 and offer.StoreId == storeId then
      return offer
    end
  end
  return nil
end

function MonetizationConfig.getPassByStoreId(storeId)
  for _, offer in pairs(MonetizationConfig.Offers) do
    if offer.Kind == "Pass" and offer.StoreId > 0 and offer.StoreId == storeId then
      return offer
    end
  end
  return nil
end

return MonetizationConfig

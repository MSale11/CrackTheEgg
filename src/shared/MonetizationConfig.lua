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
      Description = "+50 % Layer-Coins und +50 % eigener Kanonen-/Pet-Schaden. Stapelt nicht mit den Einzel-Pässen.",
    },
    CoinBoost = {
      Id = "CoinBoost",
      Kind = "Pass",
      StoreId = 0,
      Name = "+50 % Coins",
      Description = "+50 % Layer-Break-Coins. Stapelt nicht mit Combat Bundle.",
      BundleCategory = "Coin",
    },
    DamageBoost = {
      Id = "DamageBoost",
      Kind = "Pass",
      StoreId = 0,
      Name = "+50 % Damage",
      Description = "+50 % eigener Kanonen- und Pet-Schaden. Stapelt nicht mit Combat Bundle.",
      BundleCategory = "Damage",
    },
    TeamSlotI = {
      Id = "TeamSlotI",
      Kind = "Product",
      StoreId = 0,
      Name = "Team Slot I",
      Description = "Schaltet den ersten noch gesperrten Zusatz-Sockel von 9/10 frei. Gratis-Fortschritt bleibt erhalten.",
      TeamSlotIndex = 1,
      PriceOrder = 1,
    },
    TeamSlotII = {
      Id = "TeamSlotII",
      Kind = "Product",
      StoreId = 0,
      Name = "Team Slot II",
      Description = "Schaltet nach Team Slot I den zweiten noch gesperrten Zusatz-Sockel frei. Höherer Store-Preis.",
      TeamSlotIndex = 2,
      PriceOrder = 2,
    },
    AutoTurretMastery = {
      Id = "AutoTurretMastery",
      Kind = "Pass",
      StoreId = 0,
      Name = "Auto-Turret Mastery",
      Description = "Automatische Schüsse mit 100 % Schaden und 100 % Feuerrate statt bisher 80 %.",
    },
    ServerLuckBoost = {
      Id = "ServerLuckBoost",
      Kind = "Product",
      StoreId = 0,
      Name = "Server Luck Boost",
      Description = "+1 Boss-Ei-Luck und +15 Minuten pro Kauf. Lobby-Stacks bis +4; wirksam beim nächsten Ei-Spawn.",
    },
    RarityLuckBoost = {
      Id = "RarityLuckBoost",
      Kind = "Product",
      StoreId = 0,
      Name = "Rarity Luck Boost",
      Description = "+1 persönliches Rarity-Luck und +15 Minuten pro Kauf, maximal +4 aktiv. Nur für Pet-Rarity.",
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

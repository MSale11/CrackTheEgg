local MonetizationConfig = {
  Version = 1,
  PromptCooldownSeconds = 1,
  OwnershipCacheSeconds = 30,
  OfferOrder = {
    "StarterPack",
    "TeamSlots",
    "AutoHatch",
    "SuperCannon",
    "DoubleCoins",
    "DoubleDamage",
    "TierShield",
    "PityCharm",
    "ServerLuckBoost",
    "InstantCoreCrack",
  },
  Offers = {
    StarterPack = {
      Id = "StarterPack",
      Kind = "Product",
      StoreId = 0,
      Name = "Starter Pack",
      Description = "Geschütz-Skin, 15 Min. 2× Luck und ein Starter Pup. Einmalig pro Spieler.",
      PriceRobux = 39,
      OneTime = true,
    },
    TeamSlots = {
      Id = "TeamSlots",
      Kind = "Pass",
      StoreId = 0,
      Name = "+2 Team Slots",
      Description = "Schaltet Sockel 9 und 10 vorzeitig frei; Gratis-Fortschritt und Rebirth-Anforderungen bleiben erhalten.",
      Context = "SlotContext",
    },
    AutoHatch = {
      Id = "AutoHatch",
      Kind = "Pass",
      StoreId = 0,
      Name = "Auto-Hatch & Auto-Refill",
      Description = "Erzwingt das Nachlegen des letzten Eis und überspringt persönliche Pet-Reveals.",
    },
    SuperCannon = {
      Id = "SuperCannon",
      Kind = "Pass",
      StoreId = 0,
      Name = "Super Cannon",
      Description = "Eigener Skin, ×1,5 Weakspot-Radius und +20 % ShellBreaker-Wirkung.",
    },
    DoubleCoins = {
      Id = "DoubleCoins",
      Kind = "Pass",
      StoreId = 0,
      Name = "2× Coins",
      Description = "Verdoppelt die derzeit vorhandenen Layer-Break-Coins vor der gemeinsamen Rundung.",
    },
    DoubleDamage = {
      Id = "DoubleDamage",
      Kind = "Pass",
      StoreId = 0,
      Name = "2× Damage",
      Description = "Verdoppelt eigenen Kanonen- und Pet-Schaden; Receipt-Schaden bleibt ausgenommen.",
      Context = "TierWarning",
    },
    TierShield = {
      Id = "TierShield",
      Kind = "Product",
      StoreId = 0,
      Name = "Tier-Shield",
      Description = "Verbraucht bei Down-Average eine Ladung und erhält den eingereichten Egg-Tier für den Reward.",
    },
    PityCharm = {
      Id = "PityCharm",
      Kind = "Product",
      StoreId = 0,
      Name = "Pity-Charm",
      Description = "Ohne Tier-Shield verbraucht eine Ladung bei Down-Average und gibt +25 Pity vor dem Roll.",
    },
    ServerLuckBoost = {
      Id = "ServerLuckBoost",
      Kind = "Product",
      StoreId = 0,
      Name = "Server Luck Boost",
      Description = "15 Min. 2× Luck für die aktuelle Server-Session und ein Dankes-Banner.",
    },
    InstantCoreCrack = {
      Id = "InstantCoreCrack",
      Kind = "Product",
      StoreId = 0,
      Name = "Instant Core-Crack",
      Description = "Orbital-Finisher auf die aktive Schale; nur bei aktivem Tier-Warning-Zyklus verfügbar.",
      Context = "TierWarning",
    },
  },
  Effects = {
    StarterLuckDuration = 900,
    ServerLuckDuration = 900,
    LuckBonus = 1,
    SuperCannonShellBreakerMultiplier = 1.2,
    SuperCannonWeakspotRadiusMultiplier = 1.5,
    DoubleCoinsMultiplier = 2,
    DoubleDamageMultiplier = 2,
    PityCharmPity = 25,
    InstantCoreCrackDamage = 1000000,
    TierWarningMinTier = 4,
  },
  StarterPet = {
    PetId = "StarterPup",
    Rarity = "Common",
    Tier = 1,
    Variant = "Base",
  },
  Skins = {
    Starter = {
      Id = "Starter",
      BodyColor = { R = 0.95, G = 0.62, B = 0.12 },
      GlowColor = { R = 0.15, G = 0.9, B = 1 },
      BodyMaterial = "Metal",
      LightBrightness = 2.5,
      LightRange = 18,
    },
    SuperCannon = {
      Id = "SuperCannon",
      BodyColor = { R = 0.42, G = 0.08, B = 0.12 },
      GlowColor = { R = 1, G = 0.25, B = 0.12 },
      BodyMaterial = "Metal",
      LightBrightness = 4,
      LightRange = 24,
    },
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

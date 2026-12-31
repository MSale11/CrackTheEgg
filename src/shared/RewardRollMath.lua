local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local BossEggConfig = require(Shared.BossEggConfig)
local EggTiers = require(Shared.EggTiers)
local HatchMath = require(Shared.HatchMath)
local TraitConfig = require(Shared.TraitConfig)
local MonetizationConfig = require(Shared.MonetizationConfig)
local MonetizationMath = require(Shared.MonetizationMath)

local RewardRollMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

local function validTier(value)
  local number = finiteNumber(value)
  return number ~= nil and number >= 1 and number <= BossEggConfig.MaxTier and number % 1 == 0
end

function RewardRollMath.isValidEntitlement(entitlement)
  return type(entitlement) == "table"
    and entitlement.version == 1
    and type(entitlement.entitlementId) == "string"
    and entitlement.entitlementId ~= ""
    and finiteNumber(entitlement.cycleId) ~= nil
    and validTier(entitlement.bossTier)
    and validTier(entitlement.tier)
    and finiteNumber(entitlement.acquiredAt) ~= nil
    and (entitlement.damageShare == nil or finiteNumber(entitlement.damageShare) ~= nil)
    and (entitlement.tierPenalty == nil or finiteNumber(entitlement.tierPenalty) ~= nil)
end

function RewardRollMath.createEntitlement(cycleId, bossTier, rewardStatus, entitlementId, acquiredAt, skipReveal)
  local entitlement = {
    version = 1,
    entitlementId = entitlementId,
    cycleId = cycleId,
    bossTier = bossTier,
    tier = rewardStatus.rewardTier,
    damageShare = rewardStatus.damageShare,
    tierPenalty = rewardStatus.tierPenalty,
    acquiredAt = acquiredAt,
    skipReveal = skipReveal == true,
  }
  assert(RewardRollMath.isValidEntitlement(entitlement), "Invalid reward entitlement")
  return entitlement
end

function RewardRollMath.fromReward(reward)
  if type(reward) ~= "table" then
    return nil
  end
  local entitlement = {
    version = 1,
    entitlementId = reward.petUid,
    cycleId = reward.cycleId,
    bossTier = reward.bossTier,
    tier = reward.tier,
    damageShare = reward.damageShare,
    tierPenalty = reward.tierPenalty,
    acquiredAt = reward.acquiredAt,
    skipReveal = true,
  }
  if not RewardRollMath.isValidEntitlement(entitlement) then
    return nil
  end
  return entitlement
end

function RewardRollMath.roll(entitlement, data, random, pityOverride)
  assert(RewardRollMath.isValidEntitlement(entitlement), "Invalid reward entitlement")
  assert(type(data) == "table", "Invalid reward roll data")
  local pity = math.max(0, finiteNumber(if pityOverride ~= nil then pityOverride else data.pity) or 0)
  local monetization = type(data.monetization) == "table" and data.monetization or {}
  local luckBonus =
    MonetizationMath.getLuckStacks(monetization.rarityLuck, os.time(), MonetizationConfig.Effects.RarityLuckCap)
  local rarity = HatchMath.rollRarity(random:NextNumber() * 100, pity, luckBonus, EggTiers.Rarities, GameConfig.Hatch)
  local pityAfter = HatchMath.nextPity(pity, rarity, EggTiers.Rarities, GameConfig.Hatch)
  local tierConfig = EggTiers.getTier(entitlement.tier)
  local petId = tierConfig.PetIds[random:NextInteger(1, #tierConfig.PetIds)]
  local trait = TraitConfig.rollTrait(random:NextNumber(), random:NextInteger(1, #TraitConfig.Order))
  return {
    cycleId = entitlement.cycleId,
    petUid = entitlement.entitlementId,
    petId = petId,
    rarity = rarity,
    tier = entitlement.tier,
    bossTier = entitlement.bossTier,
    damageShare = entitlement.damageShare,
    tierPenalty = entitlement.tierPenalty,
    variant = "Base",
    trait = trait,
    acquiredAt = entitlement.acquiredAt,
    pityAfter = pityAfter,
    skipReveal = entitlement.skipReveal == true,
  }
end

return RewardRollMath

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EXPECTED_OFFERS = [
    "CombatBundle",
    "CoinBoost",
    "DamageBoost",
    "TeamSlotI",
    "TeamSlotII",
    "AutoTurretMastery",
    "ServerLuckBoost",
    "RarityLuckBoost",
]
RETIRED_OFFERS = [
    "StarterPack",
    "TeamSlots",
    "AutoHatch",
    "SuperCannon",
    "DoubleCoins",
    "DoubleDamage",
    "TierShield",
    "PityCharm",
    "InstantCoreCrack",
]
EXPECTED_LAYERS = [3, 4, 5, 6, 7, 8, 9, 10]
EXPECTED_BASE_HP = [240, 600, 1500, 3600, 8000, 16000, 32000, 64000]
EXPECTED_COIN_TOTALS = [120, 270, 720, 1800, 3750, 7500, 15000, 30000]
EXPECTED_SHARD_TOTALS = [0, 3, 8, 20, 40, 80, 160, 320]


def read(relative):
    return (ROOT / relative).read_text()


def require(errors, relative, snippets):
    text = read(relative)
    for snippet in snippets:
        if snippet not in text:
            errors.append(f"{relative}: missing {snippet!r}")


def forbid(errors, relative, snippets):
    text = read(relative)
    for snippet in snippets:
        if snippet in text:
            errors.append(f"{relative}: forbidden {snippet!r}")


def numeric_expression(expression):
    parts = [part.strip() for part in expression.split("/")]
    if not 1 <= len(parts) <= 2:
        raise ValueError(expression)
    values = [float(part) for part in parts]
    return values[0] if len(values) == 1 else values[0] / values[1]


def check_weights(errors):
    text = read("src/shared/BossEggConfig.lua")
    block = text.split("Rows = {", 1)[1].split("RewardDamageTiers", 1)[0]
    matches = re.findall(r"\{ Level = (\d+), Weights = \{([^}]*)\} \}", block)
    expected = {
        1: [90, 8, 2, 0, 0, 0, 0, 0],
        5: [70, 20, 8, 2, 0, 0, 0, 0],
        10: [50, 25, 15, 7, 3, 0, 0, 0],
        20: [25, 25, 20, 15, 10, 5, 0, 0],
        40: [10, 15, 20, 20, 15, 10, 6, 4],
        60: [5, 10, 15, 20, 20, 15, 10, 5],
        80: [2, 5, 10, 15, 20, 20, 18, 10],
    }
    if [int(level) for level, _ in matches] != list(expected):
        errors.append(f"BossEggConfig: level rows {[int(level) for level, _ in matches]}")
        return
    for level_text, weight_text in matches:
        level = int(level_text)
        try:
            values = [numeric_expression(value.strip()) for value in weight_text.split(",") if value.strip()]
        except ValueError as error:
            errors.append(f"BossEggConfig: invalid level {level} weight {error}")
            continue
        if values != expected[level]:
            errors.append(f"BossEggConfig: level {level} weights {values}")
        if len(values) != 8 or abs(sum(values) - 100) > 0.000000001:
            errors.append(f"BossEggConfig: level {level} weights must contain 8 values summing to 100")


def check_layer_progression(errors):
    text = read("src/shared/EggTiers.lua")
    pattern = re.compile(
        r"BaseHP = (\d+),\s*LayerWeights = \{([^}]*)\},\s*"
        r"LayerCoinRewards = \{([^}]*)\},\s*LayerShardRewards = \{([^}]*)\}",
        re.S,
    )
    matches = pattern.findall(text)
    if len(matches) != 8:
        errors.append(f"EggTiers: expected 8 layer configurations, got {len(matches)}")
        return
    for tier, (base_hp, weight_text, coin_text, shard_text) in enumerate(matches, start=1):
        try:
            weights = [numeric_expression(value.strip()) for value in weight_text.split(",") if value.strip()]
            coins = [numeric_expression(value.strip()) for value in coin_text.split(",") if value.strip()]
            shards = [numeric_expression(value.strip()) for value in shard_text.split(",") if value.strip()]
        except ValueError as error:
            errors.append(f"EggTiers: tier {tier} has an invalid layer value: {error}")
            continue
        expected_count = EXPECTED_LAYERS[tier - 1]
        if not (len(weights) == len(coins) == len(shards) == expected_count):
            errors.append(
                f"EggTiers: tier {tier} expected {expected_count} weights/coins/shards, "
                f"got {len(weights)}/{len(coins)}/{len(shards)}"
            )
            continue
        if int(base_hp) != EXPECTED_BASE_HP[tier - 1]:
            errors.append(f"EggTiers: tier {tier} BaseHP changed to {base_hp}")
        denominator = expected_count * (expected_count + 1) / 2
        for index, weight in enumerate(weights, start=1):
            if abs(weight - index / denominator) > 0.000000001:
                errors.append(f"EggTiers: tier {tier} layer {index} weight {weight} is not linear")
        if abs(sum(weights) - 1) > 0.000000001:
            errors.append(f"EggTiers: tier {tier} layer weights sum to {sum(weights)}")
        if any(coins[index] <= coins[index - 1] for index in range(1, expected_count)):
            errors.append(f"EggTiers: tier {tier} coin rewards are not strictly increasing")
        if any(shards[index] < shards[index - 1] for index in range(1, expected_count)):
            errors.append(f"EggTiers: tier {tier} shard rewards decrease")
        if abs(sum(coins) - EXPECTED_COIN_TOTALS[tier - 1]) > 0.000000001:
            errors.append(f"EggTiers: tier {tier} coin total changed to {sum(coins)}")
        if abs(sum(shards) - EXPECTED_SHARD_TOTALS[tier - 1]) > 0.000000001:
            errors.append(f"EggTiers: tier {tier} shard total changed to {sum(shards)}")
        if sum(shards) > 0 and shards[-1] <= shards[-2]:
            errors.append(f"EggTiers: tier {tier} final layer has no shard bonus")
    if matches and [numeric_expression(value.strip()) for value in matches[0][2].split(",")] != [20, 40, 60]:
        errors.append("EggTiers: tier 1 coin rewards must be exactly 20/40/60")


def check_offers(errors):
    text = read("src/shared/MonetizationConfig.lua")
    block = text.split("OfferOrder = {", 1)[1].split("},", 1)[0]
    offers = re.findall(r'"([A-Za-z0-9]+)"', block)
    if offers != EXPECTED_OFFERS:
        errors.append(f"MonetizationConfig: offer order {offers}")
    for offer in RETIRED_OFFERS:
        pattern = r"^\s*" + re.escape(offer) + r"\s*=\s*\{"
        if re.search(pattern, text, re.M):
            errors.append(f"MonetizationConfig: retired offer {offer}")
    if text.count("StoreId = 0") != len(EXPECTED_OFFERS):
        errors.append("MonetizationConfig: expected exactly eight disabled StoreId values")
    if "PriceRobux =" in text:
        errors.append("MonetizationConfig: unapproved PriceRobux value")
    first = re.search(r"TeamSlotI = \{.*?PriceOrder = (\d+)", text, re.S)
    second = re.search(r"TeamSlotII = \{.*?PriceOrder = (\d+)", text, re.S)
    if not first or not second or int(second.group(1)) <= int(first.group(1)):
        errors.append("MonetizationConfig: TeamSlotII price order must exceed TeamSlotI")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = []
    check_weights(errors)
    check_layer_progression(errors)
    check_offers(errors)
    require(errors, "src/shared/GameConfig.lua", [
        "Version = 9",
        "PetHPScale = 0.10",
        "BaseLayerCount = 3",
        "BaseLayerScale = 2.5",
        "LayerScaleStep = 0.1",
        "MinLayerScale = 2.3",
        "WindowSeconds = 5",
    ])
    require(errors, "src/shared/DamageMeterMath.lua", [
        "function DamageMeterMath.record",
        "function DamageMeterMath.getDps",
        "function DamageMeterMath.prune",
        "sampleTime > cutoff",
        "totalDamage / window",
    ])
    require(errors, "src/shared/CannonConfig.lua", [
        "BaseDamage = 10",
        "BaseCooldown = 0.4",
        "CooldownReduction = 0.02",
        "MinCooldown = 0.125",
        "function CannonConfig.getDps",
    ])
    require(errors, "src/shared/BossMath.lua", [
        "function BossMath.getTotalHP",
        "function BossMath.getLayerScale",
        "count - baseCount - safeIndex + 1",
        "math.max(minimumScale, scale)",
    ])
    require(errors, "src/shared/PetCombatMath.lua", ["function PetCombatMath.calculateEquippedDps"])
    require(errors, "src/shared/BossEggConfig.lua", [
        "MaxServerLuck = 4",
        "SafetyTargetSeconds = 180",
        "RecoverySeconds = 240",
        "RecoverySlowCycles = 2",
        "MaxLevel = 80",
        "XpPerHatch = 10",
        "BaseXpRequirement = 50",
        "XpRequirementStep = 10",
        "{ Level = 1, Weights = { 90, 8, 2, 0, 0, 0, 0, 0 } }",
        "{ Level = 80, Weights = { 2, 5, 10, 15, 20, 20, 18, 10 } }",
        "{ MinDamageShare = 0.10, TierPenalty = 0 }",
        "{ MinDamageShare = 0.05, TierPenalty = 1 }",
        "{ MinDamageShare = 0.01, TierPenalty = 2 }",
        "{ MinDamageShare = 0, TierPenalty = 3 }",
    ])
    require(errors, "src/server/HatchPoolService.lua", [
        "BossEggMath.rollWeightedTier",
        "CannonConfig.getDps(data.cannon.caliber, data.cannon.fireRate) * damageMultiplier",
        "PetCombatMath.calculateEquippedDps(data, EggTiers.Pets, GameConfig, TraitConfig) * damageMultiplier",
        "local lobbyDps = getLobbyDps(entries)",
        "local lobbyLevel = getLobbyLevel(entries)",
        "BossMath.getTotalHP(candidate.BaseHP, #entries, GameConfig.Boss, petCount)",
        "BossEggMath.getSafetyTierCap(lobbyDps, scaledHpByTier, BossEggConfig)",
        "BossEggMath.getTierProbabilities(lobbyLevel, luckBonus, BossEggConfig)",
        "BossEggMath.isTierSafe(spawnTier, lobbyDps, scaledHpByTier, BossEggConfig)",
        "BossEggMath.getSafeTierProbabilities(probabilities, lobbyDps, scaledHpByTier, BossEggConfig)",
        "BossEggMath.applyRecoveryTier(spawnTier, consecutiveSlowCycles, BossEggConfig)",
        "reward.levelUp = indexResult.levelUp",
        "lobbyLevel = lobbyLevel",
        "safetyRerolled = safetyRerolled",
        "recoveryApplied = recoveryApplied",
        "BossMath.getLayerScale(index, #boss.layers, GameConfig.Boss)",
        "tierConfig.LayerCoinRewards[brokenLayer]",
        "tierConfig.LayerShardRewards[brokenLayer]",
        "dps = if boss and boss.active then getActualDps(player, now) else 0",
        "DamageMeterMath.record(entry.damageSamples, amount, now, GameConfig.DamageMeter.WindowSeconds)",
        "DamageMeterMath.getDps(entry.damageSamples, now, GameConfig.DamageMeter.WindowSeconds)",
        "recordActualDamage(entry, dealt, now)",
        "recordActualDamage(entry, secondaryDealt, now)",
        "MonetizationService.getServerLuckBonus()",
        "MonetizationService.getRarityLuckBonus(player, data)",
        "BossEggMath.getRewardTier(finished.tier, entry.damage, totalDamage, BossEggConfig)",
        "entry.damage = 0",
        "DataManager.queueReward(entry.userId, reward)",
        "HatchRewardMath.migrateLegacyData(data, PetIndexConfig)",
    ])
    forbid(errors, "src/server/HatchPoolService.lua", [
        "SubmitEgg",
        "submittedEggId",
        "autoRefill",
        "data.eggs",
        "calculatePool",
        "evaluateDownAverageProtection",
        "getDpsTierCap",
        "dpsTierCap",
        "DpsTargetSeconds",
        "cappedTier",
        "dps = dpsStats.totalDps",
    ])
    require(errors, "src/server/CannonService.lua", ["TeamService.notifyCurrencyChanged(player)"])
    require(errors, "src/client/HudShellClient.lua", [
        'dpsPanel.Name = "DpsMeter"',
        "function HudShellClient.setDps",
        'dpsValue.Text = formatted .. "/sec"',
        'levelPanel.Name = "LevelMeter"',
        "function HudShellClient.setLevel",
        'levelValue.Text = string.format("LEVEL %d · MAX", level)',
    ])
    require(errors, "src/client/GameHudClient.lua", [
        "HudShellClient.setDps(state.dps)",
        "HudShellClient.setLevel(state)",
        "result.levelUp",
    ])
    require(errors, "src/server/DataManager.lua", [
        "MonetizationMath.ensureData(data, MonetizationConfig, os.time())",
        "PlayerDataMath.migrateV7(data)",
        "PlayerDataMath.migrateV8(data, BossEggConfig)",
        "xp = 0",
        "serverLuck = { expiresAt = 0, stacks = 0 }",
        "rarityLuck = { expiresAt = 0, stacks = 0 }",
    ])
    require(errors, "src/shared/PlayerDataMath.lua", [
        "data.eggs = nil",
        "data.submittedEggId = nil",
        "data.autoRefill = nil",
        "function PlayerDataMath.migrateV8",
        "local totalHatches = tonumber(data.totalHatches)",
        "local derivedXp = normalizeCount(totalHatches) * xpPerHatch",
        "InvalidLegacyXpOverflow",
        "data.xp = derivedXp",
    ])
    forbid(errors, "src/shared/PlayerDataMath.lua", [
        "data.xp = normalizeCount(data.totalHatches) * xpPerHatch",
    ])
    require(errors, "src/server/PetIndexService.lua", [
        "BossEggMath.addHatchXp(data, BossEggConfig)",
        "result.levelUp = levelStatus.level",
    ])
    require(errors, "src/server/ReceiptHandler.lua", [
        "PetCombatMath.purchaseTeamSlot",
        "MonetizationMath.addLuckPurchase",
        "current.processedReceipts[receipt.ReceiptId] = true",
    ])
    forbid(errors, "src/server/ReceiptHandler.lua", RETIRED_OFFERS)
    require(errors, "src/server/MonetizationService.lua", [
        "MonetizationMath.getDamageMultiplier",
        "MonetizationMath.getCoinMultiplier",
        "MonetizationMath.getAutoFireDamageMultiplier",
        "MonetizationMath.combineLuck",
    ])
    require(errors, "src/shared/RemoteSchemas.lua", [
        "bossLuck = numberField",
        "dps = numberField",
        "lobbyDps = numberField",
        "lobbyLevel = numberField",
        "level = numberField",
        "xp = numberField",
        "levelXp = numberField",
        "nextLevelXp = numberField",
        "levelMaxReached = booleanField",
        "safetyTierCap = numberField",
        "safetyTargetSeconds = numberField",
        "rolledTier = numberField",
        "safetyRerolled = booleanField",
        "recoveryApplied = booleanField",
        "levelUp = optionalNumber",
        "damageShare = numberField",
        "rewardTier = optionalNumber",
        "teamSlotsPurchased = numberField",
        "rarityLuckStacks = optionalNumber",
    ])
    forbid(errors, "src/shared/RemoteSchemas.lua", [
        "Name = \"SubmitEgg\"",
        "submittedEggId = stringField",
        "autoRefill = booleanField",
        "eggRewards =",
        "dpsTierCap = numberField",
        "dpsTargetSeconds = numberField",
    ])
    forbid(errors, "src/client/InventoryClient.lua", ["renderEggContent", "createEggRow", "activeTab == \"Eggs\""])
    forbid(errors, "src/shared/InterfaceShellMath.lua", ["{ Id = \"Eggs\""])
    require(errors, "src/client/RebirthClient.lua", [
        "Server/Rarity Luck and Receipts",
        "Pass data, Team Slot purchases and Monetization",
        "Level and XP",
    ])
    forbid(errors, "src/client/RebirthClient.lua", [
        "3 Common Eggs + Auto-Refill",
        "Pity und Consumables",
        "Starter-Pack, Pass-Daten",
    ])
    built = False
    if args.place:
        if not args.place.is_file():
            errors.append(f"missing place: {args.place}")
        else:
            place = args.place.read_text(errors="replace")
            for snippet in (
                "BossEggMath",
                "RarityLuckBoost",
                "TeamSlotII",
                "AutoTurretMastery",
                "expiresAt",
                "SafetyTargetSeconds",
                "getSafetyTierCap",
                "getSafeTierProbabilities",
                "applyRecoveryTier",
                "PlayerLevel",
                "migrateV8",
                "addHatchXp",
                "getLayerScale",
                "LayerCoinRewards",
                "LayerShardRewards",
                "BaseLayerCount = 3",
                "BaseLayerScale = 2.5",
                "LayerScaleStep = 0.1",
                "MinLayerScale = 2.3",
                "DpsMeter",
                "DamageMeterMath",
                "WindowSeconds = 5",
                "LevelMeter",
            ):
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
            for snippet in (
                "Name = \"SubmitEgg\"",
                "{ Id = \"Eggs\"",
                "Id = \"InstantCoreCrack\"",
                "Id = \"StarterPack\"",
                "eggRewards =",
                "3 Common Eggs + Auto-Refill",
                "Pity und Consumables",
                "Starter-Pack, Pass-Daten",
                "DpsTargetSeconds",
                "getDpsTierCap",
                "dpsTierCap",
                "BaseTierWeights",
            ):
                if snippet in place:
                    errors.append(f"built place contains forbidden {snippet!r}")
            built = not errors
    if errors:
        for error in errors:
            print(f"BOSS_EGG_V9_ERROR {error}")
        return 1
    print(
        "BOSS_EGG_V9_OK version=9 offers=8 level_rows=7 max_level=80 xp_per_hatch=10 "
        "luck_cap=4 safety_target=180 recovery_seconds=240 reward_thresholds=4 "
        "egg_inventory=false layers=3-10 budgets=preserved "
        f"built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())

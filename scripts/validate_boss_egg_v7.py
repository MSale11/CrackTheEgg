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
    block = text.split("BaseTierWeights = {", 1)[1].split("},", 1)[0]
    expressions = [line.strip().rstrip(",") for line in block.splitlines() if line.strip()]
    try:
        values = [numeric_expression(expression) for expression in expressions]
    except ValueError as error:
        errors.append(f"BossEggConfig: invalid weight {error}")
        return
    expected = [80, 5, 30 / 7, 25 / 7, 20 / 7, 15 / 7, 10 / 7, 5 / 7]
    if len(values) != 8:
        errors.append(f"BossEggConfig: expected 8 weights, got {len(values)}")
        return
    for tier, (actual, wanted) in enumerate(zip(values, expected), start=1):
        if abs(actual - wanted) > 0.000000001:
            errors.append(f"BossEggConfig: tier {tier} expected {wanted}, got {actual}")
    if abs(sum(values) - 100) > 0.000000001:
        errors.append(f"BossEggConfig: weights sum to {sum(values)}")
    if any(values[index] >= values[index - 1] for index in range(2, 8)):
        errors.append("BossEggConfig: tiers 2-8 are not strictly descending")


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
    check_offers(errors)
    require(errors, "src/shared/GameConfig.lua", ["Version = 7"])
    require(errors, "src/shared/CannonConfig.lua", [
        "BaseDamage = 5",
        "BaseCooldown = 0.4",
        "CooldownReduction = 0.02",
        "MinCooldown = 0.125",
        "function CannonConfig.getDps",
    ])
    require(errors, "src/shared/BossMath.lua", ["function BossMath.getTotalHP"])
    require(errors, "src/shared/PetCombatMath.lua", ["function PetCombatMath.calculateEquippedDps"])
    require(errors, "src/shared/BossEggConfig.lua", [
        "MaxServerLuck = 4",
        "DpsTargetSeconds = 60",
        "{ MinDamageShare = 0.10, TierPenalty = 0 }",
        "{ MinDamageShare = 0.05, TierPenalty = 1 }",
        "{ MinDamageShare = 0.01, TierPenalty = 2 }",
        "{ MinDamageShare = 0, TierPenalty = 3 }",
    ])
    require(errors, "src/server/HatchPoolService.lua", [
        "BossEggMath.rollTier",
        "CannonConfig.getDps(data.cannon.caliber, data.cannon.fireRate) * damageMultiplier",
        "PetCombatMath.calculateEquippedDps(data, EggTiers.Pets, GameConfig, TraitConfig) * damageMultiplier",
        "local lobbyDps = getLobbyDps(entries)",
        "BossMath.getTotalHP(candidate.BaseHP, #entries, GameConfig.Boss, petCount)",
        "BossEggMath.getDpsTierCap(lobbyDps, scaledHpByTier, BossEggConfig)",
        "local cappedTier = math.min(rolledTier, dpsTierCap)",
        "dps = dpsStats.totalDps",
        "MonetizationService.getServerLuckBonus()",
        "MonetizationService.getRarityLuckBonus(player, data)",
        "BossEggMath.getRewardTier(finished.tier, entry.damage, totalDamage, BossEggConfig)",
        "entry.damage = 0",
        "HatchRewardMath.enqueue(data.pendingRewards, reward)",
    ])
    forbid(errors, "src/server/HatchPoolService.lua", [
        "SubmitEgg",
        "submittedEggId",
        "autoRefill",
        "data.eggs",
        "calculatePool",
        "evaluateDownAverageProtection",
    ])
    require(errors, "src/server/CannonService.lua", ["TeamService.notifyCurrencyChanged(player)"])
    require(errors, "src/client/HudShellClient.lua", [
        'dpsPanel.Name = "DpsMeter"',
        "function HudShellClient.setDps",
        'dpsValue.Text = formatted .. "/sec"',
    ])
    require(errors, "src/client/GameHudClient.lua", ["HudShellClient.setDps(state.dps)"])
    require(errors, "src/server/DataManager.lua", [
        "MonetizationMath.ensureData(data, MonetizationConfig, os.time())",
        "PlayerDataMath.migrateV7(data)",
        "serverLuck = { expiresAt = 0, stacks = 0 }",
        "rarityLuck = { expiresAt = 0, stacks = 0 }",
    ])
    require(errors, "src/shared/PlayerDataMath.lua", [
        "data.eggs = nil",
        "data.submittedEggId = nil",
        "data.autoRefill = nil",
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
        "MonetizationMath.getAutoFireStatMultiplier",
        "MonetizationMath.combineLuck",
    ])
    require(errors, "src/shared/RemoteSchemas.lua", [
        "bossLuck = numberField",
        "dps = numberField",
        "lobbyDps = numberField",
        "dpsTierCap = numberField",
        "dpsTargetSeconds = numberField",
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
    ])
    forbid(errors, "src/client/InventoryClient.lua", ["renderEggContent", "createEggRow", "activeTab == \"Eggs\""])
    forbid(errors, "src/shared/InterfaceShellMath.lua", ["{ Id = \"Eggs\""])
    require(errors, "src/client/RebirthClient.lua", [
        "Server/Rarity Luck and Receipts",
        "Pass data, Team Slot purchases and Monetization",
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
                "DpsTargetSeconds",
                "getDpsTierCap",
                "DpsMeter",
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
            ):
                if snippet in place:
                    errors.append(f"built place contains forbidden {snippet!r}")
            built = not errors
    if errors:
        for error in errors:
            print(f"BOSS_EGG_V7_ERROR {error}")
        return 1
    print(
        "BOSS_EGG_V7_OK version=7 offers=8 base_tier1=80 higher_tiers=20 "
        "luck_cap=4 dps_target=60 reward_thresholds=4 egg_inventory=false "
        f"built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())

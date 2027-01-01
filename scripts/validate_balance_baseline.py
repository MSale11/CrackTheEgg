import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
GENERATED = ROOT / "docs/audits/balance_baseline_2026-12-31.json"


def close(actual, expected, tolerance=0.000001):
    return actual is not None and abs(actual - expected) <= tolerance


def validate(data):
    errors = []
    if data.get("configVersion") != 9:
        errors.append("configVersion must be 9")
    if data.get("maximumCombo") != 20 or data.get("highSpeedCombo") != 13:
        errors.append("derived combo boundaries must be 20 and 13")
    scenarios = data.get("scenarios", [])
    mixed = data.get("mixedScenarios", [])
    join_leave = data.get("joinLeave", [])
    if len(scenarios) != 192:
        errors.append(f"expected 192 scenarios, got {len(scenarios)}")
    if len(mixed) != 4:
        errors.append(f"expected 4 mixed scenarios, got {len(mixed)}")
    if len(join_leave) != 20:
        errors.append(f"expected 20 join/leave rows, got {len(join_leave)}")
    for row in scenarios:
        scenario_id = row.get("id", "unknown")
        stationary = row.get("stationaryRecoveryStates", [])
        if len(stationary) != 3 or not close(sum(stationary), 1, 0.0000001):
            errors.append(f"{scenario_id}: invalid stationary distribution")
        expected_rewards = 1 if row.get("effectiveLobbyDps", 0) > 0 else 0
        if not close(sum(row.get("rewardTierDistribution", [])), expected_rewards, 0.000001):
            errors.append(f"{scenario_id}: invalid reward distribution")
        if row.get("effectiveLobbyDps", 0) <= 0:
            if row.get("effectiveClearSeconds") is not None:
                errors.append(f"{scenario_id}: zero DPS must not have a finite clear time")
            if row.get("slowCycleProbability") is not None or row.get("recoveryStartProbability") is not None:
                errors.append(f"{scenario_id}: zero DPS must not simulate completed slow cycles")
        elif row.get("effectiveClearSeconds") is None:
            errors.append(f"{scenario_id}: positive DPS must have a finite analytical clear time")
        for key in ("safetyRerollProbability", "slowCycleProbability", "recoveryStartProbability"):
            value = row.get(key)
            if value is not None and not 0 <= value <= 1:
                errors.append(f"{scenario_id}: {key} outside [0,1]")
    by_id = {row["id"]: row for row in scenarios}
    solo = by_id.get("p1_l1_pets0_weak_manual0", {})
    for key, expected in (
        ("expectedHP", 2400),
        ("nominalClearSeconds", 96),
        ("effectiveClearSeconds", 96),
        ("safetyRerollProbability", 0.1),
        ("lobbyLayerCoinsPerSecond", 1.25),
    ):
        if not close(solo.get(key), expected):
            errors.append(f"solo baseline {key} expected {expected}, got {solo.get(key)}")
    if not close(solo.get("effectiveCycleSeconds"), 99) or not close(
        solo.get("lobbyLayerCoinsPerCycleSecond"), 120 / 99
    ):
        errors.append("solo cycle baseline must include the three-second celebration")
    onboarding = data.get("onboarding", {})
    if (
        not close(onboarding.get("firstHatchClearSeconds"), 96)
        or onboarding.get("slotTwoCost") != 250
        or onboarding.get("constantScenarioClearsToSlotTwo") != 3
        or not close(onboarding.get("constantScenarioSecondsToSlotTwo"), 294)
        or onboarding.get("actualOnboardingSeconds") != "UNVERIFIED"
    ):
        errors.append("onboarding baseline mismatch")
    rebirth = data.get("rebirthProgression", [])
    if len(rebirth) != 11 or rebirth[0].get("requiredHatches") != 10 or rebirth[0].get("coinCost") != 500:
        errors.append("rebirth baseline mismatch at zero rebirths")
    elif rebirth[1].get("requiredHatches") != 20 or rebirth[1].get("coinCost") != 1000 or not rebirth[10].get("maxReached"):
        errors.append("rebirth progression mismatch")
    afk = by_id.get("p1_l1_pets0_weak_auto0", {})
    if afk.get("effectiveLobbyDps") != 0 or afk.get("effectiveClearSeconds") is not None:
        errors.append("solo AFK baseline must have zero effective DPS and null clear time")
    manual_max = by_id.get("p1_l1_pets0_weak_manual20", {})
    if not close(manual_max.get("effectiveCannonDpsPerPlayer"), 175):
        errors.append("maximum-combo weakspot cannon DPS must be 175")
    for row in mixed:
        group_share = sum(group.get("damageShareGroup", 0) for group in row.get("groups", []))
        if row.get("effectiveLobbyDps", 0) > 0 and not close(group_share, 1):
            errors.append(f"{row.get('id')}: mixed damage shares must sum to 1")
        for group in row.get("groups", []):
            expected = 1 if group.get("damageSharePerPlayer", 0) > 0 else 0
            if not close(sum(group.get("rewardTierDistribution", [])), expected):
                errors.append(f"{row.get('id')}/{group.get('mode')}: invalid reward distribution")
    probabilities_by_id = {}
    for row in join_leave:
        probabilities_by_id.setdefault(row["id"], 0)
        probabilities_by_id[row["id"]] += row.get("probability", 0)
        if row.get("clearSeconds") is None or row["clearSeconds"] <= 0:
            errors.append(f"{row['id']}/tier{row['tier']}: invalid join/leave clear time")
    for scenario_id, probability in probabilities_by_id.items():
        if not close(probability, 1):
            errors.append(f"{scenario_id}: join/leave probabilities sum to {probability}")
    fusion = data.get("fusionBaseline", {})
    if (
        fusion.get("baseToGold") != 3
        or fusion.get("goldToDiamond") != 3
        or fusion.get("diamondToRainbow") != 3
        or fusion.get("basePetsPerDiamond") != 9
        or fusion.get("basePetsPerRainbow") != 27
        or fusion.get("equippedPetsAccepted") is not False
    ):
        errors.append("fusion baseline mismatch")
    xp = {row["level"]: row for row in data.get("xpCurve", [])}
    for level, expected_xp, expected_hatches in ((2, 50, 5), (10, 810, 81), (80, 34760, 3476)):
        row = xp.get(level, {})
        if row.get("cumulativeXp") != expected_xp or row.get("cumulativeHatches") != expected_hatches:
            errors.append(f"XP curve mismatch at level {level}")
    auto = data.get("autoTurret", [])
    expected_costs = [0, 100, 500, 1300, 2900, 6100, 12500]
    expected_dps = [0, 6.25, 7.84, 9.61, 11.56, 13.69, 16]
    if len(auto) != 7:
        errors.append(f"expected 7 auto-turret rows, got {len(auto)}")
    else:
        for index, row in enumerate(auto):
            if row.get("cumulativeCost") != expected_costs[index] or not close(row.get("baseAutoDps"), expected_dps[index]):
                errors.append(f"auto-turret mismatch at level {index}")
        if not close(auto[1].get("incrementalCostPerDps"), 16):
            errors.append("first auto-turret level must cost 16 coins per added base DPS")
        if not auto[6]["baseAutoDps"] < auto[6]["baseManualDps"]:
            errors.append("level-six auto DPS must remain below level-one manual DPS")
    return errors


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check-generated", action="store_true")
    parser.add_argument("--place", type=Path, help=argparse.SUPPRESS)
    args = parser.parse_args()
    luau = os.environ.get("LUAU") or shutil.which("luau")
    if not luau:
        print("luau executable not found; set LUAU", file=sys.stderr)
        return 1
    result = subprocess.run(
        [luau, "scripts/balance_baseline.lua"],
        cwd=ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    if result.returncode != 0:
        print(result.stderr, file=sys.stderr)
        return result.returncode
    try:
        data = json.loads(result.stdout)
    except json.JSONDecodeError as error:
        print(f"invalid balance JSON: {error}", file=sys.stderr)
        return 1
    errors = validate(data)
    reproducible = None
    if args.check_generated:
        if not GENERATED.is_file():
            errors.append(f"missing generated baseline: {GENERATED}")
            reproducible = False
        else:
            reproducible = GENERATED.read_text() == result.stdout
            if not reproducible:
                errors.append(f"generated baseline differs: {GENERATED}")
    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1
    print(
        "BALANCE_BASELINE_OK "
        f"scenarios={len(data['scenarios'])} mixed={len(data['mixedScenarios'])} "
        f"joinLeave={len(data['joinLeave'])} reproducible={reproducible}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

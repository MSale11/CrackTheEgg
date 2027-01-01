import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

REQUIRED = {
    "src/shared/HatchRewardMath.lua": [
        "function HatchRewardMath.enqueue(pendingRewards, reward, processedRewards)",
        "processedRewards[reward.petUid] == true",
        "function HatchRewardMath.acknowledge",
        "table.remove(data.pendingRewards, index)",
    ],
    "src/server/DataManager.lua": [
        "data.petIndex and data.petIndex.processedRewards",
    ],
    "src/shared/WeakspotMath.lua": [
        "function WeakspotMath.canRecordHit(state, now)",
        "function WeakspotMath.recordHit(state, hitsRequired, now)",
        "if not WeakspotMath.canRecordHit(state, now) then",
    ],
    "src/server/HatchPoolService.lua": [
        "and WeakspotMath.canRecordHit(state, now)",
        "WeakspotMath.recordHit(state, GameConfig.Boss.WeakspotHitsToRespawn, now)",
        "if weakspotIndex and not registerWeakspotHit(weakspotIndex, now) then",
        "return true, dealt, isWeakspot == true",
        "if not boss or not boss.active or boss.cycleId ~= cycleId or boss.currentLayer ~= layerIndex then",
        "boss.currentLayer += 1",
        "DataManager.queueReward(entry.userId, reward)",
    ],
    "src/server/CannonService.lua": [
        "local shotOk, dealt, weakspotAccepted =",
        "acceptedWeakspot = weakspotAccepted == true",
        "TelemetryService.recordCannonShot(player, dealt, acceptedWeakspot, automatic)",
        "local weakspotIndex = if not automatic and not armorHit",
        "if armorHit then",
    ],
    "tests/ComboMath.spec.lua": [
        "function tests.onlyManualWeakspotsBuildCombo()",
        "function tests.onlyManualCannonShotsReceiveComboDamage()",
        "function tests.armorPlateCountScalesFromThreeToEightWithLobbyCombo()",
    ],
    "tests/PetCombatMath.spec.lua": [
        "function tests.equippedDpsUsesValidUnlockedUniquePetsAndCurrentStats()",
        "function tests.normalizeEquipmentCleansPersistentSlotData()",
    ],
    "tests/WeakspotMath.spec.lua": [
        "function tests.expiredWeakspotRejectsHitAtExpirationBoundary()",
        "function tests.secondHitAndTimeoutCannotRequestDuplicateRespawn()",
    ],
    "tests/StabilityAudit.spec.lua": [
        "function tests.duplicateUidAfterAcknowledgeHasNoAdditionalEffect()",
        "function tests.interruptionBeforeAcknowledgeRetriesExactlyOnce()",
        "function tests.v7ToV8MigrationPreservesXpScaleAndLegacyHistory()",
        "function tests.rebirthGuardsPreserveXpMarkersAndLegacyHistory()",
        "function tests.layerGuardsAllowExactlyOneRewardPerLayer()",
    ],
    "scripts/standalone-tests.lua": ["StabilityAuditSpec.run("],
    "tests/init.server.lua": ["StabilityAuditSpec.run("],
}

FORBIDDEN = {
    "src/shared/HatchRewardMath.lua": ["processed[reward.petUid] = nil"],
}


def check_source(errors: list[str]) -> None:
    for relative, snippets in REQUIRED.items():
        path = ROOT / relative
        if not path.is_file():
            errors.append(f"missing source: {relative}")
            continue
        text = path.read_text()
        for snippet in snippets:
            if snippet not in text:
                errors.append(f"{relative}: missing {snippet!r}")
        for snippet in FORBIDDEN.get(relative, []):
            if snippet in text:
                errors.append(f"{relative}: forbidden {snippet!r}")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors: list[str] = []
    check_source(errors)
    if args.place:
        if not args.place.is_file():
            errors.append(f"missing place: {args.place}")
        else:
            place = args.place.read_text(errors="replace")
            for snippet in (
                "canRecordHit",
                "acceptedWeakspot",
                "recordHit(state, hitsRequired, now)",
                "function HatchRewardMath.enqueue(pendingRewards, reward, processedRewards)",
                "data.petIndex and data.petIndex.processedRewards",
            ):
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1
    print("STABILITY_AUDIT_VALIDATOR_OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

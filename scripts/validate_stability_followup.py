import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

REQUIRED = {
    "src/shared/PlayerDataMath.lua": [
        "function PlayerDataMath.deepCopy",
        "function PlayerDataMath.updateAtomic(data, mutator)",
        "local backup = PlayerDataMath.deepCopy(data)",
        "restoreData(data, backup)",
    ],
    "src/shared/HatchRewardMath.lua": [
        "function HatchRewardMath.getLegacyUid",
        "function HatchRewardMath.migrateLegacyData",
        "LegacyPetUidCollision",
        "AmbiguousLegacyReward",
        "LegacyRewardAlreadyProcessed",
        "quarantinedRewards",
        "quarantinedPets",
    ],
    "src/shared/PetIndexConfig.lua": [
        "MaxProcessedRewards = 4096",
        'LegacyUidPrefix = "legacy-v1"',
    ],
    "src/shared/PetIndexMath.lua": [
        "processedRewardCount",
        'reason = "RewardRetentionLimit"',
        "normalized.quarantinedRewards = index.quarantinedRewards",
        "normalized.quarantinedPets = index.quarantinedPets",
        "normalized.history = index.history",
    ],
    "src/shared/PetCombatMath.lua": [
        "function PetCombatMath.isSamePetIdentity",
        "function PetCombatMath.validatePetGrant",
        'return "PetUidCollision"',
    ],
    "src/shared/SessionActionMath.lua": [
        "function SessionActionMath.canMutate",
        'return "ReadOnlySession"',
        'return "SessionReleasing"',
        "function SessionActionMath.enqueue",
        "function SessionActionMath.completeNext",
        "function SessionActionMath.findPending",
        "function SessionActionMath.beginRelease",
        "orphaned = false",
    ],
    "src/shared/WeakspotMath.lua": [
        "function WeakspotMath.canRecordHit(state, now)",
        "or not finiteNumber(now)",
        "function WeakspotMath.recordHit(state, hitsRequired, now)",
    ],
    "src/server/DataManager.lua": [
        "local sessions: { [number]: any } = {}",
        "local function saveSessionNow",
        "local revision = session.revision",
        "if session.revision == revision then",
        "SessionActionMath.enqueue(session, action)",
        "SessionActionMath.completeNext(session, ok, result)",
        "local function waitForAction(action)",
        "while not action.done do",
        "SessionActionMath.findPending(session, \"save\")",
        "if persistenceRequired() and not store then",
        "session.readOnly = true",
        "assertMutable(session)",
        "session.revision += 1",
        "function DataManager.updatePlayerAtomic",
        "SessionActionMath.beginRelease(session)",
        "session.orphaned = true",
        "sessions[userId].orphaned = false",
        "local function scheduleOrphanedRelease",
        "local delay = if retryCount == 0 then GameConfig.DataStore.SaveInterval else GameConfig.DataStore.SessionTimeout",
        'error("SessionActive")',
        "HatchRewardMath.migrateLegacyData(data, PetIndexConfig)",
    ],
    "src/server/PetIndexService.lua": [
        "DataManager.updatePlayerAtomic(player, function(data)",
        "HatchRewardMath.hasRewardUid(reward)",
        'reason = "MissingPetUid"',
    ],
    "src/server/TeamService.lua": [
        "function TeamService.validatePetGrant",
        "PetCombatMath.validatePetGrant",
        "DataManager.updatePlayerAtomic(player, function(current)",
        "PetCombatMath.isSamePetIdentity(currentPet, pet)",
        "spawnPetVisual(station, equippedSlot, existingPet)",
    ],
    "src/server/HatchPoolService.lua": [
        "TeamService.validatePetGrant(player, pet)",
        "HatchRewardMath.migrateLegacyData(data, PetIndexConfig)",
        "DataManager.queueReward(entry.userId, reward)",
        "DataManager.isReadOnly(player)",
        "local released = DataManager.releasePlayer(player)",
    ],
    "src/server/CannonService.lua": [
        "local shotOk, dealt, weakspotAccepted =",
        "acceptedWeakspot = weakspotAccepted == true",
        "pcall(spawnTracer, muzzle, payload.aimPosition, acceptedWeakspot, evolutionStage)",
        "TelemetryService.recordCannonShot(player, dealt, acceptedWeakspot, automatic)",
    ],
    "tests/PlayerDataMath.spec.lua": [
        "function tests.atomicMutationRollsBackNestedEffectsAndPreservesLegacyFields()",
        "function tests.atomicMutationCommitsSuccessAndValidatesInputs()",
    ],
    "tests/HatchRewardMath.spec.lua": [
        "function tests.legacyPendingRewardGetsDeterministicUidWithoutDeletion()",
        "function tests.legacyCollisionsAndAmbiguityAreQuarantinedWithFullRecords()",
        "function tests.reintroducedProcessedLegacyRewardIsQuarantinedNotGrantedAgain()",
    ],
    "tests/PetIndexMath.spec.lua": [
        "function tests.configured4096MarkerBoundaryPreservesEveryMarkerAndPendingReward()",
        "function tests.processedRewardLimitFailsClosedWithoutEvictionOrPartialHatch()",
        "function tests.oversizedLegacyMarkersArePreservedAndBlockOnlyNewRewards()",
    ],
    "tests/StabilityAudit.spec.lua": [
        "function tests.everyRewardFailureBoundaryRetriesToExactlyOneCompleteGrant()",
        "function tests.legacyRewardCompletesFullGrantPathAndDuplicateIsQuarantined()",
        "function tests.petUidCollisionFailsBeforeIndexMutation()",
        "function tests.saveFailureAfterAcknowledgeCannotReopenProcessedUid()",
    ],
    "tests/SessionActionMath.spec.lua": [
        "function tests.saveRequestsAreFifoWithOneWorkerAndLatestSnapshot()",
        "function tests.rewardBeforeAndAfterReleaseAreSerializedWithoutLoss()",
        "function tests.failedReleaseKeepsSessionForRetryAndLaterReward()",
        "function tests.pendingSaveCanBeCoalescedWithoutCoalescingRewards()",
        "function tests.readOnlyAndReleasingFailClosedButAllowFinalSave()",
    ],
    "tests/WeakspotMath.spec.lua": [
        "function tests.missingTimeSourceRejectsHitWithoutMutatingState()",
        "function tests.expiredWeakspotRejectsHitAtExpirationBoundary()",
    ],
    "scripts/standalone-tests.lua": [
        "SessionActionMathSpec.run(SessionActionMath)",
        "StabilityAuditSpec.run(",
    ],
    "tests/init.server.lua": [
        "SessionActionMathSpec.run(SessionActionMath)",
        "StabilityAuditSpec.run(",
    ],
    "contracts/remotes_and_schemas.md": [
        "# Remotes und DataStore-Schema v9",
        "GameConfig.Version = 9",
        "processedRewardCount",
        "quarantinedRewards",
        "SessionActionMath",
    ],
    "docs/GDD.md": [
        "## 56. Stability-Follow-up",
        "6006aa65272b205a2503b03ba382e628b9f43450",
        "MaxProcessedRewards = 4096",
    ],
    "docs/audits/stability_followup_2026-12-31.md": [
        "6006aa65272b205a2503b03ba382e628b9f43450",
        "UNVERIFIED",
        "Reparatur + Fail-closed",
    ],
}

FORBIDDEN = {
    "src/server/DataManager.lua": [
        "if session.readOnly then\n    return true",
        "mutator(session.data)\n  session.dirty = true\n  return session.data\nend\n\nfunction DataManager.updatePlayerAtomic",
    ],
    "src/server/CannonService.lua": [
        "payload.aimPosition, isWeakspot, evolutionStage",
    ],
    "src/shared/PetIndexMath.lua": [
        "processedRewards[rewardUid] = nil",
    ],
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
    cannon = (ROOT / "src/server/CannonService.lua").read_text()
    accepted_shot = cannon.find("HatchPoolService.recordShot")
    accepted_tracer = cannon.find("pcall(spawnTracer, muzzle, payload.aimPosition, acceptedWeakspot")
    if accepted_shot < 0 or accepted_tracer < 0 or accepted_tracer < accepted_shot:
        errors.append("src/server/CannonService.lua: tracer must follow accepted recordShot result")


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
                "function PlayerDataMath.updateAtomic(data, mutator)",
                "function HatchRewardMath.migrateLegacyData",
                "MaxProcessedRewards = 4096",
                "RewardRetentionLimit",
                "function SessionActionMath.enqueue",
                "local function saveSessionNow",
                'SessionActionMath.findPending(session, "save")',
                "function DataManager.updatePlayerAtomic",
                "SessionActionMath.beginRelease(session)",
                "acceptedWeakspot = weakspotAccepted == true",
                "payload.aimPosition, acceptedWeakspot, evolutionStage",
                "Version = 9",
            ):
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1
    print("STABILITY_FOLLOWUP_VALIDATOR_OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

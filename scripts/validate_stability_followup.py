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
    "src/shared/GameConfig.lua": [
        'DeferredKeyPrefix = "DeferredPlayer_"',
        "DeferredVersion = 1",
        "Version = 9",
    ],
    "src/shared/RewardRollMath.lua": [
        "function RewardRollMath.isValidEntitlement",
        "function RewardRollMath.createEntitlement",
        "function RewardRollMath.fromReward(reward)",
        "function RewardRollMath.roll(entitlement, data, random, pityOverride)",
        "entitlement.entitlementId",
        "data.monetization",
        "pityAfter = pityAfter",
    ],
    "src/shared/SessionActionMath.lua": [
        "function SessionActionMath.canMutate",
        "function SessionActionMath.canUseLocalSnapshot",
        'return "SessionLockLost"',
        'return "ReadOnlySession"',
        'return "SessionReleasing"',
        "function SessionActionMath.enqueue",
        "function SessionActionMath.completeNext",
        "function SessionActionMath.findPending",
        "function SessionActionMath.canRollback",
        "function SessionActionMath.beginRelease",
        "persistedRevision = 0",
        "saveFailed = false",
        "lockLost = false",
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
        "local targetRevision = session.revision",
        "session.persistedRevision",
        "local function ensureFollowUpSave",
        "SessionActionMath.enqueue(session, action)",
        "SessionActionMath.completeNext(session, ok, result)",
        "local function waitForAction(action)",
        "while not action.done do",
        "SessionActionMath.findPending(session, \"save\", targetRevision)",
        "if persistenceRequired() and not store then",
        "session.readOnly = true",
        "session.saveFailed = true",
        "session.lockLost = true",
        "assertMutable(session)",
        "session.revision += 1",
        "function DataManager.updatePlayerAtomic",
        "function DataManager.updatePlayerForRollback",
        "function DataManager.getMutationBlockReason",
        "function DataManager.assertMutable",
        "function DataManager.getData",
        "function DataManager.getDataSnapshot",
        "function DataManager.getCalculationData",
        "SessionActionMath.canUseLocalSnapshot(session)",
        "return deepCopy(session.data)",
        "local offlineDeferredRewards = {}",
        "local offlineDeferredAcks = {}",
        "local persistenceRequired",
        "persistenceRequired = function()",
        "local function getDeferredKey(userId)",
        "local function writeDeferredEntitlement(userId, entitlement)",
        "local function acknowledgeDeferred(userId, entitlementIds)",
        "local function finitePity(value)",
        "local function handoffDeferredRewards(player, session)",
        "local pendingCount = #data.pendingRewards",
        "pityCursor = pendingPity",
        "RewardRollMath.roll(entitlement, data, rewardRandom, pityCursor)",
        "if DataManager.savePlayer(player) ~= true then",
        "function DataManager.deferReward(userId, entitlement)",
        "local function discardRolledReward(pendingRewards, reward)",
        "local function deferBlockedRewardRoll(userId, session, reward)",
        "RewardRollMath.fromReward(reward)",
        "local function isCurrentActionBeforeRelease",
        "local function mutateRewardSession(userId, session, reward, allowReleasing)",
        "SessionActionMath.beginRelease(session)",
        "session.orphaned = true",
        "existing.orphaned = false",
        "local function scheduleOrphanedRelease",
        "local function clearRecoveredOfflineRewards",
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
        "deferPresentation",
        "function TeamService.presentPetGrant",
    ],
    "src/server/HatchPoolService.lua": [
        "TeamService.validatePetGrant(player, pet)",
        "HatchRewardMath.migrateLegacyData(data, PetIndexConfig)",
        "local queued = DataManager.queueReward(entry.userId, reward)",
        "if queued == true and player and entry.connected then",
        "RewardRollMath.createEntitlement(",
        "RewardRollMath.roll(entitlement, data, random)",
        "DataManager.deferReward(entry.userId, entitlement)",
        "if DataManager.savePlayer(player) ~= true then",
        "local function presentReward",
        "DataManager.assertMutable(player)",
        "DataManager.isReadOnly(player)",
        "local released = DataManager.releasePlayer(player)",
        "pcall(DataManager.getCalculationData, player)",
        "MonetizationService.getDamageMultiplier(player, data)",
        "entry.rarityLuckBonus = MonetizationService.getRarityLuckBonus(player, data)",
    ],
    "src/server/MonetizationService.lua": [
        "local function getReadData(player)",
        "pcall(DataManager.getCalculationData, player)",
        "local function computeServerLuckBonus",
        "local resolved = data or getReadData(player)",
        "function MonetizationService.getDamageMultiplier(player, data)",
    ],
    "src/server/ReceiptHandler.lua": [
        "DataManager.updatePlayerForRollback",
        "DataManager.getMutationBlockReason",
        "local saveOk, saved = pcall(DataManager.savePlayer, player)",
        "MonetizationService.notifyPurchase(player, productName)",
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
        "function tests.saveCoalescingRequiresCoveringTargetRevision()",
        "function tests.saveAndLockFailuresBlockMutationButOnlySaveFailureCanRetry()",
        "function tests.readOnlyAndReleasingFailClosedButAllowFinalSave()",
        "function tests.localSnapshotPolicyAllowsOnlyHealthyAndSaveFailedStates()",
    ],
    "tests/RewardRollMath.spec.lua": [
        "function tests.rollUsesAuthoritativePityAndActiveLuck()",
        "function tests.pityOverrideChainsWithoutFallingBackToStaleData()",
        "function tests.invalidEntitlementsAreRejected()",
    ],
    "tests/ServerStabilityProduction.spec.lua": [
        "function tests.saveCallerWaitsForItsOwnRevision()",
        "function tests.receiptDoesNotGrantWhenSessionDisappearsDuringSave()",
        "function tests.finishHatchDoesNotClaimFailedRewardSave()",
        "function tests.lockLossBeforeGrantStopsAllLocalMutations()",
        "function tests.lockLossBeforeAcknowledgeRecoversWithoutDuplicate()",
        "function tests.interruptionAfterGrantSaveIsIdempotentOnRejoin()",
        "function tests.legacyRewardFullPathAndReintroduction()",
        "function tests.afterWriteFailureRetainsPendingAndRetriesExactlyOnce()",
        "function tests.offlineRewardCopyClearsOnlyAfterConfirmedMerge()",
        "function tests.rewardBeforeReleaseIsDurableBeforeLockRelease()",
        "function tests.rewardAndReleaseRemainFifoAfterRelease()",
        "function tests.staleSessionCannotOverwriteOfflineRewardAfterLockExpiry()",
        "function tests.queuedRewardBeforeReleaseIsDurable()",
        "function tests.cannonFireAfterSaveFailureDoesNotMutateBoss()",
        "function tests.directShotAfterLockLossDoesNotMutateBoss()",
        "function tests.weakspotShotAfterLockLossDoesNotMutateState()",
        "function tests.healthyCannonShotReachesRealBoss()",
        "function tests.petHeartbeatAfterSaveFailureDoesNotScheduleImpact()",
        "function tests.healthyPetHeartbeatReachesRealImpact()",
        "function tests.inFlightPetShotAfterLockLossDoesNotMutateBoss()",
        "function tests.armorBlockAfterSaveFailureDoesNotResetCombo()",
        "function tests.questSnapshotAfterLockLossDoesNotNormalizeData()",
        "function tests.monetizationReadAfterSaveFailureDoesNotNormalizeData()",
        "function tests.finishHatchAfterSaveFailurePreservesLuckyOfflineReward()",
        "function tests.finishHatchAfterLockLossDefersRollUntilAuthoritativeRejoin()",
        "function tests.lockLostHandoffUsesNewerDurableStateWithoutRegression()",
        "function tests.deferredAcknowledgementFailureRetriesWithoutDuplicate()",
        "function tests.deferredMainSaveFailureRetainsEntitlementForRetry()",
        "function tests.deferredWriteFailureRetainsMemoryUntilRetry()",
        "function tests.studioMemoryDeferredHandoffDoesNotClaimDurablePersistence()",
        "function tests.readOnlyFinishHatchDefersWithoutLocalRoll()",
        "function tests.releasingFinishHatchDefersWithoutLocalRoll()",
        "function tests.healthyFinishHatchStillGrantsExactlyOneLuckyReward()",
        "function tests.healthyCycleNearMarkerLimitAvoidsSnapshotCopies()",
        "function tests.snapshotLuckReadsAfterSaveFailureDoNotNormalizeData()",
        "function tests.mixedLobbyScalingSurvivesSaveFailure()",
        "function tests.mixedLobbyScalingExcludesLockLostInput()",
        "function tests.mixedLobbyScalingExcludesReadOnlyInput()",
        "function tests.mixedLobbyScalingExcludesReleasingInput()",
        "function tests.inFlightLockLossBeforeWriteDefersSameUid()",
        "function tests.inFlightLockLossAfterWriteDefersSameUid()",
        "function tests.readOnlyAfterHealthyRollDefersInsteadOfOfflineReward()",
        "function tests.releasingAfterHealthyRollDefersInsteadOfOfflineReward()",
        "function tests.deferredHandoffMigratesPendingBeforeRollingAndUsesPendingPity()",
        "function tests.deferredHandoffChainsMultipleEntitlementsAndRetry()",
    ],
    "scripts/test_server_stability.py": [
        "def hooked_source",
        "loadstring(source",
        "FakeStore",
        "ServerStabilityProduction",
        '"CannonService"',
        '"PetCombatService"',
        '"QuestService"',
        '"MonetizationService"',
        "function HatchPoolService.__testGetLobbyDps",
        "function HatchPoolService.__testGetLobbyLevel",
        "function HatchPoolService.__testCountCyclePets",
        "function HatchPoolService.__testGetShatterMultiplier",
        "function HatchPoolService.__testClearPool",
        "function DataManager.__testGetDeferredEnvelope",
        "function DataManager.__testGetDeferredMemory",
        "function DataManager.__testGetDeferredAcks",
        "function harness.setRandomNumber",
        "function harness.setStudio(value)",
        "self.lockLostAfterWhen and self.lockLostAfterWhen(newValue)",
        "harness.realClock = realOs.clock",
        'sources["Tests/RewardRollMath"]',
        "rewardRollModule.run(M.RewardRollMath)",
    ],
    "tests/WeakspotMath.spec.lua": [
        "function tests.missingTimeSourceRejectsHitWithoutMutatingState()",
        "function tests.expiredWeakspotRejectsHitAtExpirationBoundary()",
    ],
    "scripts/standalone-tests.lua": [
        "SessionActionMathSpec.run(SessionActionMath)",
        "StabilityAuditSpec.run(",
    ],
    ".github/workflows/ci.yml": [
        "python3 scripts/test_server_stability.py",
        "python3 scripts/validate_reward_retention.py --check-generated",
        "python3 -m unittest tests/test_reward_retention_measurement.py -v",
    ],
    "tests/init.server.lua": [
        "SessionActionMathSpec.run(SessionActionMath)",
        "RewardRollMathSpec.run(RewardRollMath)",
        "StabilityAuditSpec.run(",
    ],
    "contracts/remotes_and_schemas.md": [
        "# Remotes und DataStore-Schema v9",
        "GameConfig.Version = 9",
        "processedRewardCount",
        "quarantinedRewards",
        "SessionActionMath",
        "Retry-State-Machine",
        "revisionssichere Sessions",
        "Gameplay-Mutationsgrenzen",
        "Calculation-Reads mit Owner-Snapshot-Policy",
        "DataManager.getCalculationData",
        "DataManager.getDataSnapshot",
        "Deferred Reward Entitlement v1 und Lock-Handoff",
        "In-flight-Rolls und Pending-Pity-Cursor",
        "RewardRollMath.fromReward",
        "DeferredPlayer_<userId>",
        "DeferredVersion = 1",
        "2026-12-31T19:56:20Z",
        "pityCursor",
        "letzten Pending-Reward in FIFO-/Claim-Reihenfolge",
        "keine atomare verteilte Transaktion",
        "Retention-Policy „Messen + kompakt“ gewählt, konkrete Zahl offen",
        "reward_retention_proposal_2026-12-31.md",
        "Merge-Blocker",
    ],
    "docs/GDD.md": [
        "## 56. Stability-Follow-up",
        "6006aa65272b205a2503b03ba382e628b9f43450",
        "## 57. P0 Stability: revisionssichere Saves und durable Reward-Retry",
        "c7ed9dbb053a3e3c3bab6dc12de997acfbd881b3",
        "## 58. P0-Nachreview: FIFO-Alter und durchgängige Gameplay-Sperren",
        "e91302608dd2e72232c0cb5f06fac8bc8235e57f",
        "## 59. P0-Nachreview: Reward-Erhalt und Skalierung trotz Session-Sperre",
        "78f7b0c4973706ec795098730ac00db6391862a0",
        "## 60. P0-Nachreview: autoritative Reward-Rolls und Deferred-Handoff",
        "d9b85c84890a0261e245ce243b149407e6fb8a72",
        "Durable Entitlement + Handoff",
        "## 61. Variante A sowie In-flight- und Pending-Pity-Stability",
        "543b7650e0758b8bb32160d1fbd667d4229fd117",
        "2026-12-31T19:56:20Z",
        "DeferredPlayer_<userId>",
        "MaxProcessedRewards = 4096",
        "## 62. Retention „Messen + kompakt“ – lokale Messung und R2-Vorlage",
        "9762230da669ff40de25711f83f9643a376c9ea0",
        "reward_retention_proposal_2026-12-31.md",
    ],
    "docs/audits/stability_followup_2026-12-31.md": [
        "6006aa65272b205a2503b03ba382e628b9f43450",
        "UNVERIFIED",
        "Reparatur + Fail-closed",
    ],
    "docs/audits/stability_p0_2026-12-31.md": [
        "c7ed9dbb053a3e3c3bab6dc12de997acfbd881b3",
        "SERVER_STABILITY_TESTS total=19 failures=15",
        "SERVER_STABILITY_TESTS total=19 failures=0",
        "SERVER_STABILITY_TESTS total=30 failures=9",
        "SERVER_STABILITY_TESTS total=30 failures=0",
        "## 9. Nachreview auf `78f7b0c`",
        "SERVER_STABILITY_TESTS total=36 failures=4",
        "SERVER_STABILITY_TESTS total=36 failures=0",
        "## 10. Owner-Policy auf `d9b85c8`",
        "d9b85c84890a0261e245ce243b149407e6fb8a72",
        "SERVER_STABILITY_TESTS total=49 failures=0",
        "## 11. Variante A, In-flight-Lock-Verlust und Pending-Pity-Cursor",
        "543b7650e0758b8bb32160d1fbd667d4229fd117",
        "SERVER_STABILITY_TESTS total=55 failures=6",
        "SERVER_STABILITY_TESTS total=55 failures=0",
        "2026-12-31T19:56:20Z",
        "inFlightLockLossAfterWriteDefersSameUid",
        "deferredHandoffChainsMultipleEntitlementsAndRetry",
        "Durable Entitlement + Handoff",
        "lockLostHandoffUsesNewerDurableStateWithoutRegression",
        "HEALTHY_CYCLE_READ_BENCHMARK markers=4095 calculation_calls=5 snapshot_calls=0",
        "## 12. Retention „Messen + kompakt“ auf `9762230`",
        "REWARD_RETENTION_OK selfTests=OK markerCases=9 combinedCases=9",
        "reward_retention_proposal_2026-12-31.md",
        "Owner-Entscheidung: Retention bleibt Merge-Blocker",
        "UNVERIFIED",
    ],
    "docs/owner_checklist_v1.md": [
        "7c. Retention-Strategie für Reward-Deduplizierung entscheiden",
        "„Messen + kompakt“ gewählt, konkrete Kapazität und Umsetzung offen",
        "5120 Marker",
        "- [ ] **7d. Variante A",
        "2026-12-31T19:56:20Z",
        "Implementierung vorhanden, Owner-Abnahme und QA offen",
        "keine Freigabe für einen Merge oder eine produktive Migration",
        "DeferredPlayer_<userId>",
        "MaxProcessedRewards = 4096",
    ],
    "docs/audits/reward_retention_2026-12-31.md": [
        "lokale Schätzwerte, keine Roblox-DataStore-Messungen",
        "180.274 | 159.794 | 122.964",
        "186.672 | 166.192 | 129.362",
        "SYNTHETIC_PYTHON_NOT_LUAU_NOT_ROBLOX",
        "MaxProcessedRewards = 4096",
    ],
    "docs/audits/reward_retention_proposal_2026-12-31.md": [
        "format = \"r2\"",
        "22 Base64URL-Zeichen",
        "vollständige nicht-kanonische UID",
        "Verlustfreie Migration und Dedup",
        "Bedingte Empfehlung: 5120 Marker",
        "Tests und Rollback",
        "MaxProcessedRewards = 4096",
    ],
}

FORBIDDEN = {
    "src/server/DataManager.lua": [
        "if session.readOnly then\n    return true",
        "SessionActionMath.findPending(session, \"save\")",
        "mutator(session.data)\n  session.dirty = true\n  return session.data\nend\n\nfunction DataManager.updatePlayerAtomic",
        "local pityCursor = tonumber(session.data.pity) or 0",
        "__test",
    ],
    "src/server/HatchPoolService.lua": [
        "__test",
        "local pity = entry.pity or 0",
        "local luckBonus = entry.rarityLuckBonus or 0",
        "pcall(DataManager.getDataSnapshot, player)",
    ],
    "src/server/TeamService.lua": ["__test"],
    "src/server/ReceiptHandler.lua": ["__test"],
    "src/server/PetCombatService.lua": ["__test"],
    "src/server/QuestService.lua": ["__test"],
    "src/server/MonetizationService.lua": ["__test", "pcall(DataManager.getDataSnapshot, player)"],
    "src/server/CannonService.lua": [
        "payload.aimPosition, isWeakspot, evolutionStage",
        "__test",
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
    data_manager = (ROOT / "src/server/DataManager.lua").read_text()
    handoff_start = data_manager.find("local function handoffDeferredRewards")
    handoff_end = data_manager.find("function DataManager.loadPlayer", handoff_start)
    if handoff_start < 0 or handoff_end < 0:
        errors.append("src/server/DataManager.lua: deferred handoff boundaries missing")
    else:
        handoff = data_manager[handoff_start:handoff_end]
        migrate = handoff.find("HatchRewardMath.migrateLegacyData")
        cursor = handoff.find("local pendingCount = #data.pendingRewards")
        roll = handoff.find("RewardRollMath.roll")
        if not (0 <= migrate < cursor < roll):
            errors.append("src/server/DataManager.lua: pending migration and pity cursor must precede deferred rolls")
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
                "persistedRevision = 0",
                "local function saveSessionNow",
                'SessionActionMath.findPending(session, "save", targetRevision)',
                "function DataManager.updatePlayerAtomic",
                "function DataManager.updatePlayerForRollback",
                "function DataManager.assertMutable",
                "function DataManager.getDataSnapshot",
                "function DataManager.getCalculationData",
                "function DataManager.deferReward(userId, entitlement)",
                "local function handoffDeferredRewards(player, session)",
                "local pendingCount = #data.pendingRewards",
                "pityCursor = pendingPity",
                "local function deferBlockedRewardRoll(userId, session, reward)",
                "persistenceRequired = function()",
                "function RewardRollMath.fromReward(reward)",
                "function RewardRollMath.roll(entitlement, data, random, pityOverride)",
                'DeferredKeyPrefix = "DeferredPlayer_"',
                "DeferredVersion = 1",
                "MonetizationService.getDamageMultiplier(player, data)",
                "local function isCurrentActionBeforeRelease",
                "function TeamService.presentPetGrant",
                "local queued = DataManager.queueReward(entry.userId, reward)",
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

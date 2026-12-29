import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

REQUIRED = {
    "src/shared/GameConfig.lua": [
        "Version = 6",
        "RotationSpeed = 0.08",
        "GroupId = 0",
        '{ Type = "LayerBreaks", Value = 1 }',
        '{ Type = "LayerBreaks", Value = 3 }',
        '{ Type = "QuestClaims", Value = 1 }',
        '{ Type = "QuestClaims", Value = 3 }',
        '{ Type = "Group" }',
    ],
    "src/shared/BossMath.lua": [
        "function BossMath.isAimOnLayer(aimPosition, layerPosition, layerSize, tolerance, layerCFrame)",
        "layerCFrame:PointToObjectSpace(aimPosition)",
    ],
    "src/shared/PetCombatMath.lua": [
        "function PetCombatMath.evaluateSlotUnlock",
        "function PetCombatMath.evaluateInventorySlotUnlock",
        "slots = { unlocked = inventory.unlockedSlots }",
        "function PetCombatMath.migrateSlotProgress",
        "selected.type == \"Coins\"",
        "context.groupMember == true",
    ],
    "src/shared/HatchRewardMath.lua": [
        "function HatchRewardMath.enqueue",
        "function HatchRewardMath.acknowledge",
        "processed[reward.petUid] = nil",
    ],
    "src/shared/PetIndexMath.lua": [
        "function PetIndexMath.archiveRebirth",
        "processedRewards[rewardUid] == true",
        "snapshot.history = {}",
        "discovered = copyValue(index.discovered)",
    ],
    "src/shared/QuestMath.lua": [
        "data.totalQuestClaims = normalizeCount(data.totalQuestClaims) + 1",
    ],
    "src/shared/RemoteSchemas.lua": [
        "local slotRequirementStatus",
        "local petIndexHistoryEntry",
        "totalLayerBreaks = numberField",
        "totalQuestClaims = numberField",
        "history = { Type = \"table\", Items = petIndexHistoryEntry }",
    ],
    "src/server/DataManager.lua": [
        "PetCombatMath.migrateSlotProgress(data, QuestConfig)",
        "HatchRewardMath.enqueue(data.pendingRewards, reward)",
        "totalLayerBreaks = 0",
        "totalQuestClaims = 0",
    ],
    "src/server/HatchPoolService.lua": [
        "HatchRewardMath.enqueue(data.pendingRewards, reward)",
        "HatchRewardMath.acknowledge(data, reward)",
        "reward.skipReveal = true",
        "data.totalLayerBreaks += 1",
        "boss.basePivot = model:GetPivot()",
        "layerCFrame = layerPart.CFrame",
        "RunService.Heartbeat:Connect(rotateBoss)",
        "local entryOk, entryErr = pcall(function()",
    ],
    "src/server/PetIndexService.lua": [
        "reward.petUid",
        "if result.ok and not result.duplicate then",
    ],
    "src/server/RebirthService.lua": [
        "PetIndexMath.archiveRebirth(current, os.time(), EggTiers, PetIndexConfig)",
    ],
    "src/server/TeamService.lua": [
        "player:IsInGroup(groupId)",
        "function TeamService.isNearMarketplace(player)",
        "PetCombatMath.evaluateSlotUnlock(current, payload.slotIndex, GameConfig, groupContext)",
        "totalLayerBreaks = data.totalLayerBreaks",
        "totalQuestClaims = data.totalQuestClaims",
    ],
    "src/server/PetCombatService.lua": [
        "targetPosition = (target.layerCFrame * CFrame.new(targetOffset)).Position",
    ],
    "src/server/CannonService.lua": [
        "if not TeamService.isNearMarketplace(player) then",
        "target.layerCFrame",
        "local currentLevel = tonumber(current.cannon[key]) or 0",
        "if (tonumber(current.coins) or 0) < cost then",
    ],
    "src/client/InventoryClient.lua": [
        "PetCombatMath.evaluateInventorySlotUnlock(latestInventory, slotIndex, GameConfig)",
        "PetCombatMath.evaluateInventorySlotUnlock(inventory, slotIndex, GameConfig)",
    ],
    "src/client/PetIndexClient.lua": [
        "local function renderRebirthHistory()",
        "latestHistoryLookup[history.rebirth] = history",
        "NICHT AUFGEZEICHNET",
    ],
    "scripts/standalone-tests.lua": [
        "HatchRewardMathSpec.run(HatchRewardMath)",
    ],
    "tests/init.server.lua": [
        "HatchRewardMathSpec.run(HatchRewardMath)",
    ],
    "contracts/remotes_and_schemas.md": [
        "# Remotes und DataStore-Schema v6",
        "totalLayerBreaks = number",
        "totalQuestClaims = number",
        "history = {",
    ],
    "docs/gdd_completion_v1.md": [
        "GroupId = 0",
        "Store-IDs sind 0",
        "Audio-Raumplanung",
        "Nicht durch Linux-Tests ersetzbar",
    ],
}

FORBIDDEN = {
    "src/client/PetIndexClient.lua": [
        "renderRebirthPlaceholder",
        "DEAKTIVER DATEN-PLATZHALTER",
        "· BALD",
    ],
    "src/server/HatchPoolService.lua": [
        "data.pendingRewards = {}",
    ],
}


def check_text(relative: str, snippets: list[str], forbidden: list[str]) -> list[str]:
    path = ROOT / relative
    if not path.is_file():
        return [f"missing file: {relative}"]
    text = path.read_text()
    errors = [f"{relative}: missing {snippet!r}" for snippet in snippets if snippet not in text]
    errors.extend(f"{relative}: forbidden {snippet!r}" for snippet in forbidden if snippet in text)
    return errors


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = []
    for relative, snippets in REQUIRED.items():
        errors.extend(check_text(relative, snippets, FORBIDDEN.get(relative, [])))
    built = False
    if args.place:
        if not args.place.is_file():
            errors.append(f"missing place: {args.place}")
        else:
            place = args.place.read_text(errors="replace")
            for snippet in ("HatchRewardMath", "renderRebirthHistory", "totalLayerBreaks", "basePivot"):
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
            for snippet in ("TempGrantCoins", "renderRebirthPlaceholder"):
                if snippet in place:
                    errors.append(f"built place contains forbidden {snippet!r}")
            built = not errors
    if errors:
        for error in errors:
            print(f"GDD_COMPLETION_ERROR {error}")
        return 1
    print(
        "GDD_COMPLETION_OK version=6 slot_alternatives=true reward_outbox=true "
        f"history=true rotation=true marketplace_guards=true built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())

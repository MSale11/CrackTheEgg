import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

REQUIRED = {
    "src/shared/GameConfig.lua": [
        "Version = 7",
        "RotationSpeed = math.rad(25)",
        "Combo = {",
        "DamagePerCombo = 0.125",
        "GroupId = 153704805",
        "Recycle = 135",
        "Position = { X = -42.43, Y = 0, Z = 67.43 }",
        '{ Type = "Coins", Value = 250 }',
        '{ Type = "Coins", Value = 750 }',
        '{ Type = "QuestClaims", Value = 1 }',
        '{ Type = "QuestClaims", Value = 3 }',
        '{ Type = "Group" }',
    ],
    "src/shared/StationLayoutMath.lua": [
        '{ Id = "Recycle", Config = "RecycleStation", Width = 14, Depth = 10',
    ],
    "src/shared/InterfaceShellMath.lua": [
        '{ Id = "Turret", Label = "TURRET" }',
        '{ Id = "PetSlots", Label = "PET SLOTS" }',
    ],
    "src/server/RecycleService.lua": [
        "return isNearRoot(player, TeamService.getRecyclePrompt(), GameConfig.RecycleStation.PromptDistance)",
    ],
    "src/client/PetItemClient.lua": [
        'createPanel("RecycleStationUI", "RECYCLING STATION", 56)',
    ],
    "docs/owner_checklist_v1.md": [
        "GroupId",
        "StoreId",
        "Mix-Vorschlag",
        "Was du nicht vorbereiten musst",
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
        "coinCost = coinCost",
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
        "model:SetAttribute(\"ComboSpeedMult\", publishedMultiplier)",
        "ComboMath.canBenefitFromDamage(automatic, applyTeamTraits)",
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
        "BossMath.getPetTargetOffset(slotIndex, target.layerSize, GameConfig.PetCombat)",
    ],
    "src/server/CannonService.lua": [
        "if not TeamService.isNearMarketplace(player) then",
        "target.layerCFrame",
        "local currentLevel = tonumber(current.cannon[key]) or 0",
        "if (tonumber(current.coins) or 0) < cost then",
    ],
    "src/client/MarketplaceClient.lua": [
        "evaluation.coinCost",
        "Free progression · Alternative met",
    ],
    "src/client/InventoryClient.lua": [
        "PetCombatMath.evaluateInventorySlotUnlock(latestInventory, slotIndex, GameConfig)",
        "PetCombatMath.evaluateInventorySlotUnlock(inventory, slotIndex, GameConfig)",
        "PetCombatMath.getSlotUnlockText(slotIndex, GameConfig)",
        "unlockTextConstraint.MinTextSize = 10",
    ],
    "src/client/PetIndexClient.lua": [
        "local function renderRebirthHistory()",
        "latestHistoryLookup[history.rebirth] = history",
        "for tabIndex = 1, RebirthConfig.MaxRebirths + 1 do",
        "NOT RECORDED",
        "Rebirth Milestones: Quests",
    ],
    "src/client/QuestClient.lua": [
        "local function renderRebirthMilestones()",
        "Remotes.waitFor(\"RequestPetIndex\")",
        "Remotes.waitFor(\"ClaimPetIndexReward\")",
        "REBIRTH MILESTONES · CLAIM AGAIN AFTER REBIRTH",
        "local tabCount = #InterfaceShellMath.QuestTabs",
    ],
    "tests/PetCombatMath.spec.lua": [
        "function tests.layerBreaksNoLongerUnlockEarlySlots()",
        "function tests.slotProgressTextShowsOnlyCoinsForEarlySlots()",
        'assertEqual(PetCombatMath.getSlotUnlockText(2, GameConfig), "250 Coins")',
        'assertEqual(PetCombatMath.getSlotUnlockText(3, GameConfig), "750 Coins")',
    ],
    "scripts/standalone-tests.lua": [
        "HatchRewardMathSpec.run(HatchRewardMath)",
    ],
    "tests/init.server.lua": [
        "HatchRewardMathSpec.run(HatchRewardMath)",
    ],
    "contracts/remotes_and_schemas.md": [
        "# Remotes und DataStore-Schema v7",
        "totalLayerBreaks = number",
        "totalQuestClaims = number",
        "comboTimeRemaining = number",
        "history = {",
    ],
    "docs/gdd_completion_v1.md": [
        "GroupId = 153704805",
        "Store-IDs sind 0",
        "Audio-Raumplanung",
        "Nicht durch Linux-Tests ersetzbar",
    ],
}

FORBIDDEN = {
    "src/shared/GameConfig.lua": [
        "MarketplaceDistance = 16",
        "GroupId = 0",
        '{ Type = "LayerBreaks", Value = 1 }',
        '{ Type = "LayerBreaks", Value = 3 }',
    ],
    "tests/PetCombatMath.spec.lua": [
        "250 Coins or 1 Layer-Break",
        "750 Coins or 3 Layer-Breaks",
        "function tests.layerBreakAlternativesReplaceCoinCostsAndFreeProgressWins()",
    ],
    "src/shared/InterfaceShellMath.lua": [
        '{ Id = "Recycle", Label = "RECYCLE" }',
        'Label = "PET-SOCKEL"',
    ],
    "src/server/RecycleService.lua": [
        "getMarketplacePrompt",
        "MarketplaceDistance",
    ],
    "src/client/MarketplaceClient.lua": [
        "PetItemClient",
        "Tab_Recycle",
        'tab == "Recycle"',
        "Cost: 0 Coins",
        "Confirm free progression · 0 Coins",
    ],
    "src/client/InventoryClient.lua": [
        "evaluation.cost or 0",
    ],
    "src/client/PetItemClient.lua": [
        "MARKTPLATZ · RECYCLING",
    ],
    "src/client/PetIndexClient.lua": [
        "renderRebirthPlaceholder",
        "DEAKTIVER DATEN-PLATZHALTER",
        "· BALD",
        "NICHT AUFGEZEICHNET",
        "REBIRTH-MEILENSTEINE",
        "Sammlung %d / %d",
        "local function renderMilestones()",
        "ClaimPetIndexReward",
        "button.Text = \"REBIRTH\"",
        "RebirthConfig.MaxRebirths + 2",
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


def check_recycle_model() -> list[str]:
    relative = "assets/runtime/RecycleStation.model.json"
    path = ROOT / relative
    if not path.is_file():
        return [f"missing file: {relative}"]
    try:
        model = json.loads(path.read_text())
        base = next(child for child in model["Children"] if child.get("Name") == "RecycleStationBase")
        frame = base["Properties"]["CFrame"]
    except (KeyError, StopIteration, json.JSONDecodeError) as error:
        return [f"{relative}: invalid RecycleStationBase: {error}"]
    expected = (-42.43, 0.3, 67.43)
    if len(frame) < 3 or any(abs(frame[index] - value) > 0.011 for index, value in enumerate(expected)):
        return [f"{relative}: expected base position {expected}, got {frame[:3]}"]
    return []


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = []
    for relative, snippets in REQUIRED.items():
        errors.extend(check_text(relative, snippets, FORBIDDEN.get(relative, [])))
    errors.extend(check_recycle_model())
    built = False
    if args.place:
        if not args.place.is_file():
            errors.append(f"missing place: {args.place}")
        else:
            place = args.place.read_text(errors="replace")
            for snippet in (
                "HatchRewardMath",
                "renderRebirthMilestones",
                "renderRebirthHistory",
                "MaxRebirths + 1",
                "ClaimPetIndexReward",
                "totalLayerBreaks",
                "basePivot",
                "ComboSpeedMult",
                "getPetTargetOffset",
                "comboTimeRemaining",
                "Recycle = 135",
                "GroupId = 153704805",
                '{ Type = "Coins", Value = 250 }',
                '{ Type = "Coins", Value = 750 }',
                "Position = { X = -42.43, Y = 0, Z = 67.43 }",
                "RECYCLING STATION",
            ):
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
            for snippet in (
                "TempGrantCoins",
                "renderRebirthPlaceholder",
                "Tab_Recycle",
                "MARKTPLATZ · RECYCLING",
                "MarketplaceDistance = 16",
                "GroupId = 0",
                '{ Type = "LayerBreaks", Value = 1 }',
                '{ Type = "LayerBreaks", Value = 3 }',
                "RebirthConfig.MaxRebirths + 2",
                "local function renderMilestones()",
                "Cost: 0 Coins",
                "evaluation.cost or 0",
            ):
                if snippet in place:
                    errors.append(f"built place contains forbidden {snippet!r}")
            built = not errors
    if errors:
        for error in errors:
            print(f"GDD_COMPLETION_ERROR {error}")
        return 1
    print(
        "GDD_COMPLETION_OK version=7 early_slots_coins_only=true slot_alternatives=true reward_outbox=true "
        "history=true rotation=true marketplace_guards=true group_configured=true recycle_ring=true marketplace_tabs=2 "
        f"built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())

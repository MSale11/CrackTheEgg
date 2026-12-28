#!/usr/bin/env python3
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]


def read(relative: str) -> str:
    return (ROOT / relative).read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise AssertionError(message)


def main() -> None:
    direct = {
        "FireCannon": "src/server/CannonService.lua",
        "SubmitEgg": "src/server/HatchPoolService.lua",
        "UpgradeCannon": "src/server/CannonService.lua",
        "AutoEquipBest": "src/server/HatchPoolService.lua",
        "RequestState": "src/server/HatchPoolService.lua",
        "RequestRebirthStatus": "src/server/RebirthService.lua",
        "Rebirth": "src/server/RebirthService.lua",
        "RequestPetIndex": "src/server/PetIndexService.lua",
        "ClaimPetIndexReward": "src/server/PetIndexService.lua",
        "RequestLeaderboards": "src/server/LeaderboardService.lua",
        "FusePets": "src/server/FusionService.lua",
        "RequestMonetizationCatalog": "src/server/MonetizationService.lua",
        "PromptMonetizationPurchase": "src/server/MonetizationService.lua",
        "RefreshMonetization": "src/server/MonetizationService.lua",
    }
    sources = {path: read(path) for path in set(direct.values())}
    for name, path in direct.items():
        pattern = rf'Remotes\.validateRequest\(player,\s*payload,\s*"{re.escape(name)}"\)'
        require(re.search(pattern, sources[path]) is not None, f"Missing validateRequest for {name} in {path}")

    team = read("src/server/TeamService.lua")
    require("Remotes.validateRequest(player, payload, name)" in team, "Team remote wrapper bypasses validateRequest")
    for name in ("ToggleTurretSeat", "EquipPet", "UnequipPet", "UnlockSlot", "RequestInventory"):
        require(f'"{name}"' in team, f"Team remote {name} is not registered")

    remotes = read("src/shared/Remotes.lua")
    require("RemoteMath.validatePayload(payload, definition, typeof)" in remotes, "Strict payload validator is not wired")
    require("ArrayTypes = { petUids = \"string\" }" in remotes, "FusePets array element type is missing")
    require("MaxItems = { petUids = 3 }" in remotes, "FusePets array bound is missing")
    require("RateLimit = { RefillPerSecond = 30, Burst = 60 }" in remotes, "FireCannon rate limit is missing")
    require("RateLimit = { RefillPerSecond = 4, Burst = 8 }" in remotes, "Turret rate limit is missing")
    require("RateLimit = { RefillPerSecond = 2, Burst = 4 }" in remotes, "Rebirth status rate limit is missing")
    require("RateLimit = { RefillPerSecond = 1, Burst = 2 }" in remotes, "Monetization refresh rate limit is missing")
    require("game:GetService(\"Players\").PlayerRemoving:Connect" in remotes, "Rate-limit cleanup is missing")

    cannon = read("src/server/CannonService.lua")
    require("CannonMath.applyUpgrade(current, payload.upgrade, CannonConfig)" in cannon, "Cannon upgrade is not atomic")
    require("if automatic then" in cannon, "Automatic fire must not consume the client rate bucket")

    require("RemoteMath.beginRequest(seatInFlight, userId)" in team, "Turret in-flight begin is missing")
    require("RemoteMath.endRequest(seatInFlight, userId)" in team, "Turret in-flight cleanup is missing")
    require("pcall(toggleSeatInternal, player)" in team, "Turret lock is not released on errors")

    data_manager = read("src/server/DataManager.lua")
    require("DataStoreMath.tryBeginSave(session, allowClosing)" in data_manager, "Save queue lock is missing")
    require("DataStoreMath.recordMutation(session)" in data_manager, "Save revision mutation tracking is missing")
    require("DataStoreMath.completeSave(session, revision, true)" in data_manager, "Save revision completion is missing")
    require("saveSession(userId, session, true)" in data_manager, "Release does not use the serialized save path")

    turret_math = read("src/shared/TurretMath.lua")
    require('return nil, "InvalidDistance"' in turret_math, "Non-finite turret distance is not rejected")

    print("SPRINT8_STATIC_OK inbound=19 strict_payload=true rate_limits=true atomic_upgrade=true seat_lock=true save_queue=true")


if __name__ == "__main__":
    try:
        main()
    except (AssertionError, FileNotFoundError) as error:
        print(f"SPRINT8_STATIC_FAILED {error}", file=sys.stderr)
        sys.exit(1)

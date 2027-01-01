import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

REQUIRED = {
    "src/shared/GameConfig.lua": [
        "RotationSpeed = math.rad(25)",
        "ResetSeconds = 3",
        "SpinPerCombo = 0.08",
        "DamagePerCombo = 0.125",
        "MaxMultiplier = 3.5",
        "HighSpeedThreshold = 2",
        "TrailSpeedThreshold = 1.2",
        'RotationSoundId = "rbxassetid://141268701"',
        'PowerDownSoundId = "rbxassetid://162611968"',
        "TargetLowerThird = {",
    ],
    "src/shared/ComboMath.lua": [
        "function ComboMath.smoothMultiplier",
        "return math.lerp(safeCurrent, safeTarget, alpha)",
        "function ComboMath.canBuildCombo",
        "function ComboMath.canBenefitFromDamage",
        "function ComboMath.getHighestActiveCombo",
        "function ComboMath.isTrailSpeed",
    ],
    "src/shared/BossMath.lua": [
        "function BossMath.getPetTargetOffset",
        "math.clamp(centerY + math.sin(angle) * spreadY, 1 / 6, 0.5)",
    ],
    "src/server/HatchPoolService.lua": [
        "local ComboMath = require(Shared.ComboMath)",
        'model:SetAttribute("ComboSpeedMult", publishedMultiplier)',
        "ComboMath.canBuildCombo(automatic, isWeakspot, applyTeamTraits)",
        "ComboMath.canBenefitFromDamage(automatic, applyTeamTraits)",
        "ComboMath.getHighestActiveCombo(boss.combos, now, comboConfig)",
        'emitter.Name = "ComboSpeedTrails"',
        "ComboMath.isTrailSpeed",
        "SpeedSegment",
        "combos = {}",
        "RunService.Heartbeat:Connect(rotateBoss)",
    ],
    "src/server/CannonService.lua": [
        "local isWeakspot = weakspotIndex ~= nil",
        "HatchPoolService.getWeakspotHit",
        "payload.aimPosition, automatic",
    ],
    "src/server/PetCombatService.lua": [
        "BossMath.getPetTargetOffset(slotIndex, target.layerSize, GameConfig.PetCombat)",
    ],
    "src/client/TurretClient.lua": [
        "ComboHudClient.init()",
        "ComboHudClient.renderState(state)",
        "function TurretClient.updateCombo(combo, dmgMult, spinMult, timeLeft, maxTime)",
        "rotationSound.PlaybackSpeed = ComboMath.getPlaybackSpeed",
        "powerDownSound:Play()",
        "updateComboAudio()",
    ],
    "src/client/ComboHudClient.lua": [
        'comboGui.Name = "ComboHudGui"',
        'comboPanel.Name = "ComboBar"',
        'statsLabel.Name = "StatsLabel"',
        'comboTimerFill.Name = "TimerFill"',
        "RunService.RenderStepped:Connect",
        "function ComboHudClient.updateCombo(combo, dmgMult, spinMult, timeLeft, maxTime)",
    ],
    "src/shared/RemoteSchemas.lua": [
        "combo = { Type = \"number\", Integer = true, Min = 0 }",
        "lobbyCombo = { Type = \"number\", Integer = true, Min = 0 }",
        "comboDamageMultiplier = { Type = \"number\", Min = 1, Max = 3.5 }",
        "comboSpinMultiplier = { Type = \"number\", Min = 1, Max = 3.5 }",
        "comboTimeRemaining = { Type = \"number\", Min = 0 }",
    ],
    "contracts/remotes_and_schemas.md": [
        "combo = number",
        "lobbyCombo = number",
        "comboDamageMultiplier = number",
        "comboSpinMultiplier = number",
        "comboTimeRemaining = number",
    ],
    "scripts/standalone-tests.lua": [
        "ComboMathSpec.run(ComboMath, GameConfig)",
    ],
    "tests/init.server.lua": [
        "ComboMathSpec.run(ComboMath, GameConfig)",
    ],
}

FORBIDDEN = {
    "src/shared/GameConfig.lua": [
        "RotationSpeed = 0.08",
        'RotationSoundId = ""',
        'PowerDownSoundId = ""',
        "9112795295",
        "9117870273",
    ],
    "src/client/TurretClient.lua": [
        'SoundId = "rbxassetid://',
    ],
}


def check_text(relative: str) -> list[str]:
    path = ROOT / relative
    if not path.is_file():
        return [f"missing file: {relative}"]
    text = path.read_text()
    errors = [f"{relative}: missing {snippet!r}" for snippet in REQUIRED.get(relative, []) if snippet not in text]
    errors.extend(f"{relative}: forbidden {snippet!r}" for snippet in FORBIDDEN.get(relative, []) if snippet in text)
    return errors


def check_server_scope() -> list[str]:
    text = (ROOT / "src/server/HatchPoolService.lua").read_text()
    errors = []
    if text.count("RunService.Heartbeat:Connect(rotateBoss)") != 1:
        errors.append("HatchPoolService must own exactly one rotateBoss Heartbeat")
    start = text.find("function HatchPoolService.recordPetShot")
    end = text.find("local function countCyclePets", start)
    if start < 0 or end < 0:
        errors.append("recordPetShot boundary missing")
    else:
        pet_shot = text[start:end]
        for snippet in ("ComboMath", "comboDamageMultiplier", "ComboMath.getDamageMultiplier"):
            if snippet in pet_shot:
                errors.append(f"recordPetShot must not use combo damage: {snippet}")
    rotate_start = text.find("local function rotateBoss")
    rotate_end = text.find("function HatchPoolService.startCycle", rotate_start)
    if rotate_start < 0 or rotate_end < 0:
        errors.append("rotateBoss boundary missing")
    elif text[rotate_start:rotate_end].count("model:PivotTo") != 1:
        errors.append("rotateBoss must retain exactly one model PivotTo")
    return errors


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = []
    for relative in REQUIRED:
        errors.extend(check_text(relative))
    for relative in FORBIDDEN:
        if relative not in REQUIRED:
            errors.extend(check_text(relative))
    errors.extend(check_server_scope())
    built = False
    if args.place:
        if not args.place.is_file():
            errors.append(f"missing place: {args.place}")
        else:
            place = args.place.read_text(errors="replace")
            for snippet in (
                "ComboMath",
                "ComboSpeedMult",
                "ComboSpeedTrails",
                "ComboHudGui",
                "ComboBar",
                "StatsLabel",
                "TimerFill",
                "getPetTargetOffset",
                "comboTimeRemaining",
                "RotationSoundId",
                "rbxassetid://141268701",
                "rbxassetid://162611968",
            ):
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
            built = not errors
    if errors:
        for error in errors:
            print(f"COMBO_ROTATION_ERROR {error}")
        return 1
    print(
        "COMBO_ROTATION_OK base_deg=25 spin_step=0.08 damage_step=0.125 "
        f"cap=3.5 reset=3 manual_only=true pet_lower_third=true audio_ids=approved_non_pse built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

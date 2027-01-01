import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

REQUIRED = {
    "src/client/JoinIntroClient.lua": [
        "local renderBound = false",
        "if not renderBound then",
        "renderBound = false",
        "RunService:UnbindFromRenderStep(renderName)",
        "renderBound = true",
        "local characterPresent = false",
        "characterPresent = player.Character ~= nil",
        "if not characterPresent then",
        "characterPresent = true",
    ],
    "src/server/AssetFactory.lua": [
        "local TweenLifecycle = require(Shared.TweenLifecycle)",
        "mesh.TextureContent = Content.fromUri(variantDefinition.ColorMap)",
        "TweenLifecycle.cancelAll(tweens)",
        "TweenLifecycle.track(tweens, tween, onComplete, Enum.PlaybackState.Completed)",
        "trackWeakspotTween(visual, sizeTween, onSizeTweenComplete)",
        "trackArmorTween(plate, scaleTween, onScaleTweenComplete)",
    ],
    "src/server/EffectPoolService.lua": [
        "local TweenLifecycle = require(Shared.TweenLifecycle)",
        "entry.Tweens = {}",
        "TweenLifecycle.cancelAll(tweens)",
        "TweenLifecycle.track(entry.Tweens, tween, nil, Enum.PlaybackState.Completed)",
    ],
    "src/server/TeamService.lua": [
        "seat.CanTouch = false",
        "prompt.ClickablePrompt = true",
        "station.seat:Sit(humanoid)",
    ],
    "src/client/ComboHudClient.lua": [
        "TweenLifecycle.track(comboTweens",
        "Enum.PlaybackState.Completed",
        'shape.Name = "SparkleRay_" .. rayIndex',
        "shape.BackgroundTransparency = 0.15",
    ],
    "src/client/HudShellClient.lua": [
        "navigationPanel.AnchorPoint = Vector2.new(0, 0.5)",
        "navigationPanel.Position = UDim2.new(0, navigation.HorizontalMargin, 0, centerY)",
    ],
    "src/client/UIStyleClient.lua": [
        "closeButton.Position = UDim2.new(1, -8, 0, InterfaceShellMath.PanelViewport.CloseButtonInset)",
        "InterfaceShellMath.getPanelCenterOffset(",
        'screen:GetPropertyChangedSignal("AbsolutePosition"):Connect(fit)',
    ],
    "src/client/InventoryClient.lua": [
        "InterfaceShellMath.formatInventorySummary(inventory, availableSlots)",
    ],
    "src/shared/InterfaceShellMath.lua": [
        "CloseButtonInset = 8",
        "function InterfaceShellMath.getPanelCenterOffset",
        "return width / 2, height / 2 + InterfaceShellMath.PanelViewport.CenterOffsetY",
        "function InterfaceShellMath.getNavigationLayout",
        "function InterfaceShellMath.formatInventorySummary",
        "Slots free: %d/%d | base unlocked: %d/%d",
    ],
    "src/shared/TweenLifecycle.lua": [
        "function TweenLifecycle.track",
        "connection:Disconnect()",
        "removeIdentity(tweens, tween)",
        "tween:Destroy()",
        "function TweenLifecycle.cancel",
        "function TweenLifecycle.cancelAll",
    ],
    "tests/TweenLifecycle.spec.lua": [
        "function tests.naturalCompletionDisposesAndCallsBackExactlyOnce()",
        "function tests.cancelledPlaybackDisposesWithoutCompletionCallback()",
        "function tests.cancelDisconnectsBeforeCancellationAndIsIdempotent()",
        "function tests.cancelAllClearsCapturedListWithoutSkipping()",
        "function tests.staleCompletionCannotRemoveReplacementOrReleaseOwner()",
        "function tests.naturalCallbackCanStartNestedTweenAfterOldDisposal()",
    ],
    "tests/InterfaceShellMath.spec.lua": [
        "function tests.closeButtonStaysInsidePanelForReproducedBagGeometry()",
        "local centerY = screenY + offsetY + guiInsetY",
        "verifyBounds(300, -58, 58, 40, 280)",
        "assertNavigationBounds(899, 299)",
        "assertEqual(centerY, 350 / 2)",
        "assertEqual(centerY, 599 * 0.40)",
        "assertEqual(centerY, 768 * 0.43)",
        "function tests.inventorySummaryDistinguishesFreeUsableAndBaseSlots()",
    ],
    "tests/init.server.lua": ["TweenLifecycleSpec.run(TweenLifecycle)"],
    "scripts/standalone-tests.lua": ["TweenLifecycleSpec.run(TweenLifecycle)"],
}

FORBIDDEN = {
    "src/client/JoinIntroClient.lua": ["RunService:IsBound"],
    "src/server/AssetFactory.lua": [
        "CreateSurfaceAppearanceAsync",
        "surfaceAppearanceFromAsset",
        "sizeTween.Completed:Connect",
        "scaleTween.Completed:Connect",
    ],
    "src/server/EffectPoolService.lua": ["table.insert(entry.Tweens, tween)"],
    "src/client/ComboHudClient.lua": [
        "SparkleGlyph",
        'glyph.Text = "✦"',
        "tween.Completed:Connect",
    ],
    "src/client/UIStyleClient.lua": ["closeButton.Position = UDim2.new(1, -8, 0, -22)"],
    "src/shared/InterfaceShellMath.lua": [
        "width / 2 - finiteOrZero(screenX)",
        "CenterOffsetY - finiteOrZero(screenY)",
    ],
    "src/client/InventoryClient.lua": ["%d free Slots", "%d/%d free"],
}

BUILT_REQUIRED = (
    "local renderBound = false",
    "renderBound = true",
    "characterPresent = player.Character ~= nil",
    "mesh.TextureContent = Content.fromUri(variantDefinition.ColorMap)",
    "function TweenLifecycle.track",
    "function TweenLifecycle.cancelAll",
    "TweenLifecycle.track(comboTweens",
    "TweenLifecycle.track(entry.Tweens, tween, nil, Enum.PlaybackState.Completed)",
    "seat.CanTouch = false",
    "prompt.ClickablePrompt = true",
    "station.seat:Sit(humanoid)",
    "SparkleRay_",
    "CloseButtonInset = 8",
    "function InterfaceShellMath.getPanelCenterOffset",
    "return width / 2, height / 2 + InterfaceShellMath.PanelViewport.CenterOffsetY",
    "function InterfaceShellMath.getNavigationLayout",
    "navigationPanel.AnchorPoint = Vector2.new(0, 0.5)",
    "navigationPanel.Position = UDim2.new(0, navigation.HorizontalMargin, 0, centerY)",
    "function InterfaceShellMath.formatInventorySummary",
    "TweenLifecycleSpec.run(TweenLifecycle)",
)

BUILT_FORBIDDEN = (
    "RunService:IsBound",
    "CreateSurfaceAppearanceAsync",
    "surfaceAppearanceFromAsset",
    "SparkleGlyph",
    "sizeTween.Completed:Connect",
    "scaleTween.Completed:Connect",
    "width / 2 - finiteOrZero(screenX)",
    "CenterOffsetY - finiteOrZero(screenY)",
)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = []
    for relative in sorted(set(REQUIRED) | set(FORBIDDEN)):
        path = ROOT / relative
        if not path.is_file():
            errors.append(f"missing source: {relative}")
            continue
        text = path.read_text()
        for snippet in REQUIRED.get(relative, []):
            if snippet not in text:
                errors.append(f"{relative}: missing {snippet!r}")
        for snippet in FORBIDDEN.get(relative, []):
            if snippet in text:
                errors.append(f"{relative}: forbidden {snippet!r}")
    built = args.place is not None
    if built:
        if not args.place.is_file():
            errors.append(f"missing place: {args.place}")
        else:
            place = args.place.read_text(errors="replace")
            for snippet in BUILT_REQUIRED:
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
            for snippet in BUILT_FORBIDDEN:
                if snippet in place:
                    errors.append(f"built place retains forbidden {snippet!r}")
    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1
    print(f"LIVE_QA_FIXES_OK intro=true direct_uri=true manual_seat=true tween_cleanup=true ui=true built={str(built).lower()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

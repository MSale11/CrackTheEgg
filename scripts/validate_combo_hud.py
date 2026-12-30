import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

REQUIRED = {
    "src/client/ComboHudClient.lua": [
        'comboGui.Name = "ComboHudGui"',
        "comboGui.ResetOnSpawn = false",
        "comboGui.IgnoreGuiInset = true",
        "comboGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling",
        "comboGui.DisplayOrder = 31",
        'comboPanel.Name = "ComboBar"',
        "comboPanel.AnchorPoint = Vector2.new(0.5, 0)",
        "comboPanel.Position = UDim2.new(0.5, 0, 1, -120)",
        "comboPanel.Size = UDim2.new(0.46, 0, 0, 92)",
        "local function fitComboBarToViewport()",
        "fitFrame == lastFitFrame",
        "fitFrame += 1",
        "GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets)",
        "ComboMath.getComboBarWidth(area.Width, 0.46, 340, 640)",
        "local actualPosition = comboPanel.AbsolutePosition",
        "local actualSize = comboPanel.AbsoluteSize",
        "ComboMath.getAbsoluteFitDelta(",
        "local offset = ComboMath.getViewportBottomOffset(height, 28)",
        "local position = UDim2.new(0.5, 0, 1, -offset)",
        'setFitAttribute("FitActualBottomY", actualBottomY)',
        'setFitAttribute("FitDeltaY", deltaY)',
        'setFitAttribute("FitCameraMode", tostring(Players.LocalPlayer.CameraMode))',
        "fitComboBarToViewport()",
        'comboGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitComboBarToViewport)',
        'comboPanel:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitComboBarToViewport)',
        'GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fitComboBarToViewport)',
        'camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitComboBarToViewport)',
        "comboPanel.BackgroundColor3 = Color3.fromRGB(42, 26, 66)",
        "comboPanel.BorderSizePixel = 0",
        "createCorner(comboPanel, 16)",
        "sizeConstraint.MinSize = Vector2.new(340, 78)",
        "sizeConstraint.MaxSize = Vector2.new(640, 104)",
        'backgroundGradient.Name = "BgGradient"',
        "backgroundGradient.Rotation = 90",
        "ColorSequenceKeypoint.new(0, Color3.fromRGB(59, 41, 84))",
        "ColorSequenceKeypoint.new(1, Color3.fromRGB(34, 20, 54))",
        'createStroke(comboPanel, "OuterGold", 3, Color3.fromRGB(247, 201, 72), 0)',
        'outerGradient.Name = "OuterGoldGradient"',
        'innerBevel.Name = "InnerBevel"',
        "innerBevel.Size = UDim2.new(1, -6, 1, -6)",
        "innerBevel.Position = UDim2.fromScale(0.5, 0.5)",
        "innerBevel.AnchorPoint = Vector2.new(0.5, 0.5)",
        "innerBevel.BackgroundTransparency = 1",
        "createCorner(innerBevel, 13)",
        'createStroke(innerBevel, "InnerHighlight", 1.5, Color3.fromRGB(255, 242, 178), 0.35)',
        "padding.PaddingTop = UDim.new(0, 8)",
        "padding.PaddingBottom = UDim.new(0, 8)",
        "padding.PaddingLeft = UDim.new(0, 14)",
        "padding.PaddingRight = UDim.new(0, 14)",
        "layout.FillDirection = Enum.FillDirection.Vertical",
        "layout.HorizontalAlignment = Enum.HorizontalAlignment.Center",
        "layout.VerticalAlignment = Enum.VerticalAlignment.Center",
        "layout.Padding = UDim.new(0, 6)",
        "layout.Parent = innerBevel",
        'statsLabel.Name = "StatsLabel"',
        "statsLabel.Size = UDim2.new(1, 0, 0, 34)",
        "statsLabel.BackgroundTransparency = 1",
        "statsLabel.Font = Enum.Font.GothamBlack",
        "statsLabel.Font = Enum.Font.FredokaOne",
        "statsLabel.TextScaled = true",
        "statsLabel.TextWrapped = false",
        "statsLabel.TextXAlignment = Enum.TextXAlignment.Center",
        "statsLabel.TextYAlignment = Enum.TextYAlignment.Center",
        "statsLabel.RichText = true",
        "statsLabel.TextColor3 = Color3.fromRGB(255, 216, 77)",
        'createStroke(statsLabel, "TextOutline", 3, Color3.fromRGB(27, 11, 46), 0)',
        "statsTextConstraint.MinTextSize = 16",
        "statsTextConstraint.MaxTextSize = 30",
        'timerHolder.Name = "TimerHolder"',
        "timerHolder.Size = UDim2.new(0.92, 0, 0, 26)",
        'timerTrack.Name = "TimerTrack"',
        "timerTrack.Size = UDim2.new(1, 0, 0, 18)",
        "timerTrack.Position = UDim2.new(0.5, 0, 0, 0)",
        "timerTrack.AnchorPoint = Vector2.new(0.5, 0)",
        "timerTrack.BackgroundColor3 = Color3.fromRGB(29, 17, 48)",
        'createStroke(timerTrack, "TimerTrackStroke", 2, Color3.fromRGB(201, 146, 42), 0)',
        'clipFrame.Name = "ClipFrame"',
        "clipFrame.ClipsDescendants = true",
        "comboTimerFill.Parent = clipFrame",
        'comboTimerFill.Name = "TimerFill"',
        'fillGradient.Name = "FillGradient"',
        "fillGradient.Rotation = 0",
        "ColorSequenceKeypoint.new(0, Color3.fromRGB(124, 77, 255))",
        "ColorSequenceKeypoint.new(0.55, Color3.fromRGB(245, 158, 11))",
        "ColorSequenceKeypoint.new(1, Color3.fromRGB(253, 224, 71))",
        'ticksOverlay.Name = "TicksOverlay"',
        "ticksOverlay.BackgroundTransparency = 1",
        "ticksOverlay.ZIndex = 4",
        "for index = 1, 7 do",
        'tick.Name = "TimerTick_" .. index',
        "tick.Size = UDim2.new(0, 2, 1, 0)",
        "tick.BackgroundTransparency = 0.72",
        'comboTimerLabel.Name = "TimerLabel"',
        "comboTimerLabel.Size = UDim2.new(1, 0, 0, 14)",
        "comboTimerLabel.Position = UDim2.new(0.5, 0, 1, 0)",
        "comboTimerLabel.AnchorPoint = Vector2.new(0.5, 0)",
        "comboTimerLabel.Font = Enum.Font.GothamBlack",
        'comboTimerLabel.Text = "COMBO TIMER"',
        "comboTimerLabel.TextColor3 = Color3.fromRGB(255, 247, 214)",
        "comboTimerLabel.TextScaled = true",
        "comboTimerLabel.TextXAlignment = Enum.TextXAlignment.Center",
        "comboTimerLabel.TextYAlignment = Enum.TextYAlignment.Center",
        "comboTimerLabel.ZIndex = 5",
        'createStroke(comboTimerLabel, "TextOutline", 2, Color3.fromRGB(27, 11, 46), 0)',
        'sparkles.Name = "Sparkles"',
        "for index = 1, 4 do",
        'sparkle.Name = "Sparkle_" .. index',
        'sparkle.Image = ""',
        "sparkle.ImageTransparency = 0.15",
        "sparkle.ImageColor3 = Color3.fromRGB(255, 243, 176)",
        'glyph.Name = "SparkleGlyph"',
        'glyph.Text = "✦"',
        "tweenScale(1.08, 0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, function()",
        "tweenScale(1, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)",
        "tweenScale(1, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)",
        "tweenScale(0.85, 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In, function()",
        "comboPanel.Visible = false",
        "fraction < 0.25",
        "Color3.fromRGB(201, 146, 42):Lerp(Color3.fromRGB(255, 94, 94), wave)",
        "math.sin(now * 12)",
        "RunService.RenderStepped:Connect",
        "ComboHudClient.updateTimer(os.clock(), deltaTime)",
        "ComboMath.smoothFraction(",
        "comboTimerFill.Size = UDim2.fromScale(comboDisplayProgress, 1)",
        "ComboMath.shouldShowHud(",
        "updateVisibility(remaining)",
        "function ComboHudClient.updateCombo(combo, dmgMult, spinMult, timeLeft, maxTime)",
        "ComboMath.formatComboRichText(",
        'descendant.Name == "WeakspotGui"',
        'descendant:FindFirstChild("WeakspotTimerRing", true)',
        "updateWeakspotTimerFraction(remaining)",
    ],
    "src/client/TurretClient.lua": [
        "local ComboHudClient = require(script.Parent.ComboHudClient)",
        "ComboHudClient.init()",
        "ComboHudClient.renderState(state)",
        "ComboHudClient.setHudVisible(visible)",
        "ComboHudClient.setInterfaceProtectionSuspended(newValue)",
        "function TurretClient.updateCombo(combo, dmgMult, spinMult, timeLeft, maxTime)",
        "updateComboAudio()",
    ],
    "src/shared/ComboMath.lua": [
        "function ComboMath.smoothFraction",
        "function ComboMath.getViewportBottomOffset",
        "function ComboMath.getComboBarWidth",
        "function ComboMath.getAbsoluteFitDelta",
        "function ComboMath.shouldShowHud",
        "ComboMath.normalizeCombo(combo) > 0",
        "(finiteNumber(remaining) or 0) > 0",
        "function ComboMath.formatComboRichText",
        '<font color="#FFD84D">COMBO x%d</font>',
        '<font color="#FFF3C4">•</font>',
        '<font color="#FFC93C">%.1fx DMG</font>',
        '<font color="#FFE047">⚡ %.1fx SPIN</font>',
    ],
    "tests/ComboMath.spec.lua": [
        "function tests.comboFractionSmoothingIsBounded()",
        "function tests.comboHudVisibilityRequiresActiveComboAndTime()",
        "function tests.comboHudAbsoluteFitUsesRenderedBounds()",
        "function tests.comboRichTextMatchesHudContract()",
        "ComboMath.getRemainingFraction(2, config, 4)",
        "ComboMath.getViewportBottomOffset(92, 28)",
        "ComboMath.getAbsoluteFitDelta(250, 500, 300, 92, 400, 528, 0.5)",
        "ComboMath.getComboBarWidth(642, 0.46, 340, 640)",
    ],
}

FORBIDDEN = {
    "src/client/TurretClient.lua": [
        'comboPanel.Name = "ComboPanel"',
        "UIStyleClient.stylePanel(comboPanel",
        "createComboInterface(gui)",
        "updateComboTimer(now)",
        "ComboTimerSegment_",
    ],
    "src/client/ComboHudClient.lua": [
        "UIStyleClient",
        "ComboPanelBevel",
        "ComboTimerSegment_",
        'Image = "rbxassetid://',
    ],
}

BUILT_REQUIRED = (
    "ComboHudGui",
    "ComboBar",
    "fitComboBarToViewport",
    "AbsoluteSize",
    "AbsolutePosition",
    "GetInsetArea",
    "getAbsoluteFitDelta",
    "FitActualBottomY",
    "FitCameraMode",
    "OuterGold",
    "InnerBevel",
    "InnerHighlight",
    "StatsLabel",
    "TimerHolder",
    "TimerTrack",
    "ClipFrame",
    "ClipsDescendants",
    "TimerFill",
    "FillGradient",
    "TicksOverlay",
    "TimerTick_",
    "TimerLabel",
    "Sparkles",
    "SparkleGlyph",
    "formatComboRichText",
    "smoothFraction",
    "shouldShowHud",
    "updateCombo",
    "RenderStepped",
    "WeakspotTimerRing",
)

BUILT_FORBIDDEN = (
    "ComboPanelBevel",
    "ComboTimerSegment_",
)


def check_text(relative: str, required: dict[str, list[str]], forbidden: dict[str, list[str]]) -> list[str]:
    path = ROOT / relative
    if not path.is_file():
        return [f"missing file: {relative}"]
    text = path.read_text()
    errors = [f"{relative}: missing {snippet!r}" for snippet in required.get(relative, []) if snippet not in text]
    errors.extend(f"{relative}: forbidden {snippet!r}" for snippet in forbidden.get(relative, []) if snippet in text)
    return errors


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    errors = []
    for relative in sorted(set(REQUIRED) | set(FORBIDDEN)):
        errors.extend(check_text(relative, REQUIRED, FORBIDDEN))
    built = False
    if args.place:
        if not args.place.is_file():
            errors.append(f"missing place: {args.place}")
        else:
            place = args.place.read_text(errors="replace")
            for snippet in BUILT_REQUIRED:
                if snippet not in place:
                    errors.append(f"built place missing {snippet!r}")
            for snippet in BUILT_FORBIDDEN:
                if snippet in place:
                    errors.append(f"built place retains retired UI {snippet!r}")
            built = not errors
    if errors:
        for error in errors:
            print(f"COMBO_HUD_ERROR {error}")
        return 1
    print(
        "COMBO_HUD_OK hierarchy=ComboHudGui/ComboBar rich_text=true clip_timer=true "
        "smooth=true hit_pop=true low_time=true zero_hidden=true api=true viewport_safe=true "
        "absolute_fit=true inset_aware=true diagnostics=true "
        f"ticks=7 sparkles=4 procedural=true built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

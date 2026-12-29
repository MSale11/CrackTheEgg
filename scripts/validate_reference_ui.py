import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(relative):
    return (ROOT / relative).read_text()


def require(errors, relative, snippets):
    text = read(relative)
    for snippet in snippets:
        if snippet not in text:
            errors.append(f"{relative}: missing {snippet}")


def quoted_block(text, start, end):
    block = text.split(start, 1)[1].split(end, 1)[0]
    return set(re.findall(r'"([A-Za-z0-9]+)"', block))


def check_theme(errors):
    require(
        errors,
        "src/shared/UIThemeConfig.lua",
        [
            "DarkWindowTop = { 48, 56, 115 }",
            "DarkWindowBottom = { 28, 33, 74 }",
            "InnerPanel = { 35, 42, 92 }",
            "InnerDark = { 22, 26, 58 }",
            "PrimaryBlueTop = { 65, 165, 255 }",
            "PrimaryBlueBottom = { 28, 105, 225 }",
            "ActionGreenTop = { 115, 235, 75 }",
            "ActionGreenBottom = { 45, 175, 40 }",
            "ActionGoldTop = { 255, 225, 75 }",
            "ActionGoldBottom = { 245, 145, 20 }",
            "ActionPurpleTop = { 195, 105, 255 }",
            "ActionPurpleBottom = { 125, 45, 215 }",
            "ActionRedTop = { 255, 95, 95 }",
            "ActionRedBottom = { 205, 35, 45 }",
            "LockedGreyTop = { 110, 120, 145 }",
            "LockedGreyBottom = { 70, 78, 98 }",
            "BossHP = { 255, 75, 145 }",
            "Window = 18",
            "Card = 12",
            "Button = 10",
            "BottomBevelOffset = 5",
            "WindowStroke = 3.5",
            "GlossStroke = 2",
            "GlossTransparency = 0.25",
            "HighlightWidthScale = 0.92",
            "HighlightHeightScale = 0.22",
            "HighlightTransparency = 0.78",
            "NavigationSize = 76",
            "NavigationPadding = 10",
            "NavigationIconHeightRatio = 0.7",
            "NavigationLabelHeightRatio = 0.3",
            "FloatingHeaderOffset = -18",
            "FloatingHeaderHeight = 52",
            "CloseButtonSize = 44",
            'Title = "FredokaOne"',
            'Stats = "GothamBlack"',
        ],
    )
    require(
        errors,
        "src/shared/InterfaceShellMath.lua",
        [
            "Width = 76",
            "ButtonHeight = 76",
            "ButtonInset = 0",
            "Padding = 10",
            "IconHeightRatio = 0.7",
            "LabelHeightRatio = 0.3",
        ],
    )


def check_style(errors):
    require(
        errors,
        "src/client/UIStyleClient.lua",
        [
            "ReferenceBottomBevel",
            "ReferenceGlossStroke",
            "ReferenceTopHighlight",
            "ReferenceFloatingHeader",
            "ReferenceOuterStroke",
            "ReferenceTextStroke",
            "bevel.ZIndex = instance.ZIndex - 1",
            "Enum.Font.FredokaOne",
            "Enum.Font.GothamBlack",
            "Enum.ApplyStrokeMode.Border",
            "Enum.ApplyStrokeMode.Contextual",
            "function UIStyleClient.stylePill",
            "function UIStyleClient.getRarityColor",
            "function UIStyleClient.fitPanelToViewport",
            "stroke.Enabled = not button",
            "highlight.Visible = not instance:IsA(\"TextButton\")",
            "ensureTextStroke(instance, title, button)",
            'local tab = string.match(instance.Name, "^Tab_") ~= nil',
            'local claim = string.match(instance.Name, "^Claim_") ~= nil',
            "instance.TextTransparency = 0",
            "constraint.MaxTextSize = if tab then 18 else 14",
            "function UIStyleClient.refreshTextContrast",
            "buttonBackgrounds[button] ~= current",
            "frameBackgrounds[frame]",
            "local previous = frameBackgrounds[frame]",
            "gradientForBackground(current, nil)",
        ],
    )
    text = read("src/client/UIStyleClient.lua")
    button = text.split("local function styleButton(button, normalizeColors)", 1)[1].split("local function styleFrame", 1)[0]
    if button.index("applyGloss(button") > button.index("styleText(button, true)"):
        errors.append("UIStyleClient: outer button stroke must be created before the text stroke")


def check_icons(errors):
    config = read("src/shared/UIAssetConfig.lua")
    expected = quoted_block(config, "ProceduralIcons = {", "  },")
    client = read("src/client/UIAssetClient.lua")
    drawer_block = client.split("local drawers = {", 1)[1].split("\n}", 1)[0]
    actual = set(re.findall(r"^  ([A-Za-z0-9]+) =", drawer_block, re.M))
    if expected != actual:
        errors.append(f"UIAssetClient: drawer mismatch missing={sorted(expected - actual)} extra={sorted(actual - expected)}")
    glyph_block = config.split("FallbackGlyphs = {", 1)[1].split("\n  },", 1)[0]
    glyphs = set(re.findall(r"^    ([A-Za-z0-9]+) =", glyph_block, re.M))
    if glyphs != expected:
        errors.append(f"UIAssetConfig: glyph mismatch missing={sorted(expected - glyphs)} extra={sorted(glyphs - expected)}")
    require(
        errors,
        "src/client/UIAssetClient.lua",
        [
            "AssetService:CreateEditableImage",
            "Content.fromObject(image)",
            "icon.ImageContent = entry.Content",
            "icon.ImageContent = Content.none",
            '"ProceduralEditableImage"',
            '"PackFallback"',
            '"GlyphFallback"',
            "UIAssetConfig.FallbackGlyphs[canonical]",
            "showGlyphFallback(icon, canonical)",
            "Enum.AntiAliasing.Enabled",
            "function UIAssetClient.styleCloseButton",
        ],
    )
    require(
        errors,
        "src/shared/UIAssetConfig.lua",
        [
            "ProceduralSize = 128",
            "Backpack = \"rbxassetid://95338657327605\"",
            "Collection = \"rbxassetid://122400187905753\"",
            "Quests = \"rbxassetid://77359789350483\"",
            "Shop = \"rbxassetid://132000942692847\"",
            "Options = \"rbxassetid://109558273647021\"",
            "Coins = \"rbxassetid://132123388448433\"",
            "Gems = \"rbxassetid://108846984313264\"",
            "Close = \"rbxassetid://93352627659643\"",
        ],
    )
    asset_ids = set(re.findall(r"rbxassetid://(\d+)", config))
    expected_ids = {
        "95338657327605",
        "122400187905753",
        "77359789350483",
        "132000942692847",
        "109558273647021",
        "132123388448433",
        "108846984313264",
        "93352627659643",
    }
    if asset_ids != expected_ids:
        errors.append(f"UIAssetConfig: unexpected asset IDs {sorted(asset_ids ^ expected_ids)}")
    return len(expected)


def check_integrations(errors):
    require(
        errors,
        "src/client/UIPetCardClient.lua",
        [
            "Instance.new(\"ViewportFrame\")",
            "Instance.new(\"UIGridLayout\")",
            "Instance.new(\"UIAspectRatioConstraint\")",
            "RarityHeader",
            "InfoBar",
            "AnimalTemplates",
            "PortraitSource",
            "PortraitMaterial",
            "ColorMapContent",
            "TextureContent",
            "Enum.Material.SmoothPlastic",
            "LightEnergy = 1.25",
            "ImageColor3",
            "function UIPetCardClient.createCard",
            "function UIPetCardClient.createPetViewport",
        ],
    )
    require(
        errors,
        "src/client/HudShellClient.lua",
        [
            "navigation.IconHeightRatio",
            "navigation.LabelHeightRatio",
            "BuyGems",
            "UIStyleClient.stylePill(questCurrencyPanel, \"ActionPurple\")",
            "UIStyleClient.stylePill(dpsPanel, \"ActionGreen\")",
        ],
    )
    require(
        errors,
        "src/client/GameHudClient.lua",
        [
            "LayerPill",
            "BuyCoins",
            "C.BossHP",
            "C.BossHPBottom",
            "✦ %s  ·  TIER %d ✦",
            "UIStyleClient.stylePanel(bossPanel, C.Cyan, false)",
        ],
    )
    require(
        errors,
        "src/client/InventoryClient.lua",
        [
            "UIPetCardClient.configureGrid",
            "UIPetCardClient.createCard",
            'title.Text = "PET BAG"',
        ],
    )
    require(
        errors,
        "src/client/FusionClient.lua",
        [
            "UIPetCardClient.configureGrid",
            "UIPetCardClient.createPetViewport",
            "slotLayout.FillDirection = Enum.FillDirection.Vertical",
            "inventoryPane.Position = UDim2.new(0.52, 6, 0, 204)",
            "dropZone.Position = UDim2.new(0, 18, 0, 204)",
            "if ready then Color3.fromRGB(255, 225, 75) else Color3.fromRGB(70, 78, 98)",
        ],
    )
    require(
        errors,
        "src/client/MarketplaceClient.lua",
        [
            "grid.CellSize = UDim2.new(0.5, -12, 0, 148)",
            "shopTools.Name = \"ShopTools\"",
            "luckStatusLabel",
            "layoutRowWithIcon",
            '"UPGRADE MARKET"',
            '"SHOP · ROBUX & PASSES"',
            "button.TextColor3 = UIStyleClient.Colors.Text",
            "UIStyleClient.refreshTextContrast(button)",
        ],
    )
    require(
        errors,
        "src/client/PetItemClient.lua",
        [
            "recyclePreview.Name = \"RecyclePreview\"",
            "UIPetCardClient.configureGrid",
            "UIPetCardClient.createPetViewport",
            "UIStyleClient.styleScreen(recyclePanel.Parent",
        ],
    )
    require(
        errors,
        "src/client/RebirthClient.lua",
        [
            "headerBadge.Name = \"HeaderBadge\"",
            '"Warning" else "Check"',
            "Color3.fromRGB(255, 225, 75)",
        ],
    )
    require(
        errors,
        "src/client/PetIndexClient.lua",
        [
            "progressBar.Name = \"ProgressBar\"",
            "UIPetCardClient.createPetViewport",
            '"PET INDEX"',
        ],
    )


def check_viewport_stability(errors):
    require(
        errors,
        "src/shared/InterfaceShellMath.lua",
        [
            "PanelViewport = {",
            "HorizontalAllowance = 16",
            "TopAllowance = 40",
            "BottomAllowance = 20",
            "CenterOffsetY = 10",
            "function InterfaceShellMath.getVisibleViewportDimension",
            "function InterfaceShellMath.getPanelSize",
        ],
    )
    require(
        errors,
        "src/client/UIStyleClient.lua",
        [
            'panel:FindFirstAncestorOfClass("ScreenGui")',
            "screen.AbsoluteSize",
            'screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)',
            "InterfaceShellMath.getVisibleViewportDimension",
            "panel.AnchorPoint = Vector2.new(0.5, 0.5)",
        ],
    )
    require(
        errors,
        "src/client/MenuInputClient.lua",
        [
            "if not UserInputService.GamepadEnabled then",
            'selected:FindFirstChild("SelectionFocusStroke")',
            "stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border",
        ],
    )
    menu_input = read("src/client/MenuInputClient.lua")
    if 'selected:FindFirstChild("ReferenceOuterStroke")' in menu_input:
        errors.append("MenuInputClient: gamepad focus must not mutate ReferenceOuterStroke")
    require(
        errors,
        "src/client/InventoryClient.lua",
        [
            'title.Name = "Title"',
            'closeButton.Name = "Close"',
            "UIStyleClient.fitPanelToViewport(panel, 900, 680, 0.92, 0.88)",
        ],
    )
    fits = {
        "src/client/PetIndexClient.lua": "UIStyleClient.fitPanelToViewport(panel, 850, 650, 0.94, 0.92)",
        "src/client/QuestClient.lua": "UIStyleClient.fitPanelToViewport(panel, 760, 540, 0.92, 0.86)",
        "src/client/MarketplaceClient.lua": "UIStyleClient.fitPanelToViewport(panel, 720, 520, 0.9, 0.84)",
        "src/client/FusionClient.lua": "UIStyleClient.fitPanelToViewport(panel, 850, 650, 0.92, 0.86)",
        "src/client/PetItemClient.lua": "UIStyleClient.fitPanelToViewport(root, 850, 650, 0.92, 0.86)",
        "src/client/RebirthClient.lua": "UIStyleClient.fitPanelToViewport(panel, 720, 650, 0.92, 0.86)",
        "src/client/GameHudClient.lua": "UIStyleClient.fitPanelToViewport(settingsPanel, 600, 460, 0.82, 0.72)",
    }
    for relative, snippet in fits.items():
        require(errors, relative, [snippet])
    for relative in [
        "src/client/InventoryClient.lua",
        "src/client/PetIndexClient.lua",
        "src/client/QuestClient.lua",
    ]:
        require(errors, relative, ["UIStyleClient.refreshTextContrast(button)"])
    quest_client = read("src/client/QuestClient.lua")
    if "StateChanged" in quest_client or 'for _, eventName in ipairs({ "HatchResult"' in quest_client:
        errors.append("QuestClient: generic state polling must not rebuild quest rows")
    require(errors, "src/server/QuestService.lua", ["function QuestService.notifyChanged(player)"])
    for relative in [
        "src/server/HatchPoolService.lua",
        "src/server/FusionService.lua",
        "src/server/RebirthService.lua",
    ]:
        require(errors, relative, ["QuestService.notifyChanged(player)"])


def check_built(errors, place):
    text = Path(place).read_text(errors="replace")
    for snippet in [
        "UIThemeConfig",
        "UIPetCardClient",
        "ReferenceBottomBevel",
        "ReferenceFloatingHeader",
        "CreateEditableImage",
        "GlyphFallback",
        "getPanelSize",
        "getVisibleViewportDimension",
        "fitPanelToViewport",
        "refreshTextContrast",
        "ColorMapContent",
        "PortraitMaterial",
        "PetViewport",
        "ShopTools",
        "LayerPill",
        "FredokaOne",
        "ActionGreen",
    ]:
        if snippet not in text:
            errors.append(f"Built place: missing {snippet}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--place")
    args = parser.parse_args()
    errors = []
    check_theme(errors)
    check_style(errors)
    icon_count = check_icons(errors)
    check_integrations(errors)
    check_viewport_stability(errors)
    built = args.place is not None
    if built:
        check_built(errors, args.place)
    if errors:
        print("REFERENCE_UI_FAILED", file=sys.stderr)
        for error in errors:
            print(f"- {error}", file=sys.stderr)
        return 1
    print(
        f"REFERENCE_UI_OK version=1 colors=exact icons={icon_count} navigation=76x76 "
        f"grids=inventory,fusion,shop,recycle headers=floating built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

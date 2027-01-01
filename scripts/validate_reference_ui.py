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


def forbid(errors, relative, snippets):
    text = read(relative)
    for snippet in snippets:
        if snippet in text:
            errors.append(f"{relative}: forbidden {snippet}")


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
            "function InterfaceShellMath.getContrastingTextRole",
            '{ Id = "Rebirth", Label = "REBIRTH", Enabled = true }',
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
            "ReferenceButtonLabel",
            "local buttonLabelSync = setmetatable({}, { __mode = \"k\" })",
            "local function clearNativeButtonText(button)",
            "local function ensureExternalButtonLabel(button)",
            "if string.match(button.Name, \"Close\") or hasCustomButtonContent(button) then",
            "button:GetPropertyChangedSignal(\"Text\"):Connect(function()",
            "if buttonLabelSync[button] then",
            "label.TextColor3 = C.Text",
            "label.TextTransparency = 0",
            "label.TextStrokeTransparency = 1",
            "label.ZIndex = button.ZIndex + 2",
            "bevel.ZIndex = instance.ZIndex - 1",
            "Enum.Font.FredokaOne",
            "Enum.Font.GothamBlack",
            "Enum.ApplyStrokeMode.Border",
            "Enum.ApplyStrokeMode.Contextual",
            "function UIStyleClient.stylePill",
            "function UIStyleClient.getRarityColor",
            "function UIStyleClient.fitPanelToViewport",
            "stroke.Enabled = not button",
            "local function hasContent(instance)",
            "child:IsA(\"GuiObject\") and not isStyleHelper(child)",
            "highlight.Visible = not instance:IsA(\"TextButton\") and not hasContent(instance)",
            "button.ZIndex = math.max(button.ZIndex, 4)",
            "local tab = string.match(button.Name, \"^Tab_\") ~= nil",
            "ensureTextStroke(instance, title, button)",
            'local tab = string.match(instance.Name, "^Tab_") ~= nil',
            'local claim = string.match(instance.Name, "^Claim_") ~= nil',
            "instance.TextTransparency = 0",
            "constraint.MinTextSize = if tab then 11 else 10",
            "constraint.MaxTextSize = if tab then 18 else 14",
            "local function applyButtonTextContrast",
            "button.TextColor3 = C.Text",
            "button.TextStrokeColor3 = C.Outline",
            "button.TextStrokeTransparency = 1",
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
            "Instance.new(\"SpecialMesh\")",
            "specialMesh.MeshId = meshId",
            "specialMesh.TextureId = textureId",
            "specialMesh.Scale = Vector3.new(sourceScale, sourceScale, sourceScale)",
            "specialMesh.Offset = sourceMesh.PivotOffset.Position",
            "specialMesh.VertexColor",
            "PortraitMath.getFaceFocusOffset(portraitSize)",
            "StaticSpecialMesh",
            "Enum.Material.SmoothPlastic",
            "viewport.Ambient = Color3.fromRGB(255, 255, 255)",
            "viewport.LightColor = Color3.fromRGB(255, 255, 255)",
            "sourceMesh.TextureID",
            "ImageColor3",
            "function UIPetCardClient.createCard",
            "function UIPetCardClient.createPetViewport",
        ],
    )
    pet_card = read("src/client/UIPetCardClient.lua")
    for forbidden in ("viewport.LightEnergy", "sourceMesh.TextureId"):
        if forbidden in pet_card:
            errors.append(f"UIPetCardClient: invalid runtime property remains: {forbidden}")
    require(
        errors,
        "src/client/HudShellClient.lua",
        [
            "navigation.IconHeightRatio",
            "navigation.LabelHeightRatio",
            "InterfaceShellMath.getNavigationLayout(",
            "navigationPanel.AnchorPoint = Vector2.new(0, 0.5)",
            "navigationPanel.Position = UDim2.new(0, navigation.HorizontalMargin, 0, centerY)",
            "UIStyleClient.stylePill(questCurrencyPanel, \"ActionPurple\")",
            "UIStyleClient.stylePill(dpsPanel, \"ActionGreen\")",
        ],
    )
    require(
        errors,
        "src/client/GameHudClient.lua",
        [
            "LayerPill",
            "C.BossHP",
            "C.BossHPBottom",
            "✦ %s  ·  TIER %d ✦",
            "UIStyleClient.stylePanel(bossPanel, C.Cyan, false)",
        ],
    )
    forbid(errors, "src/client/HudShellClient.lua", ["BuyGems", "gemPlus"])
    forbid(errors, "src/client/GameHudClient.lua", ["BuyCoins", "coinPlus"])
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
            "list.Name = \"PetIndexList\"",
            "UIPetCardClient.createPetViewport",
            '"PET INDEX"',
            "Rebirth Milestones: Quests",
            "list.Position = UDim2.new(0, 12, 0, 136)",
        ],
    )
    require(
        errors,
        "src/client/QuestClient.lua",
        [
            "local function renderRebirthMilestones()",
            "Remotes.waitFor(\"RequestPetIndex\")",
            "Remotes.waitFor(\"ClaimPetIndexReward\")",
            "Remotes.waitFor(\"PetIndexChanged\")",
            "local tabCount = #InterfaceShellMath.QuestTabs",
            "UDim2.new(1 / tabCount, -8, 1, 0)",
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
            "function InterfaceShellMath.getPanelCenterOffset",
            "function InterfaceShellMath.getNavigationLayout",
            "CloseButtonInset = 8",
            "function InterfaceShellMath.formatInventorySummary",
            "Slots free: %d/%d | base unlocked: %d/%d",
        ],
    )
    require(
        errors,
        "src/client/UIStyleClient.lua",
        [
            'panel:FindFirstAncestorOfClass("ScreenGui")',
            "screen.AbsoluteSize",
            "screen.AbsolutePosition",
            'screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)',
            'screen:GetPropertyChangedSignal("AbsolutePosition"):Connect(fit)',
            "InterfaceShellMath.getPanelCenterOffset(",
            'panel:GetPropertyChangedSignal("Visible")',
            "task.defer(fit)",
            "InterfaceShellMath.getVisibleViewportDimension",
            "closeButton.Position = UDim2.new(1, -8, 0, InterfaceShellMath.PanelViewport.CloseButtonInset)",
            "local anchorPoint = Vector2.new(0.5, 0.5)",
            "panel.AnchorPoint = anchorPoint",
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
            "InterfaceShellMath.formatInventorySummary(inventory, availableSlots)",
            "UIStyleClient.fitPanelToViewport(panel, 900, 680, 0.92, 0.88)",
        ],
    )
    fits = {
        "src/client/PetIndexClient.lua": "UIStyleClient.fitPanelToViewport(panel, 850, 620, 0.94, 0.88)",
        "src/client/QuestClient.lua": "UIStyleClient.fitPanelToViewport(panel, 760, 540, 0.92, 0.86)",
        "src/client/MarketplaceClient.lua": "UIStyleClient.fitPanelToViewport(panel, 720, 520, 0.9, 0.84)",
        "src/client/FusionClient.lua": "UIStyleClient.fitPanelToViewport(panel, 850, 650, 0.92, 0.86)",
        "src/client/PetItemClient.lua": "UIStyleClient.fitPanelToViewport(root, 850, 650, 0.92, 0.86)",
        "src/client/RebirthClient.lua": "UIStyleClient.fitPanelToViewport(panel, 720, 650, 0.92, 0.86)",
        "src/client/GameHudClient.lua": "UIStyleClient.fitPanelToViewport(settingsPanel, 600, 620, 0.86, 0.86)",
    }
    for relative, snippet in fits.items():
        require(errors, relative, [snippet])
    for relative in [
        "src/client/InventoryClient.lua",
        "src/client/QuestClient.lua",
    ]:
        require(errors, relative, ["UIStyleClient.refreshTextContrast(button)"])
    require(
        errors,
        "tests/InterfaceShellMath.spec.lua",
        [
            "function tests.coloredButtonTextAlwaysUsesTheLightRole()",
            "function tests.collectionTabStateIsRemovedWithArchiveFeature()",
            "InterfaceShellMath.getPanelSize(866, 672, 850, 620, 0.94, 0.88)",
            "function tests.closeButtonStaysInsidePanelForReproducedBagGeometry()",
            "function tests.inventorySummaryDistinguishesFreeUsableAndBaseSlots()",
        ],
    )
    pet_index = read("src/client/PetIndexClient.lua")
    for forbidden in (
        'button.Text = "REBIRTH"',
        "local function renderMilestones",
        "ClaimPetIndexReward",
        "RebirthConfig.MaxRebirths + 2",
        "renderRebirthHistory",
        "latestHistoryLookup",
        "NOT RECORDED",
        "CollectionTabs",
        "activeTab",
    ):
        if forbidden in pet_index:
            errors.append(f"PetIndexClient: forbidden removed archive or current milestone path: {forbidden}")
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


def check_menu_wide_layout(errors):
    style = read("src/client/UIStyleClient.lua")
    require(
        errors,
        "src/client/UIStyleClient.lua",
        [
            "local function isPetCardContent",
            "not isPetCardContent(descendant)",
            "RunService.RenderStepped:Connect(fit)",
            "current.renderConnection:Disconnect()",
            "if panel.Size ~= size then",
            "if panel.Position ~= position then",
            "instance:IsA(\"TextLabel\") and instance.Parent and instance.Parent:IsA(\"GuiObject\")",
        ],
    )
    style_text = style.split("local function styleText", 1)[1].split("local function applyButtonTextContrast", 1)[0]
    if "if instance.Parent and instance.Parent:IsA(\"GuiObject\") then" in style_text:
        errors.append("UIStyleClient: TextButtons must not be raised above their own child content")
    if not re.search(r"else\n\s+instance\.TextStrokeTransparency = 1\n\s+end\n\s+if tab or claim then", style_text):
        errors.append("UIStyleClient: labels must use one UIStroke instead of duplicate native and UI strokes")
    shell = read("src/shared/InterfaceShellMath.lua")
    panel_size = shell.split("function InterfaceShellMath.getPanelSize", 1)[1].split(
        "function InterfaceShellMath.getNavigationWidth", 1
    )[0]
    if not re.search(r"if not width or not height then\n\s+return 0, 0", panel_size):
        errors.append("InterfaceShellMath: invalid viewports must never fall back to an oversized panel")

    require(
        errors,
        "src/client/UIPetCardClient.lua",
        [
            "card.ZIndex = parent.ZIndex + 1",
            "card:SetAttribute(\"PetCardRoot\", true)",
            "local ok, result = pcall(buildPetViewport, parent, pet, name, position, size)",
            "viewport:SetAttribute(\"PortraitError\", if ok then \"Portrait unavailable\" else tostring(result))",
            "label.TextStrokeColor3 = C.Outline",
            "header.ZIndex = card.ZIndex + 1",
            "info.ZIndex = card.ZIndex + 1",
            "variantBadge.ZIndex = card.ZIndex + 2",
            "traitBadge.ZIndex = card.ZIndex + 2",
            "equipped.ZIndex = card.ZIndex + 2",
            "portrait:GetBoundingBox()",
            "viewport:SetAttribute(\"PortraitBounds\", boundingSize)",
            "viewport:SetAttribute(\"PortraitDistance\", distance)",
            "viewport:SetAttribute(\"PortraitAspectRatio\", aspectRatio)",
            "viewport:SetAttribute(\"PortraitMargin\", 0.82)",
            "viewport:SetAttribute(\"PortraitFocusOffset\"",
            "viewport:SetAttribute(\"PortraitMeshScale\", specialMesh.Scale)",
            "viewport:SetAttribute(\"PortraitMeshOffset\", specialMesh.Offset)",
            "constraint.MinTextSize = 9",
        ],
    )

    inventory = read("src/client/InventoryClient.lua")
    require(
        errors,
        "src/client/InventoryClient.lua",
        [
            "autoEquipButton.Size = UDim2.new(1, -32, 0, 32)",
            "unlockButton.Size = UDim2.new(1, -32, 0, 32)",
        ],
    )

    def offset(pattern):
        match = re.search(pattern, inventory)
        return abs(float(match.group(1))) if match else None

    list_top = offset(r"list\.Position = UDim2\.new\(0, 16, 0, ([-0-9.]+)\)")
    list_bottom = offset(r"list\.Size = UDim2\.new\(1, -32, 1, ([-0-9.]+)\)")
    auto_bottom = offset(r"autoEquipButton\.Position = UDim2\.new\(0, 16, 1, ([-0-9.]+)\)")
    unlock_bottom = offset(r"unlockButton\.Position = UDim2\.new\(0, 16, 1, ([-0-9.]+)\)")
    footer_bottom = offset(r"footer\.Position = UDim2\.new\(0, 16, 1, ([-0-9.]+)\)")
    footer_height = offset(r"footer\.Size = UDim2\.new\(1, -32, 0, ([-0-9.]+)\)")
    values = (list_top, list_bottom, auto_bottom, unlock_bottom, footer_bottom, footer_height)
    if any(value is None for value in values):
        errors.append("InventoryClient: bottom layout offsets are incomplete")
    else:
        list_reserve = list_bottom - list_top
        auto_top = auto_bottom + 32
        unlock_top = unlock_bottom + 32
        footer_top = footer_bottom + footer_height
        if list_reserve - auto_top < 8:
            errors.append("InventoryClient: list and AUTO-EQUIP need at least 8 px separation")
        if auto_bottom - unlock_top < 14:
            errors.append("InventoryClient: AUTO-EQUIP and Unlock need at least 14 px separation")
        if unlock_bottom - footer_top < 38:
            errors.append("InventoryClient: Unlock and Footer need at least 38 px separation")
        if footer_bottom < 6:
            errors.append("InventoryClient: Footer needs a 6 px bottom inset")

    menus = (
        "src/client/InventoryClient.lua",
        "src/client/PetIndexClient.lua",
        "src/client/QuestClient.lua",
        "src/client/MarketplaceClient.lua",
        "src/client/FusionClient.lua",
        "src/client/PetItemClient.lua",
        "src/client/RebirthClient.lua",
        "src/client/GameHudClient.lua",
    )
    for relative in menus:
        text = read(relative)
        if "fitPanelToViewport" not in text:
            errors.append(f"{relative}: central menu has no viewport fit")
        if "UIStyleClient.styleScreen" not in text and "UIStyleClient.styleRenderedTree" not in text:
            errors.append(f"{relative}: central menu is outside the shared style/contrast pipeline")
    for relative in menus[:6]:
        text = read(relative)
        if "UIStyleClient.refreshTextContrast" not in text and "UIStyleClient.styleRenderedTree" not in text:
            errors.append(f"{relative}: tabs are outside the shared contrast refresh")
    require(
        errors,
        "src/client/PetItemClient.lua",
        [
            "panel = createPanel(",
            "recyclePanel = createPanel(",
            "UIStyleClient.fitPanelToViewport(root, 850, 650, 0.92, 0.86)",
        ],
    )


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
        "getPanelCenterOffset",
        "return width / 2, height / 2 + InterfaceShellMath.PanelViewport.CenterOffsetY",
        "getNavigationLayout",
        "navigationPanel.AnchorPoint = Vector2.new(0, 0.5)",
        "navigationPanel.Position = UDim2.new(0, navigation.HorizontalMargin, 0, centerY)",
        "getVisibleViewportDimension",
        "CloseButtonInset",
        "formatInventorySummary",
        "fitPanelToViewport",
        "refreshTextContrast",
        "applyButtonTextContrast",
        "getContrastingTextRole",
        "renderRebirthMilestones",
        "RenderStepped:Connect(fit)",
        "PetCardRoot",
        "PortraitError",
        "PortraitBounds",
        "PortraitDistance",
        "PortraitAspectRatio",
        "PortraitMargin",
        "PortraitFocusOffset",
        "PortraitMeshScale",
        "PortraitMeshOffset",
        "ReferenceButtonLabel",
        "PortraitMath",
        "card.ZIndex = parent.ZIndex + 1",
        "SpecialMesh",
        "StaticSpecialMesh",
        "hasContent",
        "PortraitMaterial",
        "PetViewport",
        "ShopTools",
        "LayerPill",
        "FredokaOne",
        "ActionGreen",
    ]:
        if snippet not in text:
            errors.append(f"Built place: missing {snippet}")
    for forbidden in (
        "viewport.LightEnergy",
        "sourceMesh.TextureId",
        "width / 2 - finiteOrZero(screenX)",
        "CenterOffsetY - finiteOrZero(screenY)",
    ):
        if forbidden in text:
            errors.append(f"Built place: invalid runtime property remains: {forbidden}")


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
    check_menu_wide_layout(errors)
    built = args.place is not None
    if built:
        check_built(errors, args.place)
    if errors:
        print("REFERENCE_UI_FAILED", file=sys.stderr)
        for error in errors:
            print(f"- {error}", file=sys.stderr)
        return 1
    print(
        f"REFERENCE_UI_OK version=2 colors=exact icons={icon_count} navigation=76x76 "
        f"grids=inventory,fusion,shop,recycle headers=floating quest_tabs=4 contrast=white refit=true "
        f"menu_coverage=8 card_layers=true inventory_bottom=true content_safe=true external_labels=true static_portrait=true mesh_scale=true face_focus=true built={str(built).lower()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

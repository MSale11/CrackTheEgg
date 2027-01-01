local InterfaceShellMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function InterfaceShellMathSpec.run(InterfaceShellMath)
	local tests = {}

	function tests.backpackContainsOnlyPetAndItemTabs()
		assertEqual(#InterfaceShellMath.BackpackTabs, 2)
		assertEqual(InterfaceShellMath.isBackpackTabEnabled("Pets"), true)
		assertEqual(InterfaceShellMath.isBackpackTabEnabled("Eggs"), false)
		assertEqual(InterfaceShellMath.isBackpackTabEnabled("Items"), true)
		assertEqual(InterfaceShellMath.isBackpackTabEnabled("Unknown"), false)
	end

	function tests.questTabsAreEnabledWithoutPlaceholderLabels()
		assertEqual(#InterfaceShellMath.QuestTabs, 4)
		assertEqual(InterfaceShellMath.QuestTabs[1].Id, "Daily")
		assertEqual(InterfaceShellMath.QuestTabs[2].Id, "Weekly")
		assertEqual(InterfaceShellMath.QuestTabs[3].Id, "Normal")
		assertEqual(InterfaceShellMath.QuestTabs[4].Id, "Rebirth")
		assertEqual(InterfaceShellMath.QuestTabs[4].Label, "REBIRTH")
		for _, tab in ipairs(InterfaceShellMath.QuestTabs) do
			assertEqual(tab.Enabled, true)
			assertEqual(string.find(tab.Label, "BALD", 1, true), nil)
		end
	end

	function tests.navigationUsesShortLabelsAndViewportSafeWidth()
		local navigation = InterfaceShellMath.Navigation
		assertEqual(navigation.Labels.Backpack, "BAG")
		assertEqual(navigation.Labels.Collection, "INDEX")
		assertEqual(navigation.Labels.Quests, "QUESTS")
		assertEqual(navigation.Labels.Shop, "SHOP")
		assertEqual(navigation.Width, 76)
		assertEqual(navigation.Width, navigation.ButtonHeight)
		assertEqual(navigation.HorizontalMargin, 16)
		assertEqual(navigation.ButtonInset, 0)
		assertEqual(navigation.LabelMinTextSize, 9)
		assertEqual(navigation.ButtonHeight, 76)
		assertEqual(navigation.Padding, 10)
		assertEqual(navigation.IconHeightRatio, 0.7)
		assertEqual(navigation.LabelHeightRatio, 0.3)
		assertEqual(navigation.IconHeightRatio + navigation.LabelHeightRatio, 1)
		assertEqual(InterfaceShellMath.getNavigationWidth(1920), 76)
		assertEqual(InterfaceShellMath.getNavigationWidth(194), 76)
		assertEqual(InterfaceShellMath.getNavigationWidth(160), 76)
		assertEqual(InterfaceShellMath.getNavigationWidth(100), 68)
		assertEqual(InterfaceShellMath.getNavigationWidth(20), 0)
		assertEqual(InterfaceShellMath.getNavigationWidth(nil), 76)
		assertEqual(InterfaceShellMath.getNavigationWidth(math.huge), 76)
		local function assertNavigationBounds(viewportWidth, viewportHeight)
			local width, scale, centerY = InterfaceShellMath.getNavigationLayout(viewportWidth, viewportHeight)
			local scaledHeight = (4 * navigation.ButtonHeight + 3 * navigation.Padding) * scale
			local top = centerY - scaledHeight / 2
			local bottom = centerY + scaledHeight / 2
			assert(width >= 0)
			assert(top >= navigation.HorizontalMargin)
			assert(viewportHeight - bottom >= navigation.HorizontalMargin)
		end
		assertNavigationBounds(899, 299)
		assertNavigationBounds(899, 350)
		assertNavigationBounds(899, 599)
		assertNavigationBounds(1365, 768)
		local width, scale, centerY = InterfaceShellMath.getNavigationLayout(899, 299)
		assertEqual(width, 76)
		assertEqual(scale, 0.72)
		assertEqual(centerY, 299 / 2)
		width, scale, centerY = InterfaceShellMath.getNavigationLayout(899, 350)
		assertEqual(width, 76)
		assertEqual(scale, 0.72)
		assertEqual(centerY, 350 / 2)
		width, scale, centerY = InterfaceShellMath.getNavigationLayout(899, 599)
		assertEqual(width, 76)
		assertEqual(scale, 0.85)
		assertEqual(centerY, 599 * 0.40)
		width, scale, centerY = InterfaceShellMath.getNavigationLayout(1365, 768)
		assertEqual(width, 76)
		assertEqual(scale, 1)
		assertEqual(centerY, 768 * 0.43)
	end

	function tests.marketplaceContainsOnlyUpgradeTabs()
		local tabs = InterfaceShellMath.MarketplaceTabs
		assertEqual(#tabs, 2)
		assertEqual(tabs[1].Id, "Turret")
		assertEqual(tabs[1].Label, "TURRET")
		assertEqual(tabs[2].Id, "PetSlots")
		assertEqual(tabs[2].Label, "PET SLOTS")
		for _, tab in ipairs(tabs) do
			assert(tab.Id ~= "Offers")
			assert(tab.Id ~= "Recycle")
			assert(tab.Label ~= "ROBUX & PASSES")
			assert(tab.Label ~= "RECYCLE")
		end
	end

	function tests.toolHotbarRemainsRemovedFromShellConfig()
		assertEqual(InterfaceShellMath.ToolSlotCount, nil)
		assertEqual(InterfaceShellMath.getToolSlotState, nil)
	end

	function tests.collectionTabStateIsRemovedWithArchiveFeature()
		assertEqual(InterfaceShellMath.getCollectionTabState, nil)
	end

	function tests.coloredButtonTextAlwaysUsesTheLightRole()
		assertEqual(InterfaceShellMath.getContrastingTextRole(0.8), "Light")
		assertEqual(InterfaceShellMath.getContrastingTextRole(0.55), "Light")
		assertEqual(InterfaceShellMath.getContrastingTextRole(0.2), "Light")
		assertEqual(InterfaceShellMath.getContrastingTextRole(nil), "Light")
		assertEqual(InterfaceShellMath.getContrastingTextRole(0 / 0), "Light")
		assertEqual(InterfaceShellMath.getContrastingTextRole(math.huge), "Light")
	end

	function tests.panelSizeClampsToViewportAndFloatingHeader()
		local allowances = InterfaceShellMath.PanelViewport
		assertEqual(allowances.HorizontalAllowance, 16)
		assertEqual(allowances.TopAllowance, 40)
		assertEqual(allowances.BottomAllowance, 20)
		assertEqual(allowances.CenterOffsetY, 10)
		assertEqual(allowances.CloseButtonInset, 8)
		assertEqual(allowances.CenterOffsetY, (allowances.TopAllowance - allowances.BottomAllowance) / 2)
		local width, height = InterfaceShellMath.getPanelSize(1000, 700, 900, 680, 0.92, 0.88)
		assertEqual(width, 900)
		assertEqual(height, 616)
		width, height = InterfaceShellMath.getPanelSize(800, 600, 850, 650, 0.94, 0.92)
		assertEqual(width, 752)
		assertEqual(height, 540)
		local top = (600 - height) / 2 + allowances.CenterOffsetY
		local bottom = (600 + height) / 2 + allowances.CenterOffsetY
		assertEqual(top, allowances.TopAllowance)
		assertEqual(600 - bottom, allowances.BottomAllowance)
		width, height = InterfaceShellMath.getPanelSize(500, 400, 850, 650, 0.94, 0.92)
		assertEqual(width, 468)
		assertEqual(height, 340)
		width, height = InterfaceShellMath.getPanelSize(866, 672, 850, 620, 0.94, 0.88)
		assert(math.abs(width - 814.04) < 0.0001)
		assert(math.abs(height - 591.36) < 0.0001)
		local indexBottom = (672 + height) / 2 + allowances.CenterOffsetY
		assert(672 - indexBottom >= allowances.BottomAllowance)
	end

	function tests.visibleViewportUsesTheSmallerValidCameraAndGuiBounds()
		assertEqual(InterfaceShellMath.getVisibleViewportDimension(768, 625), 625)
		assertEqual(InterfaceShellMath.getVisibleViewportDimension(600, 768), 600)
		assertEqual(InterfaceShellMath.getVisibleViewportDimension(nil, 625), 625)
		assertEqual(InterfaceShellMath.getVisibleViewportDimension(640, 0), 640)
		assertEqual(InterfaceShellMath.getVisibleViewportDimension(math.huge, 625), 625)
		assertEqual(InterfaceShellMath.getVisibleViewportDimension(0, 0), nil)
		assertEqual(InterfaceShellMath.getVisibleViewportDimension(-1, math.huge), nil)
	end

	function tests.shortViewportRetainsHeaderAndFooterClearance()
		local allowances = InterfaceShellMath.PanelViewport
		local _, height = InterfaceShellMath.getPanelSize(800, 300, 850, 650, 0.94, 0.92)
		assertEqual(height, 240)
		local top = (300 - height) / 2 + allowances.CenterOffsetY
		local bottom = (300 + height) / 2 + allowances.CenterOffsetY
		assertEqual(top, allowances.TopAllowance)
		assertEqual(300 - bottom, allowances.BottomAllowance)
	end

	function tests.panelSizeHandlesTinyAndInvalidViewports()
		local width, height = InterfaceShellMath.getPanelSize(100, 30, 850, 650, 0.94, 0.92)
		assertEqual(width, 68)
		assertEqual(height, 0)
		width, height = InterfaceShellMath.getPanelSize(nil, math.huge, 850, 650, 0.94, 0.92)
		assertEqual(width, 0)
		assertEqual(height, 0)
		width, height = InterfaceShellMath.getPanelSize(800, 600, -1, -1, -2, -2)
		assertEqual(width, 0)
		assertEqual(height, 0)
	end

	function tests.closeButtonStaysInsidePanelForReproducedBagGeometry()
		local allowances = InterfaceShellMath.PanelViewport
		local function verifyBounds(viewportHeight, screenY, guiInsetY, expectedTop, expectedBottom)
			local viewportWidth = 1067
			local screenX = -11
			local guiInsetX = 11
			local width, height = InterfaceShellMath.getPanelSize(viewportWidth, viewportHeight, 900, 680, 0.92, 0.88)
			local offsetX, offsetY = InterfaceShellMath.getPanelCenterOffset(viewportWidth, viewportHeight, screenX, screenY)
			local centerX = screenX + offsetX + guiInsetX
			local centerY = screenY + offsetY + guiInsetY
			local left = centerX - width / 2
			local right = centerX + width / 2
			local top = centerY - height / 2
			local bottom = centerY + height / 2
			assert(math.abs(left - (viewportWidth - width) / 2) < 0.0001)
			assertEqual(top, expectedTop)
			assertEqual(bottom, expectedBottom)
			assert(left >= allowances.HorizontalAllowance)
			assert(viewportWidth - right >= allowances.HorizontalAllowance)
			assert(top >= allowances.TopAllowance)
			assert(viewportHeight - bottom >= allowances.BottomAllowance)
			assert(top - 18 >= 0)
			local closeTop = top + allowances.CloseButtonInset
			assert(closeTop >= 0)
			assert(closeTop + 44 <= viewportHeight)
		end
		verifyBounds(812, -58, 58, 76, 756)
		verifyBounds(600, -58, 58, 46, 574)
		verifyBounds(300, -58, 58, 40, 280)
		local offsetX, offsetY = InterfaceShellMath.getPanelCenterOffset(800, 600, math.huge, 0 / 0)
		assertEqual(offsetX, 400)
		assertEqual(offsetY, 310)
	end

	function tests.inventorySummaryDistinguishesFreeUsableAndBaseSlots()
		local inventory = {
			pets = { { id = "pet-1" } },
			equippedCount = 1,
			inventoryCount = 0,
			unlockedSlots = 1,
			maxSlots = 10,
		}
		assertEqual(
			InterfaceShellMath.formatInventorySummary(inventory, { 1 }),
			"1 Pets | 1 equipped | 0 in Inventory | Slots free: 0/1 | base unlocked: 1/10"
		)
		assertEqual(
			InterfaceShellMath.formatInventorySummary(inventory, { 1, 2, 3 }),
			"1 Pets | 1 equipped | 0 in Inventory | Slots free: 2/3 | base unlocked: 1/10"
		)
	end

	return tests
end

return InterfaceShellMathSpec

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

	function tests.persistentCollectionTabAlwaysHasRealData()
		local state = InterfaceShellMath.getCollectionTabState(1, 0, 10)
		assertEqual(state.State, "Collection")
		assertEqual(state.Unlocked, true)
		assertEqual(state.HasData, true)
		assertEqual(state.RequiredRebirths, 0)
	end

	function tests.collectionTabIsFollowedDirectlyByRebirthHistory()
		local pets = InterfaceShellMath.getCollectionTabState(1, 0, 10, false)
		assertEqual(pets.State, "Collection")
		local firstArchive = InterfaceShellMath.getCollectionTabState(2, 1, 10, true)
		assertEqual(firstArchive.State, "History")
		assertEqual(firstArchive.Rebirth, 1)
		assertEqual(firstArchive.RequiredRebirths, 1)
		local tenthArchive = InterfaceShellMath.getCollectionTabState(11, 10, 10, true)
		assertEqual(tenthArchive.State, "History")
		assertEqual(tenthArchive.Rebirth, 10)
		assertEqual(InterfaceShellMath.getCollectionTabState(12, 10, 10, true).State, "Invalid")
	end

	function tests.rebirthTabsUnlockAtTheirOwnRebirthThreshold()
		assertEqual(InterfaceShellMath.getCollectionTabState(2, 0, 10, true).State, "Locked")
		local first = InterfaceShellMath.getCollectionTabState(2, 1, 10, true)
		assertEqual(first.State, "History")
		assertEqual(first.Unlocked, true)
		assertEqual(first.HasData, true)
		assertEqual(first.Rebirth, 1)
		local missing = InterfaceShellMath.getCollectionTabState(2, 1, 10, false)
		assertEqual(missing.State, "MissingHistory")
		assertEqual(missing.HasData, false)
		assertEqual(InterfaceShellMath.getCollectionTabState(3, 1, 10, true).State, "Locked")
		assertEqual(InterfaceShellMath.getCollectionTabState(3, 2, 10, true).State, "History")
	end

	function tests.collectionTabsRejectInvalidAndOutOfRangeValues()
		assertEqual(InterfaceShellMath.getCollectionTabState(0, 10, 10).State, "Invalid")
		assertEqual(InterfaceShellMath.getCollectionTabState(1.5, 10, 10).State, "Invalid")
		assertEqual(InterfaceShellMath.getCollectionTabState(12, 10, 10).State, "Invalid")
		assertEqual(InterfaceShellMath.getCollectionTabState(2, -4, 10).State, "Locked")
		assertEqual(InterfaceShellMath.getCollectionTabState(11, 10, 10, true).State, "History")
		assertEqual(InterfaceShellMath.getCollectionTabState(11, 10, 10, true).Rebirth, 10)
		assertEqual(InterfaceShellMath.getCollectionTabState(2, 1, -1).State, "Invalid")
		assertEqual(InterfaceShellMath.getCollectionTabState(2, 1, math.huge).State, "Invalid")
		assertEqual(InterfaceShellMath.getCollectionTabState(math.huge, 1, 10).State, "Invalid")
	end

	function tests.textContrastUsesDarkTextOnlyOnBrightBackgrounds()
		assertEqual(InterfaceShellMath.getContrastingTextRole(0.8), "Dark")
		assertEqual(InterfaceShellMath.getContrastingTextRole(0.55), "Dark")
		assertEqual(InterfaceShellMath.getContrastingTextRole(0.549), "Light")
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

	return tests
end

return InterfaceShellMathSpec

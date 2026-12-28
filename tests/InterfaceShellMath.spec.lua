local InterfaceShellMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function InterfaceShellMathSpec.run(InterfaceShellMath)
	local tests = {}

	function tests.backpackContainsTwoRealTabsAndOneDisabledPlaceholder()
		assertEqual(#InterfaceShellMath.BackpackTabs, 3)
		assertEqual(InterfaceShellMath.isBackpackTabEnabled("Pets"), true)
		assertEqual(InterfaceShellMath.isBackpackTabEnabled("Eggs"), true)
		assertEqual(InterfaceShellMath.isBackpackTabEnabled("Items"), false)
		assertEqual(InterfaceShellMath.isBackpackTabEnabled("Unknown"), false)
	end

	function tests.questTabsAreVisibleButDisabled()
		assertEqual(#InterfaceShellMath.QuestTabs, 3)
		assertEqual(InterfaceShellMath.QuestTabs[1].Id, "Daily")
		assertEqual(InterfaceShellMath.QuestTabs[2].Id, "Weekly")
		assertEqual(InterfaceShellMath.QuestTabs[3].Id, "Normal")
		for _, tab in ipairs(InterfaceShellMath.QuestTabs) do
			assertEqual(tab.Enabled, false)
		end
	end

	function tests.toolSlotsAreFiveDisabledPlaceholders()
		assertEqual(InterfaceShellMath.ToolSlotCount, 5)
		for slotIndex = 1, 5 do
			local state = InterfaceShellMath.getToolSlotState(slotIndex)
			assertEqual(state.State, "Placeholder")
			assertEqual(state.Enabled, false)
			assertEqual(state.SlotIndex, slotIndex)
		end
		assertEqual(InterfaceShellMath.getToolSlotState(0).State, "Invalid")
		assertEqual(InterfaceShellMath.getToolSlotState(6).State, "Invalid")
		assertEqual(InterfaceShellMath.getToolSlotState(1.5).State, "Invalid")
	end

	function tests.persistentCollectionTabAlwaysHasRealData()
		local state = InterfaceShellMath.getCollectionTabState(1, 0, 10)
		assertEqual(state.State, "Collection")
		assertEqual(state.Unlocked, true)
		assertEqual(state.HasData, true)
		assertEqual(state.RequiredRebirths, 0)
	end

	function tests.rebirthTabsUnlockAtTheirOwnRebirthThreshold()
		assertEqual(InterfaceShellMath.getCollectionTabState(2, 0, 10).State, "Locked")
		local first = InterfaceShellMath.getCollectionTabState(2, 1, 10)
		assertEqual(first.State, "Placeholder")
		assertEqual(first.Unlocked, true)
		assertEqual(first.HasData, false)
		assertEqual(InterfaceShellMath.getCollectionTabState(3, 1, 10).State, "Locked")
		assertEqual(InterfaceShellMath.getCollectionTabState(3, 2, 10).State, "Placeholder")
	end

	function tests.collectionTabsRejectInvalidAndOutOfRangeValues()
		assertEqual(InterfaceShellMath.getCollectionTabState(0, 10, 10).State, "Invalid")
		assertEqual(InterfaceShellMath.getCollectionTabState(1.5, 10, 10).State, "Invalid")
		assertEqual(InterfaceShellMath.getCollectionTabState(12, 10, 10).State, "Invalid")
		assertEqual(InterfaceShellMath.getCollectionTabState(2, -4, 10).State, "Locked")
		assertEqual(InterfaceShellMath.getCollectionTabState(11, 10, 10).State, "Placeholder")
		assertEqual(InterfaceShellMath.getCollectionTabState(2, 1, -1).State, "Invalid")
		assertEqual(InterfaceShellMath.getCollectionTabState(2, 1, math.huge).State, "Invalid")
		assertEqual(InterfaceShellMath.getCollectionTabState(math.huge, 1, 10).State, "Invalid")
	end

	return tests
end

return InterfaceShellMathSpec

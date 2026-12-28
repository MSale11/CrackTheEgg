local InterfaceShellMath = {
	BackpackTabs = {
		{ Id = "Pets", Label = "PETS", Enabled = true },
		{ Id = "Eggs", Label = "EGGS", Enabled = true },
		{ Id = "Items", Label = "ITEMS · BALD", Enabled = false },
	},
	QuestTabs = {
		{ Id = "Daily", Label = "DAILY · BALD", Enabled = false },
		{ Id = "Weekly", Label = "WEEKLY · BALD", Enabled = false },
		{ Id = "Normal", Label = "NORMAL · BALD", Enabled = false },
	},
	ToolSlotCount = 5,
}

local function normalizeInteger(value)
	local number = tonumber(value)
	if not number or number ~= number or number == math.huge or number == -math.huge or number % 1 ~= 0 then
		return nil
	end
	return number
end

function InterfaceShellMath.getBackpackTab(tabId)
	for _, tab in ipairs(InterfaceShellMath.BackpackTabs) do
		if tab.Id == tabId then
			return tab
		end
	end
	return nil
end

function InterfaceShellMath.isBackpackTabEnabled(tabId)
	local tab = InterfaceShellMath.getBackpackTab(tabId)
	return tab ~= nil and tab.Enabled == true
end

function InterfaceShellMath.getToolSlotState(slotIndex)
	local index = normalizeInteger(slotIndex)
	if not index or index < 1 or index > InterfaceShellMath.ToolSlotCount then
		return { State = "Invalid", Enabled = false }
	end
	return { State = "Placeholder", Enabled = false, SlotIndex = index }
end

function InterfaceShellMath.getCollectionTabState(tabIndex, rebirths, maxRebirths)
	local index = normalizeInteger(tabIndex)
	local maximum = normalizeInteger(maxRebirths)
	if not index or index < 1 or not maximum or maximum < 0 then
		return { State = "Invalid", Unlocked = false, HasData = false }
	end
	local rebirthCount = math.max(0, normalizeInteger(rebirths) or 0)
	if index == 1 then
		return { State = "Collection", Unlocked = true, HasData = true, Rebirth = 0, RequiredRebirths = 0 }
	end
	local rebirth = index - 1
	if rebirth > maximum then
		return { State = "Invalid", Unlocked = false, HasData = false, Rebirth = rebirth, RequiredRebirths = rebirth }
	end
	if rebirthCount < rebirth then
		return {
			State = "Locked",
			Unlocked = false,
			HasData = false,
			Rebirth = rebirth,
			RequiredRebirths = rebirth,
		}
	end
	return {
		State = "Placeholder",
		Unlocked = true,
		HasData = false,
		Rebirth = rebirth,
		RequiredRebirths = rebirth,
	}
end

return InterfaceShellMath

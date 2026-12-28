local MenuInputMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function MenuInputMathSpec.run(MenuInputMath)
	local tests = {}

	function tests.openIsIdempotentForActiveMenu()
		local nextMenu, previousMenu, changed = MenuInputMath.open(nil, "Inventory")
		assertEqual(nextMenu, "Inventory")
		assertEqual(previousMenu, nil)
		assertEqual(changed, true)
		nextMenu, previousMenu, changed = MenuInputMath.open(nextMenu, "Inventory")
		assertEqual(nextMenu, "Inventory")
		assertEqual(previousMenu, nil)
		assertEqual(changed, false)
	end

	function tests.switchingMenusReturnsPreviousOwner()
		local nextMenu, previousMenu, changed = MenuInputMath.open("Inventory", "Marketplace")
		assertEqual(nextMenu, "Marketplace")
		assertEqual(previousMenu, "Inventory")
		assertEqual(changed, true)
		nextMenu, previousMenu, changed = MenuInputMath.open(nextMenu, "")
		assertEqual(nextMenu, "Marketplace")
		assertEqual(previousMenu, nil)
		assertEqual(changed, false)
	end

	function tests.closeOnlyReleasesMatchingOwner()
		local nextMenu, changed = MenuInputMath.close("Inventory", "Marketplace")
		assertEqual(nextMenu, "Inventory")
		assertEqual(changed, false)
		nextMenu, changed = MenuInputMath.close("Inventory", "Inventory")
		assertEqual(nextMenu, nil)
		assertEqual(changed, true)
		nextMenu, changed = MenuInputMath.close(nil, "Inventory")
		assertEqual(nextMenu, nil)
		assertEqual(changed, false)
	end

	function tests.seatConfigurationPausesOnlyWhileSuspended()
		assertEqual(MenuInputMath.shouldConfigureSeat(false), true)
		assertEqual(MenuInputMath.shouldConfigureSeat(nil), true)
		assertEqual(MenuInputMath.shouldConfigureSeat(true), false)
	end

	function tests.modalProtectionCorrectsOnlyDuringActiveMenu()
		assertEqual(MenuInputMath.shouldCorrectModalValue("Inventory", "LockCenter", "Default"), true)
		assertEqual(MenuInputMath.shouldCorrectModalValue("Inventory", "Default", "Default"), false)
		assertEqual(MenuInputMath.shouldCorrectModalValue(nil, "LockCenter", "Default"), false)
		assertEqual(MenuInputMath.shouldCorrectModalValue("Marketplace", false, true), true)
	end

	return tests
end

return MenuInputMathSpec

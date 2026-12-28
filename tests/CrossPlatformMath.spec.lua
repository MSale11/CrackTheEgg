local CrossPlatformMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error(string.format("expected %s, got %s", tostring(expected), tostring(actual)), 2)
	end
end

function CrossPlatformMathSpec.run(CrossPlatformMath, GameConfig)
	local tests = {}
	local radius = GameConfig.Turret.TouchWeakspotAssistRadius

	function tests.touchAssistAcceptsOnlyVisibleWeakspotInsideRadius()
		assertEqual(CrossPlatformMath.isWeakspotAssistActive(500, 250, 1000, 500, true, radius), true)
		assertEqual(CrossPlatformMath.isWeakspotAssistActive(675, 250, 1000, 500, true, 0.35), true)
		assertEqual(CrossPlatformMath.isWeakspotAssistActive(676, 250, 1000, 500, true, 0.35), false)
		assertEqual(CrossPlatformMath.isWeakspotAssistActive(500, 250, 1000, 500, false, radius), false)
	end

	function tests.touchAssistNormalizesBySmallerViewportDimension()
		assertEqual(CrossPlatformMath.isWeakspotAssistActive(700, 250, 1000, 500, true, 0.35), false)
		assertEqual(CrossPlatformMath.isWeakspotAssistActive(700, 250, 1000, 500, true, 0.4), true)
		assertEqual(CrossPlatformMath.isWeakspotAssistActive(250, 700, 500, 1000, true, 0.35), false)
		assertEqual(CrossPlatformMath.isWeakspotAssistActive(250, 700, 500, 1000, true, 0.4), true)
	end

	function tests.touchAssistRejectsInvalidGeometry()
		assertEqual(CrossPlatformMath.isWeakspotAssistActive(0, 0, 0, 500, true, radius), false)
		assertEqual(CrossPlatformMath.isWeakspotAssistActive(0, 0, 500, -1, true, radius), false)
		assertEqual(CrossPlatformMath.isWeakspotAssistActive(nil, 0, 500, 500, true, radius), false)
		assertEqual(CrossPlatformMath.isWeakspotAssistActive(0, 0, 500, 500, true, -0.1), false)
		assertEqual(CrossPlatformMath.isWeakspotAssistActive(250, 250, 500, 500, true, 0), true)
		assertEqual(CrossPlatformMath.isWeakspotAssistActive(251, 250, 500, 500, true, 0), false)
	end

	function tests.dpadMappingContainsFourUniqueStationActions()
		local mapping = GameConfig.Gamepad.DpadWorldActions
		assertEqual(CrossPlatformMath.getWorldAction("Up", mapping), "Marketplace")
		assertEqual(CrossPlatformMath.getWorldAction("Right", mapping), "Fusion")
		assertEqual(CrossPlatformMath.getWorldAction("Down", mapping), "PetIndex")
		assertEqual(CrossPlatformMath.getWorldAction("Left", mapping), "Rebirth")
		local seen = {}
		for _, direction in ipairs({ "Up", "Right", "Down", "Left" }) do
			local action = CrossPlatformMath.getWorldAction(direction, mapping)
			assertEqual(seen[action], nil)
			seen[action] = true
		end
	end

	function tests.dpadMappingRejectsUnknownDirectionsAndInvalidActions()
		local mapping = GameConfig.Gamepad.DpadWorldActions
		assertEqual(CrossPlatformMath.getWorldAction("Diagonal", mapping), nil)
		assertEqual(CrossPlatformMath.getWorldAction(nil, mapping), nil)
		assertEqual(CrossPlatformMath.getWorldAction("Up", nil), nil)
		assertEqual(CrossPlatformMath.getWorldAction("Up", { Up = "" }), nil)
		assertEqual(CrossPlatformMath.getWorldAction("Up", { Up = 42 }), nil)
	end

	function tests.worldDpadRequiresUnprocessedGamepadInputOutsideMenusAndSeats()
		assertEqual(CrossPlatformMath.shouldHandleWorldDPad(true, false, false, false), true)
		assertEqual(CrossPlatformMath.shouldHandleWorldDPad(false, false, false, false), false)
		assertEqual(CrossPlatformMath.shouldHandleWorldDPad(true, true, false, false), false)
		assertEqual(CrossPlatformMath.shouldHandleWorldDPad(true, false, true, false), false)
		assertEqual(CrossPlatformMath.shouldHandleWorldDPad(true, false, false, true), false)
	end

	return tests
end

return CrossPlatformMathSpec

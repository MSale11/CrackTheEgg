local TelemetryMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error(string.format("expected %s, got %s", tostring(expected), tostring(actual)), 2)
	end
end

function TelemetryMathSpec.run(TelemetryMath)
	local tests = {}

	function tests.payloadIsStructuredAndSensitiveFieldsAreRemoved()
		local payload = TelemetryMath.buildPayload("first_hatch", 100, {
			userId = 42,
			dealt = 12.5,
			weakspot = true,
			receiptId = "secret-receipt",
			token = "secret-token",
			displayName = "PlayerName",
			["bad-key"] = 1,
			nested = {},
			infinite = math.huge,
			event = "override",
			timestamp = 1,
		})
		assertEqual(payload.event, "first_hatch")
		assertEqual(payload.timestamp, 100)
		assertEqual(payload.userId, 42)
		assertEqual(payload.dealt, 12.5)
		assertEqual(payload.weakspot, true)
		assertEqual(payload.receiptId, nil)
		assertEqual(payload.token, nil)
		assertEqual(payload.displayName, nil)
		assertEqual(payload["bad-key"], nil)
		assertEqual(payload.nested, nil)
		assertEqual(payload.infinite, nil)
		assertEqual(TelemetryMath.buildPayload("Invalid Event", 100, {}), nil)
		assertEqual(TelemetryMath.buildPayload("valid_event", math.huge, {}), nil)
	end

	function tests.firstEventIsMarkedOnlyOnce()
		local seen = {}
		assertEqual(TelemetryMath.markFirst(seen, "egg_ready"), true)
		assertEqual(TelemetryMath.markFirst(seen, "egg_ready"), false)
		assertEqual(TelemetryMath.markFirst(seen, "first_hatch"), true)
		assertEqual(TelemetryMath.markFirst(seen, ""), false)
		assertEqual(TelemetryMath.markFirst(nil, "egg_ready"), false)
	end

	function tests.ftueEvaluationHandlesTargetBoundaryAndInvalidTimes()
		local within = TelemetryMath.evaluateFtue(10, 130, 120)
		assertEqual(within.elapsedSeconds, 120)
		assertEqual(within.withinTarget, true)
		local outside = TelemetryMath.evaluateFtue(10, 130.01, 120)
		assertEqual(outside.withinTarget, false)
		assertEqual(TelemetryMath.evaluateFtue(10, 9, 120), nil)
		assertEqual(TelemetryMath.evaluateFtue(10, 20, 0), nil)
		assertEqual(TelemetryMath.evaluateFtue(nil, 20, 120), nil)
	end

	function tests.funnelProgressCountsOrderedStepsAndNextEvent()
		local steps = { "player_join", "egg_ready", "first_cannon_shot", "first_hatch" }
		local progress = TelemetryMath.getFunnelProgress({ player_join = true, egg_ready = true }, steps)
		assertEqual(progress.completed, 2)
		assertEqual(progress.total, 4)
		assertEqual(progress.nextEvent, "first_cannon_shot")
		progress = TelemetryMath.getFunnelProgress({ player_join = true, egg_ready = true, first_cannon_shot = true, first_hatch = true }, steps)
		assertEqual(progress.completed, 4)
		assertEqual(progress.nextEvent, nil)
		assertEqual(TelemetryMath.getFunnelProgress(nil, steps).total, 0)
	end

	return tests
end

return TelemetryMathSpec

local InitGuardSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertContains(value, expected)
	if not string.find(tostring(value), expected, 1, true) then
		error("Expected " .. tostring(value) .. " to contain " .. expected, 2)
	end
end

function InitGuardSpec.run(InitGuard)
	local tests = {}

	function tests.successfulOptionalInitReturnsResultWithoutErrorReport()
		local calls = 0
		local reported = nil
		local ok, result = InitGuard.runOptional("FusionService", function()
			calls += 1
			return 42
		end, function(message)
			reported = message
		end)
		assertEqual(ok, true)
		assertEqual(result, 42)
		assertEqual(calls, 1)
		assertEqual(reported, nil)
	end

	function tests.failedOptionalInitIsContainedAndDoesNotStopCore()
		local reported = nil
		local ok, result = InitGuard.runOptional("FusionClient", function()
			error("runtime failure")
		end, function(message)
			reported = message
		end)
		assertEqual(ok, false)
		assertContains(result, "runtime failure")
		assertContains(reported, "FusionClient")
		assertContains(reported, "runtime failure")
		local coreInitialized = false
		InitGuard.runOptional("Core", function()
			coreInitialized = true
		end)
		assertEqual(coreInitialized, true)
	end

	return tests
end

return InitGuardSpec

local RemoteMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error("Expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function fakeTypeof(value)
	if type(value) == "table" and value.X ~= nil and value.Y ~= nil and value.Z ~= nil then
		return "Vector3"
	end
	return type(value)
end

local function vector(x, y, z)
	return { X = x, Y = y, Z = z }
end

function RemoteMathSpec.run(RemoteMath)
	local tests = {}
	local definition = {
		Schema = { aimPosition = "Vector3", count = "number" },
		Optional = { clientShotId = "string" },
	}

	function tests.acceptsDeclaredRequiredAndOptionalFields()
		local payload = { aimPosition = vector(1, 2, 3), count = 2, clientShotId = "shot-1" }
		assertEqual(RemoteMath.validatePayload(payload, definition, fakeTypeof), true)
		assertEqual(RemoteMath.validatePayload({ aimPosition = vector(1, 2, 3), count = 2 }, definition, fakeTypeof), true)
	end

	function tests.rejectsMissingWrongAndUnknownFields()
		assertEqual(RemoteMath.validatePayload({ count = 2 }, definition, fakeTypeof), false)
		assertEqual(RemoteMath.validatePayload({ aimPosition = vector(1, 2, 3), count = "2" }, definition, fakeTypeof), false)
		assertEqual(RemoteMath.validatePayload({ aimPosition = vector(1, 2, 3), count = 2, admin = true }, definition, fakeTypeof), false)
		assertEqual(RemoteMath.validatePayload({ aimPosition = vector(1, 2, 3), count = 2, [1] = "extra" }, definition, fakeTypeof), false)
	end

	function tests.rejectsNonFiniteNumbersAndVectors()
		assertEqual(RemoteMath.validatePayload({ aimPosition = vector(1, 2, 3), count = 0 / 0 }, definition, fakeTypeof), false)
		assertEqual(RemoteMath.validatePayload({ aimPosition = vector(1, 2, 3), count = math.huge }, definition, fakeTypeof), false)
		assertEqual(RemoteMath.validatePayload({ aimPosition = vector(0 / 0, 2, 3), count = 2 }, definition, fakeTypeof), false)
		assertEqual(RemoteMath.validatePayload({ aimPosition = vector(1, math.huge, 3), count = 2 }, definition, fakeTypeof), false)
	end

	function tests.rejectsEmptyAndOversizedStrings()
		assertEqual(RemoteMath.validatePayload({ aimPosition = vector(1, 2, 3), count = 2, clientShotId = "" }, definition, fakeTypeof), false)
		assertEqual(RemoteMath.validatePayload({ aimPosition = vector(1, 2, 3), count = 2, clientShotId = string.rep("x", 129) }, definition, fakeTypeof), false)
		assertEqual(RemoteMath.validatePayload({ aimPosition = vector(1, 2, 3), count = 2, clientShotId = string.rep("x", 128) }, definition, fakeTypeof), true)
	end

	function tests.validatesDenseBoundedStringArrays()
		local arrayDefinition = {
			Schema = { petUids = "table" },
			ArrayTypes = { petUids = "string" },
			MaxItems = { petUids = 3 },
		}
		assertEqual(RemoteMath.validatePayload({ petUids = { "a", "b", "c" } }, arrayDefinition, fakeTypeof), true)
		assertEqual(RemoteMath.validatePayload({ petUids = { "a", 2, "c" } }, arrayDefinition, fakeTypeof), false)
		assertEqual(RemoteMath.validatePayload({ petUids = { [1] = "a", [3] = "c" } }, arrayDefinition, fakeTypeof), false)
		assertEqual(RemoteMath.validatePayload({ petUids = { "a", "b", "c", "d" } }, arrayDefinition, fakeTypeof), false)
		assertEqual(RemoteMath.validatePayload({ petUids = { "a", "b", "c", extra = "d" } }, arrayDefinition, fakeTypeof), false)
	end

	function tests.tokenBucketEnforcesBurstAndRefill()
		local bucket = RemoteMath.newBucket(0, 2)
		assertEqual(RemoteMath.consumeToken(bucket, 0, 2, 2), true)
		assertEqual(RemoteMath.consumeToken(bucket, 0, 2, 2), true)
		assertEqual(RemoteMath.consumeToken(bucket, 0, 2, 2), false)
		assertEqual(RemoteMath.consumeToken(bucket, 0.5, 2, 2), true)
		assertEqual(RemoteMath.consumeToken(bucket, 0.5, 2, 2), false)
	end

	function tests.tokenBucketFailsClosedOnInvalidState()
		local bucket = RemoteMath.newBucket(10, 2)
		assertEqual(RemoteMath.consumeToken(bucket, 9, 2, 2), false)
		assertEqual(RemoteMath.consumeToken(bucket, 0 / 0, 2, 2), false)
		assertEqual(RemoteMath.consumeToken(bucket, 10, 0, 2), false)
		assertEqual(RemoteMath.consumeToken(bucket, 10, 2, 0), false)
		assertEqual(RemoteMath.newBucket(0, 0), nil)
	end

	function tests.inFlightGuardRejectsReentryAndReleases()
		local inFlight = {}
		assertEqual(RemoteMath.beginRequest(inFlight, 42), true)
		assertEqual(RemoteMath.beginRequest(inFlight, 42), false)
		assertEqual(RemoteMath.beginRequest(inFlight, 43), true)
		RemoteMath.endRequest(inFlight, 42)
		assertEqual(RemoteMath.beginRequest(inFlight, 42), true)
		RemoteMath.endRequest(inFlight, 42)
		RemoteMath.endRequest(inFlight, 43)
	end

	return tests
end

return RemoteMathSpec

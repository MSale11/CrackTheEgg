local DataStoreMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error("Expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function DataStoreMathSpec.run(DataStoreMath)
	local tests = {}

	function tests.mutationAdvancesRevisionAndMarksDirty()
		local session = { revision = 0, dirty = false }
		assertEqual(DataStoreMath.recordMutation(session), true)
		assertEqual(session.revision, 1)
		assertEqual(session.dirty, true)
		assertEqual(DataStoreMath.getRevision(session), 1)
	end

	function tests.saveLockRejectsOverlapAndReleases()
		local session = {}
		assertEqual(DataStoreMath.tryBeginSave(session), true)
		assertEqual(DataStoreMath.tryBeginSave(session), false)
		DataStoreMath.endSave(session)
		assertEqual(DataStoreMath.tryBeginSave(session), true)
		DataStoreMath.endSave(session)
	end

	function tests.closingSessionOnlyAllowsReleaseSave()
		local session = { closing = true }
		assertEqual(DataStoreMath.tryBeginSave(session), false)
		assertEqual(DataStoreMath.tryBeginSave(session, true), true)
		DataStoreMath.endSave(session)
	end

	function tests.saveCompletionPreservesNewerDirtyRevision()
		local session = { revision = 1, dirty = true }
		local captured = DataStoreMath.getRevision(session)
		DataStoreMath.recordMutation(session)
		assertEqual(DataStoreMath.completeSave(session, captured, true), true)
		assertEqual(session.dirty, true)
		assertEqual(DataStoreMath.completeSave(session, 2, true), false)
		assertEqual(session.dirty, false)
	end

	function tests.failedSaveKeepsDataDirty()
		local session = { revision = 4, dirty = true }
		assertEqual(DataStoreMath.completeSave(session, 4, false), true)
		assertEqual(session.dirty, true)
	end

	return tests
end

return DataStoreMathSpec

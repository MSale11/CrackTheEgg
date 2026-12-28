local DataStoreMath = {}

local function isFiniteNumber(value)
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function DataStoreMath.getRevision(session)
	if type(session) ~= "table" then
		return 0
	end
	local revision = tonumber(session.revision)
	if not isFiniteNumber(revision) or revision < 0 then
		return 0
	end
	return revision
end

function DataStoreMath.recordMutation(session)
	if type(session) ~= "table" then
		return false
	end
	session.revision = DataStoreMath.getRevision(session) + 1
	session.dirty = true
	return true
end

function DataStoreMath.tryBeginSave(session, allowClosing)
	if type(session) ~= "table" or session.saving == true then
		return false
	end
	if session.closing == true and allowClosing ~= true then
		return false
	end
	session.saving = true
	return true
end

function DataStoreMath.endSave(session)
	if type(session) == "table" then
		session.saving = nil
	end
end

function DataStoreMath.completeSave(session, revision, ok)
	if type(session) ~= "table" then
		return false
	end
	if ok == true and DataStoreMath.getRevision(session) == revision then
		session.dirty = false
	else
		session.dirty = true
	end
	return session.dirty == true
end

return DataStoreMath

local RemoteMath = {
	MaxStringLength = 128,
	MaxTableItems = 16,
}

local function isFiniteNumber(value)
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function valueType(value, typeofFn)
	if typeofFn then
		return typeofFn(value)
	end
	return type(value)
end

local function getMaxStringLength(definition)
	local configured = definition.MaxStringLength
	if isFiniteNumber(configured) and configured >= 0 and configured % 1 == 0 then
		return configured
	end
	return RemoteMath.MaxStringLength
end

local function isValidString(value, definition)
	return type(value) == "string" and #value > 0 and #value <= getMaxStringLength(definition)
end

local function isFiniteVector(value)
	local ok, result = pcall(function()
		return isFiniteNumber(value.X) and isFiniteNumber(value.Y) and isFiniteNumber(value.Z)
	end)
	return ok and result == true
end

local function validateArray(value, elementType, definition, key, typeofFn)
	local maxItems = RemoteMath.MaxTableItems
	if type(definition.MaxItems) == "table" and definition.MaxItems[key] ~= nil then
		maxItems = definition.MaxItems[key]
	end
	if not isFiniteNumber(maxItems) or maxItems < 0 or maxItems % 1 ~= 0 then
		return false
	end
	local count = 0
	for index, child in pairs(value) do
		count += 1
		if count > maxItems or not isFiniteNumber(index) or index < 1 or index % 1 ~= 0 then
			return false
		end
		if valueType(child, typeofFn) ~= elementType then
			return false
		end
		if elementType == "string" and not isValidString(child, definition) then
			return false
		end
		if elementType == "number" and not isFiniteNumber(child) then
			return false
		end
	end
	for index = 1, count do
		if value[index] == nil then
			return false
		end
	end
	return true
end

local function validateValue(value, expectedType, definition, key, typeofFn)
	if valueType(value, typeofFn) ~= expectedType then
		return false
	end
	if expectedType == "number" then
		return isFiniteNumber(value)
	end
	if expectedType == "string" then
		return isValidString(value, definition)
	end
	if expectedType == "Vector3" then
		return isFiniteVector(value)
	end
	if expectedType == "table" then
		if type(definition.ArrayTypes) ~= "table" or type(definition.ArrayTypes[key]) ~= "string" then
			return false
		end
		return validateArray(value, definition.ArrayTypes[key], definition, key, typeofFn)
	end
	return true
end

function RemoteMath.validatePayload(payload, definition, typeofFn)
	if type(payload) ~= "table" or type(definition) ~= "table" then
		return false
	end
	local schema = definition.Schema or {}
	local optional = definition.Optional or {}
	if type(schema) ~= "table" or type(optional) ~= "table" then
		return false
	end
	for key in pairs(payload) do
		if type(key) ~= "string" or (schema[key] == nil and optional[key] == nil) then
			return false
		end
	end
	for key, expectedType in pairs(schema) do
		if type(expectedType) ~= "string" or not validateValue(payload[key], expectedType, definition, key, typeofFn) then
			return false
		end
	end
	for key, expectedType in pairs(optional) do
		if payload[key] ~= nil and (type(expectedType) ~= "string" or not validateValue(payload[key], expectedType, definition, key, typeofFn)) then
			return false
		end
	end
	return true
end

function RemoteMath.newBucket(now, burst)
	if not isFiniteNumber(now) or not isFiniteNumber(burst) or burst < 1 or burst % 1 ~= 0 then
		return nil
	end
	return {
		Tokens = burst,
		UpdatedAt = now,
	}
end

function RemoteMath.consumeToken(bucket, now, refillPerSecond, burst)
	if
		type(bucket) ~= "table"
		or not isFiniteNumber(now)
		or not isFiniteNumber(refillPerSecond)
		or refillPerSecond <= 0
		or not isFiniteNumber(burst)
		or burst < 1
		or burst % 1 ~= 0
		or not isFiniteNumber(bucket.Tokens)
		or not isFiniteNumber(bucket.UpdatedAt)
		or now < bucket.UpdatedAt
	then
		return false
	end
	local tokens = math.min(burst, bucket.Tokens + (now - bucket.UpdatedAt) * refillPerSecond)
	bucket.Tokens = tokens
	bucket.UpdatedAt = now
	if tokens < 1 then
		return false
	end
	bucket.Tokens = tokens - 1
	return true
end

function RemoteMath.beginRequest(inFlight, key)
	if type(inFlight) ~= "table" or key == nil or (type(key) == "number" and not isFiniteNumber(key)) then
		return false
	end
	if inFlight[key] then
		return false
	end
	inFlight[key] = true
	return true
end

function RemoteMath.endRequest(inFlight, key)
	if type(inFlight) == "table" and key ~= nil then
		inFlight[key] = nil
	end
end

return RemoteMath

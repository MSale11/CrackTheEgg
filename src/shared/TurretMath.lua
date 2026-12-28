local TurretMath = {}

local function isFiniteNumber(value)
	local number = tonumber(value)
	return number ~= nil and number == number and math.abs(number) < math.huge
end

local function isFiniteVector(value)
	if value == nil then
		return false
	end
	local ok, result = pcall(function()
		return isFiniteNumber(value.X) and isFiniteNumber(value.Y) and isFiniteNumber(value.Z)
	end)
	return ok and result == true
end

function TurretMath.getProjectionDistance(rayOrigin, rayDirection, targetPosition, maxDistance)
	if
		not isFiniteVector(rayOrigin)
		or not isFiniteVector(rayDirection)
		or not isFiniteVector(targetPosition)
		or not isFiniteNumber(maxDistance)
		or tonumber(maxDistance) <= 0
	then
		return nil
	end
	local length = math.sqrt(rayDirection.X ^ 2 + rayDirection.Y ^ 2 + rayDirection.Z ^ 2)
	if length <= 0 then
		return nil
	end
	local directionX = rayDirection.X / length
	local directionY = rayDirection.Y / length
	local directionZ = rayDirection.Z / length
	local distance = (targetPosition.X - rayOrigin.X) * directionX
		+ (targetPosition.Y - rayOrigin.Y) * directionY
		+ (targetPosition.Z - rayOrigin.Z) * directionZ
	if distance <= 0 or distance > tonumber(maxDistance) then
		return nil
	end
	return distance
end

function TurretMath.isDismountComplete(seatPart, occupant)
	return seatPart == nil and occupant == nil
end

function TurretMath.isSeatedAtSeat(seatPart, occupant, expectedSeat, expectedHumanoid)
	if expectedSeat == nil or expectedHumanoid == nil then
		return false
	end
	return seatPart == expectedSeat or occupant == expectedHumanoid
end

function TurretMath.isOwnTurretSeat(seatName, parentName, userId)
	return seatName == "TurretSeat" and parentName == "CannonPad_" .. tostring(userId)
end

function TurretMath.shouldUseFirstPerson(seated, interfaceProtectionSuspended)
	return seated == true and interfaceProtectionSuspended ~= true
end

function TurretMath.hasSeatContext(serverSeated, ownSeat)
	return serverSeated == true or ownSeat == true
end

function TurretMath.evaluateToggle(distance, maxDistance, isSeated, occupiedByOther)
	if isSeated then
		return "stand"
	end
	if occupiedByOther then
		return nil, "SeatOccupied"
	end
	if distance > maxDistance then
		return nil, "TooFar"
	end
	return "sit"
end

return TurretMath

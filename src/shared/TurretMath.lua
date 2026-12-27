local TurretMath = {}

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

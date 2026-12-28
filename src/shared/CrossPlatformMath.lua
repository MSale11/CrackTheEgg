local CrossPlatformMath = {}

local function finiteNumber(value)
	local number = tonumber(value)
	if not number or number ~= number or number == math.huge or number == -math.huge then
		return nil
	end
	return number
end

function CrossPlatformMath.isWeakspotAssistActive(screenX, screenY, viewportX, viewportY, onScreen, maxNormalizedDistance)
	local x = finiteNumber(screenX)
	local y = finiteNumber(screenY)
	local width = finiteNumber(viewportX)
	local height = finiteNumber(viewportY)
	local maximum = finiteNumber(maxNormalizedDistance)
	if
		not x
		or not y
		or not width
		or not height
		or not maximum
		or onScreen ~= true
		or width <= 0
		or height <= 0
		or maximum < 0
	then
		return false
	end
	local deltaX = x - width / 2
	local deltaY = y - height / 2
	local normalizedDistance = math.sqrt(deltaX * deltaX + deltaY * deltaY) / math.min(width, height)
	return normalizedDistance <= maximum
end

return CrossPlatformMath

local StationLayoutMath = {}

function StationLayoutMath.getRingPosition(ring, angleDeg)
	if type(ring) ~= "table" then
		return nil
	end
	local radius = tonumber(ring.Radius)
	local angle = tonumber(angleDeg)
	if not radius or radius <= 0 or not angle then
		return nil
	end
	local radians = math.rad(angle)
	return {
		X = (tonumber(ring.CenterX) or 0) + radius * math.cos(radians),
		Y = tonumber(ring.Y) or 0,
		Z = (tonumber(ring.CenterZ) or 0) + radius * math.sin(radians),
	}
end

function StationLayoutMath.getPlayerOrigin(index, config)
	if type(config) ~= "table" then
		return nil
	end
	local rawIndex = tonumber(index)
	if not rawIndex or rawIndex < 0 or rawIndex ~= math.floor(rawIndex) then
		return nil
	end
	local column = rawIndex % 2
	local row = math.floor(rawIndex / 2)
	local z = nil
	if type(config.RowOffsets) == "table" then
		z = tonumber(config.RowOffsets[row + 1])
		if z == nil then
			return nil
		end
	else
		z = (row - 1.5) * (tonumber(config.RowSpacing) or 0) + (tonumber(config.CenterZ) or 0)
	end
	return {
		X = (column - 0.5) * (tonumber(config.ColumnSpacing) or 0),
		Y = 0,
		Z = z,
	}
end

return StationLayoutMath

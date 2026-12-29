local FormationMath = {}

local function finiteNumber(value)
	local number = tonumber(value)
	if not number or number ~= number or number == math.huge or number == -math.huge then
		return nil
	end
	return number
end

function FormationMath.getSlotOffset(slotIndex, config)
	if type(config) ~= "table" then
		return nil
	end
	local rawIndex = tonumber(slotIndex)
	local maxSlots = math.floor(tonumber(config.MaxSlots) or 0)
	local index = math.floor(rawIndex or 0)
	if not rawIndex or rawIndex ~= index or maxSlots < 1 or index < 1 or index > maxSlots then
		return nil
	end
	local visualScale = finiteNumber(config.VisualScale) or 1
	local radiusX = finiteNumber(config.FormationRadiusX)
	local radiusZ = finiteNumber(config.FormationRadiusZ)
	if radiusX ~= nil or radiusZ ~= nil then
		if not radiusX or not radiusZ or radiusX < 0 or radiusZ < 0 or visualScale < 0 then
			return nil
		end
		local angle = math.rad(18 + (index - 1) * 360 / maxSlots)
		return {
			X = math.sin(angle) * radiusX,
			Y = 0.15 * visualScale,
			Z = math.cos(angle) * radiusZ,
		}
	end
	local columnSpacing = finiteNumber(config.ColumnSpacing) or 0
	return {
		X = ((index - 1) - (maxSlots - 1) / 2) * columnSpacing,
		Y = 0.15 * visualScale,
		Z = finiteNumber(config.FormationZOffset) or 0,
	}
end

function FormationMath.getRowWidth(config)
	if type(config) ~= "table" then
		return 0
	end
	local maxSlots = math.max(0, math.floor(tonumber(config.MaxSlots) or 0))
	if maxSlots == 0 then
		return 0
	end
	local visualScale = math.max(0, finiteNumber(config.VisualScale) or 0)
	local radiusX = finiteNumber(config.FormationRadiusX)
	local radiusZ = finiteNumber(config.FormationRadiusZ)
	if radiusX ~= nil or radiusZ ~= nil then
		if not radiusX or not radiusZ or radiusX < 0 or radiusZ < 0 then
			return 0
		end
		return 2 * (radiusX + 0.82 * visualScale)
	end
	local columnSpacing = math.max(0, finiteNumber(config.ColumnSpacing) or 0)
	return (maxSlots - 1) * columnSpacing + 1.64 * visualScale
end

function FormationMath.getStationGap(stationConfig, slotsConfig)
	if type(stationConfig) ~= "table" then
		return 0
	end
	return (tonumber(stationConfig.ColumnSpacing) or 0) - FormationMath.getRowWidth(slotsConfig)
end

return FormationMath

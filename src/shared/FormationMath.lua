local FormationMath = {}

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
	local columnSpacing = tonumber(config.ColumnSpacing) or 0
	local visualScale = tonumber(config.VisualScale) or 1
	return {
		X = ((index - 1) - (maxSlots - 1) / 2) * columnSpacing,
		Y = 0.15 * visualScale,
		Z = tonumber(config.FormationZOffset) or 0,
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
	local columnSpacing = math.max(0, tonumber(config.ColumnSpacing) or 0)
	local visualScale = math.max(0, tonumber(config.VisualScale) or 0)
	return (maxSlots - 1) * columnSpacing + 1.64 * visualScale
end

function FormationMath.getStationGap(stationConfig, slotsConfig)
	if type(stationConfig) ~= "table" then
		return 0
	end
	return (tonumber(stationConfig.ColumnSpacing) or 0) - FormationMath.getRowWidth(slotsConfig)
end

return FormationMath

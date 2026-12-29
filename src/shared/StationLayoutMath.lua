local StationLayoutMath = {}

local serviceDefinitions = {
	{ Id = "Leaderboard", Config = "Leaderboards", Width = 48, Depth = 8, OffsetZ = 0, Rotated = true },
	{ Id = "Fusion", Config = "FusionStation", Width = 30, Depth = 24, OffsetZ = 0, Rotated = true },
	{ Id = "Marketplace", Config = "Marketplace", Width = 10, Depth = 7, OffsetZ = 0, Rotated = false, ScaleProperty = "VisualScale" },
	{ Id = "Rebirth", Config = "RebirthStation", Width = 18, Depth = 16, OffsetZ = 0, Rotated = true },
	{ Id = "PetIndex", Config = "PetIndexStation", Width = 36, Depth = 11, OffsetZ = -1.5, Rotated = true },
}

local function finiteNumber(value)
	local number = tonumber(value)
	if not number or number ~= number or number == math.huge or number == -math.huge then
		return nil
	end
	return number
end

local function makeFootprint(id, kind, centerX, centerZ, uxX, uxZ, uzX, uzZ, halfWidth, halfDepth)
	return {
		Id = id,
		Kind = kind,
		CenterX = centerX,
		CenterZ = centerZ,
		UxX = uxX,
		UxZ = uxZ,
		UzX = uzX,
		UzZ = uzZ,
		HalfWidth = halfWidth,
		HalfDepth = halfDepth,
	}
end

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
	if type(config.Angles) == "table" then
		local angle = tonumber(config.Angles[rawIndex + 1])
		local radius = tonumber(config.RingRadius) or 0
		if not angle or radius <= 0 then
			return nil
		end
		local radians = math.rad(angle)
		return {
			X = radius * math.cos(radians),
			Y = 0,
			Z = radius * math.sin(radians),
		}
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

function StationLayoutMath.getPlayerFrame(index, config, bossPosition)
	local origin = StationLayoutMath.getPlayerOrigin(index, config)
	if not origin or type(bossPosition) ~= "table" then
		return nil
	end
	local targetX = tonumber(bossPosition.X)
	local targetZ = tonumber(bossPosition.Z)
	if not targetX or not targetZ then
		return nil
	end
	local deltaX = targetX - origin.X
	local deltaZ = targetZ - origin.Z
	local length = math.sqrt(deltaX * deltaX + deltaZ * deltaZ)
	if length <= 0 then
		return nil
	end
	local forwardX = deltaX / length
	local forwardZ = deltaZ / length
	return {
		X = origin.X,
		Y = origin.Y,
		Z = origin.Z,
		ForwardX = forwardX,
		ForwardZ = forwardZ,
		RightX = -forwardZ,
		RightZ = forwardX,
	}
end

function StationLayoutMath.getFormationPosition(frame, offset)
	if type(frame) ~= "table" or type(offset) ~= "table" then
		return nil
	end
	local x = finiteNumber(offset.X)
	local y = finiteNumber(offset.Y)
	local z = finiteNumber(offset.Z)
	if not x or not y or not z then
		return nil
	end
	return {
		X = frame.X + frame.RightX * x + frame.ForwardX * z,
		Y = frame.Y + y,
		Z = frame.Z + frame.RightZ * x + frame.ForwardZ * z,
	}
end

function StationLayoutMath.getServiceFootprints(config)
	if type(config) ~= "table" then
		return {}
	end
	local footprints = {}
	for _, definition in ipairs(serviceDefinitions) do
		local section = config[definition.Config]
		local position = type(section) == "table" and section.Position or nil
		local x = position and finiteNumber(position.X) or nil
		local z = position and finiteNumber(position.Z) or nil
		if x and z then
			local uxX, uxZ, uzX, uzZ = 1, 0, 0, 1
			if definition.Rotated then
				local length = math.sqrt(x * x + z * z)
				if length > 0 then
					uzX = x / length
					uzZ = z / length
					uxX = uzZ
					uxZ = -uzX
				end
			end
			local centerX = x + uzX * definition.OffsetZ
			local centerZ = z + uzZ * definition.OffsetZ
			local scale = 1
			if definition.ScaleProperty then
				scale = finiteNumber(section[definition.ScaleProperty]) or 1
				if scale <= 0 then
					scale = 1
				end
			end
			table.insert(footprints, makeFootprint(
				definition.Id,
				"Service",
				centerX,
				centerZ,
				uxX,
				uxZ,
				uzX,
				uzZ,
				definition.Width * scale / 2,
				definition.Depth * scale / 2
			))
		end
	end
	return footprints
end

function StationLayoutMath.getPlayerFootprints(config)
	if type(config) ~= "table" or type(config.Station) ~= "table" or type(config.Slots) ~= "table" or type(config.Boss) ~= "table" then
		return {}
	end
	local slots = config.Slots
	local maxSlots = math.max(0, math.floor(tonumber(slots.MaxSlots) or 0))
	local visualScale = math.max(0, tonumber(slots.VisualScale) or 0)
	local rowWidth = math.max(0, maxSlots - 1) * math.max(0, tonumber(slots.ColumnSpacing) or 0) + 1.64 * visualScale
	local halfDepth = 1.64 * visualScale / 2
	local formationZOffset = tonumber(slots.FormationZOffset) or 0
	local maxPlayers = math.max(0, math.floor(tonumber(config.MaxPlayers) or 0))
	local footprints = {}
	for index = 0, maxPlayers - 1 do
		local frame = StationLayoutMath.getPlayerFrame(index, config.Station, config.Boss.Position)
		if frame then
			local center = StationLayoutMath.getFormationPosition(frame, { X = 0, Y = 0, Z = formationZOffset })
			table.insert(footprints, makeFootprint(
				"Player_" .. tostring(index),
				"Player",
				center.X,
				center.Z,
				frame.RightX,
				frame.RightZ,
				frame.ForwardX,
				frame.ForwardZ,
				rowWidth / 2,
				halfDepth
			))
		end
	end
	return footprints
end

function StationLayoutMath.getPlayerPlatforms(config)
	if type(config) ~= "table" or type(config.World) ~= "table" or type(config.Station) ~= "table" or type(config.Boss) ~= "table" then
		return {}
	end
	local mainRadius = finiteNumber(config.World.MainPlatformRadius) or 0
	local playerRadius = finiteNumber(config.World.PlayerPlatformRadius) or 0
	local ringRadius = finiteNumber(config.Station.RingRadius) or 0
	local bridgeWidth = finiteNumber(config.Station.BridgeWidth) or 0
	local bridgeOverlap = finiteNumber(config.Station.BridgeOverlap) or 0
	local maxPlayers = math.max(0, math.floor(tonumber(config.MaxPlayers) or 0))
	local platforms = {}
	for index = 0, maxPlayers - 1 do
		local frame = StationLayoutMath.getPlayerFrame(index, config.Station, config.Boss.Position)
		if frame and mainRadius > 0 and playerRadius > 0 and ringRadius > 0 and bridgeWidth > 0 then
			local radialLength = math.sqrt(frame.X * frame.X + frame.Z * frame.Z)
			local radialX = frame.X / radialLength
			local radialZ = frame.Z / radialLength
			local bridgeStart = mainRadius - bridgeOverlap
			local bridgeEnd = ringRadius - playerRadius + bridgeOverlap
			local bridgeCenter = (bridgeStart + bridgeEnd) / 2
			table.insert(platforms, {
				Index = index,
				Frame = frame,
				Radius = playerRadius,
				Bridge = {
					CenterX = radialX * bridgeCenter,
					CenterZ = radialZ * bridgeCenter,
					RadialX = radialX,
					RadialZ = radialZ,
					Length = bridgeEnd - bridgeStart,
					Width = bridgeWidth,
				},
			})
		end
	end
	return platforms
end

function StationLayoutMath.getBridgeFootprints(config)
	local footprints = {}
	for _, platform in ipairs(StationLayoutMath.getPlayerPlatforms(config)) do
		local bridge = platform.Bridge
		table.insert(footprints, makeFootprint(
			"Bridge_" .. tostring(platform.Index),
			"Bridge",
			bridge.CenterX,
			bridge.CenterZ,
			-bridge.RadialZ,
			bridge.RadialX,
			bridge.RadialX,
			bridge.RadialZ,
			bridge.Width / 2,
			bridge.Length / 2
		))
	end
	return footprints
end

function StationLayoutMath.getNatureFootprints(config)
	if type(config) ~= "table" or type(config.Placements) ~= "table" then
		return {}
	end
	local footprints = {}
	for _, placement in ipairs(config.Placements) do
		local x = finiteNumber(placement.X)
		local z = finiteNumber(placement.Z)
		local scale = finiteNumber(placement.Scale)
		local width = finiteNumber(placement.Width)
		local depth = finiteNumber(placement.Depth)
		if x and z and scale and scale > 0 and width and width > 0 and depth and depth > 0 then
			local radians = math.rad(tonumber(placement.RotationY) or 0)
			local cosine = math.cos(radians)
			local sine = math.sin(radians)
			table.insert(footprints, makeFootprint(
				tostring(placement.Id),
				"Nature",
				x,
				z,
				cosine,
				-sine,
				sine,
				cosine,
				width * scale / 2,
				depth * scale / 2
			))
		end
	end
	return footprints
end

function StationLayoutMath.getCorners(footprint)
	if type(footprint) ~= "table" then
		return {}
	end
	local corners = {}
	for _, side in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
		local xOffset = side[1] * footprint.HalfWidth
		local zOffset = side[2] * footprint.HalfDepth
		table.insert(corners, {
			X = footprint.CenterX + footprint.UxX * xOffset + footprint.UzX * zOffset,
			Z = footprint.CenterZ + footprint.UxZ * xOffset + footprint.UzZ * zOffset,
		})
	end
	return corners
end

local function dot(first, second)
	return first.X * second.X + first.Z * second.Z
end

local function getAxes(footprint)
	return {
		{ X = footprint.UxX, Z = footprint.UxZ },
		{ X = footprint.UzX, Z = footprint.UzZ },
	}
end

local function getProjection(corners, axis)
	local minimum = math.huge
	local maximum = -math.huge
	for _, corner in ipairs(corners) do
		local projection = dot(corner, axis)
		minimum = math.min(minimum, projection)
		maximum = math.max(maximum, projection)
	end
	return minimum, maximum
end

function StationLayoutMath.overlaps(first, second)
	if type(first) ~= "table" or type(second) ~= "table" then
		return false
	end
	local firstCorners = StationLayoutMath.getCorners(first)
	local secondCorners = StationLayoutMath.getCorners(second)
	for _, axis in ipairs(getAxes(first)) do
		local firstMin, firstMax = getProjection(firstCorners, axis)
		local secondMin, secondMax = getProjection(secondCorners, axis)
		if firstMax <= secondMin + 0.0000001 or secondMax <= firstMin + 0.0000001 then
			return false
		end
	end
	for _, axis in ipairs(getAxes(second)) do
		local firstMin, firstMax = getProjection(firstCorners, axis)
		local secondMin, secondMax = getProjection(secondCorners, axis)
		if firstMax <= secondMin + 0.0000001 or secondMax <= firstMin + 0.0000001 then
			return false
		end
	end
	return true
end

local function subtract(first, second)
	return { X = first.X - second.X, Z = first.Z - second.Z }
end

local function length(vector)
	return math.sqrt(dot(vector, vector))
end

local function pointSegmentDistance(point, startPoint, endPoint)
	local segment = subtract(endPoint, startPoint)
	local denominator = dot(segment, segment)
	if denominator <= 0.000000000001 then
		return length(subtract(point, startPoint))
	end
	local relative = subtract(point, startPoint)
	local t = math.max(0, math.min(1, dot(relative, segment) / denominator))
	local closest = { X = startPoint.X + segment.X * t, Z = startPoint.Z + segment.Z * t }
	return length(subtract(point, closest))
end

local function segmentDistance(firstStart, firstEnd, secondStart, secondEnd)
	return math.min(
		pointSegmentDistance(firstStart, secondStart, secondEnd),
		pointSegmentDistance(firstEnd, secondStart, secondEnd),
		pointSegmentDistance(secondStart, firstStart, firstEnd),
		pointSegmentDistance(secondEnd, firstStart, firstEnd)
	)
end

function StationLayoutMath.getDistance(first, second)
	if StationLayoutMath.overlaps(first, second) then
		return 0
	end
	local firstCorners = StationLayoutMath.getCorners(first)
	local secondCorners = StationLayoutMath.getCorners(second)
	local minimum = math.huge
	for firstIndex = 1, 4 do
		local firstStart = firstCorners[firstIndex]
		local firstEnd = firstCorners[firstIndex % 4 + 1]
		for secondIndex = 1, 4 do
			local secondStart = secondCorners[secondIndex]
			local secondEnd = secondCorners[secondIndex % 4 + 1]
			minimum = math.min(minimum, segmentDistance(firstStart, firstEnd, secondStart, secondEnd))
		end
	end
	return minimum
end

function StationLayoutMath.getMinimumClearance(firstGroup, secondGroup)
	local minimum = nil
	for _, first in ipairs(firstGroup or {}) do
		for _, second in ipairs(secondGroup or {}) do
			local distance = StationLayoutMath.getDistance(first, second)
			if not minimum or distance < minimum.Distance then
				minimum = { Distance = distance, FirstId = first.Id, SecondId = second.Id }
			end
		end
	end
	return minimum
end

function StationLayoutMath.getMaximumRadius(footprints, origin)
	local originX = type(origin) == "table" and finiteNumber(origin.X) or 0
	local originZ = type(origin) == "table" and finiteNumber(origin.Z) or 0
	local maximum = 0
	for _, footprint in ipairs(footprints or {}) do
		for _, corner in ipairs(StationLayoutMath.getCorners(footprint)) do
			local deltaX = corner.X - originX
			local deltaZ = corner.Z - originZ
			maximum = math.max(maximum, math.sqrt(deltaX * deltaX + deltaZ * deltaZ))
		end
	end
	return maximum
end

return StationLayoutMath

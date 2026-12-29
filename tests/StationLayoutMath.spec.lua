local StationLayoutMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertNear(actual, expected, tolerance)
	if math.abs(actual - expected) > (tolerance or 0.0001) then
		error(string.format("Values differ: expected %.4f, got %.4f", expected, actual), 2)
	end
end

local function joinGroups(first, second)
	local result = {}
	for _, item in ipairs(first) do
		table.insert(result, item)
	end
	for _, item in ipairs(second) do
		table.insert(result, item)
	end
	return result
end

local function getMinimumPairClearance(StationLayoutMath, footprints, playerMode)
	local minimum = nil
	for firstIndex = 1, #footprints - 1 do
		for secondIndex = firstIndex + 1, #footprints do
			local first = footprints[firstIndex]
			local second = footprints[secondIndex]
			local include = true
			if playerMode == "cross" and first.PlayerIndex == second.PlayerIndex then
				include = false
			elseif playerMode == "own" and first.PlayerIndex ~= second.PlayerIndex then
				include = false
			end
			if include then
				local distance = StationLayoutMath.getDistance(first, second)
				if not minimum or distance < minimum.Distance then
					minimum = { Distance = distance, FirstId = first.Id, SecondId = second.Id }
				end
			end
		end
	end
	return minimum
end

local function getPlayerParts(footprints, playerIndex, kind)
	local result = {}
	for _, footprint in ipairs(footprints) do
		if footprint.PlayerIndex == playerIndex and footprint.Kind == kind then
			table.insert(result, footprint)
		end
	end
	return result
end

local function getLocalOffset(frame, footprint)
	local deltaX = footprint.CenterX - frame.X
	local deltaZ = footprint.CenterZ - frame.Z
	return {
		X = deltaX * frame.RightX + deltaZ * frame.RightZ,
		Z = deltaX * frame.ForwardX + deltaZ * frame.ForwardZ,
	}
end

function StationLayoutMathSpec.run(StationLayoutMath, GameConfig, NatureDecorConfig, FormationMath)
	local tests = {}
	local entries = {
		{ config = "Leaderboards", angle = "Leaderboard", x = 42.43, z = -17.43 },
		{ config = "FusionStation", angle = "Fusion", x = 55.43, z = 47.96 },
		{ config = "Marketplace", angle = "Marketplace", x = 0, z = 85 },
		{ config = "RecycleStation", angle = "Recycle", x = -42.43, z = 67.43 },
		{ config = "RebirthStation", angle = "Rebirth", x = -55.43, z = 47.96 },
		{ config = "PetIndexStation", angle = "PetIndex", x = -42.43, z = -17.43 },
	}

	function tests.servicePositionsMatchConfiguredRing()
		for _, entry in ipairs(entries) do
			local position = GameConfig[entry.config].Position
			local calculated = StationLayoutMath.getRingPosition(
				GameConfig.Station.ServiceRing,
				GameConfig.Station.ServiceAngles[entry.angle]
			)
			assertNear(position.X, calculated.X, 0.011)
			assertNear(position.Z, calculated.Z, 0.011)
			assertNear(position.X, entry.x, 0.011)
			assertNear(position.Z, entry.z, 0.011)
			assertEqual(position.Y, 0)
		end
	end

	function tests.serviceArcLeavesEggQuarterOpen()
		local angles = GameConfig.Station.ServiceAngles
		local ordered = {
			angles.Leaderboard,
			angles.Fusion,
			angles.Marketplace,
			angles.Recycle,
			angles.Rebirth,
			angles.PetIndex,
		}
		local expected = { -45, 22.5, 90, 135, 157.5, 225 }
		assertEqual(#ordered, #expected)
		for index, angle in ipairs(expected) do
			assertNear(ordered[index], angle)
		end
		local gapEnd = ordered[1] + 360
		assertNear(gapEnd - ordered[#ordered], 90)
		assertNear((ordered[#ordered] + gapEnd) / 2, 270)
		assert(GameConfig.Boss.Position.Z < 0)
		for _, entry in ipairs(entries) do
			assert(GameConfig[entry.config].Position.Z >= -17.43)
		end
	end

	function tests.recycleStationKeepsDedicatedClearance()
		local services = StationLayoutMath.getServiceFootprints(GameConfig)
		local recycle = nil
		local others = {}
		for _, service in ipairs(services) do
			if service.Id == "Recycle" then
				recycle = service
			else
				table.insert(others, service)
			end
		end
		assert(recycle ~= nil)
		local players = StationLayoutMath.getPlayerFootprints(GameConfig, FormationMath)
		local nature = StationLayoutMath.getNatureFootprints(NatureDecorConfig)
		assert(StationLayoutMath.getMinimumClearance({ recycle }, others).Distance > 0)
		assert(StationLayoutMath.getMinimumClearance({ recycle }, players).Distance > 0)
		assert(
			StationLayoutMath.getMinimumClearance(nature, { recycle }).Distance
				>= NatureDecorConfig.MinimumWorldClearance
		)
	end

	function tests.playerOriginsUseConfiguredRows()
		local rows = { -130, -90, 5, 90 }
		local spacings = { 120, 120, 180, 120 }
		for index = 0, GameConfig.MaxPlayers - 1 do
			local origin = StationLayoutMath.getPlayerOrigin(index, GameConfig.Station)
			local row = math.floor(index / 2)
			local expectedX = (index % 2 - 0.5) * spacings[row + 1]
			assertNear(origin.X, expectedX)
			assertNear(origin.Z, rows[row + 1])
			assertEqual(origin.Y, 0)
		end
		assertNear(StationLayoutMath.getPlayerOrigin(4, GameConfig.Station).X, -90)
		assertNear(StationLayoutMath.getPlayerOrigin(5, GameConfig.Station).X, 90)
	end

	function tests.legacyPlayerRowsAndInvalidIndices()
		local legacy = { ColumnSpacing = 120, RowSpacing = 75, CenterZ = -15 }
		assertNear(StationLayoutMath.getPlayerOrigin(0, legacy).Z, -127.5)
		assertNear(StationLayoutMath.getPlayerOrigin(7, legacy).Z, 97.5)
		assertEqual(StationLayoutMath.getPlayerOrigin(-1, GameConfig.Station), nil)
		assertEqual(StationLayoutMath.getPlayerOrigin(1.5, GameConfig.Station), nil)
		assertEqual(StationLayoutMath.getPlayerOrigin(8, GameConfig.Station), nil)
		assertEqual(StationLayoutMath.getRingPosition(nil, 0), nil)
		assertEqual(StationLayoutMath.getRingPosition({ Radius = 0 }, 0), nil)
		assertEqual(StationLayoutMath.getPlayerFrame(0, GameConfig.Station, nil), nil)
		assertEqual(StationLayoutMath.getPlayerFrame(0, GameConfig.Station, { X = -60, Z = -130 }), nil)
		assertEqual(StationLayoutMath.getFormationPosition(nil, { X = 0, Y = 0, Z = 0 }), nil)
		assertEqual(StationLayoutMath.getConsolePosition(nil, GameConfig), nil)
		assertEqual(#StationLayoutMath.getPlayerFootprints(GameConfig), 0)
	end

	function tests.ellipticalFormationsSurroundEachTurret()
		assertEqual(GameConfig.Slots.FormationRadiusX, 30)
		assertEqual(GameConfig.Slots.FormationRadiusZ, 10)
		assertEqual(GameConfig.Turret.ConsoleVisualScale, 3)
		assertEqual(GameConfig.Turret.ConsoleForwardOffset, 6)
		local players = StationLayoutMath.getPlayerFootprints(GameConfig, FormationMath)
		assertEqual(#players, GameConfig.MaxPlayers * (GameConfig.Slots.MaxSlots + 2))
		for playerIndex = 0, GameConfig.MaxPlayers - 1 do
			local frame = StationLayoutMath.getPlayerFrame(playerIndex, GameConfig.Station, GameConfig.Boss.Position)
			local slots = getPlayerParts(players, playerIndex, "Slot")
			assertEqual(#slots, GameConfig.Slots.MaxSlots)
			local left = 0
			local right = 0
			local sumX = 0
			local sumZ = 0
			for _, slot in ipairs(slots) do
				local offset = getLocalOffset(frame, slot)
				sumX += offset.X
				sumZ += offset.Z
				if offset.X < 0 then
					left += 1
				elseif offset.X > 0 then
					right += 1
				end
			end
			assertNear(sumX, 0)
			assertNear(sumZ, 0)
			assertEqual(left, 5)
			assertEqual(right, 5)
			local consoles = getPlayerParts(players, playerIndex, "Console")
			local turrets = getPlayerParts(players, playerIndex, "Turret")
			assertEqual(#consoles, 1)
			assertEqual(#turrets, 1)
			local consoleOffset = getLocalOffset(frame, consoles[1])
			local turretOffset = getLocalOffset(frame, turrets[1])
			assertNear(consoleOffset.X, 0)
			assertNear(consoleOffset.Z, 16)
			assertNear(turretOffset.X, 0)
			assertNear(turretOffset.Z, 0)
		end
	end

	function tests.ownFormationPartsHavePositiveClearance()
		local players = StationLayoutMath.getPlayerFootprints(GameConfig, FormationMath)
		local ownMinimum = getMinimumPairClearance(StationLayoutMath, players, "own")
		assertNear(ownMinimum.Distance, 1.832533, 0.0001)
		assertEqual(ownMinimum.FirstId, "Player_2_Slot_8")
		assertEqual(ownMinimum.SecondId, "Player_2_Slot_9")
		for playerIndex = 0, GameConfig.MaxPlayers - 1 do
			local slots = getPlayerParts(players, playerIndex, "Slot")
			local console = getPlayerParts(players, playerIndex, "Console")[1]
			local turret = getPlayerParts(players, playerIndex, "Turret")[1]
			for _, slot in ipairs(slots) do
				assert(StationLayoutMath.getDistance(console, slot) > 0)
				assert(StationLayoutMath.getDistance(turret, slot) > 0)
			end
		end
	end

	function tests.footprintsStayOnPlatform()
		local services = StationLayoutMath.getServiceFootprints(GameConfig)
		local players = StationLayoutMath.getPlayerFootprints(GameConfig, FormationMath)
		local maximum = StationLayoutMath.getMaximumRadius(joinGroups(services, players))
		assertNear(maximum, 167.768994, 0.001)
		assert(maximum <= GameConfig.World.MainPlatformRadius)
		assertEqual(#services, 6)
		assertEqual(#players, GameConfig.MaxPlayers * (GameConfig.Slots.MaxSlots + 2))
	end

	function tests.multiplayerFormationsHavePositiveClearance()
		local services = StationLayoutMath.getServiceFootprints(GameConfig)
		local players = StationLayoutMath.getPlayerFootprints(GameConfig, FormationMath)
		local crossPlayer = getMinimumPairClearance(StationLayoutMath, players, "cross")
		local servicePlayer = StationLayoutMath.getMinimumClearance(services, players)
		local serviceService = getMinimumPairClearance(StationLayoutMath, services)
		assertNear(crossPlayer.Distance, 8.417349, 0.0001)
		assertEqual(crossPlayer.FirstId, "Player_0_Slot_5")
		assertEqual(crossPlayer.SecondId, "Player_2_Console")
		assertNear(servicePlayer.Distance, 2.491070, 0.0001)
		assertEqual(servicePlayer.FirstId, "Leaderboard")
		assertEqual(servicePlayer.SecondId, "Player_5_Slot_8")
		assertNear(serviceService.Distance, 6.0760, 0.0001)
		assertEqual(serviceService.FirstId, "Recycle")
		assertEqual(serviceService.SecondId, "Rebirth")
		assert(crossPlayer.Distance > 0)
		assert(servicePlayer.Distance > 0)
		assert(serviceService.Distance > 0)
	end

	function tests.enlargedLeaderboardKeepsPlayerServiceAndNatureClearance()
		local services = StationLayoutMath.getServiceFootprints(GameConfig)
		local leaderboard = nil
		local others = {}
		for _, service in ipairs(services) do
			if service.Id == "Leaderboard" then
				leaderboard = service
			else
				table.insert(others, service)
			end
		end
		assert(leaderboard ~= nil)
		assertNear(leaderboard.HalfWidth, 30)
		assertNear(leaderboard.HalfDepth, 4)
		local players = StationLayoutMath.getPlayerFootprints(GameConfig, FormationMath)
		local nature = StationLayoutMath.getNatureFootprints(NatureDecorConfig)
		local playerClearance = StationLayoutMath.getMinimumClearance({ leaderboard }, players)
		assertNear(playerClearance.Distance, 2.491070, 0.0001)
		assertEqual(playerClearance.FirstId, "Leaderboard")
		assertEqual(playerClearance.SecondId, "Player_5_Slot_8")
		assert(StationLayoutMath.getMinimumClearance({ leaderboard }, others).Distance > 0)
		assert(
			StationLayoutMath.getMinimumClearance({ leaderboard }, nature).Distance
				>= NatureDecorConfig.MinimumWorldClearance
		)
	end

	function tests.natureFootprintsAvoidWorldEachOtherAndEggQuarter()
		local services = StationLayoutMath.getServiceFootprints(GameConfig)
		local players = StationLayoutMath.getPlayerFootprints(GameConfig, FormationMath)
		local nature = StationLayoutMath.getNatureFootprints(NatureDecorConfig)
		local worldMinimum = StationLayoutMath.getMinimumClearance(nature, joinGroups(services, players))
		local natureMinimum = getMinimumPairClearance(StationLayoutMath, nature)
		assertEqual(#nature, #NatureDecorConfig.Placements)
		assertNear(worldMinimum.Distance, 2.608750, 0.0001)
		assertEqual(worldMinimum.FirstId, "Flower_Market_East_B")
		assertEqual(worldMinimum.SecondId, "Marketplace")
		assert(worldMinimum.Distance >= NatureDecorConfig.MinimumWorldClearance)
		assert(natureMinimum.Distance >= NatureDecorConfig.MinimumNatureClearance)
		local maximum = StationLayoutMath.getMaximumRadius(nature)
		assertNear(maximum, 157.325107, 0.0001)
		assert(maximum <= NatureDecorConfig.RailClearanceRadius)
		for _, placement in ipairs(NatureDecorConfig.Placements) do
			local angle = math.deg(math.atan2(placement.Z, placement.X)) % 360
			assert(not (angle > 225 and angle < 315), placement.Id .. " blocks the egg quarter")
		end
	end

	return tests
end

return StationLayoutMathSpec

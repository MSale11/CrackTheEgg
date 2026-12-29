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

local function getMinimumPairClearance(StationLayoutMath, footprints)
	local minimum = nil
	for firstIndex = 1, #footprints - 1 do
		for secondIndex = firstIndex + 1, #footprints do
			local first = footprints[firstIndex]
			local second = footprints[secondIndex]
			local distance = StationLayoutMath.getDistance(first, second)
			if not minimum or distance < minimum.Distance then
				minimum = { Distance = distance, FirstId = first.Id, SecondId = second.Id }
			end
		end
	end
	return minimum
end

function StationLayoutMathSpec.run(StationLayoutMath, GameConfig, NatureDecorConfig)
	local tests = {}
	local entries = {
		{ config = "Leaderboards", angle = "Leaderboard", x = 42.43, z = -17.43 },
		{ config = "FusionStation", angle = "Fusion", x = 55.43, z = 47.96 },
		{ config = "Marketplace", angle = "Marketplace", x = 0, z = 85 },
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
		local ordered = { angles.Leaderboard, angles.Fusion, angles.Marketplace, angles.Rebirth, angles.PetIndex }
		assertNear(ordered[1], -45)
		assertNear(ordered[5], 225)
		for index = 1, #ordered - 1 do
			assertNear(ordered[index + 1] - ordered[index], 67.5)
		end
		local gapEnd = ordered[1] + 360
		assertNear(gapEnd - ordered[5], 90)
		assertNear((ordered[5] + gapEnd) / 2, 270)
		assert(GameConfig.Boss.Position.Z < 0)
		for _, entry in ipairs(entries) do
			assert(GameConfig[entry.config].Position.Z >= -17.43)
		end
	end

	function tests.playerOriginsUseConfiguredRows()
		local rows = { -130, -90, 5, 90 }
		for index = 0, GameConfig.MaxPlayers - 1 do
			local origin = StationLayoutMath.getPlayerOrigin(index, GameConfig.Station)
			assertNear(origin.X, if index % 2 == 0 then -60 else 60)
			assertNear(origin.Z, rows[math.floor(index / 2) + 1])
			assertEqual(origin.Y, 0)
		end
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
	end

	function tests.formationsCenterOnGlobalEggAxis()
		assertEqual(GameConfig.Slots.FormationCenterX, 0)
		assertEqual(GameConfig.Boss.Position.X, 0)
		local players = StationLayoutMath.getPlayerFootprints(GameConfig)
		assertEqual(#players, GameConfig.MaxPlayers)
		for _, player in ipairs(players) do
			assertNear(player.CenterX, 0)
			assertNear(player.HalfWidth * 2, 58.51)
		end
	end

	function tests.footprintsStayOnPlatform()
		local services = StationLayoutMath.getServiceFootprints(GameConfig)
		local players = StationLayoutMath.getPlayerFootprints(GameConfig)
		local maximum = StationLayoutMath.getMaximumRadius(joinGroups(services, players))
		assertNear(maximum, 123.762353, 0.001)
		assert(maximum <= GameConfig.World.MainPlatformRadius)
		assertEqual(#services, 5)
		assertEqual(#players, GameConfig.MaxPlayers)
	end

	function tests.serviceFootprintsHavePositiveClearance()
		local services = StationLayoutMath.getServiceFootprints(GameConfig)
		local players = StationLayoutMath.getPlayerFootprints(GameConfig)
		local servicePlayer = StationLayoutMath.getMinimumClearance(services, players)
		local serviceService = getMinimumPairClearance(StationLayoutMath, services)
		assertNear(servicePlayer.Distance, 7.745000, 0.0001)
		assertEqual(servicePlayer.FirstId, "Marketplace")
		assertEqual(servicePlayer.SecondId, "Player_6")
		assertNear(serviceService.Distance, 23.965794, 0.0001)
		assert(servicePlayer.Distance > 0)
		assert(serviceService.Distance > 0)
	end

	function tests.natureFootprintsAvoidWorldEachOtherAndEggQuarter()
		local services = StationLayoutMath.getServiceFootprints(GameConfig)
		local players = StationLayoutMath.getPlayerFootprints(GameConfig)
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

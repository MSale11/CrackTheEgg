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

local function getPlatformPairClearance(platforms)
	local minimum = nil
	for firstIndex = 1, #platforms - 1 do
		for secondIndex = firstIndex + 1, #platforms do
			local first = platforms[firstIndex]
			local second = platforms[secondIndex]
			local centerDistance = math.sqrt((first.Frame.X - second.Frame.X) ^ 2 + (first.Frame.Z - second.Frame.Z) ^ 2)
			local distance = centerDistance - first.Radius - second.Radius
			if not minimum or distance < minimum.Distance then
				minimum = { Distance = distance, FirstIndex = first.Index, SecondIndex = second.Index }
			end
		end
	end
	return minimum
end

local function findFootprint(footprints, id)
	for _, footprint in ipairs(footprints) do
		if footprint.Id == id then
			return footprint
		end
	end
	return nil
end

function StationLayoutMathSpec.run(StationLayoutMath, GameConfig, NatureDecorConfig, FormationMath)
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

	function tests.playerPlatformsUseConfiguredRing()
		local angles = { -60, -20, 20, 60, 100, 140, 180, 220 }
		assertEqual(#GameConfig.Station.Angles, GameConfig.MaxPlayers)
		for index = 0, GameConfig.MaxPlayers - 1 do
			local origin = StationLayoutMath.getPlayerOrigin(index, GameConfig.Station)
			local radians = math.rad(angles[index + 1])
			assertNear(origin.X, GameConfig.Station.RingRadius * math.cos(radians))
			assertNear(origin.Z, GameConfig.Station.RingRadius * math.sin(radians))
			assertNear(math.sqrt(origin.X ^ 2 + origin.Z ^ 2), GameConfig.Station.RingRadius)
			assertEqual(origin.Y, 0)
			local frame = StationLayoutMath.getPlayerFrame(index, GameConfig.Station, GameConfig.Boss.Position)
			assertNear(frame.ForwardX ^ 2 + frame.ForwardZ ^ 2, 1)
			assertNear(frame.RightX ^ 2 + frame.RightZ ^ 2, 1)
			assertNear(frame.ForwardX * frame.RightX + frame.ForwardZ * frame.RightZ, 0)
		end
	end

	function tests.formationIsCenteredOnLocalEggAxis()
		for index = 0, GameConfig.MaxPlayers - 1 do
			local frame = StationLayoutMath.getPlayerFrame(index, GameConfig.Station, GameConfig.Boss.Position)
			local center = StationLayoutMath.getFormationPosition(frame, { X = 0, Y = 0, Z = GameConfig.Slots.FormationZOffset })
			local first = nil
			local last = nil
			for slotIndex = 1, GameConfig.Slots.MaxSlots do
				local offset = FormationMath.getSlotOffset(slotIndex, GameConfig.Slots)
				local position = StationLayoutMath.getFormationPosition(frame, offset)
				local deltaX = position.X - center.X
				local deltaZ = position.Z - center.Z
				local rightOffset = deltaX * frame.RightX + deltaZ * frame.RightZ
				local forwardOffset = deltaX * frame.ForwardX + deltaZ * frame.ForwardZ
				assertNear(forwardOffset, 0)
				if slotIndex <= 5 then
					assert(rightOffset < 0)
				else
					assert(rightOffset > 0)
				end
				if slotIndex == 1 then
					first = position
				elseif slotIndex == 10 then
					last = position
				end
			end
			assertNear((first.X + last.X) / 2, center.X)
			assertNear((first.Z + last.Z) / 2, center.Z)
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

	function tests.playerFormationsStayOnOwnPlatforms()
		local players = StationLayoutMath.getPlayerFootprints(GameConfig)
		local platforms = StationLayoutMath.getPlayerPlatforms(GameConfig)
		assertEqual(#players, GameConfig.MaxPlayers)
		assertEqual(#platforms, GameConfig.MaxPlayers)
		for index, platform in ipairs(platforms) do
			local radius = StationLayoutMath.getMaximumRadius({ players[index] }, platform.Frame)
			assertNear(radius, 62.690671, 0.0001)
			assert(radius <= platform.Radius)
		end
	end

	function tests.playerPlatformsAndBridgesHavePositiveClearance()
		local platforms = StationLayoutMath.getPlayerPlatforms(GameConfig)
		local minimum = getPlatformPairClearance(platforms)
		assertNear(minimum.Distance, 37.850475, 0.0001)
		assertEqual(minimum.FirstIndex, 0)
		assertEqual(minimum.SecondIndex, 1)
		local minimumBoss = nil
		for _, platform in ipairs(platforms) do
			assertNear(platform.Bridge.Length, 14)
			assertNear(platform.Bridge.Width, 8)
			local bossDistance = math.sqrt(platform.Frame.X ^ 2 + (platform.Frame.Z - GameConfig.Boss.PlatformPosition.Z) ^ 2)
				- platform.Radius - GameConfig.Boss.PlatformRadius
			if not minimumBoss or bossDistance < minimumBoss.Distance then
				minimumBoss = { Distance = bossDistance, Index = platform.Index }
			end
		end
		assertNear(minimumBoss.Distance, 7.003116, 0.0001)
		assertEqual(minimumBoss.Index, 0)
		assert(minimumBoss.Distance > 0)
		local players = StationLayoutMath.getPlayerFootprints(GameConfig)
		assert(getMinimumPairClearance(StationLayoutMath, players).Distance > 0)
		assertEqual(#StationLayoutMath.getBridgeFootprints(GameConfig), GameConfig.MaxPlayers)
	end

	function tests.serviceAndPlayerFootprintsHavePositiveClearance()
		local services = StationLayoutMath.getServiceFootprints(GameConfig)
		local players = StationLayoutMath.getPlayerFootprints(GameConfig)
		local servicePlayer = StationLayoutMath.getMinimumClearance(services, players)
		local serviceService = getMinimumPairClearance(StationLayoutMath, services)
		local playerPlayer = getMinimumPairClearance(StationLayoutMath, players)
		assertNear(servicePlayer.Distance, 121.072370, 0.0001)
		assertEqual(servicePlayer.FirstId, "Fusion")
		assertEqual(servicePlayer.SecondId, "Player_2")
		assertNear(serviceService.Distance, 23.965794, 0.0001)
		assertNear(playerPlayer.Distance, 56.490258, 0.0001)
		assert(servicePlayer.Distance > 0)
		assert(serviceService.Distance > 0)
		assert(playerPlayer.Distance > 0)
		local marketplace = findFootprint(services, "Marketplace")
		assertNear(marketplace.HalfWidth, 10)
		assertNear(marketplace.HalfDepth, 7)
		assertEqual(GameConfig.Marketplace.VisualScale, 2)
		assertEqual(GameConfig.Marketplace.PromptDistance, 16)
		assertEqual(GameConfig.Turret.VisualScale, 2)
		assertEqual(GameConfig.Turret.ConsoleVisualScale, 2)
		assertEqual(GameConfig.Turret.SeatDistance, 16)
	end

	function tests.natureFootprintsAvoidWorldEachOtherAndEggQuarter()
		local services = StationLayoutMath.getServiceFootprints(GameConfig)
		local players = StationLayoutMath.getPlayerFootprints(GameConfig)
		local nature = StationLayoutMath.getNatureFootprints(NatureDecorConfig)
		local serviceMinimum = StationLayoutMath.getMinimumClearance(nature, services)
		local playerMinimum = StationLayoutMath.getMinimumClearance(players, nature)
		local natureMinimum = getMinimumPairClearance(StationLayoutMath, nature)
		assertEqual(#nature, #NatureDecorConfig.Placements)
		assertNear(serviceMinimum.Distance, 2.608750, 0.0001)
		assertEqual(serviceMinimum.FirstId, "Flower_Market_East_B")
		assertEqual(serviceMinimum.SecondId, "Marketplace")
		assertNear(playerMinimum.Distance, 45.630883, 0.0001)
		assertEqual(playerMinimum.FirstId, "Player_1")
		assertEqual(playerMinimum.SecondId, "Rock_Southeast")
		assert(serviceMinimum.Distance >= NatureDecorConfig.MinimumWorldClearance)
		assert(playerMinimum.Distance > 0)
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

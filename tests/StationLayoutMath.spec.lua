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

function StationLayoutMathSpec.run(StationLayoutMath, GameConfig)
	local tests = {}
	local entries = {
		{ config = "Leaderboards", angle = "Leaderboard", x = 63.64, z = -43.64 },
		{ config = "FusionStation", angle = "Fusion", x = 83.15, z = 54.45 },
		{ config = "Marketplace", angle = "Marketplace", x = 0, z = 110 },
		{ config = "RebirthStation", angle = "Rebirth", x = -83.15, z = 54.45 },
		{ config = "PetIndexStation", angle = "PetIndex", x = -63.64, z = -43.64 },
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
			assert(GameConfig[entry.config].Position.Z >= -43.64)
		end
	end

	function tests.playerOriginsUseConfiguredRows()
		local rows = { -130, -90, 5, 85 }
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

	function tests.footprintsStayOnPlatform()
		local slots = GameConfig.Slots
		local rowWidth = (slots.MaxSlots - 1) * slots.ColumnSpacing + 1.64 * slots.VisualScale
		local halfDepth = 1.64 * slots.VisualScale / 2
		for index = 0, GameConfig.MaxPlayers - 1 do
			local origin = StationLayoutMath.getPlayerOrigin(index, GameConfig.Station)
			for _, sideX in ipairs({ -1, 1 }) do
				for _, sideZ in ipairs({ -1, 1 }) do
					local x = origin.X + sideX * rowWidth / 2
					local z = origin.Z + slots.FormationZOffset + sideZ * halfDepth
					assert(math.sqrt(x * x + z * z) <= GameConfig.World.MainPlatformRadius)
				end
			end
		end
		local footprints = {
			{ config = "Marketplace", width = 10, depth = 7 },
			{ config = "FusionStation", width = 30, depth = 24 },
			{ config = "RebirthStation", width = 18, depth = 16 },
			{ config = "PetIndexStation", width = 36, depth = 8 },
			{ config = "Leaderboards", width = 48, depth = 8 },
		}
		for _, footprint in ipairs(footprints) do
			local position = GameConfig[footprint.config].Position
			local centerRadius = math.sqrt(position.X * position.X + position.Z * position.Z)
			local halfDiagonal = math.sqrt(footprint.width ^ 2 + footprint.depth ^ 2) / 2
			assert(centerRadius + halfDiagonal <= GameConfig.World.MainPlatformRadius)
		end
	end

	return tests
end

return StationLayoutMathSpec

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

local function joinGroups(...)
  local result = {}
  for _, group in ipairs({ ... }) do
    for _, item in ipairs(group) do
      table.insert(result, item)
    end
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
    { config = "Leaderboards", id = "Leaderboard", x = 55, z = 65, centerX = 55, centerZ = 71, rotation = 180 },
    { config = "FusionStation", id = "Fusion", x = -130, z = 60, centerX = -124, centerZ = 60, rotation = -90 },
    { config = "Marketplace", id = "Marketplace", x = -65, z = 65, centerX = -65, centerZ = 71, rotation = 180 },
    { config = "RecycleStation", id = "Recycle", x = 50, z = 136, centerX = 50, centerZ = 130, rotation = 0 },
    { config = "RebirthStation", id = "Rebirth", x = 130, z = 60, centerX = 124, centerZ = 60, rotation = 90 },
    { config = "PetIndexStation", id = "PetIndex", x = -50, z = 136, centerX = -50, centerZ = 130, rotation = 0 },
  }

  function tests.servicePositionsMatchConfiguredLayout()
    local footprints = StationLayoutMath.getServiceFootprints(GameConfig)
    assertEqual(#footprints, #entries)
    for index, entry in ipairs(entries) do
      local section = GameConfig[entry.config]
      local position = section.Position
      assertNear(position.X, entry.x)
      assertNear(position.Z, entry.z)
      assertEqual(position.Y, 0)
      assertEqual(section.RotationY, entry.rotation)
      local footprint = footprints[index]
      assertEqual(footprint.Id, entry.id)
      assertNear(footprint.CenterX, entry.centerX)
      assertNear(footprint.CenterZ, entry.centerZ)
    end
  end

  function tests.serviceFrontsFaceCentralRoads()
    local expected = {
      PetIndexStation = { -50, 114 },
      RecycleStation = { 50, 114 },
      FusionStation = { -108, 60 },
      RebirthStation = { 108, 60 },
      Leaderboards = { 55, 87 },
    }
    for sectionName, front in pairs(expected) do
      local section = GameConfig[sectionName]
      local position = section.Position
      local radians = math.rad(section.RotationY)
      local actualX = position.X - math.sin(radians) * 22
      local actualZ = position.Z - math.cos(radians) * 22
      assertNear(actualX, front[1])
      assertNear(actualZ, front[2])
    end
    assertNear(GameConfig.World.MainTerrace.LayoutVersion, 7)
    local terrace = GameConfig.World.MainTerrace
    for _, sectionName in ipairs({ "PetIndexStation", "RecycleStation" }) do
      local section = GameConfig[sectionName]
      local frontZ = section.Position.Z - math.cos(math.rad(section.RotationY)) * 22
      assert(math.abs(frontZ - terrace.FountainZ) <= terrace.CrossPathWidth / 2)
    end
  end

  function tests.serviceLayoutLeavesEggAxisOpen()
    assertEqual(GameConfig.Station.ServiceAngles, nil)
    assertEqual(GameConfig.Station.ServiceRing, nil)
    assert(GameConfig.Boss.Position.Z < 0)
    for _, entry in ipairs(entries) do
      assert(GameConfig[entry.config].Position.Z > 0)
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
    local structures = StationLayoutMath.getMainStructureFootprints(GameConfig.World)
    assert(StationLayoutMath.getMinimumClearance({ recycle }, others).Distance > 0)
    assert(StationLayoutMath.getMinimumClearance({ recycle }, players).Distance > 0)
    assert(StationLayoutMath.getMinimumClearance({ recycle }, structures).Distance > 0)
    assert(
      StationLayoutMath.getMinimumClearance(nature, { recycle }).Distance >= NatureDecorConfig.MinimumWorldClearance
    )
  end

  function tests.playerOriginsUseConfiguredRows()
    local columns = { -100, -33.333333, 33.333333, 100 }
    local rows = { -87, -12 }
    for index = 0, GameConfig.MaxPlayers - 1 do
      local origin = StationLayoutMath.getPlayerOrigin(index, GameConfig.Station)
      assertNear(origin.X, columns[index % 4 + 1])
      assertNear(origin.Z, rows[math.floor(index / 4) + 1])
      assertEqual(origin.Y, 6)
    end
    assertEqual(StationLayoutMath.getPlayerOrigin(8, GameConfig.Station), nil)
  end

  function tests.legacyPlayerRowsAndInvalidIndices()
    local legacy = { ColumnSpacing = 120, RowSpacing = 75, CenterZ = -15 }
    assertNear(StationLayoutMath.getPlayerOrigin(0, legacy).Z, -127.5)
    assertNear(StationLayoutMath.getPlayerOrigin(7, legacy).Z, 97.5)
    assertEqual(StationLayoutMath.getPlayerOrigin(0, legacy).Y, 0)
    assertEqual(StationLayoutMath.getPlayerOrigin(-1, GameConfig.Station), nil)
    assertEqual(StationLayoutMath.getPlayerOrigin(1.5, GameConfig.Station), nil)
    assertEqual(StationLayoutMath.getPlayerOrigin(8, GameConfig.Station), nil)
    assertEqual(StationLayoutMath.getRingPosition(nil, 0), nil)
    assertEqual(StationLayoutMath.getRingPosition({ Radius = 0 }, 0), nil)
    assertEqual(StationLayoutMath.getPlayerFrame(0, GameConfig.Station, nil), nil)
    assertEqual(StationLayoutMath.getPlayerFrame(0, GameConfig.Station, { X = -100, Z = -87 }), nil)
    assertEqual(StationLayoutMath.getFormationPosition(nil, { X = 0, Y = 0, Z = 0 }), nil)
    assertEqual(StationLayoutMath.getConsolePosition(nil, GameConfig), nil)
    assertEqual(#StationLayoutMath.getPlayerFootprints(GameConfig), 0)
    assertEqual(#StationLayoutMath.getMainStructureFootprints(nil), 0)
    assertEqual(StationLayoutMath.getTerraceFootprint(nil), nil)
  end

  function tests.ellipticalFormationsSurroundEachTurret()
    assertEqual(GameConfig.Slots.FormationRadiusX, 26)
    assertEqual(GameConfig.Slots.FormationRadiusZ, 10)
    assertNear(FormationMath.getRowWidth(GameConfig.Slots), 56.51)
    assertEqual(GameConfig.Turret.ConsoleVisualScale, 3)
    assertEqual(GameConfig.Turret.ConsoleForwardOffset, 6)
    local players = StationLayoutMath.getPlayerFootprints(GameConfig, FormationMath)
    assertEqual(#players, GameConfig.MaxPlayers * (GameConfig.Slots.MaxSlots + 2))
    for playerIndex = 0, GameConfig.MaxPlayers - 1 do
      local frame = StationLayoutMath.getPlayerFrame(playerIndex, GameConfig.Station, GameConfig.Boss.Position)
      assertEqual(frame.Y, 6)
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
    assertNear(ownMinimum.Distance, 1.441719, 0.0001)
    assertEqual(ownMinimum.FirstId, "Player_3_Slot_8")
    assertEqual(ownMinimum.SecondId, "Player_3_Slot_9")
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

  function tests.footprintsStayOnPlatformAndTerrace()
    local services = StationLayoutMath.getServiceFootprints(GameConfig)
    local players = StationLayoutMath.getPlayerFootprints(GameConfig, FormationMath)
    assertNear(StationLayoutMath.getMaximumRadius(players), 160.188677, 0.0001)
    assertNear(StationLayoutMath.getMaximumRadius(joinGroups(services, players)), 165.604952, 0.0001)
    assert(StationLayoutMath.getMaximumRadius(joinGroups(services, players)) <= GameConfig.World.MainPlatformRadius)
    local terrace = StationLayoutMath.getTerraceFootprint(GameConfig.World)
    assert(terrace ~= nil)
    assertNear(terrace.CenterX, 0)
    assertNear(terrace.CenterZ, -49)
    assertNear(terrace.HalfWidth, 133)
    assertNear(terrace.HalfDepth, 67)
    for _, footprint in ipairs(players) do
      for _, corner in ipairs(StationLayoutMath.getCorners(footprint)) do
        assert(math.abs(corner.X - terrace.CenterX) <= terrace.HalfWidth)
        assert(math.abs(corner.Z - terrace.CenterZ) <= terrace.HalfDepth)
      end
    end
    local terraceMaximum = 0
    for _, corner in ipairs(StationLayoutMath.getCorners(terrace)) do
      terraceMaximum = math.max(terraceMaximum, math.sqrt(corner.X * corner.X + corner.Z * corner.Z))
    end
    assertNear(terraceMaximum, 176.479461, 0.0001)
    assert(terraceMaximum <= GameConfig.World.MainPlatformRadius)
    assertEqual(#services, 6)
    assertEqual(#players, GameConfig.MaxPlayers * (GameConfig.Slots.MaxSlots + 2))
  end

  function tests.multiplayerFormationsHavePositiveClearance()
    local services = StationLayoutMath.getServiceFootprints(GameConfig)
    local players = StationLayoutMath.getPlayerFootprints(GameConfig, FormationMath)
    local crossPlayer = getMinimumPairClearance(StationLayoutMath, players, "cross")
    local servicePlayer = StationLayoutMath.getMinimumClearance(services, players)
    local serviceService = getMinimumPairClearance(StationLayoutMath, services)
    assertNear(crossPlayer.Distance, 9.994415, 0.0001)
    assertEqual(crossPlayer.FirstId, "Player_5_Slot_3")
    assertEqual(crossPlayer.SecondId, "Player_6_Slot_8")
    assertNear(servicePlayer.Distance, 41.524774, 0.0001)
    assertEqual(servicePlayer.FirstId, "Rebirth")
    assertEqual(servicePlayer.SecondId, "Player_7_Slot_6")
    assertNear(serviceService.Distance, 12, 0.0001)
    assertEqual(serviceService.FirstId, "Fusion")
    assertEqual(serviceService.SecondId, "Marketplace")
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
    assertNear(leaderboard.HalfWidth, 27)
    assertNear(leaderboard.HalfDepth, 19)
    assertNear(leaderboard.CenterX, 55)
    assertNear(leaderboard.CenterZ, 71)
    assertEqual(GameConfig.Leaderboards.MaxEntries, 8)
    local players = StationLayoutMath.getPlayerFootprints(GameConfig, FormationMath)
    local nature = StationLayoutMath.getNatureFootprints(NatureDecorConfig)
    assert(StationLayoutMath.getMinimumClearance({ leaderboard }, players).Distance > 0)
    assert(StationLayoutMath.getMinimumClearance({ leaderboard }, others).Distance > 0)
    assert(
      StationLayoutMath.getMinimumClearance({ leaderboard }, nature).Distance >= NatureDecorConfig.MinimumWorldClearance
    )
  end

  function tests.natureFootprintsAvoidWorldEachOtherAndEggQuarter()
    local services = StationLayoutMath.getServiceFootprints(GameConfig)
    local players = StationLayoutMath.getPlayerFootprints(GameConfig, FormationMath)
    local structures = StationLayoutMath.getMainStructureFootprints(GameConfig.World)
    local nature = StationLayoutMath.getNatureFootprints(NatureDecorConfig)
    local worldMinimum = StationLayoutMath.getMinimumClearance(nature, joinGroups(services, players, structures))
    local natureMinimum = getMinimumPairClearance(StationLayoutMath, nature)
    assertEqual(#nature, #NatureDecorConfig.Placements)
    assertNear(worldMinimum.Distance, 2.95, 0.0001)
    assertEqual(worldMinimum.FirstId, "Bush_West")
    assertEqual(worldMinimum.SecondId, "Fusion")
    assert(worldMinimum.Distance >= NatureDecorConfig.MinimumWorldClearance)
    local serviceNature = StationLayoutMath.getMinimumClearance(services, nature)
    assertNear(serviceNature.Distance, 2.95, 0.0001)
    assertEqual(serviceNature.FirstId, "Fusion")
    assertEqual(serviceNature.SecondId, "Bush_West")
    local playerNature = StationLayoutMath.getMinimumClearance(players, nature)
    assertNear(playerNature.Distance, 25.578957, 0.0001)
    assertEqual(playerNature.FirstId, "Player_4_Slot_8")
    assertEqual(playerNature.SecondId, "Tree_Cherry_Southwest")
    assertNear(natureMinimum.Distance, 2.328750, 0.0001)
    assert(natureMinimum.Distance >= NatureDecorConfig.MinimumNatureClearance)
    local maximum = StationLayoutMath.getMaximumRadius(nature)
    assertNear(maximum, 176.899315, 0.0001)
    assert(maximum <= NatureDecorConfig.RailClearanceRadius)
    for _, placement in ipairs(NatureDecorConfig.Placements) do
      local angle = math.deg(math.atan2(placement.Z, placement.X)) % 360
      assert(not (angle > 225 and angle < 315), placement.Id .. " blocks the egg quarter")
    end
  end

  function tests.mainStructuresHavePositiveClearance()
    local structures = StationLayoutMath.getMainStructureFootprints(GameConfig.World)
    assertEqual(#structures, 5)
    local byId = {}
    for _, structure in ipairs(structures) do
      byId[structure.Id] = structure
    end
    assertNear(byId.Fountain.CenterX, 0)
    assertNear(byId.Fountain.CenterZ, 110)
    assertNear(byId.Fountain.HalfWidth, 12)
    assertNear(byId.CenterStairs.CenterZ, 25)
    assertNear(byId.CenterStairs.HalfDepth, 7)
    assertNear(byId.StarterSpawn.CenterZ, 10)
    assertNear(byId.StarterSpawn.HalfWidth, 3)
    assertNear(byId.RightStairs.CenterX, 105, 0.0001)
    assertNear(byId.RightStairs.CenterZ, 28, 0.0001)
    assertNear(byId.LeftStairs.CenterX, -105, 0.0001)
    assertNear(byId.LeftStairs.CenterZ, 28, 0.0001)
    local internalMinimum = getMinimumPairClearance(StationLayoutMath, structures)
    assertNear(internalMinimum.Distance, 5, 0.0001)
    assertEqual(internalMinimum.FirstId, "CenterStairs")
    assertEqual(internalMinimum.SecondId, "StarterSpawn")
    local services = StationLayoutMath.getServiceFootprints(GameConfig)
    local players = StationLayoutMath.getPlayerFootprints(GameConfig, FormationMath)
    local nature = StationLayoutMath.getNatureFootprints(NatureDecorConfig)
    local serviceMinimum = StationLayoutMath.getMinimumClearance(services, structures)
    assertNear(serviceMinimum.Distance, 5, 0.0001)
    assertEqual(serviceMinimum.FirstId, "Fusion")
    assertEqual(serviceMinimum.SecondId, "LeftStairs")
    local playerMinimum = StationLayoutMath.getMinimumClearance(players, structures)
    assertNear(playerMinimum.Distance, 11.673427, 0.0001)
    assertEqual(playerMinimum.FirstId, "Player_6_Slot_7")
    assertEqual(playerMinimum.SecondId, "StarterSpawn")
    local terrace = StationLayoutMath.getTerraceFootprint(GameConfig.World)
    local serviceTerrace = StationLayoutMath.getMinimumClearance(services, { terrace })
    assertNear(serviceTerrace.Distance, 25, 0.0001)
    assertEqual(serviceTerrace.FirstId, "Fusion")
    assertEqual(serviceTerrace.SecondId, "PlayerTerrace")
    local natureTerrace = StationLayoutMath.getMinimumClearance(nature, { terrace })
    assertNear(natureTerrace.Distance, 19.722954, 0.0001)
    assertEqual(natureTerrace.FirstId, "Tree_Cherry_Southwest")
    assertEqual(natureTerrace.SecondId, "PlayerTerrace")
    assert(StationLayoutMath.getMaximumRadius(structures) <= GameConfig.World.MainPlatformRadius)
  end

  return tests
end

return StationLayoutMathSpec

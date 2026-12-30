local GalleryLayoutMathSpec = {}

local function assertEqual(actual, expected)
  if actual ~= expected then
    error(string.format("expected %s, got %s", tostring(expected), tostring(actual)), 2)
  end
end

local function assertNear(actual, expected, tolerance)
  if math.abs(actual - expected) > (tolerance or 0.000001) then
    error(string.format("expected %.6f, got %.6f", expected, actual), 2)
  end
end

local function flatDistance(first, second)
  local deltaX = first.X - second.X
  local deltaZ = first.Z - second.Z
  return math.sqrt(deltaX * deltaX + deltaZ * deltaZ)
end

function GalleryLayoutMathSpec.run(GalleryLayoutMath, GameConfig, StationLayoutMath, FormationMath, NatureDecorConfig)
  local config = GameConfig.World.GalleryIslands
  local tests = {}

  function tests.ownerArrangementHasEightUniqueAngles()
    local expected = { 0, 40, 80, 100, 140, 180, 210, 330 }
    assertEqual(#config.Angles, GameConfig.MaxPlayers)
    assertEqual(#config.Angles, #expected)
    local seen = {}
    for index, angle in ipairs(expected) do
      assertEqual(config.Angles[index], angle)
      assertEqual(seen[angle], nil)
      seen[angle] = true
    end
  end

  function tests.islandPositionsUseConfiguredOrbit()
    for index = 1, #config.Angles do
      local island = GalleryLayoutMath.getIsland(index, config)
      assert(island ~= nil)
      assertEqual(island.Index, index)
      assertEqual(island.Angle, config.Angles[index])
      assertNear(math.sqrt(island.X * island.X + island.Z * island.Z), config.OrbitRadius)
      assertNear(island.Y, config.PlatformTopY)
      assertNear(island.Radius, config.PlatformRadius)
      assertNear(island.OrbitRadius, config.OrbitRadius)
    end
  end

  function tests.eggAxisAndBossPlatformStayClear()
    assert(GalleryLayoutMath.isInEggGap(config.EggGapCenterAngle, config))
    assert(not GalleryLayoutMath.isInEggGap(0, config))
    local minimumEggClearance = math.huge
    local islandHalfAngle = math.deg(math.asin(config.PlatformRadius / config.OrbitRadius))
    for index = 1, #config.Angles do
      local island = GalleryLayoutMath.getIsland(index, config)
      local bridge = GalleryLayoutMath.getBridge(index, config, GameConfig.World.MainPlatformRadius)
      local footprint = GalleryLayoutMath.getBridgeFootprint(index, config, GameConfig.World.MainPlatformRadius)
      assert(island ~= nil and bridge ~= nil and footprint ~= nil)
      assert(not GalleryLayoutMath.isInEggGap(island.Angle, config))
      assert(not GalleryLayoutMath.isInEggGap(bridge.Angle, config))
      local maximumDeviation = 0
      for _, widthSign in ipairs({ -1, 1 }) do
        for _, depthSign in ipairs({ -1, 1 }) do
          local x = footprint.CenterX
            + footprint.UxX * widthSign * footprint.HalfWidth
            + footprint.UzX * depthSign * footprint.HalfDepth
          local z = footprint.CenterZ
            + footprint.UxZ * widthSign * footprint.HalfWidth
            + footprint.UzZ * depthSign * footprint.HalfDepth
          local cornerAngle = math.deg(math.atan2(z, x)) % 360
          maximumDeviation = math.max(maximumDeviation, GalleryLayoutMath.getAngularDistance(cornerAngle, bridge.Angle))
        end
      end
      local islandClearance = GalleryLayoutMath.getAngularDistance(island.Angle, config.EggGapCenterAngle)
        - islandHalfAngle
      local bridgeClearance = GalleryLayoutMath.getAngularDistance(bridge.Angle, config.EggGapCenterAngle)
        - maximumDeviation
      minimumEggClearance = math.min(minimumEggClearance, islandClearance, bridgeClearance)
      assert(islandClearance >= config.EggGapHalfAngle)
      assert(bridgeClearance >= config.EggGapHalfAngle)
      local bossPosition = GameConfig.Boss.PlatformPosition
      local bossDistance = flatDistance(island, bossPosition)
      assert(bossDistance > island.Radius + GameConfig.Boss.PlatformRadius)
    end
    assertNear(minimumEggClearance * 2, 100.811863546, 0.00001)
  end

  function tests.bridgesConnectBothPlatforms()
    local expectedStart = GameConfig.World.MainPlatformRadius - config.BridgeOverlap
    local expectedEnd = config.OrbitRadius - config.PlatformRadius + config.BridgeOverlap
    for index = 1, #config.Angles do
      local island = GalleryLayoutMath.getIsland(index, config)
      local bridge = GalleryLayoutMath.getBridge(index, config, GameConfig.World.MainPlatformRadius)
      assert(bridge ~= nil)
      assertNear(bridge.StartRadius, expectedStart)
      assertNear(bridge.EndRadius, expectedEnd)
      assertNear(bridge.CenterRadius, (expectedStart + expectedEnd) / 2)
      assertNear(bridge.Length, expectedEnd - expectedStart)
      assertNear(bridge.Width, config.BridgeWidth)
      assertNear(bridge.Thickness, config.BridgeThickness)
      assertNear(math.sqrt(bridge.Start.X * bridge.Start.X + bridge.Start.Z * bridge.Start.Z), expectedStart)
      assertNear(math.sqrt(bridge.Finish.X * bridge.Finish.X + bridge.Finish.Z * bridge.Finish.Z), expectedEnd)
      assert(flatDistance(bridge.Finish, island) < island.Radius)
      assert(bridge.StartRadius < GameConfig.World.MainPlatformRadius)
      assertNear(bridge.Center.Y + bridge.Thickness / 2, bridge.TopY)
      local footprint = GalleryLayoutMath.getBridgeFootprint(index, config, GameConfig.World.MainPlatformRadius)
      assert(footprint ~= nil)
      assertNear(footprint.HalfWidth, config.BridgeWidth / 2)
      assertNear(footprint.HalfDepth, bridge.Length / 2)
    end
  end

  function tests.islandsAndBridgesHavePositiveClearance()
    local minimumGap = math.huge
    for firstIndex = 1, #config.Angles do
      local first = GalleryLayoutMath.getIsland(firstIndex, config)
      for secondIndex = firstIndex + 1, #config.Angles do
        local second = GalleryLayoutMath.getIsland(secondIndex, config)
        minimumGap = math.min(minimumGap, flatDistance(first, second) - first.Radius - second.Radius)
      end
    end
    assert(minimumGap > 0)

    local current = {}
    local services = StationLayoutMath.getServiceFootprints(GameConfig)
    local players = StationLayoutMath.getPlayerFootprints(GameConfig, FormationMath)
    local nature = StationLayoutMath.getNatureFootprints(NatureDecorConfig)
    local structures = StationLayoutMath.getMainStructureFootprints(GameConfig.World)
    local terrace = StationLayoutMath.getTerraceFootprint(GameConfig.World)
    for _, group in ipairs({ services, players, nature, structures, { terrace } }) do
      for _, footprint in ipairs(group) do
        table.insert(current, footprint)
      end
    end
    local minimumDistance = math.huge
    for index = 1, #config.Angles do
      local footprint = GalleryLayoutMath.getBridgeFootprint(index, config, GameConfig.World.MainPlatformRadius)
      for _, other in ipairs(current) do
        local distance = StationLayoutMath.getDistance(footprint, other)
        minimumDistance = math.min(minimumDistance, distance)
        assert(distance > 0, string.format("%s overlaps %s", footprint.Id, other.Id))
      end
    end
    assertNear(minimumDistance, 2.311011, 0.0001)
    local bridgeFootprints = {}
    for index = 1, #config.Angles do
      table.insert(bridgeFootprints, GalleryLayoutMath.getBridgeFootprint(index, config, GameConfig.World.MainPlatformRadius))
    end
    local serviceMinimum = StationLayoutMath.getMinimumClearance(services, bridgeFootprints)
    assertNear(serviceMinimum.Distance, 17.865989, 0.0001)
    assertEqual(serviceMinimum.FirstId, "Recycle")
    assertEqual(serviceMinimum.SecondId, "GalleryBridge_03")
    local structureMinimum = StationLayoutMath.getMinimumClearance(structures, bridgeFootprints)
    assertNear(structureMinimum.Distance, 50.175335, 0.0001)
    assertEqual(structureMinimum.FirstId, "Fountain")
    assertEqual(structureMinimum.SecondId, "GalleryBridge_04")
    local terraceMinimum = StationLayoutMath.getMinimumClearance({ terrace }, bridgeFootprints)
    assertNear(terraceMinimum.Distance, 14.456369, 0.0001)
    assertEqual(terraceMinimum.FirstId, "PlayerTerrace")
    assertEqual(terraceMinimum.SecondId, "GalleryBridge_08")
    local playerMinimum = StationLayoutMath.getMinimumClearance(bridgeFootprints, players)
    assertNear(playerMinimum.Distance, 21.655553, 0.0001)
    assertEqual(playerMinimum.FirstId, "GalleryBridge_08")
    assertEqual(playerMinimum.SecondId, "Player_3_Slot_3")
  end

  function tests.invalidInputsReturnNil()
    assertEqual(GalleryLayoutMath.getIsland(0, config), nil)
    assertEqual(GalleryLayoutMath.getIsland(1.5, config), nil)
    assertEqual(GalleryLayoutMath.getIsland(#config.Angles + 1, config), nil)
    assertEqual(GalleryLayoutMath.getIsland(1, nil), nil)
    assertEqual(GalleryLayoutMath.getBridge(1, config, 0), nil)
    assertEqual(GalleryLayoutMath.getBridge(1, {}, GameConfig.World.MainPlatformRadius), nil)
    assertEqual(GalleryLayoutMath.getBridgeFootprint(0, config, GameConfig.World.MainPlatformRadius), nil)
    local invalidOverlap = {}
    for key, value in pairs(config) do
      invalidOverlap[key] = value
    end
    invalidOverlap.BridgeOverlap = -1
    assertEqual(GalleryLayoutMath.getBridge(1, invalidOverlap, GameConfig.World.MainPlatformRadius), nil)
    invalidOverlap.BridgeOverlap = config.PlatformRadius
    assertEqual(GalleryLayoutMath.getBridge(1, invalidOverlap, GameConfig.World.MainPlatformRadius), nil)
    assertEqual(GalleryLayoutMath.getAngularDistance("invalid", 0), nil)
    assertEqual(GalleryLayoutMath.isInEggGap(config.EggGapCenterAngle, nil), false)
  end

  return tests
end

return GalleryLayoutMathSpec

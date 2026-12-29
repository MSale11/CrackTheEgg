local TempCoinMathSpec = {}

local function assertTrue(value, message)
  if value ~= true then
    error(message or "Expected true", 2)
  end
end

local function assertFalse(value, message)
  if value ~= false then
    error(message or "Expected false", 2)
  end
end

local function assertEqual(actual, expected, message)
  if actual ~= expected then
    error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
  end
end

function TempCoinMathSpec.run(TempCoinMath, GameConfig)
  local tests = {}

  function tests.temporaryConfigurationIsExact()
    assertTrue(GameConfig.TempCoinGrant.Enabled)
    assertEqual(GameConfig.TempCoinGrant.CoinsPerClick, 1000)
  end

  function tests.creatorAuthorizationIsExactAndCanBeDisabled()
    local config = { Enabled = true, CoinsPerClick = 1000 }
    assertTrue(TempCoinMath.isAuthorized(config, 12345, 12345))
    assertFalse(TempCoinMath.isAuthorized(config, 54321, 12345))
    assertTrue(TempCoinMath.isAuthorized(config, -1, 0, true))
    assertTrue(TempCoinMath.isAuthorized(config, -2, 12345, true))
    assertFalse(TempCoinMath.isAuthorized(config, -1, 0, false))
    assertFalse(TempCoinMath.isAuthorized(config, 54321, 12345, true))
    assertFalse(TempCoinMath.isAuthorized({ Enabled = false, CoinsPerClick = 1000 }, -1, 0, true))
    assertFalse(TempCoinMath.isAuthorized({ Enabled = false, CoinsPerClick = 1000 }, 12345, 12345))
    for _, invalid in ipairs({ 0, -1, 1.5, math.huge, 0 / 0, "bad" }) do
      assertFalse(TempCoinMath.isAuthorized(config, invalid, 12345))
      assertFalse(TempCoinMath.isAuthorized(config, 12345, invalid))
    end
  end

  function tests.grantAddsFixedAmountOnEveryCall()
    local data = { coins = 250, gems = 7 }
    local first = TempCoinMath.grant(GameConfig.TempCoinGrant, data)
    assertTrue(first.ok)
    assertEqual(first.granted, 1000)
    assertEqual(first.coins, 1250)
    assertEqual(data.coins, 1250)
    assertEqual(data.gems, 7)
    local second = TempCoinMath.grant(GameConfig.TempCoinGrant, data)
    assertTrue(second.ok)
    assertEqual(second.granted, 1000)
    assertEqual(second.coins, 2250)
    assertEqual(data.coins, 2250)
  end

  function tests.invalidGrantsDoNotMutateCoins()
    local invalidConfigs = {
      { Enabled = false, CoinsPerClick = 1000 },
      { Enabled = true, CoinsPerClick = 0 },
      { Enabled = true, CoinsPerClick = -1000 },
      { Enabled = true, CoinsPerClick = 1.5 },
      { Enabled = true, CoinsPerClick = math.huge },
    }
    for index, config in ipairs(invalidConfigs) do
      local data = { coins = 50 }
      local response = TempCoinMath.grant(config, data)
      assertFalse(response.ok, "invalid config " .. index)
      assertEqual(response.reason, "InvalidData")
      assertEqual(data.coins, 50)
    end
    local missingConfig = TempCoinMath.grant(nil, { coins = 50 })
    assertFalse(missingConfig.ok)
    for _, invalid in ipairs({ -1, 1.5, math.huge, -math.huge, 0 / 0, "bad" }) do
      local data = { coins = invalid }
      local response = TempCoinMath.grant(GameConfig.TempCoinGrant, data)
      assertFalse(response.ok)
      assertEqual(response.reason, "InvalidData")
      if invalid == invalid then
        assertEqual(data.coins, invalid)
      else
        assertTrue(data.coins ~= data.coins)
      end
    end
    local missingCoins = { gems = 3 }
    assertFalse(TempCoinMath.grant(GameConfig.TempCoinGrant, missingCoins).ok)
    assertEqual(missingCoins.coins, nil)
    assertEqual(missingCoins.gems, 3)
    assertFalse(TempCoinMath.grant(GameConfig.TempCoinGrant, nil).ok)
  end

  return tests
end

return TempCoinMathSpec

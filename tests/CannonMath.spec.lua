local CannonMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error("Expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function makeData(coins)
	return {
		coins = coins,
		cannon = {
			caliber = 1,
			fireRate = 1,
			shellBreaker = 1,
			autoFire = 0,
		},
	}
end

function CannonMathSpec.run(CannonMath, CannonConfig)
	local tests = {}

	function tests.appliesExactlyOnePaidUpgrade()
		local data = makeData(250)
		local result = CannonMath.applyUpgrade(data, "Caliber", CannonConfig)
		assertEqual(result.ok, true)
		assertEqual(result.level, 2)
		assertEqual(result.cost, 100)
		assertEqual(data.coins, 150)
		assertEqual(data.cannon.caliber, 2)
	end

	function tests.sequentialDuplicateRevalidatesCostAndLevel()
		local data = makeData(100)
		local first = CannonMath.applyUpgrade(data, "Caliber", CannonConfig)
		local second = CannonMath.applyUpgrade(data, "Caliber", CannonConfig)
		assertEqual(first.ok, true)
		assertEqual(second.ok, false)
		assertEqual(second.reason, "NotEnoughCoins")
		assertEqual(data.coins, 0)
		assertEqual(data.cannon.caliber, 2)
	end

	function tests.insufficientCoinsDoNotMutateData()
		local data = makeData(99)
		local result = CannonMath.applyUpgrade(data, "Caliber", CannonConfig)
		assertEqual(result.ok, false)
		assertEqual(result.reason, "NotEnoughCoins")
		assertEqual(result.cost, 100)
		assertEqual(data.coins, 99)
		assertEqual(data.cannon.caliber, 1)
	end

	function tests.maxLevelAndUnknownUpgradeDoNotMutateData()
		local data = makeData(100000)
		data.cannon.caliber = CannonConfig.MaxLevels.Caliber
		local maxResult = CannonMath.applyUpgrade(data, "Caliber", CannonConfig)
		local unknownResult = CannonMath.applyUpgrade(data, "Admin", CannonConfig)
		assertEqual(maxResult.reason, "MaxLevel")
		assertEqual(unknownResult.reason, "UnknownUpgrade")
		assertEqual(data.coins, 100000)
		assertEqual(data.cannon.caliber, CannonConfig.MaxLevels.Caliber)
	end

	function tests.invalidStoredNumbersFailClosed()
		local data = makeData(100)
		data.cannon.caliber = 0 / 0
		local nanResult = CannonMath.applyUpgrade(data, "Caliber", CannonConfig)
		assertEqual(nanResult.reason, "InvalidData")
		data.cannon.caliber = 1.5
		local fractionalResult = CannonMath.applyUpgrade(data, "Caliber", CannonConfig)
		assertEqual(fractionalResult.reason, "InvalidData")
		data.cannon.caliber = 1
		data.coins = math.huge
		local coinResult = CannonMath.applyUpgrade(data, "Caliber", CannonConfig)
		assertEqual(coinResult.reason, "InvalidData")
		assertEqual(data.cannon.caliber, 1)
	end

	return tests
end

return CannonMathSpec

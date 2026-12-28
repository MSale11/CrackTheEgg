local CannonMath = {}

local UpgradeKeys = {
	Caliber = "caliber",
	FireRate = "fireRate",
	ShellBreaker = "shellBreaker",
	AutoFire = "autoFire",
}

local function isFiniteNumber(value)
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function failure(reason, cost)
	return { ok = false, reason = reason, cost = cost }
end

function CannonMath.evaluateUpgrade(data, upgrade, config)
	if type(data) ~= "table" or type(data.cannon) ~= "table" or type(config) ~= "table" then
		return failure("InvalidData")
	end
	local key = UpgradeKeys[upgrade]
	if not key or type(config.MaxLevels) ~= "table" or type(config.getUpgradeCost) ~= "function" then
		return failure("UnknownUpgrade")
	end
	local currentLevel = tonumber(data.cannon[key])
	local minimumLevel = if key == "autoFire" then 0 else 1
	if not isFiniteNumber(currentLevel) or currentLevel < minimumLevel or currentLevel % 1 ~= 0 then
		return failure("InvalidData")
	end
	local maxLevel = tonumber(config.MaxLevels[upgrade])
	if not isFiniteNumber(maxLevel) then
		return failure("UnknownUpgrade")
	end
	if currentLevel >= maxLevel then
		return failure("MaxLevel")
	end
	local cost = tonumber(config.getUpgradeCost(upgrade, currentLevel))
	if not isFiniteNumber(cost) or cost < 0 then
		return failure("UnknownUpgrade")
	end
	local coins = tonumber(data.coins)
	if not isFiniteNumber(coins) or coins < 0 then
		return failure("InvalidData")
	end
	if coins < cost then
		return failure("NotEnoughCoins", cost)
	end
	return {
		ok = true,
		key = key,
		upgrade = upgrade,
		currentLevel = currentLevel,
		cost = cost,
		coins = coins,
	}
end

function CannonMath.applyUpgrade(data, upgrade, config)
	local result = CannonMath.evaluateUpgrade(data, upgrade, config)
	if not result.ok then
		return result
	end
	data.coins = result.coins - result.cost
	data.cannon[result.key] = result.currentLevel + 1
	result.level = result.currentLevel + 1
	return result
end

return CannonMath

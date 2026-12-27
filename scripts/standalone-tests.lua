local GameConfig = require("../src/shared/GameConfig")
local EggTiers = require("../src/shared/EggTiers")
local HatchMath = require("../src/shared/HatchMath")
local BossMath = require("../src/shared/BossMath")
local TurretMath = require("../src/shared/TurretMath")
local HatchMathSpec = require("../tests/HatchMath.spec")
local BossMathSpec = require("../tests/BossMath.spec")
local TurretMathSpec = require("../tests/TurretMath.spec")

local suites = {
	{ name = "HatchMath", tests = HatchMathSpec.run(HatchMath, GameConfig, EggTiers) },
	{ name = "BossMath", tests = BossMathSpec.run(BossMath, GameConfig) },
	{ name = "TurretMath", tests = TurretMathSpec.run(TurretMath) },
}

local total = 0
local failures = 0
for _, suite in ipairs(suites) do
	for name, test in pairs(suite.tests) do
		total += 1
		local ok, err = pcall(test)
		if ok then
			print("PASS " .. suite.name .. "." .. name)
		else
			failures += 1
			print("FAIL " .. suite.name .. "." .. name .. ": " .. tostring(err))
		end
	end
end

if failures > 0 then
	error(string.format("%d/%d tests failed", failures, total))
end
print(string.format("%d tests passed", total))

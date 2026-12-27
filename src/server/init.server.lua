local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local InitGuard = require(Shared.InitGuard)
local DataManager = require(script.DataManager)
local TeamService = require(script.TeamService)
local HatchPoolService = require(script.HatchPoolService)
local CannonService = require(script.CannonService)
local PetCombatService = require(script.PetCombatService)
local ReceiptHandler = require(script.ReceiptHandler)

Remotes.createContainer()
DataManager.init()
TeamService.init()
HatchPoolService.init()
CannonService.init()
PetCombatService.init()
ReceiptHandler.init()
print("[ColossusHatch] Core initialized")

local fusionOk = InitGuard.runOptional("FusionService", function()
	local FusionService = require(script.FusionService)
	FusionService.init()
end, warn)
if fusionOk then
	print("[ColossusHatch] Fusion initialized")
end

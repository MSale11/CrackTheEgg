local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local InitGuard = require(Shared.InitGuard)
local DataManager = require(script.DataManager)
local MonetizationService = require(script.MonetizationService)
local TeamService = require(script.TeamService)
local HatchPoolService = require(script.HatchPoolService)
local CannonService = require(script.CannonService)
local PetCombatService = require(script.PetCombatService)
local ReceiptHandler = require(script.ReceiptHandler)
local RebirthService = require(script.RebirthService)
local PetIndexService = require(script.PetIndexService)
local QuestService = require(script.QuestService)
local LeaderboardService = require(script.LeaderboardService)
local JuiceService = require(script.JuiceService)
local TelemetryService = require(script.TelemetryService)

Remotes.createContainer()
TelemetryService.init()
DataManager.init()
MonetizationService.init()
TeamService.init()
local natureDecorOk = InitGuard.runOptional("NatureDecorService", function()
  local NatureDecorService = require(script.NatureDecorService)
  NatureDecorService.init()
end, warn)
if natureDecorOk then
  print("[ColossusHatch] Nature decor initialized")
end
PetIndexService.init()
QuestService.init()
LeaderboardService.init()
JuiceService.init()
HatchPoolService.init()
CannonService.init()
PetCombatService.init()
ReceiptHandler.init()
RebirthService.init()
print("[ColossusHatch] Core initialized")
print("[ColossusHatch] Rebirth initialized")
print("[ColossusHatch] PetIndex initialized")
print("[ColossusHatch] Quests initialized")
print("[ColossusHatch] Leaderboards initialized")
print("[ColossusHatch] Juice initialized")
print("[ColossusHatch] Monetization initialized")

local fusionOk = InitGuard.runOptional("FusionService", function()
  local FusionService = require(script.FusionService)
  FusionService.init()
end, warn)
if fusionOk then
  print("[ColossusHatch] Fusion initialized")
end

local petItemsOk = InitGuard.runOptional("PetItemService", function()
  local PetItemService = require(script.PetItemService)
  PetItemService.init()
end, warn)
if petItemsOk then
  print("[ColossusHatch] Pet items initialized")
end

local recycleOk = InitGuard.runOptional("RecycleService", function()
  local RecycleService = require(script.RecycleService)
  RecycleService.init()
end, warn)
if recycleOk then
  print("[ColossusHatch] Recycling initialized")
end

local tempCoinOk = InitGuard.runOptional("TempCoinService", function()
  local TempCoinService = require(script.TempCoinService)
  TempCoinService.init()
end, warn)
if tempCoinOk then
  print("[ColossusHatch] Temporary creator coin grant initialized")
end

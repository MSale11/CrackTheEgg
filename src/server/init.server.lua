local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local DataManager = require(script.DataManager)
local TeamService = require(script.TeamService)
local HatchPoolService = require(script.HatchPoolService)
local CannonService = require(script.CannonService)
local ReceiptHandler = require(script.ReceiptHandler)

Remotes.createContainer()
DataManager.init()
TeamService.init()
HatchPoolService.init()
CannonService.init()
ReceiptHandler.init()

print("[ColossusHatch] Vertical Slice initialized")

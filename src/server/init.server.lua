local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local DataManager = require(script.DataManager)
local HatchPoolService = require(script.HatchPoolService)
local CannonService = require(script.CannonService)
local ReceiptHandler = require(script.ReceiptHandler)

Remotes.createContainer()
DataManager.init()
HatchPoolService.init()
CannonService.init()
ReceiptHandler.init()

print("[ColossusHatch] Vertical Slice initialized")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local HatchPoolService = require(script.Parent.HatchPoolService)
local CannonService = require(script.Parent.CannonService)
local ReceiptHandler = require(script.Parent.ReceiptHandler)

Remotes.createContainer()
DataManager.init()
HatchPoolService.init()
CannonService.init()
ReceiptHandler.init()

print("[ColossusHatch] Vertical Slice initialized")

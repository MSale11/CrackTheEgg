local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local CrossPlatformMath = require(Shared.CrossPlatformMath)
local MenuInputClient = require(script.Parent.MenuInputClient)

local GamepadNavigationClient = {
  NotificationRequested = Instance.new("BindableEvent"),
}
local player = Players.LocalPlayer
local handlers = {}
local initialized = false
local directions = {
  [Enum.KeyCode.DPadUp] = "Up",
  [Enum.KeyCode.DPadRight] = "Right",
  [Enum.KeyCode.DPadDown] = "Down",
  [Enum.KeyCode.DPadLeft] = "Left",
}
local actionLabels = {
  Marketplace = "Marktplatz",
  Fusion = "Fusionslab",
  Rebirth = "Rebirth-Station",
  PetIndex = "Pet-Index",
}

local function isSeated()
  local character = player.Character
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  return humanoid ~= nil and humanoid.SeatPart ~= nil
end

local function handleInput(input, gameProcessed)
  local direction = directions[input.KeyCode]
  if not direction then
    return
  end
  local actionName = CrossPlatformMath.getWorldAction(direction, GameConfig.Gamepad.DpadWorldActions)
  if not actionName then
    return
  end
  if
    not CrossPlatformMath.shouldHandleWorldDPad(
      UserInputService.GamepadEnabled,
      MenuInputClient.isOpen(),
      gameProcessed,
      isSeated()
    )
  then
    return
  end
  local handler = handlers[actionName]
  local label = actionLabels[actionName] or actionName
  if not handler then
    GamepadNavigationClient.NotificationRequested:Fire(label .. " ist derzeit nicht verfügbar.")
    return
  end
  local handled = handler()
  if handled == false then
    GamepadNavigationClient.NotificationRequested:Fire(label .. ": Gehe näher an die Station.")
  end
end

function GamepadNavigationClient.register(actionName, handler)
  if type(actionName) ~= "string" or type(handler) ~= "function" then
    return
  end
  handlers[actionName] = handler
end

function GamepadNavigationClient.init()
  if initialized then
    return
  end
  initialized = true
  UserInputService.InputBegan:Connect(handleInput)
end

return GamepadNavigationClient

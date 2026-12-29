local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local TempCoinMath = require(Shared.TempCoinMath)
local Remotes = require(Shared.Remotes)
local UIStyleClient = require(script.Parent.UIStyleClient)

local TempCoinClient = {}
local initialized = false
local inFlight = false

local function createButton()
  local player = Players.LocalPlayer
  if not TempCoinMath.isAuthorized(GameConfig.TempCoinGrant, player.UserId, game.CreatorId, RunService:IsStudio()) then
    return
  end
  local playerGui = player:WaitForChild("PlayerGui")
  local gui = Instance.new("ScreenGui")
  gui.Name = "TempCoinGrant"
  gui.ResetOnSpawn = false
  gui.DisplayOrder = 13
  gui.Parent = playerGui

  local button = Instance.new("TextButton")
  button.Name = "TempGrantCoinsButton"
  button.AnchorPoint = Vector2.new(1, 1)
  button.Position = UDim2.new(1, -160, 1, -20)
  button.Size = UDim2.new(0, 124, 0, 40)
  button.BackgroundColor3 = UIStyleClient.Colors.Gold
  button.BackgroundTransparency = 0.02
  button.BorderSizePixel = 0
  button.Font = Enum.Font.GothamBold
  button.Text = string.format("+%d COINS", GameConfig.TempCoinGrant.CoinsPerClick)
  button.TextColor3 = UIStyleClient.Colors.Background
  button.TextSize = 13
  button.ZIndex = 2
  button.Parent = gui
  UIStyleClient.styleButton(button, UIStyleClient.Colors.Gold)

  button.Activated:Connect(function()
    if inFlight then
      return
    end
    inFlight = true
    button.Active = false
    local ok, result = pcall(function()
      return Remotes.waitFor("TempGrantCoins"):InvokeServer({})
    end)
    inFlight = false
    button.Active = true
    if not ok then
      warn("[TempCoin] Grant call failed: " .. tostring(result))
    elseif type(result) ~= "table" or result.ok ~= true then
      local reason = if type(result) == "table" then result.reason or "Unavailable" else "Unavailable"
      warn("[TempCoin] Grant rejected: " .. tostring(reason))
    end
  end)
end

function TempCoinClient.init()
  if initialized then
    return
  end
  initialized = true
  createButton()
end

return TempCoinClient

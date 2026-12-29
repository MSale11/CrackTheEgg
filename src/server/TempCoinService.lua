local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local TempCoinMath = require(Shared.TempCoinMath)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local RemoteValidation = require(script.Parent.RemoteValidation)
local TeamService = require(script.Parent.TeamService)

local TempCoinService = {}
local remotes = {}
local inFlight = {}

local function grantCoins(player, payload)
  if not RemoteValidation.validate(player, "TempGrantCoins", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  if GameConfig.TempCoinGrant.Enabled ~= true then
    return { ok = false, reason = "Disabled" }
  end
  if not TempCoinMath.isAuthorized(GameConfig.TempCoinGrant, player.UserId, game.CreatorId, RunService:IsStudio()) then
    warn(string.format("[TempCoin] Unauthorized grant rejected for %s(%d)", player.Name, player.UserId))
    return { ok = false, reason = "Unauthorized" }
  end
  local userId = player.UserId
  if inFlight[userId] then
    return { ok = false, reason = "GrantInFlight" }
  end
  inFlight[userId] = true
  local response = nil
  local ok, err = pcall(function()
    DataManager.updatePlayer(player, function(data)
      response = TempCoinMath.grant(GameConfig.TempCoinGrant, data)
    end)
  end)
  inFlight[userId] = nil
  if not ok then
    warn("[TempCoin] Grant rejected: " .. tostring(err))
    return { ok = false, reason = "Unavailable" }
  end
  if not response or not response.ok then
    return response or { ok = false, reason = "Unavailable" }
  end
  TeamService.notifyCurrencyChanged(player)
  remotes.Notice:FireClient(player, {
    code = "TempCoinGrant",
    message = string.format("+%d Coins · Testgutschrift", response.granted),
  })
  task.spawn(DataManager.savePlayer, player)
  return response
end

function TempCoinService.init()
  remotes.TempGrantCoins = Remotes.get("TempGrantCoins")
  remotes.Notice = Remotes.get("Notice")
  remotes.TempGrantCoins.OnServerInvoke = grantCoins
  Players.PlayerRemoving:Connect(function(player)
    inFlight[player.UserId] = nil
  end)
end

return TempCoinService

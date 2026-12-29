local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local EggTiers = require(Shared.EggTiers)
local PetIndexConfig = require(Shared.PetIndexConfig)
local PetIndexMath = require(Shared.PetIndexMath)
local RebirthConfig = require(Shared.RebirthConfig)
local RebirthMath = require(Shared.RebirthMath)
local QuestConfig = require(Shared.QuestConfig)
local QuestMath = require(Shared.QuestMath)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local RemoteValidation = require(script.Parent.RemoteValidation)
local TeamService = require(script.Parent.TeamService)
local HatchPoolService = require(script.Parent.HatchPoolService)
local PetIndexService = require(script.Parent.PetIndexService)
local QuestService = require(script.Parent.QuestService)

local RebirthService = {}
local remotes = {}
local inFlight = {}

local function getStatus(player)
  local data = DataManager.getData(player)
  return RebirthMath.getStatus(data, RebirthConfig, HatchPoolService.isCycleInProgress())
end

local function isNearStation(player)
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  local prompt = TeamService.getRebirthPrompt()
  local promptPart = prompt and prompt.Parent
  if not root or not promptPart or not promptPart:IsA("BasePart") then
    return false
  end
  return (root.Position - promptPart.Position).Magnitude <= GameConfig.RebirthStation.PromptDistance
end

local function requestStatus(player, payload)
  if not RemoteValidation.validate(player, "RequestRebirthStatus", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  local ok, result = pcall(getStatus, player)
  if ok then
    return result
  end
  warn("[Rebirth] Status rejected: " .. tostring(result))
  return { ok = false, reason = "Unavailable" }
end

local function requestRebirth(player, payload)
  if not RemoteValidation.validate(player, "Rebirth", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  if not isNearStation(player) then
    return { ok = false, reason = "TooFar" }
  end
  local userId = player.UserId
  if inFlight[userId] then
    return { ok = false, reason = "RebirthInFlight" }
  end
  inFlight[userId] = true
  local response = nil
  local ok, err = pcall(function()
    DataManager.updatePlayer(player, function(data)
      response = RebirthMath.applyRebirth(
        data,
        RebirthConfig,
        GameConfig,
        HatchPoolService.isCycleInProgress(),
        function(current)
          return PetIndexMath.archiveRebirth(current, os.time(), EggTiers, PetIndexConfig)
        end
      )
      if response.ok then
        QuestMath.addProgress(data, "rebirth", 1, QuestConfig, os.time())
      end
    end)
  end)
  inFlight[userId] = nil
  if not ok then
    warn("[Rebirth] Mutation rejected: " .. tostring(err))
    return { ok = false, reason = "Unavailable" }
  end
  if not response or not response.ok then
    return response or { ok = false, reason = "Unavailable" }
  end
  local sideEffectsOk, sideEffectsErr = pcall(function()
    HatchPoolService.handleRebirth(player)
    TeamService.refreshAfterRebirth(player)
    PetIndexService.notifyChanged(player)
    QuestService.notifyChanged(player)
    task.spawn(DataManager.savePlayer, player)
    remotes.Notice:FireClient(player, {
      code = "RebirthComplete",
      message = string.format(
        "Rebirth %d: Damage ×%.2f · Layer Coins ×%.2f",
        response.rebirths,
        response.damageMultiplier,
        response.coinMultiplier
      ),
    })
  end)
  if not sideEffectsOk then
    warn("[Rebirth] Post-reset refresh failed: " .. tostring(sideEffectsErr))
  end
  return response
end

function RebirthService.init()
  remotes.RequestRebirthStatus = Remotes.get("RequestRebirthStatus")
  remotes.Rebirth = Remotes.get("Rebirth")
  remotes.RebirthStationOpened = Remotes.get("RebirthStationOpened")
  remotes.Notice = Remotes.get("Notice")
  remotes.RequestRebirthStatus.OnServerInvoke = requestStatus
  remotes.Rebirth.OnServerInvoke = requestRebirth
  local prompt = assert(TeamService.getRebirthPrompt(), "Rebirth prompt missing")
  prompt.Triggered:Connect(function(player)
    remotes.RebirthStationOpened:FireClient(player)
  end)
end

return RebirthService

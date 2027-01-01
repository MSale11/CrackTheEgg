local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local EggTiers = require(Shared.EggTiers)
local FusionMath = require(Shared.FusionMath)
local QuestConfig = require(Shared.QuestConfig)
local QuestMath = require(Shared.QuestMath)
local TraitConfig = require(Shared.TraitConfig)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local RemoteValidation = require(script.Parent.RemoteValidation)
local TeamService = require(script.Parent.TeamService)
local QuestService = require(script.Parent.QuestService)

local FusionService = {}

local function isNearStation(player)
  local prompt = TeamService.getFusionPrompt()
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  local promptPart = prompt and prompt.Parent
  return root ~= nil
    and promptPart ~= nil
    and (root.Position - promptPart.Position).Magnitude <= GameConfig.FusionStation.PromptDistance
end

local function fusePets(player, payload)
  if not RemoteValidation.validate(player, "FusePets", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  if not isNearStation(player) then
    return { ok = false, reason = "TooFar" }
  end
  local response = nil
  local ok, err = pcall(function()
    DataManager.updatePlayer(player, function(data)
      local evaluation = FusionMath.evaluateFusion(
        data,
        payload.petUids,
        EggTiers,
        GameConfig,
        os.time(),
        HttpService:GenerateGUID(false),
        TraitConfig
      )
      if not evaluation.ok then
        response = evaluation
        return
      end
      if not FusionMath.applyFusion(data, evaluation) then
        response = { ok = false, reason = "InvalidData" }
        return
      end
      QuestMath.addProgress(data, "fusion", 1, QuestConfig, os.time())
      response = { ok = true, result = evaluation.result }
    end)
  end)
  if not ok then
    warn("[Fusion] Request rejected: " .. tostring(err))
    return { ok = false, reason = "Unavailable" }
  end
  if not response then
    return { ok = false, reason = "Unavailable" }
  end
  if response.ok then
    TeamService.notifyInventoryChanged(player)
    QuestService.notifyChanged(player)
    task.spawn(DataManager.savePlayer, player)
  end
  return response
end

function FusionService.init()
  local opened = Remotes.get("FusionStationOpened")
  local prompt = assert(TeamService.getFusionPrompt(), "Fusion prompt is missing")
  prompt.Triggered:Connect(function(player)
    opened:FireClient(player)
  end)
  Remotes.get("FusePets").OnServerInvoke = fusePets
end

return FusionService

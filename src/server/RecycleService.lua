local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local EggTiers = require(Shared.EggTiers)
local PetItemConfig = require(Shared.PetItemConfig)
local PetItemMath = require(Shared.PetItemMath)
local TraitConfig = require(Shared.TraitConfig)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local RemoteValidation = require(script.Parent.RemoteValidation)
local TeamService = require(script.Parent.TeamService)

local RecycleService = {}

local function isNearRoot(player, prompt, maximumDistance)
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  local promptPart = prompt and prompt.Parent
  return root ~= nil and promptPart ~= nil and (root.Position - promptPart.Position).Magnitude <= maximumDistance
end

local function isNearStation(player)
  return isNearRoot(player, TeamService.getRecyclePrompt(), GameConfig.RecycleStation.PromptDistance)
    or isNearRoot(player, TeamService.getMarketplacePrompt(), GameConfig.RecycleStation.MarketplaceDistance)
end

local function recyclePet(player, payload)
  if not RemoteValidation.validate(player, "RecyclePet", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  if not isNearStation(player) then
    return { ok = false, reason = "TooFar" }
  end
  local response = nil
  local ok, err = pcall(function()
    DataManager.updatePlayer(player, function(data)
      PetItemMath.ensureData(data, PetItemConfig, TraitConfig)
      local evaluation = PetItemMath.evaluateRecycle(data, payload.petUid, EggTiers, PetItemConfig)
      if not evaluation.ok then
        response = evaluation
        return
      end
      response = PetItemMath.applyRecycle(data, evaluation)
    end)
  end)
  if not ok then
    warn("[Recycle] Request rejected: " .. tostring(err))
    return { ok = false, reason = "Unavailable" }
  end
  if not response then
    return { ok = false, reason = "Unavailable" }
  end
  if response.ok then
    TeamService.notifyCurrencyChanged(player)
    task.spawn(DataManager.savePlayer, player)
  end
  return response
end

function RecycleService.init()
  local prompt = assert(TeamService.getRecyclePrompt(), "Recycle prompt is missing")
  prompt.Triggered:Connect(function(player)
    Remotes.get("RecycleStationOpened"):FireClient(player)
  end)
  Remotes.get("RecyclePet").OnServerInvoke = recyclePet
end

return RecycleService

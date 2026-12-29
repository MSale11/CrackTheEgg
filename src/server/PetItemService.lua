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

local PetItemService = {}

local function isNearStation(player)
  local prompt = TeamService.getFusionPrompt()
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  local promptPart = prompt and prompt.Parent
  return root ~= nil
    and promptPart ~= nil
    and (root.Position - promptPart.Position).Magnitude <= GameConfig.FusionStation.PromptDistance
end

local function execute(player, operation)
  if not isNearStation(player) then
    return { ok = false, reason = "TooFar" }
  end
  local response = nil
  local ok, err = pcall(function()
    DataManager.updatePlayer(player, function(data)
      PetItemMath.ensureData(data, PetItemConfig, TraitConfig)
      response = operation(data)
    end)
  end)
  if not ok then
    warn("[PetItems] Request rejected: " .. tostring(err))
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

local function extractTrait(player, payload)
  if not RemoteValidation.validate(player, "ExtractTrait", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  return execute(player, function(data)
    local evaluation = PetItemMath.evaluateExtract(data, payload.petUid, PetItemConfig, TraitConfig)
    if not evaluation.ok then
      return evaluation
    end
    return PetItemMath.applyExtract(data, evaluation)
  end)
end

local function applyTrait(player, payload)
  if not RemoteValidation.validate(player, "ApplyTrait", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  return execute(player, function(data)
    local evaluation = PetItemMath.evaluateApply(data, payload.petUid, payload.traitId, PetItemConfig, TraitConfig)
    if not evaluation.ok then
      return evaluation
    end
    return PetItemMath.applyTrait(data, evaluation)
  end)
end

local function upgradeRarity(player, payload)
  if not RemoteValidation.validate(player, "UpgradeRarity", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  return execute(player, function(data)
    local evaluation = PetItemMath.evaluateUpgrade(data, payload.petUid, EggTiers, PetItemConfig)
    if not evaluation.ok then
      return evaluation
    end
    return PetItemMath.applyUpgrade(data, evaluation)
  end)
end

function PetItemService.init()
  Remotes.get("ExtractTrait").OnServerInvoke = extractTrait
  Remotes.get("ApplyTrait").OnServerInvoke = applyTrait
  Remotes.get("UpgradeRarity").OnServerInvoke = upgradeRarity
end

return PetItemService

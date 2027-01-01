local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local BossEggConfig = require(Shared.BossEggConfig)
local BossEggMath = require(Shared.BossEggMath)
local EggTiers = require(Shared.EggTiers)
local HatchRewardMath = require(Shared.HatchRewardMath)
local PetIndexConfig = require(Shared.PetIndexConfig)
local PetIndexMath = require(Shared.PetIndexMath)
local QuestConfig = require(Shared.QuestConfig)
local QuestMath = require(Shared.QuestMath)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local RemoteValidation = require(script.Parent.RemoteValidation)
local TeamService = require(script.Parent.TeamService)

local PetIndexService = {}
local remotes = {}
local inFlight = {}

local function getSnapshot(player)
  return PetIndexMath.getSnapshot(DataManager.getData(player), EggTiers, PetIndexConfig)
end

function PetIndexService.notifyChanged(player)
  if remotes.PetIndexChanged then
    remotes.PetIndexChanged:FireClient(player, getSnapshot(player))
  end
end

function PetIndexService.recordHatch(player, reward)
  local result = nil
  DataManager.updatePlayerAtomic(player, function(data)
    if not HatchRewardMath.hasRewardUid(reward) then
      result = { ok = false, reason = "MissingPetUid" }
      return
    end
    result = PetIndexMath.recordHatch(data, reward.petId, reward.acquiredAt, EggTiers, PetIndexConfig, reward.petUid)
    if result.ok and not result.duplicate then
      data.shards += tonumber(reward.compensationShards) or 0
      data.pity = tonumber(reward.pityAfter) or data.pity
      data.totalHatches += 1
      data.highestEggTier = math.max(data.highestEggTier, tonumber(reward.tier) or 1)
      local previousLevel = BossEggMath.getLevelStatus(data.xp, BossEggConfig).level
      local levelStatus = BossEggMath.addHatchXp(data, BossEggConfig)
      if levelStatus and levelStatus.level > previousLevel then
        result.levelUp = levelStatus.level
      end
      QuestMath.addProgress(data, "hatch", 1, QuestConfig, os.time())
      if result.newCollectionEntry then
        QuestMath.addProgress(data, "discovery", 1, QuestConfig, os.time())
      end
    end
  end)
  return result
end

local function isNearStation(player)
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  local prompt = TeamService.getPetIndexPrompt()
  local promptPart = prompt and prompt.Parent
  if not root or not promptPart or not promptPart:IsA("BasePart") then
    return false
  end
  return (root.Position - promptPart.Position).Magnitude <= GameConfig.PetIndexStation.PromptDistance
end

local function requestSnapshot(player, payload)
  if not RemoteValidation.validate(player, "RequestPetIndex", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  local ok, result = pcall(getSnapshot, player)
  if ok then
    return result
  end
  warn("[PetIndex] Status rejected: " .. tostring(result))
  return { ok = false, reason = "Unavailable" }
end

local function claimReward(player, payload)
  if not RemoteValidation.validate(player, "ClaimPetIndexReward", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  if not isNearStation(player) then
    return { ok = false, reason = "TooFar" }
  end
  local userId = player.UserId
  if inFlight[userId] then
    return { ok = false, reason = "ClaimInFlight" }
  end
  inFlight[userId] = true
  local response = nil
  local ok, err = pcall(function()
    DataManager.updatePlayer(player, function(data)
      response = PetIndexMath.claimReward(data, payload.milestoneId, EggTiers, PetIndexConfig)
    end)
  end)
  inFlight[userId] = nil
  if not ok then
    warn("[PetIndex] Claim rejected: " .. tostring(err))
    return { ok = false, reason = "Unavailable" }
  end
  if not response or not response.ok then
    return response or { ok = false, reason = "Unavailable" }
  end
  local snapshot = getSnapshot(player)
  response.snapshot = snapshot
  TeamService.notifyCurrencyChanged(player)
  remotes.PetIndexChanged:FireClient(player, snapshot)
  local milestone = PetIndexMath.getMilestone(PetIndexConfig, response.milestoneId)
  remotes.Notice:FireClient(player, {
    code = "PetIndexReward",
    message = string.format(
      "Index · %s: %s",
      milestone and milestone.Name or response.milestoneId,
      response.rewardText
    ),
  })
  task.spawn(DataManager.savePlayer, player)
  return response
end

function PetIndexService.init()
  remotes.RequestPetIndex = Remotes.get("RequestPetIndex")
  remotes.ClaimPetIndexReward = Remotes.get("ClaimPetIndexReward")
  remotes.PetIndexStationOpened = Remotes.get("PetIndexStationOpened")
  remotes.PetIndexChanged = Remotes.get("PetIndexChanged")
  remotes.Notice = Remotes.get("Notice")
  remotes.RequestPetIndex.OnServerInvoke = requestSnapshot
  remotes.ClaimPetIndexReward.OnServerInvoke = claimReward
  local prompt = assert(TeamService.getPetIndexPrompt(), "Pet index prompt missing")
  prompt.Triggered:Connect(function(player)
    remotes.PetIndexStationOpened:FireClient(player)
  end)
end

return PetIndexService

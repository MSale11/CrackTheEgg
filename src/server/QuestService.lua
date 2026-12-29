local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestConfig = require(Shared.QuestConfig)
local QuestMath = require(Shared.QuestMath)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local RemoteValidation = require(script.Parent.RemoteValidation)
local TeamService = require(script.Parent.TeamService)

local QuestService = {}
local remotes = {}
local inFlight = {}

local function getSnapshot(player)
  local snapshot, changed = QuestMath.getSnapshot(DataManager.getData(player), QuestConfig, os.time())
  if changed then
    DataManager.updatePlayer(player, function() end)
    task.spawn(DataManager.savePlayer, player)
  end
  return snapshot
end

function QuestService.notifyChanged(player)
  if not remotes.QuestChanged then
    return
  end
  local ok, snapshot = pcall(getSnapshot, player)
  if ok and type(snapshot) == "table" then
    remotes.QuestChanged:FireClient(player, snapshot)
  else
    warn("[Quests] Change notification failed: " .. tostring(snapshot))
  end
end

local function requestSnapshot(player, payload)
  if not RemoteValidation.validate(player, "RequestQuests", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  local ok, result = pcall(getSnapshot, player)
  if ok and type(result) == "table" then
    return result
  end
  warn("[Quests] Snapshot rejected: " .. tostring(result))
  return { ok = false, reason = "Unavailable" }
end

local function claimReward(player, payload)
  if not RemoteValidation.validate(player, "ClaimQuestReward", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  local userId = player.UserId
  if inFlight[userId] then
    return { ok = false, reason = "ClaimInFlight" }
  end
  inFlight[userId] = true
  local response = nil
  local ok, err = pcall(function()
    DataManager.updatePlayer(player, function(data)
      response = QuestMath.claim(data, payload.questId, QuestConfig, os.time())
    end)
  end)
  inFlight[userId] = nil
  if not ok then
    warn("[Quests] Claim rejected: " .. tostring(err))
    return { ok = false, reason = "Unavailable" }
  end
  if not response or not response.ok then
    return response or { ok = false, reason = "Unavailable" }
  end
  local snapshot = getSnapshot(player)
  response.snapshot = snapshot
  TeamService.notifyCurrencyChanged(player)
  remotes.QuestChanged:FireClient(player, snapshot)
  remotes.Notice:FireClient(player, {
    code = "QuestReward",
    message = string.format("Quest · %s: %s", response.name or payload.questId, response.rewardText),
  })
  task.spawn(DataManager.savePlayer, player)
  return response
end

function QuestService.init()
  remotes.RequestQuests = Remotes.get("RequestQuests")
  remotes.ClaimQuestReward = Remotes.get("ClaimQuestReward")
  remotes.QuestChanged = Remotes.get("QuestChanged")
  remotes.Notice = Remotes.get("Notice")
  remotes.RequestQuests.OnServerInvoke = requestSnapshot
  remotes.ClaimQuestReward.OnServerInvoke = claimReward
end

return QuestService

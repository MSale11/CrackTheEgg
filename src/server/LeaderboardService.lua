local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local LeaderboardMath = require(Shared.LeaderboardMath)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local RemoteValidation = require(script.Parent.RemoteValidation)
local TeamService = require(script.Parent.TeamService)

local LeaderboardService = {}
local sessionDamage = {}
local remotes = {}
local dirty = true

local function finitePositive(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge or number <= 0 then
    return nil
  end
  return number
end

local function makeEntry(player, value, tieValue)
  return {
    userId = player.UserId,
    displayName = if player.DisplayName ~= "" then player.DisplayName else player.Name,
    value = value,
    tieValue = tieValue,
  }
end

function LeaderboardService.recordDamage(player, amount)
  local value = finitePositive(amount)
  if not player or not value then
    return
  end
  local userId = player.UserId
  sessionDamage[userId] = (sessionDamage[userId] or 0) + value
  dirty = true
end

function LeaderboardService.notifyChanged()
  dirty = true
end

function LeaderboardService.getSnapshot()
  local damageEntries = {}
  local hatchEntries = {}
  local tierEntries = {}
  for _, player in ipairs(Players:GetPlayers()) do
    local ok, data = pcall(DataManager.getData, player)
    if ok then
      local totalHatches = tonumber(data.totalHatches) or 0
      local highestEggTier = tonumber(data.highestEggTier) or 0
      local damage = sessionDamage[player.UserId] or 0
      if damage > 0 then
        table.insert(damageEntries, makeEntry(player, damage, totalHatches))
      end
      if totalHatches > 0 then
        table.insert(hatchEntries, makeEntry(player, totalHatches, highestEggTier))
        table.insert(tierEntries, makeEntry(player, highestEggTier, totalHatches))
      end
    end
  end
  local limit = GameConfig.Leaderboards.MaxEntries
  return {
    sessionDamage = LeaderboardMath.rank(damageEntries, limit),
    totalHatches = LeaderboardMath.rank(hatchEntries, limit),
    highestEggTier = LeaderboardMath.rank(tierEntries, limit),
  }
end

local function broadcast()
  local ok, result = pcall(function()
    remotes.LeaderboardChanged:FireAllClients(LeaderboardService.getSnapshot())
  end)
  if not ok then
    dirty = true
    warn("[Leaderboard] Broadcast failed: " .. tostring(result))
  end
end

local function requestSnapshot(player, payload)
  if not RemoteValidation.validate(player, "RequestLeaderboards", payload) then
    return { ok = false, reason = "InvalidPayload" }
  end
  local ok, result = pcall(LeaderboardService.getSnapshot)
  if ok then
    return result
  end
  warn("[Leaderboard] Request rejected for " .. tostring(player.UserId) .. ": " .. tostring(result))
  return { ok = false, reason = "Unavailable" }
end

function LeaderboardService.init()
  remotes.RequestLeaderboards = Remotes.get("RequestLeaderboards")
  remotes.LeaderboardChanged = Remotes.get("LeaderboardChanged")
  assert(TeamService.getLeaderboard(), "Leaderboard model missing")
  remotes.RequestLeaderboards.OnServerInvoke = requestSnapshot
  Players.PlayerAdded:Connect(function()
    dirty = true
  end)
  Players.PlayerRemoving:Connect(function()
    dirty = true
  end)
  task.spawn(function()
    while true do
      task.wait(GameConfig.Leaderboards.RefreshInterval)
      if dirty then
        dirty = false
        broadcast()
      end
    end
  end)
end

return LeaderboardService

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local LeaderboardClient = {}
local initialized = false

local boards = {
  { key = "sessionDamage", labelName = "DamageBoardList", kind = "damage" },
  { key = "totalHatches", labelName = "HatchBoardList", kind = "hatches" },
  { key = "highestEggTier", labelName = "TierBoardList", kind = "tier" },
}

local function formatValue(kind, value)
  local normalized = math.max(0, tonumber(value) or 0)
  if kind == "tier" then
    return string.format("Tier %d", math.floor(normalized + 0.5))
  elseif kind == "hatches" then
    return string.format("%d Hatches", math.floor(normalized + 0.5))
  end
  return string.format("%d DMG", math.floor(normalized + 0.5))
end

local function formatEntries(entries, kind)
  if type(entries) ~= "table" or #entries == 0 then
    return "Noch keine Einträge"
  end
  local lines = {}
  for index, entry in ipairs(entries) do
    if type(entry) == "table" then
      local rank = tonumber(entry.rank) or index
      local displayName = tostring(entry.displayName or "Unbekannt")
      table.insert(lines, string.format("%d. %s · %s", rank, displayName, formatValue(kind, entry.value)))
    end
  end
  if #lines == 0 then
    return "Noch keine Einträge"
  end
  return table.concat(lines, "\n")
end

local function applySnapshot(snapshot)
  if type(snapshot) ~= "table" then
    return
  end
  local world = workspace:FindFirstChild("ColossusHatch-World")
  local leaderboard = world and world:FindFirstChild("Leaderboard") or nil
  if not leaderboard then
    return
  end
  for _, board in ipairs(boards) do
    local label = leaderboard:FindFirstChild(board.labelName, true)
    if label and label:IsA("TextLabel") then
      label.Text = formatEntries(snapshot[board.key], board.kind)
    end
  end
end

local function refresh()
  local ok, response = pcall(function()
    return Remotes.waitFor("RequestLeaderboards"):InvokeServer({})
  end)
  if ok and type(response) == "table" and response.ok ~= false then
    applySnapshot(response)
  end
end

function LeaderboardClient.init()
  if initialized then
    return
  end
  Remotes.waitFor("LeaderboardChanged").OnClientEvent:Connect(applySnapshot)
  initialized = true
  task.spawn(refresh)
  print("[ColossusHatch] LeaderboardClient initialized")
end

return LeaderboardClient

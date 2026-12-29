local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local LeaderboardMath = require(Shared.LeaderboardMath)

local LeaderboardClient = {}
local initialized = false

local boards = {
  { key = "sessionDamage", labelName = "DamageBoardList", kind = "damage" },
  { key = "totalHatches", labelName = "HatchBoardList", kind = "hatches" },
  { key = "highestEggTier", labelName = "TierBoardList", kind = "tier" },
}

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
      label.Text = LeaderboardMath.formatEntries(snapshot[board.key], board.kind)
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

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EffectPoolMath = require(Shared.EffectPoolMath)
local TweenLifecycle = require(Shared.TweenLifecycle)

local EffectPoolService = {}
local pools = {}

local function cancelTweens(entry)
  local tweens = entry.Tweens or {}
  entry.Tweens = {}
  TweenLifecycle.cancelAll(tweens)
end

local function resetEntry(entry)
  cancelTweens(entry)
  if entry.Instance then
    for _, descendant in ipairs(entry.Instance:GetDescendants()) do
      if descendant:IsA("Sound") then
        descendant:Stop()
      end
    end
    entry.Instance.Parent = nil
  end
end

local function getPool(kind, limit)
  local pool = pools[kind]
  if not pool then
    pool = EffectPoolMath.newPool(limit)
    if pool then
      pools[kind] = pool
    end
  end
  return pool
end

function EffectPoolService.acquire(kind, limit, factory)
  if type(kind) ~= "string" or type(factory) ~= "function" then
    return nil
  end
  local pool = getPool(kind, limit)
  if not pool then
    return nil
  end
  local entry = EffectPoolMath.acquire(pool, {
    create = function(candidate)
      candidate.Pool = pool
      candidate.Tweens = {}
      local instance = assert(factory(candidate.Id), "Pool factory returned nil")
      candidate.Instance = instance
      instance.Destroying:Connect(function()
        cancelTweens(candidate)
        EffectPoolMath.discard(pool, candidate)
      end)
    end,
    recycle = resetEntry,
  })
  if entry then
    entry.Pool = pool
  end
  return entry
end

function EffectPoolService.playTween(entry, tween)
  if type(entry) ~= "table" or entry.Active ~= true or not tween then
    return false
  end
  if not entry.Tweens then
    entry.Tweens = {}
  end
  TweenLifecycle.track(entry.Tweens, tween, nil, Enum.PlaybackState.Completed)
  tween:Play()
  return true
end

function EffectPoolService.release(entry, generation)
  if type(entry) ~= "table" or type(entry.Pool) ~= "table" then
    return false
  end
  return EffectPoolMath.release(entry.Pool, entry, generation, resetEntry)
end

function EffectPoolService.getCounts(kind)
  local pool = pools[kind]
  if not pool then
    return nil
  end
  return {
    Limit = pool.Limit,
    Total = pool.Total,
    Active = #pool.Active,
    Available = #pool.Available,
  }
end

return EffectPoolService

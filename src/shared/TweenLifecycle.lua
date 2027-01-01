local TweenLifecycle = {}

local disposals = setmetatable({}, { __mode = "k" })

local function removeIdentity(tweens, target)
  for index = #tweens, 1, -1 do
    if tweens[index] == target then
      table.remove(tweens, index)
    end
  end
end

function TweenLifecycle.track(tweens, tween, onComplete, completedState)
  local connection = nil
  local disposed = false
  local function dispose(shouldCancel)
    if disposed then
      return false
    end
    disposed = true
    disposals[tween] = nil
    if connection then
      connection:Disconnect()
      connection = nil
    end
    removeIdentity(tweens, tween)
    if shouldCancel then
      tween:Cancel()
    end
    tween:Destroy()
    return true
  end

  disposals[tween] = function()
    dispose(true)
  end
  table.insert(tweens, tween)
  connection = tween.Completed:Connect(function(playbackState)
    if not dispose(false) then
      return
    end
    if playbackState == completedState and onComplete then
      onComplete()
    end
  end)
  return tween
end

function TweenLifecycle.cancel(tween)
  local dispose = disposals[tween]
  if not dispose then
    return false
  end
  dispose()
  return true
end

function TweenLifecycle.cancelAll(tweens)
  local pending = {}
  for index, tween in ipairs(tweens) do
    pending[index] = tween
    tweens[index] = nil
  end
  for _, tween in ipairs(pending) do
    TweenLifecycle.cancel(tween)
  end
end

return TweenLifecycle

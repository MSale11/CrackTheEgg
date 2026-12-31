local SessionActionMath = {}

function SessionActionMath.createState()
  return {
    actions = {},
    actionRunning = false,
    releasing = false,
    orphaned = false,
    readOnly = false,
    revision = 0,
    persistedRevision = 0,
    releaseRetryCount = 0,
    dirty = false,
    saveFailed = false,
    lockLost = false,
    lastSaveError = nil,
  }
end

function SessionActionMath.canMutate(state)
  if type(state) ~= "table" then
    return "InvalidSession"
  end
  if state.lockLost == true then
    return "SessionLockLost"
  end
  if state.saveFailed == true then
    return "SessionSaveFailed"
  end
  if state.readOnly == true then
    return "ReadOnlySession"
  end
  if state.releasing == true then
    return "SessionReleasing"
  end
  return nil
end

function SessionActionMath.canUseLocalSnapshot(state)
  if type(state) ~= "table" then
    return "InvalidSession"
  end
  if state.lockLost == true then
    return "SessionLockLost"
  end
  if state.readOnly == true then
    return "ReadOnlySession"
  end
  if state.releasing == true then
    return "SessionReleasing"
  end
  return nil
end

function SessionActionMath.canSave(state)
  if type(state) ~= "table" then
    return "InvalidSession"
  end
  if state.lockLost == true then
    return "SessionLockLost"
  end
  if state.readOnly == true then
    return "ReadOnlySession"
  end
  return nil
end

function SessionActionMath.canRollback(state)
  if type(state) ~= "table" then
    return "InvalidSession"
  end
  if state.lockLost == true then
    return "SessionLockLost"
  end
  if state.readOnly == true then
    return "ReadOnlySession"
  end
  if state.releasing == true then
    return "SessionReleasing"
  end
  return nil
end

function SessionActionMath.enqueue(state, action)
  if type(state) ~= "table" or type(state.actions) ~= "table" or type(action) ~= "table" then
    return nil, false
  end
  action.done = false
  action.ok = nil
  action.result = nil
  table.insert(state.actions, action)
  local startWorker = state.actionRunning ~= true
  if startWorker then
    state.actionRunning = true
  end
  return action, startWorker
end

function SessionActionMath.findPending(state, kind, targetRevision)
  if type(state) ~= "table" or type(state.actions) ~= "table" then
    return nil
  end
  for _, action in ipairs(state.actions) do
    if
      action.done ~= true
      and action.kind == kind
      and (targetRevision == nil or (tonumber(action.targetRevision) or 0) >= targetRevision)
    then
      return action
    end
  end
  return nil
end

function SessionActionMath.completeNext(state, ok, result)
  if type(state) ~= "table" or type(state.actions) ~= "table" or not state.actions[1] then
    return nil
  end
  local action = table.remove(state.actions, 1)
  action.ok = ok == true
  action.result = result
  action.done = true
  if #state.actions == 0 then
    state.actionRunning = false
  end
  return action
end

function SessionActionMath.beginRelease(state)
  if type(state) ~= "table" or state.releasing == true then
    return false
  end
  state.releasing = true
  return true
end

function SessionActionMath.endRelease(state, released)
  if type(state) ~= "table" then
    return
  end
  if released ~= true then
    state.releasing = false
  end
end

return SessionActionMath

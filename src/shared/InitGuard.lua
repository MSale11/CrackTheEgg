local InitGuard = {}

function InitGuard.runOptional(name, callback, reportError)
  local ok, result = pcall(callback)
  if ok then
    return true, result
  end
  if reportError then
    reportError("[ColossusHatch] " .. tostring(name) .. " deaktiviert: " .. tostring(result))
  end
  return false, result
end

return InitGuard

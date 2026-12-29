local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteSchemas = require(Shared.RemoteSchemas)
local SchemaValidate = require(Shared.SchemaValidate)

local RemoteValidation = {}
local definitions = {}

for _, definition in ipairs(RemoteSchemas.Definitions) do
  if definition.Direction == RemoteSchemas.Direction.ClientToServer then
    definitions[definition.Name] = definition
  end
end

local function reportInvalid(player, remoteName, errs)
  local playerName = "unknown"
  local userId = "unknown"
  if typeof(player) == "Instance" then
    playerName = player.Name
    userId = tostring(player.UserId)
  end
  warn(
    string.format(
      "[Remote] Invalid payload player=%s(%s) remote=%s errors=%s",
      playerName,
      userId,
      remoteName,
      table.concat(errs, "; ")
    )
  )
end

function RemoteValidation.validate(player, remoteName, payload)
  local definition = definitions[remoteName]
  if not definition then
    reportInvalid(player, remoteName, { "unknown remote" })
    return false
  end
  local callOk, ok, errs = pcall(SchemaValidate.validate, definition.Arguments, payload)
  if not callOk then
    reportInvalid(player, remoteName, { tostring(ok) })
    return false
  end
  if ok then
    return true
  end
  reportInvalid(player, remoteName, errs)
  return false
end

return RemoteValidation

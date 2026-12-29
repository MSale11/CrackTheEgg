local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RemoteSchemas = require(script.Parent.RemoteSchemas)

local definitions = {}
for _, definition in ipairs(RemoteSchemas.Definitions) do
  definitions[#definitions + 1] = {
    Name = definition.Name,
    Kind = definition.Kind,
  }
end

local Remotes = {
  ContainerName = "ColossusRemotes",
  Definitions = definitions,
}

function Remotes.createContainer()
  local container = ReplicatedStorage:FindFirstChild(Remotes.ContainerName)
  local isNew = container == nil
  if isNew then
    container = Instance.new("Folder")
    container.Name = Remotes.ContainerName
  end
  for _, definition in ipairs(Remotes.Definitions) do
    local remote = container:FindFirstChild(definition.Name)
    if not remote then
      remote = Instance.new(definition.Kind)
      remote.Name = definition.Name
      remote.Parent = container
    end
    assert(remote:IsA(definition.Kind), "Wrong remote class: " .. definition.Name)
  end
  if isNew then
    container.Parent = ReplicatedStorage
  end
  return container
end

function Remotes.getContainer()
  return assert(
    ReplicatedStorage:FindFirstChild(Remotes.ContainerName),
    "ColossusRemotes must be created by the server before use"
  )
end

function Remotes.waitForContainer(timeout)
  return assert(
    ReplicatedStorage:WaitForChild(Remotes.ContainerName, timeout or 10),
    "Timed out waiting for ColossusRemotes"
  )
end

function Remotes.get(name)
  local container = Remotes.getContainer()
  return assert(container:FindFirstChild(name), "Missing remote: " .. tostring(name))
end

function Remotes.waitFor(name, timeout)
  local container = Remotes.waitForContainer(timeout)
  return assert(container:WaitForChild(name, timeout or 10), "Missing remote: " .. tostring(name))
end

return Remotes

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {
  ContainerName = "ColossusRemotes",
  Definitions = {
    {
      Name = "FireCannon",
      Kind = "RemoteEvent",
      Schema = { aimPosition = "Vector3" },
      Optional = { clientShotId = "string" },
    },
    { Name = "SubmitEgg", Kind = "RemoteFunction", Schema = { eggId = "string" } },
    { Name = "UpgradeCannon", Kind = "RemoteFunction", Schema = { upgrade = "string" } },
    { Name = "ToggleTurretSeat", Kind = "RemoteFunction", Schema = {} },
    { Name = "EquipPet", Kind = "RemoteFunction", Schema = { petUid = "string" }, Optional = { slotIndex = "number" } },
    { Name = "UnequipPet", Kind = "RemoteFunction", Schema = { petUid = "string" } },
    { Name = "AutoEquipBest", Kind = "RemoteFunction", Schema = {} },
    { Name = "UnlockSlot", Kind = "RemoteFunction", Schema = { slotIndex = "number" } },
    { Name = "RequestInventory", Kind = "RemoteFunction", Schema = {} },
    { Name = "RequestState", Kind = "RemoteFunction", Schema = {} },
    { Name = "RequestRebirthStatus", Kind = "RemoteFunction", Schema = {} },
    { Name = "Rebirth", Kind = "RemoteFunction", Schema = {} },
    { Name = "RequestPetIndex", Kind = "RemoteFunction", Schema = {} },
    { Name = "RequestLeaderboards", Kind = "RemoteFunction", Schema = {} },
    { Name = "ClaimPetIndexReward", Kind = "RemoteFunction", Schema = { milestoneId = "string" } },
    { Name = "RequestQuests", Kind = "RemoteFunction", Schema = {} },
    { Name = "ClaimQuestReward", Kind = "RemoteFunction", Schema = { questId = "string" } },
    { Name = "FusePets", Kind = "RemoteFunction", Schema = { petUids = "table" } },
    { Name = "ExtractTrait", Kind = "RemoteFunction", Schema = { petUid = "string" } },
    { Name = "ApplyTrait", Kind = "RemoteFunction", Schema = { petUid = "string", traitId = "string" } },
    { Name = "UpgradeRarity", Kind = "RemoteFunction", Schema = { petUid = "string" } },
    { Name = "RecyclePet", Kind = "RemoteFunction", Schema = { petUid = "string" } },
    { Name = "RecycleStationOpened", Kind = "RemoteEvent" },
    { Name = "MarketplaceOpened", Kind = "RemoteEvent" },
    { Name = "RequestMonetizationCatalog", Kind = "RemoteFunction", Schema = {} },
    { Name = "PromptMonetizationPurchase", Kind = "RemoteFunction", Schema = { offerId = "string" } },
    { Name = "RefreshMonetization", Kind = "RemoteFunction", Schema = {} },
    { Name = "MonetizationChanged", Kind = "RemoteEvent" },
    { Name = "MonetizationPrompt", Kind = "RemoteEvent" },
    { Name = "FusionStationOpened", Kind = "RemoteEvent" },
    { Name = "RebirthStationOpened", Kind = "RemoteEvent" },
    { Name = "PetIndexStationOpened", Kind = "RemoteEvent" },
    { Name = "PetIndexChanged", Kind = "RemoteEvent" },
    { Name = "QuestChanged", Kind = "RemoteEvent" },
    { Name = "LeaderboardChanged", Kind = "RemoteEvent" },
    { Name = "PetStationOpened", Kind = "RemoteEvent" },
    { Name = "InventoryChanged", Kind = "RemoteEvent" },
    { Name = "StateChanged", Kind = "RemoteEvent" },
    { Name = "LayerBroken", Kind = "RemoteEvent" },
    { Name = "HatchResult", Kind = "RemoteEvent" },
    { Name = "Notice", Kind = "RemoteEvent" },
  },
}

function Remotes.validate(payload, definition)
  if type(payload) ~= "table" then
    return false
  end
  for key, expectedType in pairs(definition.Schema or {}) do
    if typeof(payload[key]) ~= expectedType then
      return false
    end
  end
  for key, expectedType in pairs(definition.Optional or {}) do
    if payload[key] ~= nil and typeof(payload[key]) ~= expectedType then
      return false
    end
  end
  return true
end

function Remotes.getDefinition(name)
  for _, definition in ipairs(Remotes.Definitions) do
    if definition.Name == name then
      return definition
    end
  end
  error("Unknown remote: " .. tostring(name))
end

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

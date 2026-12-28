local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RemoteMath = require(script.Parent.RemoteMath)

local DefaultRateLimit = { RefillPerSecond = 20, Burst = 40 }
local rateBuckets = {}
local rateLimitCleanupConnected = false

local Remotes = {
	ContainerName = "ColossusRemotes",
	Definitions = {
		{
			Name = "FireCannon",
			Kind = "RemoteEvent",
			Schema = { aimPosition = "Vector3" },
			Optional = { clientShotId = "string" },
			RateLimit = { RefillPerSecond = 30, Burst = 60 },
		},
		{ Name = "SubmitEgg", Kind = "RemoteFunction", Schema = { eggId = "string" } },
		{ Name = "UpgradeCannon", Kind = "RemoteFunction", Schema = { upgrade = "string" } },
		{ Name = "ToggleTurretSeat", Kind = "RemoteFunction", Schema = {}, RateLimit = { RefillPerSecond = 4, Burst = 8 } },
		{ Name = "EquipPet", Kind = "RemoteFunction", Schema = { petUid = "string" }, Optional = { slotIndex = "number" } },
		{ Name = "UnequipPet", Kind = "RemoteFunction", Schema = { petUid = "string" } },
		{ Name = "AutoEquipBest", Kind = "RemoteFunction", Schema = {} },
		{ Name = "UnlockSlot", Kind = "RemoteFunction", Schema = { slotIndex = "number" } },
		{ Name = "RequestInventory", Kind = "RemoteFunction", Schema = {} },
		{ Name = "RequestState", Kind = "RemoteFunction", Schema = {} },
		{ Name = "RequestRebirthStatus", Kind = "RemoteFunction", Schema = {}, RateLimit = { RefillPerSecond = 2, Burst = 4 } },
		{ Name = "Rebirth", Kind = "RemoteFunction", Schema = {} },
		{ Name = "RequestPetIndex", Kind = "RemoteFunction", Schema = {} },
		{ Name = "RequestLeaderboards", Kind = "RemoteFunction", Schema = {} },
		{ Name = "ClaimPetIndexReward", Kind = "RemoteFunction", Schema = { milestoneId = "string" } },
		{
			Name = "FusePets",
			Kind = "RemoteFunction",
			Schema = { petUids = "table" },
			ArrayTypes = { petUids = "string" },
			MaxItems = { petUids = 3 },
		},
		{ Name = "MarketplaceOpened", Kind = "RemoteEvent" },
		{ Name = "RequestMonetizationCatalog", Kind = "RemoteFunction", Schema = {} },
		{ Name = "PromptMonetizationPurchase", Kind = "RemoteFunction", Schema = { offerId = "string" } },
		{ Name = "RefreshMonetization", Kind = "RemoteFunction", Schema = {}, RateLimit = { RefillPerSecond = 1, Burst = 2 } },
		{ Name = "MonetizationChanged", Kind = "RemoteEvent" },
		{ Name = "MonetizationPrompt", Kind = "RemoteEvent" },
		{ Name = "FusionStationOpened", Kind = "RemoteEvent" },
		{ Name = "RebirthStationOpened", Kind = "RemoteEvent" },
		{ Name = "PetIndexStationOpened", Kind = "RemoteEvent" },
		{ Name = "PetIndexChanged", Kind = "RemoteEvent" },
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
	return RemoteMath.validatePayload(payload, definition, typeof)
end

local function getUserId(playerOrUserId)
	if type(playerOrUserId) == "number" then
		return playerOrUserId
	end
	if playerOrUserId == nil then
		return nil
	end
	return tonumber(playerOrUserId.UserId)
end

function Remotes.clearPlayer(playerOrUserId)
	local userId = getUserId(playerOrUserId)
	if userId ~= nil then
		rateBuckets[userId] = nil
	end
end

function Remotes.checkRateLimit(player, name)
	local userId = getUserId(player)
	if userId == nil or userId ~= userId or userId == math.huge or userId == -math.huge then
		return false
	end
	local definition = Remotes.getDefinition(name)
	local limits = definition.RateLimit or DefaultRateLimit
	local now = os.clock()
	local playerBuckets = rateBuckets[userId]
	if not playerBuckets then
		playerBuckets = {}
		rateBuckets[userId] = playerBuckets
	end
	local bucket = playerBuckets[name]
	if not bucket then
		bucket = RemoteMath.newBucket(now, limits.Burst)
		if not bucket then
			return false
		end
		playerBuckets[name] = bucket
	end
	return RemoteMath.consumeToken(bucket, now, limits.RefillPerSecond, limits.Burst)
end

function Remotes.validateRequest(player, payload, name)
	if not Remotes.checkRateLimit(player, name) then
		return false, "RateLimited"
	end
	if not Remotes.validate(payload, Remotes.getDefinition(name)) then
		return false, "InvalidPayload"
	end
	return true, nil
end

local function connectRateLimitCleanup()
	if rateLimitCleanupConnected then
		return
	end
	rateLimitCleanupConnected = true
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		Remotes.clearPlayer(player)
	end)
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
	connectRateLimitCleanup()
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

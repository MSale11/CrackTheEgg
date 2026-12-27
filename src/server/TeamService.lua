local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local DataManager = require(script.Parent.DataManager)

local TeamService = {}
local stations = {}
local world = nil
local stationCount = 0

local function part(parent, name, size, position, color)
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.Position = position
	instance.Color = color
	instance.Anchored = true
	instance.CanCollide = false
	instance.Parent = parent
	return instance
end

local function ensureWorld()
	if world and world.Parent then
		return world
	end
	world = workspace:FindFirstChild("ColossusHatch-World")
	if not world then
		world = Instance.new("Folder")
		world.Name = "ColossusHatch-World"
		world.Parent = workspace
	end
	if not world:FindFirstChild("StarterPlatform") then
		local platform = part(world, "StarterPlatform", Vector3.new(160, 2, 160), Vector3.new(0, -1, 0), Color3.fromRGB(75, 85, 99))
		platform.CanCollide = true
		platform.TopSurface = Enum.SurfaceType.Smooth
	end
	return world
end

local function teleportToStation(player, station)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and station and station.Parent then
		local spawnPosition = station:GetAttribute("SpawnPosition")
		if spawnPosition then
			root.CFrame = CFrame.new(spawnPosition + Vector3.new(0, 4, 0))
		end
	end
end

function TeamService.attachPlayer(player)
	local station = TeamService.createStation(player)
	teleportToStation(player, station.model)
	if not station.characterConnection then
		station.characterConnection = player.CharacterAdded:Connect(function()
			task.defer(teleportToStation, player, station.model)
		end)
	end
	return station
end

function TeamService.createStation(player)
	local userId = player.UserId
	if stations[userId] then
		return stations[userId]
	end
	ensureWorld()
	stationCount += 1
	local index = (stationCount - 1) % GameConfig.MaxPlayers
	local origin = Vector3.new((index - (GameConfig.MaxPlayers - 1) / 2) * 12, 0, 20)

	local model = Instance.new("Model")
	model.Name = "CannonPad_" .. tostring(userId)
	model:SetAttribute("OwnerUserId", userId)
	model:SetAttribute("SpawnPosition", origin)

	part(model, "Pad", Vector3.new(10, 1, 10), origin, Color3.fromRGB(100, 116, 139))
	local pivot = part(model, "Cannon_Pivot", Vector3.new(3, 2, 3), origin + Vector3.new(0, 2.5, 0), Color3.fromRGB(146, 64, 14))
	local muzzle = part(model, "Cannon_Muzzle", Vector3.new(0.5, 0.5, 0.5), pivot.Position + Vector3.new(0, 0, -3), Color3.fromRGB(250, 204, 21))
	muzzle.Transparency = 1
	part(model, "HatchConsole", Vector3.new(2, 2, 2), origin + Vector3.new(5, 1.5, 0), Color3.fromRGB(79, 70, 229))

	local formation = Instance.new("Folder")
	formation.Name = "PetFormation"
	formation.Parent = model
	local slots = {}
	for slotIndex = 1, GameConfig.Slots.MaxSlots do
		local slotName = string.format("Slot_%02d", slotIndex)
		local slotPosition = origin + Vector3.new((slotIndex - 5.5) * 1.8, 0.75, 4)
		local slot = part(formation, slotName, Vector3.new(1.5, 0.5, 1.5), slotPosition, Color3.fromRGB(51, 65, 85))
		slots[slotIndex] = slot
	end

	model.Parent = world
	stations[userId] = {
		model = model,
		muzzle = muzzle,
		pivot = pivot,
		slots = slots,
		characterConnection = nil,
	}
	return stations[userId]
end

function TeamService.removePlayer(player)
	local station = stations[player.UserId]
	if not station then
		return
	end
	if station.characterConnection then
		station.characterConnection:Disconnect()
	end
	station.model:Destroy()
	stations[player.UserId] = nil
end

function TeamService.getStationModel(player)
	return TeamService.createStation(player).model
end

function TeamService.getMuzzlePosition(player)
	return TeamService.createStation(player).muzzle.Position
end

function TeamService.getSlotAnchor(player, slotIndex)
	return TeamService.createStation(player).slots[slotIndex]
end

function TeamService.addPet(player, pet)
	local assignedSlot = nil
	DataManager.updatePlayer(player, function(data)
		table.insert(data.pets, pet)
		if data.slots.unlocked < 1 then
			data.slots.unlocked = 1
		end
		for slotIndex = 1, math.min(data.slots.unlocked, GameConfig.Slots.MaxSlots) do
			if not data.slots.equipped[slotIndex] then
				data.slots.equipped[slotIndex] = pet.uid
				assignedSlot = slotIndex
				break
			end
		end
	end)

	if assignedSlot then
		local anchor = TeamService.getSlotAnchor(player, assignedSlot)
		local visual = part(anchor, "PetVisual_" .. pet.uid, Vector3.new(1, 1, 1), anchor.Position + Vector3.new(0, 1, 0), Color3.fromRGB(168, 85, 247))
		visual.Shape = Enum.PartType.Ball
		visual.Name = pet.petId
	end
	return assignedSlot
end

return TeamService

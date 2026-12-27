local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local TurretMath = require(Shared.TurretMath)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local AssetFactory = require(script.Parent.AssetFactory)

local TeamService = {
	SeatingChanged = Instance.new("BindableEvent"),
}
local stations = {}
local world = nil
local stationCount = 0

local function bossPosition()
	local position = GameConfig.Boss.Position
	return Vector3.new(position.X, position.Y, position.Z)
end

local function stationPart(parent, name, size, position, color)
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.Position = position
	instance.Color = color
	instance.Material = Enum.Material.Metal
	instance.Anchored = true
	instance.CanCollide = false
	instance.Parent = parent
	return instance
end

local function movePrimaryPartTo(model, position)
	local primaryPart = model.PrimaryPart
	if primaryPart then
		model:PivotTo(CFrame.new(position) * primaryPart.CFrame.Rotation)
	else
		model:PivotTo(CFrame.new(position))
	end
end

local function ensureWorld()
	if not world or not world.Parent then
		world = workspace:FindFirstChild("ColossusHatch-World")
		if not world then
			world = Instance.new("Folder")
			world.Name = "ColossusHatch-World"
			world.Parent = workspace
		end
	end
	local starterPlatform = world:FindFirstChild("StarterPlatform")
	if not starterPlatform then
		starterPlatform = AssetFactory.createStarterPlatform(GameConfig.World.MainPlatformRadius)
		starterPlatform.Parent = world
	end
	local bossPlatform = world:FindFirstChild("BossPlatform")
	if not bossPlatform then
		bossPlatform = AssetFactory.createBossPlatform(GameConfig.Boss.PlatformRadius)
		bossPlatform.Parent = world
		local position = GameConfig.Boss.PlatformPosition
		movePrimaryPartTo(bossPlatform, Vector3.new(position.X, position.Y - 1, position.Z))
	end
	return world
end

function TeamService.getWorld()
	return ensureWorld()
end

function TeamService.getStationModels()
	local models = {}
	for _, station in pairs(stations) do
		table.insert(models, station.model)
	end
	return models
end

local function teleportToStation(player, station)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and station.model.Parent then
		local spawnPosition = station.model:GetAttribute("SpawnPosition")
		if spawnPosition then
			root.CFrame = CFrame.new(spawnPosition + Vector3.new(0, 4, 0))
		end
	end
end

local function spawnPetVisual(station, slotIndex, pet)
	local anchor = station.slots[slotIndex]
	if not anchor then
		return nil
	end
	local visualName = "PetVisual_" .. pet.uid
	local existing = station.model:FindFirstChild(visualName, true)
	if existing then
		return existing
	end
	local visual = AssetFactory.createPet(pet.petId, GameConfig.Slots.PetVisualScale)
	visual.Name = visualName
	visual:SetAttribute("PetUid", pet.uid)
	visual:SetAttribute("PetId", pet.petId)
	visual:SetAttribute("PetRarity", pet.rarity or "Common")
	visual:SetAttribute("PetTier", pet.tier or 1)
	visual:SetAttribute("PetVariant", pet.variant or "Normal")
	visual:SetAttribute("SlotIndex", slotIndex)
	visual:SetAttribute("OwnerUserId", station.model:GetAttribute("OwnerUserId"))
	visual.Parent = anchor
	movePrimaryPartTo(visual, anchor.Position + Vector3.new(0, 1.15 * GameConfig.Slots.VisualScale, 0))
	return visual
end

local function restorePetVisuals(player, station)
	local data = DataManager.getData(player)
	for slotIndex, petUid in pairs(data.slots.equipped) do
		for _, pet in ipairs(data.pets) do
			if pet.uid == petUid then
				spawnPetVisual(station, slotIndex, pet)
				break
			end
		end
	end
end

local function onSeatOccupantChanged(userId)
	local station = stations[userId]
	if not station then
		return
	end
	station.prompt.ActionText = if station.seat.Occupant then "Aufstehen" else "Auf Turret setzen"
	local player = Players:GetPlayerByUserId(userId)
	if player then
		TeamService.SeatingChanged:Fire(player)
	end
end

function TeamService.attachPlayer(player)
	local station = TeamService.createStation(player)
	teleportToStation(player, station)
	restorePetVisuals(player, station)
	if not station.characterConnection then
		station.characterConnection = player.CharacterAdded:Connect(function()
			task.defer(function()
				teleportToStation(player, station)
				restorePetVisuals(player, station)
			end)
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
	local column = index % 2
	local row = math.floor(index / 2)
	local origin = Vector3.new(
		(column - 0.5) * GameConfig.Station.ColumnSpacing,
		0,
		(row - 1.5) * GameConfig.Station.RowSpacing + GameConfig.Station.CenterZ
	)

	local model = Instance.new("Model")
	model.Name = "CannonPad_" .. tostring(userId)
	model:SetAttribute("OwnerUserId", userId)
	model:SetAttribute("SpawnPosition", origin + Vector3.new(0, 0, -4))

	local pad = AssetFactory.createCannonPad()
	pad.Parent = model
	movePrimaryPartTo(pad, origin + Vector3.new(0, 0.25, 0))

	local cannon = AssetFactory.createCannon()
	cannon.Parent = model
	local pivotPosition = origin + Vector3.new(0, 1.5, -0.5)
	cannon:PivotTo(CFrame.lookAt(pivotPosition, bossPosition()))
	local pivot = cannon.PrimaryPart
	local muzzle = cannon:FindFirstChild("Cannon_Muzzle", true)

	local console = AssetFactory.createHatchConsole()
	console.Parent = model
	movePrimaryPartTo(console, origin + Vector3.new(5, 0.55, 0))

	local formation = Instance.new("Folder")
	formation.Name = "PetFormation"
	formation.Parent = model
	local slots = {}
	for slotIndex = 1, GameConfig.Slots.MaxSlots do
		local slotModel = AssetFactory.createPetSlot(GameConfig.Slots.VisualScale)
		slotModel.Name = string.format("Slot_%02d", slotIndex)
		slotModel:SetAttribute("SlotIndex", slotIndex)
		slotModel:SetAttribute("OwnerUserId", userId)
		slotModel.Parent = formation
		local slotRow = math.floor((slotIndex - 1) / 5)
		local slotColumn = (slotIndex - 1) % 5
		local slotPosition = origin + Vector3.new(
			(slotColumn - 2) * GameConfig.Slots.ColumnSpacing,
			0.15 * GameConfig.Slots.VisualScale,
			GameConfig.Slots.FormationZOffset + slotRow * GameConfig.Slots.RowSpacing
		)
		movePrimaryPartTo(slotModel, slotPosition)
		slots[slotIndex] = slotModel:FindFirstChild("PetAnchor", true)
	end

	local seat = Instance.new("Seat")
	seat.Name = "TurretSeat"
	seat.Size = Vector3.new(1.8, 0.45, 1.8)
	seat.Position = origin + Vector3.new(0, 1.0, 2.0)
	seat.Color = Color3.fromRGB(23, 35, 60)
	seat.Material = Enum.Material.Metal
	seat.Anchored = true
	seat.CanCollide = false
	seat.Disabled = false
	seat.Parent = model
	seat.CFrame = CFrame.lookAt(seat.Position, bossPosition())
	stationPart(model, "SeatBackrest", Vector3.new(1.8, 1.2, 0.25), seat.Position + Vector3.new(0, 0.75, 0.75), Color3.fromRGB(51, 74, 120))

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Auf Turret setzen"
	prompt.ObjectText = "Kanone"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = GameConfig.Turret.SeatDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = seat

	model.Parent = world
	stations[userId] = {
		model = model,
		cannonModel = cannon,
		muzzle = muzzle,
		pivot = pivot,
		seat = seat,
		prompt = prompt,
		slots = slots,
		characterConnection = nil,
		seatConnection = nil,
		promptConnection = nil,
	}
	stations[userId].seatConnection = seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		onSeatOccupantChanged(userId)
	end)
	stations[userId].promptConnection = prompt.Triggered:Connect(function(triggeringPlayer)
		task.spawn(TeamService.toggleSeat, triggeringPlayer)
	end)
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
	if station.seatConnection then
		station.seatConnection:Disconnect()
	end
	if station.promptConnection then
		station.promptConnection:Disconnect()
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

function TeamService.aimCannon(player, targetPosition)
	local station = TeamService.createStation(player)
	station.cannonModel:PivotTo(CFrame.lookAt(station.pivot.Position, targetPosition))
end

function TeamService.isPlayerSeated(player)
	local station = stations[player.UserId]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return station ~= nil and humanoid ~= nil and humanoid.SeatPart == station.seat and station.seat.Occupant == humanoid
end

function TeamService.toggleSeat(player)
	local station = TeamService.createStation(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return { ok = false, reason = "NoCharacter" }
	end
	local action, reason = TurretMath.evaluateToggle(
		(root.Position - station.seat.Position).Magnitude,
		GameConfig.Turret.SeatDistance,
		humanoid.SeatPart == station.seat,
		station.seat.Occupant ~= nil and station.seat.Occupant ~= humanoid
	)
	if action == "stand" then
		humanoid.Sit = false
		humanoid.Jump = true
		TeamService.SeatingChanged:Fire(player)
		return { ok = true, seated = false }
	end
	if not action then
		return { ok = false, reason = reason }
	end
	local ok, err = pcall(function()
		station.seat:Sit(humanoid)
	end)
	if not ok then
		return { ok = false, reason = "SeatRejected", message = tostring(err) }
	end
	task.wait(0.1)
	local seated = TeamService.isPlayerSeated(player)
	TeamService.SeatingChanged:Fire(player)
	if not seated then
		return { ok = false, reason = "SeatCooldown" }
	end
	return { ok = true, seated = true }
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
		spawnPetVisual(stations[player.UserId], assignedSlot, pet)
	end
	return assignedSlot
end

function TeamService.init()
	local remote = Remotes.get("ToggleTurretSeat")
	remote.OnServerInvoke = function(player, payload)
		if not Remotes.validate(payload, Remotes.getDefinition("ToggleTurretSeat")) then
			return { ok = false, reason = "InvalidPayload" }
		end
		local ok, result = pcall(TeamService.toggleSeat, player)
		if ok then
			return result
		end
		warn("[Team] Seat toggle rejected: " .. tostring(result))
		return { ok = false, reason = "Unavailable" }
	end
end

return TeamService

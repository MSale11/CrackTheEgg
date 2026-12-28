local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local JuiceConfig = require(Shared.JuiceConfig)
local JuiceMath = require(Shared.JuiceMath)
local TeamService = require(script.Parent.TeamService)
local AssetFactory = require(script.Parent.AssetFactory)

local JuiceService = {}
local activeDebrisBursts = {}
local activeReveals = {}
local activeBeam = nil
local lightGeneration = 0

local function bossPosition()
	local position = GameConfig.Boss.Position
	return Vector3.new(position.X, position.Y, position.Z)
end

local function trackLimited(collection, model, limit)
	table.insert(collection, model)
	while #collection > limit do
		local oldest = table.remove(collection, 1)
		if oldest and oldest.Parent then
			oldest:Destroy()
		end
	end
	model.Destroying:Connect(function()
		for index, candidate in ipairs(collection) do
			if candidate == model then
				table.remove(collection, index)
				break
			end
		end
	end)
end

local function clampSize(value, minimum, maximum)
	return math.clamp(value, minimum, maximum)
end

local function spawnDebrisBurst(layerModel)
	local primaryPart = layerModel and layerModel.PrimaryPart or nil
	if not primaryPart then
		return
	end
	local world = TeamService.getWorld()
	local center = primaryPart.Position
	local size = primaryPart.Size
	local model = Instance.new("Model")
	model.Name = "LayerDebrisBurst"
	model.Parent = world
	local fragments = {}
	for index = 1, JuiceConfig.DebrisPerBurst do
		local velocity = JuiceMath.getDebrisVelocity(index, JuiceConfig.DebrisPerBurst, JuiceConfig)
		local angle = (index - 1) * math.pi * 2 / JuiceConfig.DebrisPerBurst
		local fragment = Instance.new("Part")
		fragment.Name = "DebrisFragment_" .. tostring(index)
		fragment.Size = Vector3.new(
			clampSize(size.X * 0.035, 0.35, 2.5),
			clampSize(size.Y * 0.025, 0.35, 3),
			clampSize(size.Z * 0.035, 0.35, 2.5)
		)
		fragment.Position = center + Vector3.new(
			math.cos(angle) * size.X * 0.25,
			((index % 3) - 1) * size.Y * 0.15,
			math.sin(angle) * size.Z * 0.25
		)
		fragment.Color = primaryPart.Color
		fragment.Material = primaryPart.Material
		fragment.Transparency = 0.15
		fragment.Anchored = true
		fragment.CanCollide = false
		fragment.CanQuery = false
		fragment.CanTouch = false
		fragment.Parent = model
		table.insert(fragments, { Part = fragment, Velocity = velocity })
	end
	trackLimited(activeDebrisBursts, model, JuiceConfig.MaxActiveDebrisBursts)
	Debris:AddItem(model, JuiceConfig.HitstopDuration + JuiceConfig.DebrisLifetime)
	task.delay(JuiceConfig.HitstopDuration, function()
		for _, fragment in ipairs(fragments) do
			local part = fragment.Part
			local velocity = fragment.Velocity
			if part.Parent and velocity then
				part.Anchored = false
				part.AssemblyLinearVelocity = Vector3.new(velocity.X, velocity.Y, velocity.Z)
				part.AssemblyAngularVelocity = Vector3.new(velocity.AngularX, velocity.AngularY, velocity.AngularZ)
			end
		end
	end)
end

function JuiceService.setLayerElement(element)
	local world = TeamService.getWorld()
	local anchor = world:FindFirstChild("ColossusHatchLayerLight")
	if not anchor then
		anchor = Instance.new("Part")
		anchor.Name = "ColossusHatchLayerLight"
		anchor.Size = Vector3.one
		anchor.Transparency = 1
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.Parent = world
	end
	anchor.CFrame = CFrame.new(bossPosition())
	local light = anchor:FindFirstChildOfClass("PointLight")
	if not light then
		light = Instance.new("PointLight")
		light.Name = "LayerLight"
		light.Parent = anchor
	end
	local style = JuiceMath.getLayerStyle(element, JuiceConfig) or JuiceConfig.LayerStyles.Neutral
	light.Color = Color3.new(style.Color.R, style.Color.G, style.Color.B)
	light.Brightness = style.Brightness or JuiceConfig.LayerLightBrightness
	light.Range = style.Range or JuiceConfig.LayerLightRange
	lightGeneration += 1
	return lightGeneration, light
end

local function flashLayer(element)
	local generation, light = JuiceService.setLayerElement(element)
	local baseBrightness = light.Brightness
	light.Brightness = baseBrightness * JuiceConfig.LayerLightFlashMultiplier
	task.delay(JuiceConfig.HitstopDuration, function()
		if generation == lightGeneration and light.Parent then
			light.Brightness = baseBrightness
		end
	end)
end

function JuiceService.layerBroken(layerModel, element)
	spawnDebrisBurst(layerModel)
	flashLayer(element)
end

function JuiceService.playHatchCelebration()
	if activeBeam and activeBeam.Parent then
		activeBeam:Destroy()
	end
	local beam = Instance.new("Part")
	beam.Name = "HatchCelebrationBeam"
	beam.Size = Vector3.new(10, 100, 10)
	beam.CFrame = CFrame.new(bossPosition() + Vector3.new(0, 50, 0))
	beam.Color = Color3.fromRGB(247, 200, 67)
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.55
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.Parent = TeamService.getWorld()
	local light = Instance.new("PointLight")
	light.Name = "HatchBeamLight"
	light.Color = beam.Color
	light.Brightness = 4
	light.Range = 220
	light.Parent = beam
	activeBeam = beam
	beam.Destroying:Connect(function()
		if activeBeam == beam then
			activeBeam = nil
		end
	end)
	Debris:AddItem(beam, JuiceConfig.RevealDuration)
end

function JuiceService.playPetReveal(player, reward)
	local position = TeamService.getHatchRevealPosition(player)
	local model = AssetFactory.createPet(reward.petId, GameConfig.Slots.PetVisualScale * JuiceConfig.RevealPetScale)
	model.Name = "HatchPetReveal_" .. tostring(player.UserId)
	model:SetAttribute("RevealPetUid", reward.petUid)
	model:SetAttribute("RevealOwnerUserId", player.UserId)
	model.Parent = TeamService.getWorld()
	model:PivotTo(CFrame.new(position))
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.Material = Enum.Material.Neon
			descendant.Transparency = 0.45
		end
	end
	trackLimited(activeReveals, model, JuiceConfig.MaxActiveReveals)
	Debris:AddItem(model, JuiceConfig.RevealDuration + 0.5)
	task.spawn(function()
		local startedAt = os.clock()
		while model.Parent do
			local elapsed = os.clock() - startedAt
			if elapsed >= JuiceConfig.RevealDuration then
				break
			end
			local floatY = math.sin(elapsed * 2) * JuiceConfig.RevealFloatHeight
			model:PivotTo(CFrame.new(position + Vector3.new(0, floatY, 0)) * CFrame.Angles(0, elapsed * JuiceConfig.RevealRotationSpeed, 0))
			task.wait(0.1)
		end
		if model.Parent then
			model:Destroy()
		end
	end)
	return position
end

function JuiceService.init()
	JuiceService.setLayerElement("Neutral")
end

return JuiceService

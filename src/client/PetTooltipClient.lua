local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local EggTiers = require(Shared.EggTiers)

local PetTooltipClient = {}
local player = Players.LocalPlayer
local panel = nil
local content = nil
local lastUpdate = 0

local function findAncestorWithAttribute(instance, attribute)
	local current = instance
	while current and current ~= workspace do
		if current:GetAttribute(attribute) ~= nil then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function findPetVisual(instance)
	local visual = findAncestorWithAttribute(instance, "PetUid")
	if visual then
		return visual
	end
	local slot = findAncestorWithAttribute(instance, "SlotIndex")
	if not slot then
		return nil
	end
	local slotIndex = slot:GetAttribute("SlotIndex")
	for _, descendant in ipairs(slot:GetDescendants()) do
		if descendant:GetAttribute("PetUid") ~= nil and descendant:GetAttribute("SlotIndex") == slotIndex then
			return descendant
		end
	end
	return nil
end

local function hideTooltip()
	if panel then
		panel.Visible = false
	end
end

local function renderTooltip(target)
	local petId = target:GetAttribute("PetId")
	local definition = petId and EggTiers.Pets[petId] or nil
	if not definition then
		hideTooltip()
		return
	end
	local rarity = target:GetAttribute("PetRarity") or "Common"
	local tier = tonumber(target:GetAttribute("PetTier")) or 1
	local variant = target:GetAttribute("PetVariant") or "Normal"
	local slotIndex = tonumber(target:GetAttribute("SlotIndex")) or 0
	local dps = tonumber(target:GetAttribute("PetDPS")) or definition.BaseDPS
	content.Text = string.format(
		"%s\n%s  |  Tier %d  |  %s\n%s  |  DPS %.1f  |  Slot %d",
		definition.DisplayName,
		rarity,
		tier,
		variant,
		definition.Element,
		dps,
		slotIndex
	)
	panel.Visible = true
end

local function updateTooltip()
	local camera = workspace.CurrentCamera
	if not camera then
		hideTooltip()
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {}
	if player.Character then
		table.insert(params.FilterDescendantsInstances, player.Character)
	end
	local hit = workspace:Raycast(
		camera.CFrame.Position,
		camera.CFrame.LookVector * GameConfig.Slots.TooltipDistance,
		params
	)
	local target = hit and findPetVisual(hit.Instance) or nil
	if not target then
		hideTooltip()
		return
	end
	renderTooltip(target)
end

local function createInterface()
	local gui = Instance.new("ScreenGui")
	gui.Name = "PetTooltip"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")

	panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.new(0.5, 0, 0.82, 0)
	panel.Size = UDim2.new(0, 380, 0, 92)
	panel.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	panel.BackgroundTransparency = 0.12
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = panel

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(129, 140, 248)
	stroke.Transparency = 0.25
	stroke.Thickness = 2
	stroke.Parent = panel

	content = Instance.new("TextLabel")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Position = UDim2.new(0, 14, 0, 10)
	content.Size = UDim2.new(1, -28, 1, -20)
	content.Font = Enum.Font.Gotham
	content.TextSize = 16
	content.TextColor3 = Color3.fromRGB(255, 255, 255)
	content.TextXAlignment = Enum.TextXAlignment.Left
	content.TextYAlignment = Enum.TextYAlignment.Top
	content.TextWrapped = true
	content.Parent = panel
end

function PetTooltipClient.init()
	if panel then
		return
	end
	createInterface()
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now - lastUpdate < 0.05 then
			return
		end
		lastUpdate = now
		updateTooltip()
	end)
end

return PetTooltipClient

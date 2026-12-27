local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local Remotes = require(Shared.Remotes)

local TurretClient = {}
local player = Players.LocalPlayer
local latestState = nil
local crosshair = nil
local crosshairParts = {}
local targetLabel = nil
local hintLabel = nil
local fireButton = nil
local fireHeld = false
local mobileHeld = false
local lastAttempt = 0
local lastAimUpdate = 0
local wasSeated = false
local initialized = false

local function setCrosshairColor(color)
	for _, part in ipairs(crosshairParts) do
		part.BackgroundColor3 = color
	end
	targetLabel.TextColor3 = color
end

local function setHudVisible(visible)
	crosshair.Visible = visible
	targetLabel.Visible = visible
	hintLabel.Visible = visible
	fireButton.Visible = visible
	if not visible then
		fireHeld = false
		mobileHeld = false
	end
end

local function snapCameraToTarget()
	task.delay(0.12, function()
		local camera = workspace.CurrentCamera
		if camera and latestState and latestState.seated and latestState.aimPosition then
			camera.CFrame = CFrame.lookAt(camera.CFrame.Position, latestState.aimPosition)
		end
	end)
end

local function renderState(state)
	latestState = state
	local seated = state.seated == true
	setHudVisible(seated)
	if seated and not wasSeated then
		snapCameraToTarget()
	end
	wasSeated = seated
end

local function refresh()
	local ok, state = pcall(function()
		return Remotes.waitFor("RequestState"):InvokeServer({})
	end)
	if ok and state then
		renderState(state)
	end
end

local function getAim()
	local camera = workspace.CurrentCamera
	local world = workspace:FindFirstChild("ColossusHatch-World")
	local boss = world and world:FindFirstChild("EggBoss") or nil
	if not camera or not boss or not latestState or not latestState.seated or not latestState.active then
		return nil
	end
	local viewportSize = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewportSize.X / 2, viewportSize.Y / 2)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {}
	if player.Character then
		table.insert(params.FilterDescendantsInstances, player.Character)
	end
	for _, child in ipairs(world:GetChildren()) do
		if string.sub(child.Name, 1, 10) == "CannonPad_" then
			table.insert(params.FilterDescendantsInstances, child)
		end
	end
	local hit = workspace:Raycast(ray.Origin, ray.Direction * GameConfig.Turret.AimRayDistance, params)
	if hit and boss:IsAncestorOf(hit.Instance) then
		return hit.Position
	end
	return nil
end

local function updateCrosshair()
	if not latestState or not latestState.seated then
		return
	end
	local aim = getAim()
	if not aim then
		setCrosshairColor(Color3.fromRGB(255, 255, 255))
		targetLabel.Text = if latestState.active then "Ei anvisieren" else "Kein aktives Ei"
		return
	end
	if latestState.weakspotPosition and (aim - latestState.weakspotPosition).Magnitude <= GameConfig.Boss.WeakspotRadius then
		setCrosshairColor(Color3.fromRGB(248, 113, 113))
		targetLabel.Text = "WEAKSPOT"
	else
		setCrosshairColor(Color3.fromRGB(39, 229, 242))
		targetLabel.Text = "EI"
	end
end

local function attemptFire()
	local now = os.clock()
	if now - lastAttempt < GameConfig.Turret.ClientFireInterval then
		return false
	end
	lastAttempt = now
	if not latestState or not latestState.seated or not latestState.active then
		return false
	end
	local aim = getAim()
	if not aim then
		targetLabel.Text = "Ei anvisieren"
		return false
	end
	Remotes.waitFor("FireCannon"):FireServer({ aimPosition = aim })
	return true
end

local function crosshairPart(parent, size, position)
	local part = Instance.new("Frame")
	part.Size = size
	part.Position = position
	part.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	part.BorderSizePixel = 0
	part.Parent = parent
	table.insert(crosshairParts, part)
	return part
end

local function createInterface()
	local gui = Instance.new("ScreenGui")
	gui.Name = "TurretHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 30
	gui.Parent = player:WaitForChild("PlayerGui")

	crosshair = Instance.new("Frame")
	crosshair.Name = "Crosshair"
	crosshair.Size = UDim2.new(0, 40, 0, 40)
	crosshair.Position = UDim2.new(0.5, -20, 0.5, -20)
	crosshair.BackgroundTransparency = 1
	crosshair.Visible = false
	crosshair.Parent = gui
	crosshairPart(crosshair, UDim2.new(0, 10, 0, 2), UDim2.new(0, 0, 0, 19))
	crosshairPart(crosshair, UDim2.new(0, 10, 0, 2), UDim2.new(0, 30, 0, 19))
	crosshairPart(crosshair, UDim2.new(0, 2, 0, 10), UDim2.new(0, 19, 0, 0))
	crosshairPart(crosshair, UDim2.new(0, 2, 0, 10), UDim2.new(0, 19, 0, 30))
	crosshairPart(crosshair, UDim2.new(0, 4, 0, 4), UDim2.new(0, 18, 0, 18))

	targetLabel = Instance.new("TextLabel")
	targetLabel.Name = "TargetLabel"
	targetLabel.AnchorPoint = Vector2.new(0.5, 0)
	targetLabel.Position = UDim2.new(0.5, 0, 0.5, 26)
	targetLabel.Size = UDim2.new(0, 240, 0, 24)
	targetLabel.BackgroundTransparency = 1
	targetLabel.Font = Enum.Font.GothamBold
	targetLabel.TextSize = 14
	targetLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	targetLabel.Text = "Ei anvisieren"
	targetLabel.Visible = false
	targetLabel.Parent = gui

	hintLabel = Instance.new("TextLabel")
	hintLabel.Name = "ControlHint"
	hintLabel.AnchorPoint = Vector2.new(0.5, 0)
	hintLabel.Position = UDim2.new(0.5, 0, 0.88, 0)
	hintLabel.Size = UDim2.new(0, 420, 0, 26)
	hintLabel.BackgroundTransparency = 1
	hintLabel.Font = Enum.Font.Gotham
	hintLabel.TextSize = 15
	hintLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	hintLabel.Text = if UserInputService.GamepadEnabled then "R2 = feuern" elseif UserInputService.TouchEnabled then "FEUER tippen oder halten" else "Linksklick oder F = feuern"
	hintLabel.Visible = false
	hintLabel.Parent = gui

	fireButton = Instance.new("TextButton")
	fireButton.Name = "FireButton"
	fireButton.AnchorPoint = Vector2.new(1, 1)
	fireButton.Position = UDim2.new(1, -24, 1, -24)
	fireButton.Size = UDim2.new(0, 120, 0, 64)
	fireButton.BackgroundColor3 = Color3.fromRGB(190, 55, 85)
	fireButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	fireButton.Font = Enum.Font.GothamBold
	fireButton.TextSize = 20
	fireButton.Text = "FEUER"
	fireButton.Visible = false
	fireButton.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = fireButton

	fireButton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			mobileHeld = true
			attemptFire()
		end
	end)
	fireButton.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			mobileHeld = false
		end
	end)
	fireButton.Activated:Connect(attemptFire)
end

function TurretClient.init()
	if initialized then
		return
	end
	initialized = true
	createInterface()
	Remotes.waitFor("StateChanged").OnClientEvent:Connect(renderState)
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
			if latestState and latestState.seated then
				fireHeld = true
				attemptFire()
			end
		elseif input.KeyCode == Enum.KeyCode.F then
			attemptFire()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
			fireHeld = false
		end
		if input.UserInputType == Enum.UserInputType.Touch then
			mobileHeld = false
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		fireHeld = false
		mobileHeld = false
	end)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now - lastAimUpdate < 0.03 then
			return
		end
		lastAimUpdate = now
		updateCrosshair()
	end)
	RunService.Heartbeat:Connect(function()
		if fireHeld or mobileHeld then
			attemptFire()
		end
	end)
	task.spawn(refresh)
end

return TurretClient

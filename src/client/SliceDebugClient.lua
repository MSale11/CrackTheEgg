local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local SliceDebugClient = {}
local player = Players.LocalPlayer
local latestState = nil
local stateLabel = nil
local seatButton = nil

local function setMessage(message)
	if stateLabel then
		stateLabel.Text = message
	end
end

local function renderState(state)
	latestState = state
	if not stateLabel then
		return
	end
	seatButton.Text = if state.seated then "Vom Turret aufstehen" else "Auf Turret setzen"
	stateLabel.Text = string.format(
		"Cycle %d | Tier %d | Layer %d/%d\nHP %.0f/%.0f | Avg %.2f | Eff %d\nCoins %d | Shards %d | Pity %d\nHatches %d | Caliber %d | FireRate %d\nTurret besetzt: %s | E sitzen | F feuern",
		state.cycleId,
		state.tier,
		state.layer,
		state.layerCount,
		state.hp,
		state.maxHP,
		state.averageTier,
		state.effectiveTier,
		state.coins,
		state.shards,
		state.pity,
		state.totalHatches,
		state.caliber,
		state.fireRate,
		if state.seated then "Ja" else "Nein"
	)
end

local function refresh()
	local ok, state = pcall(function()
		return Remotes.waitFor("RequestState"):InvokeServer({})
	end)
	if ok and state then
		renderState(state)
	end
	return ok, state
end

local function fireWeakspot()
	if not latestState or not latestState.seated then
		setMessage("SeatRequired: Setze dich zuerst auf den Turret (E oder Debug-Button)")
		return
	end
	if not latestState.active or not latestState.weakspotPosition then
		return
	end
	Remotes.waitFor("FireCannon"):FireServer({
		aimPosition = latestState.weakspotPosition,
		clientShotId = "debug-weakspot",
	})
	task.delay(0.1, refresh)
end

local function toggleSeat()
	local ok, result = pcall(function()
		return Remotes.waitFor("ToggleTurretSeat"):InvokeServer({})
	end)
	if not ok then
		setMessage("SeatUnavailable: " .. tostring(result))
		return
	end
	if result.ok then
		refresh()
		return
	end
	local messages = {
		TooFar = "Geh näher an deinen Turret",
		SeatOccupied = "Der Sitz ist bereits belegt",
		SeatCooldown = "Roblox-Sitzpause: kurz warten und erneut versuchen",
		NoCharacter = "Dein Charakter ist noch nicht bereit",
	}
	setMessage(messages[result.reason] or result.reason or "Sitzen fehlgeschlagen")
end

local function submitCommonEgg()
	local ok, result = pcall(function()
		return Remotes.waitFor("SubmitEgg"):InvokeServer({ eggId = "CommonEgg" })
	end)
	if ok and result.ok then
		refresh()
	elseif ok then
		setMessage("SubmitEgg: " .. tostring(result.reason))
	end
end

local function upgradeCaliber()
	local ok, result = pcall(function()
		return Remotes.waitFor("UpgradeCannon"):InvokeServer({ upgrade = "Caliber" })
	end)
	if ok and result.ok then
		refresh()
	elseif ok then
		setMessage("Upgrade: " .. tostring(result.reason))
	end
end

local function button(parent, name, text, position, callback)
	local instance = Instance.new("TextButton")
	instance.Name = name
	instance.Text = text
	instance.Size = UDim2.new(0, 220, 0, 34)
	instance.Position = position
	instance.BackgroundColor3 = Color3.fromRGB(79, 70, 229)
	instance.TextColor3 = Color3.fromRGB(255, 255, 255)
	instance.Font = Enum.Font.GothamBold
	instance.TextSize = 14
	instance.Parent = parent
	instance.Activated:Connect(callback)
	return instance
end

local function createDebugGui()
	local playerGui = player:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "ColossusHatchDebug"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 260, 0, 340)
	frame.Position = UDim2.new(0, 16, 0, 16)
	frame.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	frame.BackgroundTransparency = 0.15
	frame.Parent = gui

	stateLabel = Instance.new("TextLabel")
	stateLabel.Name = "State"
	stateLabel.Size = UDim2.new(1, -16, 0, 100)
	stateLabel.Position = UDim2.new(0, 8, 0, 8)
	stateLabel.BackgroundTransparency = 1
	stateLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	stateLabel.TextXAlignment = Enum.TextXAlignment.Left
	stateLabel.TextYAlignment = Enum.TextYAlignment.Top
	stateLabel.Font = Enum.Font.Gotham
	stateLabel.TextSize = 13
	stateLabel.Text = "Waiting for server..."
	stateLabel.Parent = frame

	seatButton = button(frame, "Seat", "Auf Turret setzen", UDim2.new(0, 20, 0, 110), toggleSeat)
	button(frame, "Fire", "Fire Weakspot (F)", UDim2.new(0, 20, 0, 150), fireWeakspot)
	button(frame, "Submit", "Submit Common Egg", UDim2.new(0, 20, 0, 190), submitCommonEgg)
	button(frame, "Upgrade", "Upgrade Caliber", UDim2.new(0, 20, 0, 230), upgradeCaliber)
	button(frame, "Refresh", "Refresh", UDim2.new(0, 20, 0, 270), refresh)

	Remotes.waitFor("StateChanged").OnClientEvent:Connect(renderState)
	Remotes.waitFor("Notice").OnClientEvent:Connect(function(notice)
		setMessage(notice.code .. ": " .. notice.message)
	end)
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not gameProcessed and input.KeyCode == Enum.KeyCode.F then
			fireWeakspot()
		end
	end)
	refresh()
end

function SliceDebugClient.init()
	createDebugGui()
end

return SliceDebugClient

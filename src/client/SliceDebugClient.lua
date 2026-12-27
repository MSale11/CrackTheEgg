local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local SliceDebugClient = {}
local player = Players.LocalPlayer
local latestState = nil

local function refresh()
	local ok, state = pcall(function()
		return Remotes.waitFor("RequestState"):InvokeServer({})
	end)
	if ok then
		latestState = state
	end
	return ok, state
end

local function fireWeakspot()
	if not latestState or not latestState.active or not latestState.weakspotPosition then
		return
	end
	Remotes.waitFor("FireCannon"):FireServer({
		aimPosition = latestState.weakspotPosition,
		clientShotId = "debug-weakspot",
	})
	task.delay(0.1, refresh)
end

local function submitCommonEgg()
	local ok, result = pcall(function()
		return Remotes.waitFor("SubmitEgg"):InvokeServer({ eggId = "CommonEgg" })
	end)
	if ok and result.ok then
		refresh()
	end
end

local function upgradeCaliber()
	local ok, result = pcall(function()
		return Remotes.waitFor("UpgradeCannon"):InvokeServer({ upgrade = "Caliber" })
	end)
	if ok and result.ok then
		refresh()
	end
end

local function button(parent, name, text, position, callback)
	local instance = Instance.new("TextButton")
	instance.Name = name
	instance.Text = text
	instance.Size = UDim2.new(0, 180, 0, 34)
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
	frame.Size = UDim2.new(0, 220, 0, 250)
	frame.Position = UDim2.new(0, 16, 0, 16)
	frame.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	frame.BackgroundTransparency = 0.15
	frame.Parent = gui

	local label = Instance.new("TextLabel")
	label.Name = "State"
	label.Size = UDim2.new(1, -16, 0, 92)
	label.Position = UDim2.new(0, 8, 0, 8)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Font = Enum.Font.Gotham
	label.TextSize = 13
	label.Text = "Waiting for server..."
	label.Parent = frame

	button(frame, "Fire", "Fire Weakspot", UDim2.new(0, 20, 0, 108), fireWeakspot)
	button(frame, "Submit", "Submit Common Egg", UDim2.new(0, 20, 0, 148), submitCommonEgg)
	button(frame, "Upgrade", "Upgrade Caliber", UDim2.new(0, 20, 0, 188), upgradeCaliber)

	Remotes.waitFor("StateChanged").OnClientEvent:Connect(function(state)
		latestState = state
		label.Text = string.format(
			"Cycle %d | Tier %d | Layer %d/%d\nHP %.0f/%.0f | Avg %.2f | Eff %d\nCoins %d | Shards %d | Pity %d\nHatches %d | Caliber %d | FireRate %d",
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
			state.fireRate
		)
	end)
	Remotes.waitFor("Notice").OnClientEvent:Connect(function(notice)
		label.Text = notice.code .. ": " .. notice.message
	end)
	refresh()
end

function SliceDebugClient.init()
	createDebugGui()
end

return SliceDebugClient

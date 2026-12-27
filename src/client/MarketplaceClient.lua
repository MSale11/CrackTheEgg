local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CannonConfig = require(Shared.CannonConfig)
local Remotes = require(Shared.Remotes)

local MarketplaceClient = {
	PurchaseCompleted = Instance.new("BindableEvent"),
}
local player = Players.LocalPlayer
local panel = nil
local list = nil
local coinsLabel = nil
local statusLabel = nil
local latestState = nil
local initialized = false
local purchaseInFlight = false
local refreshMarketplace = nil
local renderMarketplace = nil

local upgradeDefinitions = {
	{ id = "Caliber", stateKey = "caliber", displayName = "Kaliber", description = "Erhöht den Schaden pro Schuss." },
	{ id = "FireRate", stateKey = "fireRate", displayName = "Feuerrate", description = "Verringert den Cooldown pro Schuss." },
	{ id = "ShellBreaker", stateKey = "shellBreaker", displayName = "Schalenbrecher", description = "Mehr Schaden gegen ShellLayer 1 und 2." },
	{ id = "AutoFire", stateKey = "autoFire", displayName = "Auto-Turret", description = "80 % Schaden/Tempo, kein Weakspot." },
}

local reasonMessages = {
	InvalidPayload = "Ungültige Upgrade-Anfrage",
	UnknownUpgrade = "Unbekanntes Upgrade",
	MaxLevel = "Diese Maximalstufe ist bereits erreicht",
	NotEnoughCoins = "Nicht genug Coins für dieses Upgrade",
	Unavailable = "Der Kauf ist vorübergehend nicht verfügbar",
}

local function setStatus(message)
	if statusLabel then
		statusLabel.Text = message
	end
end

local function clearList()
	for _, child in ipairs(list:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
end

local function getUpgradeValues(definition)
	local level = latestState[definition.stateKey]
	local cost = CannonConfig.getUpgradeCost(definition.id, level)
	local currentValue = nil
	local nextValue = nil
	if definition.id == "Caliber" then
		currentValue = CannonConfig.getDamage(level)
		if cost then
			nextValue = CannonConfig.getDamage(level + 1)
		end
	elseif definition.id == "FireRate" then
		currentValue = CannonConfig.getCooldown(level)
		if cost then
			nextValue = CannonConfig.getCooldown(level + 1)
		end
	elseif definition.id == "ShellBreaker" then
		currentValue = CannonConfig.getShellBreakerMultiplier(level, 1)
		if cost then
			nextValue = CannonConfig.getShellBreakerMultiplier(level + 1, 1)
		end
	else
		currentValue = level
		if cost then
			nextValue = level + 1
		end
	end
	return level, cost, currentValue, nextValue
end

local function formatUpgradeValue(definition, currentValue, nextValue)
	local text = ""
	if definition.id == "Caliber" then
		text = string.format("Schaden: %.1f", currentValue)
		if nextValue then
			text = text .. string.format("  →  %.1f", nextValue)
		end
	elseif definition.id == "FireRate" then
		text = string.format("Cooldown: %.2fs", currentValue)
		if nextValue then
			text = text .. string.format("  →  %.2fs", nextValue)
		end
	elseif definition.id == "ShellBreaker" then
		text = string.format("ShellLayer 1/2: ×%.2f", currentValue)
		if nextValue then
			text = text .. string.format("  →  ×%.2f", nextValue)
		end
	else
		text = "Automatik: " .. (if currentValue > 0 then "An" else "Aus")
		if nextValue then
			text = text .. (if nextValue > 0 then "  →  An" else "  →  Aus")
		end
	end
	return text
end

local function purchaseUpgrade(upgradeId)
	if purchaseInFlight then
		return
	end
	purchaseInFlight = true
	setStatus("Upgrade wird gekauft ...")
	task.spawn(function()
		local ok, response = pcall(function()
			return Remotes.waitFor("UpgradeCannon"):InvokeServer({ upgrade = upgradeId })
		end)
		if not ok then
			purchaseInFlight = false
			setStatus("Verbindungsfehler: " .. tostring(response))
			return
		end
		if not response or not response.ok then
			purchaseInFlight = false
			local reason = response and response.reason or "Unavailable"
			setStatus(reasonMessages[reason] or tostring(reason))
			return
		end
		setStatus("Upgrade erfolgreich gekauft.")
		MarketplaceClient.PurchaseCompleted:Fire(response)
		if refreshMarketplace then
			refreshMarketplace()
		end
		purchaseInFlight = false
		if renderMarketplace then
			renderMarketplace()
		end
	end)
end

local function createTextLabel(parent, name, text, position, size, textSize, font, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Position = position
	label.Size = size
	label.Font = font
	label.TextSize = textSize
	label.TextColor3 = color or Color3.fromRGB(255, 255, 255)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.TextWrapped = true
	label.Text = text
	label.Parent = parent
	return label
end

local function createUpgradeRow(parent, definition, index)
	local level, cost, currentValue, nextValue = getUpgradeValues(definition)
	local maxLevel = CannonConfig.MaxLevels[definition.id]
	local canBuy = cost ~= nil and latestState.coins >= cost and not purchaseInFlight
	local row = Instance.new("Frame")
	row.Name = "Upgrade_" .. definition.id
	row.Size = UDim2.new(1, -8, 0, 112)
	row.BackgroundColor3 = if definition.id == "AutoFire" then Color3.fromRGB(55, 35, 90) elseif index % 2 == 0 then Color3.fromRGB(30, 41, 59) else Color3.fromRGB(15, 23, 42)
	row.BackgroundTransparency = 0.1
	row.BorderSizePixel = 0
	row.LayoutOrder = index
	row.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = row
	local rowStroke = Instance.new("UIStroke")
	rowStroke.Color = if definition.id == "AutoFire" then Color3.fromRGB(247, 200, 67) else Color3.fromRGB(139, 92, 246)
	rowStroke.Transparency = 0.45
	rowStroke.Parent = row
	local rowGradient = Instance.new("UIGradient")
	rowGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, if definition.id == "AutoFire" then Color3.fromRGB(91, 51, 140) else Color3.fromRGB(30, 41, 59)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 10, 24)),
	})
	rowGradient.Rotation = 90
	rowGradient.Parent = row

	createTextLabel(
		row,
		"Name",
		string.format("%s  |  Level %d/%d", definition.displayName, level, maxLevel),
		UDim2.new(0, 12, 0, 7),
		UDim2.new(1, -160, 0, 25),
		17,
		Enum.Font.GothamBold,
		Color3.fromRGB(255, 255, 255)
	)
	createTextLabel(
		row,
		"Description",
		definition.description,
		UDim2.new(0, 12, 0, 34),
		UDim2.new(1, -160, 0, 22),
		13,
		Enum.Font.Gotham,
		Color3.fromRGB(203, 213, 225)
	)
	createTextLabel(
		row,
		"Value",
		formatUpgradeValue(definition, currentValue, nextValue),
		UDim2.new(0, 12, 0, 59),
		UDim2.new(1, -160, 0, 23),
		14,
		Enum.Font.GothamBold,
		Color3.fromRGB(39, 229, 242)
	)
	createTextLabel(
		row,
		"Cost",
		if cost then string.format("Kosten: %d Coins", cost) else "Maximalstufe erreicht",
		UDim2.new(0, 12, 0, 85),
		UDim2.new(1, -160, 0, 20),
		12,
		Enum.Font.Gotham,
		Color3.fromRGB(247, 200, 67)
	)

	local button = Instance.new("TextButton")
	button.Name = "Buy_" .. definition.id
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -12, 0.5, 0)
	button.Size = UDim2.new(0, 128, 0, 42)
	button.BackgroundColor3 = if canBuy then Color3.fromRGB(34, 197, 94) else Color3.fromRGB(100, 116, 139)
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.Text = if not cost then "MAX" elseif definition.id == "AutoFire" then "AKTIVIEREN" elseif latestState.coins < cost then "ZU TEUER" else "KAUFEN"
	button.Active = canBuy
	button.Selectable = canBuy
	button.AutoButtonColor = canBuy
	button.Parent = row
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 8)
	buttonCorner.Parent = button
	local buttonStroke = Instance.new("UIStroke")
	buttonStroke.Color = if canBuy then Color3.fromRGB(52, 211, 153) else Color3.fromRGB(100, 116, 139)
	buttonStroke.Transparency = 0.35
	buttonStroke.Parent = button
	local buttonGradient = Instance.new("UIGradient")
	buttonGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, if canBuy then Color3.fromRGB(52, 211, 153) else Color3.fromRGB(100, 116, 139)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(15, 23, 42)),
	})
	buttonGradient.Rotation = 90
	buttonGradient.Parent = button
	button.Activated:Connect(function()
		if canBuy then
			purchaseUpgrade(definition.id)
		end
	end)
end

renderMarketplace = function()
	if not panel or not panel.Visible then
		return
	end
	clearList()
	if not latestState then
		coinsLabel.Text = "Coins: ..."
		return
	end
	coinsLabel.Text = string.format("Coins: %d", latestState.coins)
	for index, definition in ipairs(upgradeDefinitions) do
		createUpgradeRow(list, definition, index)
	end
end

refreshMarketplace = function()
	local ok, state = pcall(function()
		return Remotes.waitFor("RequestState"):InvokeServer({})
	end)
	if ok and state then
		latestState = state
		renderMarketplace()
	elseif not ok then
		setStatus("Verbindungsfehler: " .. tostring(state))
	else
		setStatus("Marktplatzdaten sind vorübergehend nicht verfügbar.")
	end
end

local function setOpen(open)
	panel.Visible = open
	if not open then
		return
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
	setStatus("Wähle ein Kanonen-Upgrade.")
	coinsLabel.Text = "Coins: ..."
	clearList()
	task.spawn(refreshMarketplace)
end

function MarketplaceClient.setOpen(open)
	setOpen(open)
end

local function createInterface()
	local gui = Instance.new("ScreenGui")
	gui.Name = "UpgradeMarketplace"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 50
	gui.Parent = player:WaitForChild("PlayerGui")

	panel = Instance.new("Frame")
	panel.Name = "MarketplacePanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.new(0.5, 0, 0.5, 0)
	panel.Size = UDim2.new(0.9, 0, 0.84, 0)
	panel.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	panel.BackgroundTransparency = 0.04
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = gui
	local panelCorner = Instance.new("UICorner")
	panelCorner.CornerRadius = UDim.new(0, 10)
	panelCorner.Parent = panel
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(247, 200, 67)
	stroke.Thickness = 2
	stroke.Parent = panel
	local panelGradient = Instance.new("UIGradient")
	panelGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 41, 59)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 10, 24)),
	})
	panelGradient.Rotation = 90
	panelGradient.Parent = panel
	local sizeConstraint = Instance.new("UISizeConstraint")
	sizeConstraint.MaxSize = Vector2.new(720, 520)
	sizeConstraint.Parent = panel

	local title = createTextLabel(panel, "Title", "UPGRADE MARKT", UDim2.new(0, 16, 0, 12), UDim2.new(1, -90, 0, 34), 22, Enum.Font.GothamBold)
	title.TextColor3 = Color3.fromRGB(247, 200, 67)
	local closeButton = Instance.new("TextButton")
	closeButton.Name = "Close"
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.new(1, -16, 0, 12)
	closeButton.Size = UDim2.new(0, 42, 0, 32)
	closeButton.BackgroundColor3 = Color3.fromRGB(100, 116, 139)
	closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeButton.Font = Enum.Font.GothamBold
	closeButton.TextSize = 16
	closeButton.Text = "X"
	closeButton.Parent = panel
	closeButton.Activated:Connect(function()
		setOpen(false)
	end)

	coinsLabel = createTextLabel(panel, "Coins", "Coins: ...", UDim2.new(0, 16, 0, 50), UDim2.new(1, -32, 0, 24), 15, Enum.Font.GothamBold, Color3.fromRGB(247, 200, 67))
	statusLabel = createTextLabel(panel, "Status", "Wähle ein Kanonen-Upgrade.", UDim2.new(0, 16, 0, 78), UDim2.new(1, -32, 0, 32), 13, Enum.Font.Gotham, Color3.fromRGB(165, 180, 252))

	list = Instance.new("ScrollingFrame")
	list.Name = "UpgradeList"
	list.Position = UDim2.new(0, 16, 0, 116)
	list.Size = UDim2.new(1, -32, 1, -146)
	list.BackgroundColor3 = Color3.fromRGB(2, 6, 23)
	list.BackgroundTransparency = 0.25
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local footer = createTextLabel(
		panel,
		"Footer",
		"Käufe werden serverseitig gegen Coins und Maximallevel geprüft.",
		UDim2.new(0, 16, 1, -12),
		UDim2.new(1, -32, 0, 24),
		12,
		Enum.Font.Gotham,
		Color3.fromRGB(148, 163, 184)
	)
	footer.AnchorPoint = Vector2.new(0, 1)
end

function MarketplaceClient.init()
	if initialized then
		return
	end
	initialized = true
	createInterface()
	Remotes.waitFor("MarketplaceOpened").OnClientEvent:Connect(function()
		setOpen(true)
	end)
end

return MarketplaceClient

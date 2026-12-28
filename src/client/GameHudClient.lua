local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local Remotes = require(Shared.Remotes)
local MenuInputClient = require(script.Parent.MenuInputClient)
local InventoryClient = require(script.Parent.InventoryClient)
local MarketplaceClient = require(script.Parent.MarketplaceClient)
local GamepadNavigationClient = require(script.Parent.GamepadNavigationClient)
local PetTooltipClient = require(script.Parent.PetTooltipClient)

local GameHudClient = {}
local player = Players.LocalPlayer
local latestState = nil
local initialized = false
local cashLabel = nil
local bossPanel = nil
local bossTitle = nil
local bossHpLabel = nil
local bossTotalLabel = nil
local bossFill = nil
local offersPanel = nil
local navigationPanel = nil
local compactNavigationButton = nil
local autoStatusLabel = nil
local settingsPanel = nil
local settingsCloseButton = nil
local toastList = nil
local settingButtons = {}
local activeToasts = {}
local toastSerial = 0
local lastCoins = nil
local settings = {
	Animations = true,
	Tooltips = true,
	Compact = false,
}

local C = {
	Background = Color3.fromRGB(5, 10, 24),
	Panel = Color3.fromRGB(15, 23, 42),
	PanelLight = Color3.fromRGB(30, 41, 59),
	Cyan = Color3.fromRGB(39, 229, 242),
	Purple = Color3.fromRGB(139, 92, 246),
	Gold = Color3.fromRGB(247, 200, 67),
	Green = Color3.fromRGB(52, 211, 153),
	Red = Color3.fromRGB(248, 113, 113),
	Text = Color3.fromRGB(248, 250, 252),
	Muted = Color3.fromRGB(148, 163, 184),
}

local OPEN_TWEEN = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FAST_TWEEN = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function tween(instance, info, properties)
	if not settings.Animations then
		for property, value in pairs(properties) do
			instance[property] = value
		end
		return nil
	end
	local animation = TweenService:Create(instance, info, properties)
	animation:Play()
	return animation
end

local function addCorner(instance, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 10)
	corner.Parent = instance
	return corner
end

local function addStroke(instance, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or C.Purple
	stroke.Thickness = thickness or 1
	stroke.Transparency = 0.35
	stroke.Parent = instance
	return stroke
end

local function addGradient(instance, first, second)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, first),
		ColorSequenceKeypoint.new(1, second),
	})
	gradient.Rotation = 90
	gradient.Parent = instance
	return gradient
end

local function makeLabel(parent, name, text, position, size, textSize, font, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Position = position
	label.Size = size
	label.Font = font or Enum.Font.Gotham
	label.TextSize = textSize or 14
	label.TextColor3 = color or C.Text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextWrapped = true
	label.Text = text
	label.Parent = parent
	return label
end

local function makePanel(parent, name, position, size, color, accent)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = color or C.Panel
	frame.BackgroundTransparency = 0.08
	frame.BorderSizePixel = 0
	frame.Parent = parent
	addCorner(frame, 10)
	addStroke(frame, accent or C.Purple, 1)
	addGradient(frame, C.PanelLight, color or C.Panel)
	return frame
end

local function makeButton(parent, name, text, position, size, accent)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = position
	button.Size = size
	button.BackgroundColor3 = C.PanelLight
	button.BackgroundTransparency = 0.08
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.TextColor3 = C.Text
	button.Text = text
	button.Parent = parent
	addCorner(button, 8)
	addStroke(button, accent or C.Cyan, 1)
	addGradient(button, accent or C.Cyan, C.PanelLight)
	button.MouseEnter:Connect(function()
		tween(button, FAST_TWEEN, { BackgroundTransparency = 0 })
	end)
	button.MouseLeave:Connect(function()
		tween(button, FAST_TWEEN, { BackgroundTransparency = 0.08 })
	end)
	return button
end

local function makeScreen(name, displayOrder)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = displayOrder
	gui.Parent = player:WaitForChild("PlayerGui")
	return gui
end

local function removeToast(frame)
	for index, item in ipairs(activeToasts) do
		if item == frame then
			table.remove(activeToasts, index)
			break
		end
	end
end

local function showToast(message, kind)
	if not toastList then
		return
	end
	local accent = if kind == "success" then C.Green elseif kind == "error" then C.Red elseif kind == "warning" then C.Gold else C.Cyan
	local frame = makePanel(toastList, "Toast", UDim2.new(), UDim2.new(1, 0, 0, 56), C.Panel, accent)
	frame.BackgroundTransparency = 1
	frame.LayoutOrder = toastSerial
	toastSerial += 1
	local accentBar = Instance.new("Frame")
	accentBar.BackgroundColor3 = accent
	accentBar.BackgroundTransparency = 1
	accentBar.BorderSizePixel = 0
	accentBar.Size = UDim2.new(0, 4, 1, 0)
	accentBar.Parent = frame
	local messageLabel = makeLabel(frame, "Message", tostring(message), UDim2.new(0, 14, 0, 6), UDim2.new(1, -24, 1, -12), 13, Enum.Font.Gotham, C.Text)
	messageLabel.TextTransparency = 1
	messageLabel.TextYAlignment = Enum.TextYAlignment.Top
	table.insert(activeToasts, frame)
	if #activeToasts > 4 then
		local oldest = table.remove(activeToasts, 1)
		oldest:Destroy()
	end
	tween(frame, OPEN_TWEEN, { BackgroundTransparency = 0.05 })
	tween(accentBar, OPEN_TWEEN, { BackgroundTransparency = 0 })
	tween(messageLabel, OPEN_TWEEN, { TextTransparency = 0 })
	task.delay(3.4, function()
		if not frame.Parent then
			return
		end
		local animation = tween(frame, OPEN_TWEEN, { BackgroundTransparency = 1 })
		tween(accentBar, OPEN_TWEEN, { BackgroundTransparency = 1 })
		tween(messageLabel, OPEN_TWEEN, { TextTransparency = 1 })
		if animation then
			animation.Completed:Wait()
		end
		removeToast(frame)
		frame:Destroy()
	end)
end

local function openMarketplace()
	if not MarketplaceClient.toggleNearby() then
		showToast("Gehe zum Marktplatz bei Z = 70 und drücke E oder Taste 2.", "info")
	end
end

local function applySettings()
	if settingButtons.Animations then
		settingButtons.Animations.Text = "HUD-Animationen: " .. (if settings.Animations then "AN" else "AUS")
	end
	if settingButtons.Tooltips then
		settingButtons.Tooltips.Text = "Pet-Tooltips: " .. (if settings.Tooltips then "AN" else "AUS")
	end
	if settingButtons.Compact then
		settingButtons.Compact.Text = "Kompaktes HUD: " .. (if settings.Compact then "AN" else "AUS")
	end
	PetTooltipClient.setEnabled(settings.Tooltips)
	if offersPanel then
		offersPanel.Visible = not settings.Compact
	end
	if navigationPanel then
		navigationPanel.Visible = not settings.Compact
	end
	if compactNavigationButton then
		compactNavigationButton.Visible = settings.Compact
	end
end

local function setSettingsOpen(open)
	if not settingsPanel then
		return
	end
	if open then
		if settingsPanel.Visible then
			return
		end
		MenuInputClient.open("Settings")
		settingsPanel.Visible = true
		GuiService.AutoSelectGuiEnabled = UserInputService.GamepadEnabled
		GuiService.SelectedObject = settingsCloseButton
		applySettings()
		settingsPanel.BackgroundTransparency = 1
		tween(settingsPanel, OPEN_TWEEN, { BackgroundTransparency = 0.04 })
		return
	end
	if not settingsPanel.Visible and not MenuInputClient.isOpen("Settings") then
		return
	end
	settingsPanel.Visible = false
	GuiService.AutoSelectGuiEnabled = false
	GuiService.SelectedObject = nil
	MenuInputClient.close("Settings")
end

local function updateCash(coins)
	if not cashLabel then
		return
	end
	local value = math.floor(tonumber(coins) or 0)
	cashLabel.Text = tostring(value)
	if lastCoins ~= nil and lastCoins ~= value then
		cashLabel.TextSize = 28
		tween(cashLabel, FAST_TWEEN, { TextSize = 24 })
	end
	lastCoins = value
end

local function updateBoss(state)
	if not bossPanel then
		return
	end
	local active = state.active == true and (tonumber(state.maxHP) or 0) > 0
	bossPanel.Visible = active
	if not active then
		return
	end
	local hp = tonumber(state.hp) or 0
	local maxHP = tonumber(state.maxHP) or 1
	local ratio = math.clamp(hp / maxHP, 0, 1)
	local color = if ratio > 0.5 then C.Cyan elseif ratio > 0.25 then C.Gold else C.Red
	bossTitle.Text = string.format("COLOSSUS EGG  ·  TIER %d  ·  SCHICHT %d/%d", state.tier or 1, state.layer or 0, state.layerCount or 0)
	bossHpLabel.Text = string.format("%.0f / %.0f HP", hp, maxHP)
	bossTotalLabel.Text = string.format("Gesamt-HP: %.0f  ·  Pets: %d", state.totalHP or 0, state.petCount or 0)
	tween(bossFill, FAST_TWEEN, {
		Size = UDim2.new(ratio, 0, 1, 0),
		BackgroundColor3 = color,
	})
end

local function updateOffers(state)
	if not autoStatusLabel then
		return
	end
	local active = (tonumber(state.autoFire) or 0) > 0
	local paused = active and state.seated == true
	autoStatusLabel.Text = if paused then "AUTO-TURRET · PAUSIERT\nDu sitzt auf dem Turret · manuell aktiv" elseif active then "AUTO-TURRET · AKTIV\n80 % Schaden/Tempo · pausiert im Sitz" else "AUTO-TURRET · INAKTIV\nFür 0 Coins im Marktplatz aktivieren"
	autoStatusLabel.TextColor3 = if active and not paused then C.Green else C.Gold
end

local function applyState(state)
	if type(state) ~= "table" then
		return
	end
	latestState = state
	updateCash(state.coins)
	updateBoss(state)
	updateOffers(state)
end

local function refreshState()
	local ok, state = pcall(function()
		return Remotes.waitFor("RequestState"):InvokeServer({})
	end)
	if ok and state then
		applyState(state)
	end
end

local function createMainInterface()
	local gui = makeScreen("ColossusHatchMainHUD", 10)
	local brand = makePanel(gui, "Brand", UDim2.new(0, 16, 0, 16), UDim2.new(0, 310, 0, 64), C.Panel, C.Cyan)
	local brandAccent = Instance.new("Frame")
	brandAccent.BackgroundColor3 = C.Cyan
	brandAccent.BorderSizePixel = 0
	brandAccent.Size = UDim2.new(0, 4, 1, 0)
	brandAccent.Parent = brand
	makeLabel(brand, "Title", "COLOSSUS HATCH", UDim2.new(0, 14, 0, 7), UDim2.new(1, -22, 0, 30), 22, Enum.Font.GothamBold, C.Text)
	makeLabel(brand, "Subtitle", "UIVERSE-INSPIRIERTES COMMAND HUD", UDim2.new(0, 14, 0, 39), UDim2.new(1, -22, 0, 16), 10, Enum.Font.Gotham, C.Muted)

	local cashPanel = makePanel(gui, "Cash", UDim2.new(1, -16, 0, 16), UDim2.new(0, 240, 0, 64), C.Panel, C.Gold)
	cashPanel.AnchorPoint = Vector2.new(1, 0)
	makeLabel(cashPanel, "Caption", "COINS", UDim2.new(0, 14, 0, 7), UDim2.new(1, -58, 0, 18), 11, Enum.Font.GothamBold, C.Gold)
	cashLabel = makeLabel(cashPanel, "Value", "0", UDim2.new(0, 14, 0, 27), UDim2.new(1, -58, 0, 30), 24, Enum.Font.GothamBold, C.Text)
	local coinIcon = makeLabel(cashPanel, "Icon", "C", UDim2.new(1, -44, 0, 13), UDim2.new(0, 30, 0, 38), 24, Enum.Font.GothamBold, C.Gold)
	coinIcon.TextXAlignment = Enum.TextXAlignment.Center

	bossPanel = makePanel(gui, "BossHP", UDim2.new(0.5, 0, 0, 16), UDim2.new(0.34, 0, 0, 82), C.Panel, C.Cyan)
	bossPanel.AnchorPoint = Vector2.new(0.5, 0)
	bossPanel.Visible = false
	local bossConstraint = Instance.new("UISizeConstraint")
	bossConstraint.MaxSize = Vector2.new(470, 82)
	bossConstraint.MinSize = Vector2.new(300, 82)
	bossConstraint.Parent = bossPanel
	bossTitle = makeLabel(bossPanel, "Title", "COLOSSUS EGG", UDim2.new(0, 14, 0, 7), UDim2.new(1, -200, 0, 22), 14, Enum.Font.GothamBold, C.Text)
	bossHpLabel = makeLabel(bossPanel, "HP", "0 / 0 HP", UDim2.new(1, -186, 0, 7), UDim2.new(0, 172, 0, 22), 13, Enum.Font.GothamBold, C.Text)
	bossHpLabel.TextXAlignment = Enum.TextXAlignment.Right
	local bar = Instance.new("Frame")
	bar.BackgroundColor3 = C.Background
	bar.BorderSizePixel = 0
	bar.Position = UDim2.new(0, 14, 0, 37)
	bar.Size = UDim2.new(1, -28, 0, 18)
	bar.Parent = bossPanel
	addCorner(bar, 8)
	bossFill = Instance.new("Frame")
	bossFill.BackgroundColor3 = C.Cyan
	bossFill.BorderSizePixel = 0
	bossFill.Size = UDim2.new(1, 0, 1, 0)
	bossFill.Parent = bar
	addCorner(bossFill, 8)
	addGradient(bossFill, C.Cyan, C.Purple)
	bossTotalLabel = makeLabel(bossPanel, "Total", "", UDim2.new(0, 14, 0, 60), UDim2.new(1, -28, 0, 16), 11, Enum.Font.Gotham, C.Muted)

	navigationPanel = makePanel(gui, "Navigation", UDim2.new(0, 16, 0, 96), UDim2.new(0, 220, 0, 248), C.Panel, C.Purple)
	makeLabel(navigationPanel, "Title", "NAVIGATION", UDim2.new(0, 12, 0, 10), UDim2.new(1, -24, 0, 22), 13, Enum.Font.GothamBold, C.Muted)
	local inventoryButton = makeButton(navigationPanel, "Inventory", "INVENTAR  [1/I]", UDim2.new(0, 12, 0, 42), UDim2.new(1, -24, 0, 38), C.Cyan)
	inventoryButton.Activated:Connect(function()
		InventoryClient.toggle()
	end)
	local marketplaceButton = makeButton(navigationPanel, "Marketplace", "MARKTPLATZ", UDim2.new(0, 12, 0, 88), UDim2.new(1, -24, 0, 38), C.Gold)
	marketplaceButton.Activated:Connect(openMarketplace)
	local settingsButton = makeButton(navigationPanel, "Settings", "EINSTELLUNGEN", UDim2.new(0, 12, 0, 134), UDim2.new(1, -24, 0, 38), C.Purple)
	settingsButton.Activated:Connect(function()
		setSettingsOpen(not settingsPanel.Visible)
	end)
	local helpButton = makeButton(navigationPanel, "Help", "STEUERUNG / HILFE", UDim2.new(0, 12, 0, 180), UDim2.new(1, -24, 0, 38), C.Cyan)
	helpButton.Activated:Connect(function()
		showToast("1 Inventar · 2 Marktplatz · 3 Fusion · 4 Rebirth · 5 Index · D-pad: ↑ Markt · → Fusion · ↓ Index · ← Rebirth · LMB/F/R2 = feuern", "info")
	end)

	compactNavigationButton = makeButton(gui, "CompactNavigation", "MENÜ", UDim2.new(0, 16, 0, 96), UDim2.new(0, 72, 0, 38), C.Purple)
	compactNavigationButton.Visible = false
	compactNavigationButton.Activated:Connect(function()
		settings.Compact = false
		applySettings()
	end)

	offersPanel = makePanel(gui, "Offers", UDim2.new(1, -16, 0, 136), UDim2.new(0, 280, 0, 208), C.Panel, C.Green)
	offersPanel.AnchorPoint = Vector2.new(1, 0)
	makeLabel(offersPanel, "Title", "DEINE VORTEILE", UDim2.new(0, 14, 0, 10), UDim2.new(1, -28, 0, 22), 13, Enum.Font.GothamBold, C.Muted)
	autoStatusLabel = makeLabel(offersPanel, "AutoStatus", "AUTO-TURRET · INAKTIV", UDim2.new(0, 14, 0, 40), UDim2.new(1, -28, 0, 46), 13, Enum.Font.GothamBold, C.Gold)
	autoStatusLabel.TextYAlignment = Enum.TextYAlignment.Top
	local manualLabel = makeLabel(offersPanel, "Manual", "MANUELL IM SITZ\n100 % Stats + Weakspot · Auto pausiert", UDim2.new(0, 14, 0, 92), UDim2.new(1, -28, 0, 46), 12, Enum.Font.Gotham, C.Muted)
	manualLabel.TextYAlignment = Enum.TextYAlignment.Top
	local offerButton = makeButton(offersPanel, "OpenMarket", "MARKT ÖFFNEN", UDim2.new(0, 14, 0, 152), UDim2.new(1, -28, 0, 38), C.Green)
	offerButton.Activated:Connect(openMarketplace)
end

local function createSettingsInterface()
	local gui = makeScreen("ColossusHatchSettings", 45)
	settingsPanel = makePanel(gui, "SettingsPanel", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.82, 0, 0.72, 0), C.Panel, C.Purple)
	settingsPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	settingsPanel.Active = true
	settingsPanel.Visible = false
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(600, 460)
	constraint.Parent = settingsPanel
	makeLabel(settingsPanel, "Title", "EINSTELLUNGEN", UDim2.new(0, 20, 0, 16), UDim2.new(1, -90, 0, 34), 22, Enum.Font.GothamBold, C.Text)
	settingsCloseButton = makeButton(settingsPanel, "Close", "X", UDim2.new(1, -62, 0, 16), UDim2.new(0, 42, 0, 32), C.Red)
	settingsCloseButton.Activated:Connect(function()
		setSettingsOpen(false)
	end)
	settingButtons.Animations = makeButton(settingsPanel, "Animations", "HUD-Animationen: AN", UDim2.new(0, 20, 0, 70), UDim2.new(1, -40, 0, 40), C.Cyan)
	settingButtons.Animations.Activated:Connect(function()
		settings.Animations = not settings.Animations
		applySettings()
	end)
	settingButtons.Tooltips = makeButton(settingsPanel, "Tooltips", "Pet-Tooltips: AN", UDim2.new(0, 20, 0, 120), UDim2.new(1, -40, 0, 40), C.Cyan)
	settingButtons.Tooltips.Activated:Connect(function()
		settings.Tooltips = not settings.Tooltips
		applySettings()
	end)
	settingButtons.Compact = makeButton(settingsPanel, "Compact", "Kompaktes HUD: AUS", UDim2.new(0, 20, 0, 170), UDim2.new(1, -40, 0, 40), C.Purple)
	settingButtons.Compact.Activated:Connect(function()
		settings.Compact = not settings.Compact
		applySettings()
	end)
	local info = makeLabel(settingsPanel, "CameraInfo", "KAMERA / MAUS\nDein Zustand vor dem Turret wird beim Absteigen wiederhergestellt.", UDim2.new(0, 20, 0, 230), UDim2.new(1, -40, 0, 58), 13, Enum.Font.Gotham, C.Muted)
	info.TextYAlignment = Enum.TextYAlignment.Top
	local credit = makeLabel(settingsPanel, "Credit", "Design inspiriert von UIverse Main HUD Kit (Free) by BeePlayz000.\nEigene Luau-Umsetzung · keine Original-Skripte oder Asset-Dateien.", UDim2.new(0, 20, 0, 304), UDim2.new(1, -40, 0, 76), 12, Enum.Font.Gotham, C.Gold)
	credit.TextYAlignment = Enum.TextYAlignment.Top
end

local function createToastInterface()
	local gui = makeScreen("ColossusHatchToasts", 60)
	toastList = Instance.new("Frame")
	toastList.Name = "ToastList"
	toastList.AnchorPoint = Vector2.new(1, 1)
	toastList.Position = UDim2.new(1, -16, 1, -16)
	toastList.Size = UDim2.new(0, 380, 0, 260)
	toastList.BackgroundTransparency = 1
	toastList.BorderSizePixel = 0
	toastList.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = toastList
end

local function createInterface()
	createMainInterface()
	createSettingsInterface()
	createToastInterface()
	applySettings()
	if latestState then
		applyState(latestState)
	end
end

function GameHudClient.toast(message, kind)
	showToast(message, kind)
end

function GameHudClient.init()
	if initialized then
		return
	end
	initialized = true
	createInterface()
	MenuInputClient.register("Settings", setSettingsOpen)
	GamepadNavigationClient.NotificationRequested.Event:Connect(function(message)
		showToast(tostring(message), "info")
	end)
	Remotes.waitFor("StateChanged").OnClientEvent:Connect(applyState)
	Remotes.waitFor("InventoryChanged").OnClientEvent:Connect(function(inventory)
		if type(inventory) == "table" and inventory.coins ~= nil then
			updateCash(inventory.coins)
		end
	end)
	Remotes.waitFor("Notice").OnClientEvent:Connect(function(notice)
		showToast(tostring(notice.message or notice.code or "Hinweis"), "warning")
	end)
	Remotes.waitFor("LayerBroken").OnClientEvent:Connect(function(result)
		showToast(string.format("Schicht %d gebrochen!", result.layer or 0), "success")
	end)
	Remotes.waitFor("HatchResult").OnClientEvent:Connect(function(result)
		local message = "Neues Pet: " .. tostring(result.petId or "Unbekannt")
		if result.trait then
			message ..= string.format(" · Trait: %s", result.trait)
		end
		if result.index and result.index.ok and result.index.newProgressEntry then
			message ..= string.format(" · Index %d/%d", result.index.progressCount, result.index.collectionTotal)
		end
		showToast(message, "success")
	end)
	MarketplaceClient.PurchaseCompleted.Event:Connect(function(result)
		local message = if result.slotIndex then string.format("Pet-Sockel %d freigeschaltet", result.slotIndex) else "Turret-Upgrade · Level " .. tostring(result.level or "?")
		showToast(message, "success")
		task.spawn(refreshState)
	end)
	task.spawn(refreshState)
end

return GameHudClient

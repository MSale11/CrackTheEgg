local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local InterfaceShellMath = require(Shared.InterfaceShellMath)
local MenuInputClient = require(script.Parent.MenuInputClient)
local UIStyleClient = require(script.Parent.UIStyleClient)
local UIAssetClient = require(script.Parent.UIAssetClient)

local HudShellClient = {}
local player = Players.LocalPlayer
local C = UIStyleClient.Colors
local Pink = Color3.fromRGB(236, 72, 153)
local Orange = Color3.fromRGB(249, 115, 22)
local Blue = Color3.fromRGB(59, 130, 246)
local Disabled = Color3.fromRGB(100, 116, 139)
local initialized = false
local callbacks = {}
local navigationPanel = nil
local navigationScale = nil
local optionsButton = nil
local compactNavigationButton = nil
local questCurrencyPanel = nil
local autoStatusLabel = nil
local questPanel = nil
local questCloseButton = nil

local function addCorner(instance, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = instance
	return corner
end

local function addStroke(instance, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or C.Outline
	stroke.Thickness = thickness or 3
	stroke.Transparency = 0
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

local function makeLabel(parent, name, text, position, size, textSize, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Position = position
	label.Size = size
	label.Font = Enum.Font.GothamBold
	label.TextSize = textSize or 14
	label.TextColor3 = color or C.Text
	label.TextStrokeColor3 = C.Outline
	label.TextStrokeTransparency = 0.15
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextWrapped = true
	label.Text = text
	label.Parent = parent
	return label
end

local function makePanel(parent, name, position, size, accent)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = C.Panel
	frame.BackgroundTransparency = 0.02
	frame.BorderSizePixel = 0
	frame.Parent = parent
	addCorner(frame, 12)
	addStroke(frame, C.Outline, 3)
	addGradient(frame, C.PanelLight, C.Panel)
	local header = Instance.new("Frame")
	header.Name = "AccentHeader"
	header.BackgroundColor3 = accent or C.Cyan
	header.BorderSizePixel = 0
	header.Size = UDim2.new(1, 0, 0, 6)
	header.Parent = frame
	addCorner(header, 3)
	return frame
end

local function makeButton(parent, name, text, position, size, accent)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = position
	button.Size = size
	button.BackgroundColor3 = accent or C.Cyan
	button.BackgroundTransparency = 0
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.TextColor3 = C.Text
	button.TextStrokeColor3 = C.Outline
	button.TextStrokeTransparency = 0.1
	button.Text = text
	button.Parent = parent
	addCorner(button, 10)
	addStroke(button, C.Outline, 3)
	addGradient(button, accent or C.Cyan, (accent or C.Cyan):Lerp(C.Panel, 0.38))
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

local function createNavigationButton(parent, name, label, iconId, fallbackIcon, accent, callback)
	local button = makeButton(parent, name, "", UDim2.new(), UDim2.new(1, 0, 0, 54), accent)
	local badge = Instance.new("Frame")
	badge.Name = "IconBadge"
	badge.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	badge.BackgroundTransparency = 0.08
	badge.BorderSizePixel = 0
	badge.Position = UDim2.new(0, 8, 0, 7)
	badge.Size = UDim2.new(0, 40, 0, 40)
	badge.Parent = button
	addCorner(badge, 9)
	addStroke(badge, C.Outline, 2)
	if iconId and iconId ~= "" then
		local icon = UIAssetClient.createIcon(badge, "Icon", iconId, UDim2.new(0.08, 0, 0.08, 0), UDim2.new(0.84, 0, 0.84, 0))
		icon.ZIndex = button.ZIndex + 1
	else
		local iconLabel = makeLabel(badge, "Icon", fallbackIcon, UDim2.new(), UDim2.new(1, 0, 1, 0), 21, C.Outline)
		iconLabel.TextXAlignment = Enum.TextXAlignment.Center
		iconLabel.TextStrokeTransparency = 1
	end
	local textLabel = makeLabel(button, "Label", label, UDim2.new(0, 58, 0, 0), UDim2.new(1, -66, 1, 0), 15, C.Text)
	textLabel.TextXAlignment = Enum.TextXAlignment.Left
	button.Activated:Connect(function()
		if callback then
			callback()
		end
	end)
	return button
end

local function setQuestOpen(open)
	if not questPanel then
		return
	end
	if open then
		if questPanel.Visible then
			return
		end
		MenuInputClient.open("Quests")
		questPanel.Visible = true
		GuiService.AutoSelectGuiEnabled = UserInputService.GamepadEnabled
		GuiService.SelectedObject = questCloseButton
		return
	end
	if not questPanel.Visible and not MenuInputClient.isOpen("Quests") then
		return
	end
	questPanel.Visible = false
	GuiService.AutoSelectGuiEnabled = false
	GuiService.SelectedObject = nil
	MenuInputClient.close("Quests")
end

local function createQuestInterface()
	local gui = makeScreen("ColossusHatchQuests", 58)
	questPanel = makePanel(gui, "QuestsPanel", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.88, 0, 0.82, 0), Orange)
	questPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	questPanel.Active = true
	questPanel.Visible = false
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(720, 500)
	constraint.Parent = questPanel
	makeLabel(questPanel, "Title", "QUESTS · UI-SHELL", UDim2.new(0, 20, 0, 14), UDim2.new(1, -92, 0, 34), 23, C.Text)
	questCloseButton = makeButton(questPanel, "Close", "X", UDim2.new(1, -62, 0, 14), UDim2.new(0, 42, 0, 34), C.Red)
	questCloseButton.Activated:Connect(function()
		setQuestOpen(false)
	end)
	makeLabel(questPanel, "Subtitle", "PLATZHALTER · KEINE QUEST- ODER BELOHNUNGSLOGIK", UDim2.new(0, 20, 0, 54), UDim2.new(1, -40, 0, 26), 13, C.Gold)
	local tabRow = Instance.new("Frame")
	tabRow.Name = "QuestTabs"
	tabRow.BackgroundTransparency = 1
	tabRow.BorderSizePixel = 0
	tabRow.Position = UDim2.new(0, 20, 0, 92)
	tabRow.Size = UDim2.new(1, -40, 0, 42)
	tabRow.Parent = questPanel
	for index, tab in ipairs(InterfaceShellMath.QuestTabs) do
		local button = makeButton(
			tabRow,
			"Tab_Quest_" .. tab.Id,
			tab.Label,
			UDim2.new((index - 1) / 3, 4, 0, 0),
			UDim2.new(1 / 3, -8, 1, 0),
			Disabled
		)
		button.Active = false
		button.Selectable = false
		button.AutoButtonColor = false
		button.TextSize = 12
	end
	for index, tab in ipairs(InterfaceShellMath.QuestTabs) do
		local row = makePanel(
			questPanel,
			"Placeholder_" .. tab.Id,
			UDim2.new(0, 20, 0, 150 + (index - 1) * 72),
			UDim2.new(1, -40, 0, 60),
			Disabled
		)
		makeLabel(row, "Name", string.upper(tab.Id), UDim2.new(0, 14, 0, 8), UDim2.new(0.55, -20, 0, 24), 16, C.Text)
		makeLabel(row, "Status", "DEAKTIVIERT · BALD", UDim2.new(0.55, 0, 0, 8), UDim2.new(0.45, -14, 0, 24), 13, C.Muted)
		makeLabel(row, "Description", "Kein Fortschritt, keine Belohnung und kein Remote in dieser UI-Shell.", UDim2.new(0, 14, 0, 34), UDim2.new(1, -28, 0, 18), 11, C.Muted)
	end
	local footer = makeLabel(
		questPanel,
		"Footer",
		"Esc / B / X schließen · Die Quest-Währung unter Coins bleibt ebenfalls ein deaktivierter Platzhalter.",
		UDim2.new(0, 20, 1, -32),
		UDim2.new(1, -40, 0, 24),
		11,
		C.Muted
	)
	footer.TextXAlignment = Enum.TextXAlignment.Center
	UIStyleClient.styleScreen(gui, questPanel, Orange)
end

local function updateNavigationScale()
	if not navigationPanel or not navigationScale then
		return
	end
	local camera = workspace.CurrentCamera
	local height = camera and camera.ViewportSize.Y or 768
	if height < 500 then
		navigationScale.Scale = 0.72
		navigationPanel.Position = UDim2.new(0, 16, 0.35, 0)
	elseif height < 700 then
		navigationScale.Scale = 0.85
		navigationPanel.Position = UDim2.new(0, 16, 0.40, 0)
	else
		navigationScale.Scale = 1
		navigationPanel.Position = UDim2.new(0, 16, 0.43, 0)
	end
end

local function createNavigationInterface()
	local gui = makeScreen("ColossusHatchNavigation", 12)
	questCurrencyPanel = makePanel(gui, "QuestCurrency", UDim2.new(1, -16, 0, 80), UDim2.new(0, 190, 0, 48), C.Purple)
	questCurrencyPanel.AnchorPoint = Vector2.new(1, 0)
	makeLabel(questCurrencyPanel, "Caption", "QUEST-WÄHRUNG · BALD", UDim2.new(0, 12, 0, 7), UDim2.new(1, -58, 0, 15), 9, C.Gold)
	makeLabel(questCurrencyPanel, "Value", "—", UDim2.new(0, 12, 0, 23), UDim2.new(1, -58, 0, 20), 17, C.Muted)
	local badge = Instance.new("Frame")
	badge.Name = "DisabledBadge"
	badge.BackgroundColor3 = Disabled
	badge.BorderSizePixel = 0
	badge.Position = UDim2.new(1, -44, 0, 8)
	badge.Size = UDim2.new(0, 32, 0, 32)
	badge.Parent = questCurrencyPanel
	addCorner(badge, 8)
	addStroke(badge, C.Outline, 2)
	if UIAssetClient.Icons.Gems then
		local icon = UIAssetClient.createIcon(badge, "Icon", UIAssetClient.Icons.Gems, UDim2.new(0.12, 0, 0.12, 0), UDim2.new(0.76, 0, 0.76, 0))
		icon.ZIndex = questCurrencyPanel.ZIndex + 1
	else
		local badgeLabel = makeLabel(badge, "Letter", "Q", UDim2.new(), UDim2.new(1, 0, 1, 0), 16, C.Text)
		badgeLabel.TextXAlignment = Enum.TextXAlignment.Center
		badgeLabel.TextStrokeTransparency = 1
	end

	navigationPanel = Instance.new("Frame")
	navigationPanel.Name = "MainNavigation"
	navigationPanel.AnchorPoint = Vector2.new(0, 0.5)
	navigationPanel.Position = UDim2.new(0, 16, 0.43, 0)
	navigationPanel.Size = UDim2.new(0, 196, 0, 252)
	navigationPanel.BackgroundTransparency = 1
	navigationPanel.BorderSizePixel = 0
	navigationPanel.Parent = gui
	navigationScale = Instance.new("UIScale")
	navigationScale.Parent = navigationPanel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 12)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = navigationPanel
	local backpack = createNavigationButton(navigationPanel, "Navigation_Backpack", "BACKPACK", UIAssetClient.Icons.Backpack, "B", Blue, callbacks.onBackpack)
	backpack.LayoutOrder = 1
	local collection = createNavigationButton(navigationPanel, "Navigation_Collection", "COLLECTION", UIAssetClient.Icons.Collection, "★", Pink, callbacks.onCollection)
	collection.LayoutOrder = 2
	local quests = createNavigationButton(navigationPanel, "Navigation_Quests", "QUESTS · BALD", UIAssetClient.Icons.Quests, "!", Orange, function()
		setQuestOpen(true)
	end)
	quests.LayoutOrder = 3
	local shop = createNavigationButton(navigationPanel, "Navigation_Shop", "SHOP", UIAssetClient.Icons.Shop, "$", C.Red, callbacks.onShop)
	shop.LayoutOrder = 4

	autoStatusLabel = makeLabel(gui, "AutoStatus", "AUTO-TURRET INAKTIV", UDim2.new(0.5, 0, 1, -76), UDim2.new(0.8, 0, 0, 22), 11, C.Gold)
	autoStatusLabel.AnchorPoint = Vector2.new(0.5, 1)
	autoStatusLabel.TextXAlignment = Enum.TextXAlignment.Center

	optionsButton = makeButton(gui, "Options", "", UDim2.new(1, -16, 1, -16), UDim2.new(0, 132, 0, 48), C.Purple)
	if UIAssetClient.Icons.Options then
		local icon = UIAssetClient.createIcon(optionsButton, "Icon", UIAssetClient.Icons.Options, UDim2.new(0, 8, 0, 8), UDim2.new(0, 32, 0, 32))
		icon.ZIndex = optionsButton.ZIndex + 1
		local label = makeLabel(optionsButton, "Label", "OPTIONS", UDim2.new(0, 44, 0, 0), UDim2.new(1, -50, 1, 0), 13, C.Text)
		label.TextXAlignment = Enum.TextXAlignment.Center
	else
		optionsButton.Text = "O  ·  OPTIONS"
	end
	optionsButton.AnchorPoint = Vector2.new(1, 1)
	optionsButton.Activated:Connect(function()
		if callbacks.onOptions then
			callbacks.onOptions()
		end
	end)
	compactNavigationButton = makeButton(gui, "CompactNavigation", "MENÜ", UDim2.new(0.5, 0, 1, -16), UDim2.new(0, 96, 0, 40), C.Purple)
	compactNavigationButton.AnchorPoint = Vector2.new(0.5, 1)
	compactNavigationButton.Visible = false
	compactNavigationButton.Activated:Connect(function()
		if callbacks.onCompact then
			callbacks.onCompact()
		end
	end)
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateNavigationScale)
	end
	updateNavigationScale()
end

function HudShellClient.setNavigationState(seated, compact)
	if not initialized then
		return
	end
	local visible = seated ~= true and compact ~= true
	navigationPanel.Visible = visible
	autoStatusLabel.Visible = visible
	optionsButton.Visible = visible
	compactNavigationButton.Visible = seated ~= true and compact == true
end

function HudShellClient.setAutoStatus(text, color)
	if autoStatusLabel then
		autoStatusLabel.Text = tostring(text or "")
		autoStatusLabel.TextColor3 = color or C.Gold
	end
end

function HudShellClient.setQuestOpen(open)
	setQuestOpen(open)
end

function HudShellClient.init(options)
	if initialized then
		return
	end
	initialized = true
	callbacks = options or {}
	createNavigationInterface()
	createQuestInterface()
	MenuInputClient.register("Quests", setQuestOpen)
	HudShellClient.setNavigationState(false, false)
end

return HudShellClient

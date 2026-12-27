local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EggTiers = require(Shared.EggTiers)
local GameConfig = require(Shared.GameConfig)
local Remotes = require(Shared.Remotes)
local TurretClient = require(script.Parent.TurretClient)

local FusionClient = {}
local player = Players.LocalPlayer
local panel = nil
local list = nil
local statusLabel = nil
local selectionLabel = nil
local fuseButton = nil
local closeButton = nil
local latestInventory = nil
local selectedUids = {}
local selectedLookup = {}
local interfaceState = nil
local initialized = false
local fusionInFlight = false
local renderFusion = nil
local refreshInventory = nil

local reasonMessages = {
	InvalidPayload = "Ungültige Fusionsanfrage",
	InvalidResult = "Das Fusionsergebnis konnte nicht erzeugt werden",
	InvalidPetUids = "Ungültige Pet-Auswahl",
	InvalidCount = "Wähle genau drei passende Pets",
	DuplicatePetUid = "Die Pet-Daten sind inkonsistent",
	UidConflict = "Die Pet-ID ist bereits vergeben",
	UnknownPet = "Mindestens ein Pet ist nicht mehr im Inventar",
	MaxVariant = "Void ist die höchste Fusionsstufe",
	MixedPets = "Alle Pets brauchen dieselbe Pet-ID und Variante",
	PetEquipped = "Lege ausgerüstete Pets zuerst im Inventar ab",
	InvalidRarity = "Eine Pet-Seltenheit ist ungültig",
	InvalidData = "Die Pet-Daten wurden nicht verändert",
	TooFar = "Gehe näher an das Fusionslab",
	Unavailable = "Fusion ist vorübergehend nicht verfügbar",
}

local function setStatus(message)
	if statusLabel then
		statusLabel.Text = message
	end
end

local function findPet(uid)
	if not latestInventory then
		return nil
	end
	for _, pet in ipairs(latestInventory.pets) do
		if pet.uid == uid then
			return pet
		end
	end
	return nil
end

local function getRequiredCount()
	local first = findPet(selectedUids[1])
	local fusion = GameConfig.Hatch.Fusion
	if first and first.variant == "Normal" then
		return fusion.NormalToShinyCount
	elseif first and first.variant == "Shiny" then
		return fusion.ShinyToVoidCount
	end
	return math.max(fusion.NormalToShinyCount, fusion.ShinyToVoidCount)
end

local function getNextVariant(variant)
	if variant == "Normal" then
		return "Shiny"
	elseif variant == "Shiny" then
		return "Void"
	end
	return "Max"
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

local function clearList()
	for _, child in ipairs(list:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
end

local function updateSelectionSummary()
	local required = getRequiredCount()
	local first = findPet(selectedUids[1])
	if first then
		selectionLabel.Text = string.format(
			"%d/%d ausgewählt  |  %s  |  %s → %s",
			#selectedUids,
			required,
			first.displayName or first.petId,
			first.variant,
			getNextVariant(first.variant)
		)
	else
		selectionLabel.Text = string.format("0/%d ausgewählt  |  Gleiche Pet-ID und Variante", required)
	end
	local ready = latestInventory ~= nil and #selectedUids == required and not fusionInFlight
	fuseButton.Active = ready
	fuseButton.Selectable = ready
	fuseButton.AutoButtonColor = ready
	fuseButton.BackgroundColor3 = if ready then Color3.fromRGB(124, 58, 237) else Color3.fromRGB(71, 85, 105)
	fuseButton.Text = if fusionInFlight then "FUSION LÄUFT ..." elseif ready then "3 PETS FUSIONIEREN" else string.format("%d/%d AUSGEWÄHLT", #selectedUids, required)
end

local function createPetRow(parent, pet, index)
	local selected = selectedLookup[pet.uid] == true
	local equipped = pet.slotIndex ~= nil
	local row = Instance.new("Frame")
	row.Name = "Pet_" .. pet.uid
	row.Size = UDim2.new(1, -8, 0, 76)
	row.BackgroundColor3 = if selected then Color3.fromRGB(76, 29, 149) elseif index % 2 == 0 then Color3.fromRGB(30, 41, 59) else Color3.fromRGB(15, 23, 42)
	row.BackgroundTransparency = 0.08
	row.BorderSizePixel = 0
	row.LayoutOrder = index
	row.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = row
	local stroke = Instance.new("UIStroke")
	stroke.Color = if selected then Color3.fromRGB(247, 200, 67) else Color3.fromRGB(139, 92, 246)
	stroke.Transparency = if selected then 0.1 else 0.5
	stroke.Parent = row

	local slotText = if equipped then string.format("Slot %d", pet.slotIndex) else "Inventar"
	createTextLabel(
		row,
		"Name",
		string.format("%s  |  %s  |  Tier %d", pet.displayName or pet.petId, pet.rarity, pet.tier),
		UDim2.new(0, 12, 0, 7),
		UDim2.new(1, -158, 0, 24),
		16,
		Enum.Font.GothamBold
	)
	createTextLabel(
		row,
		"Stats",
		string.format(
			"%s  |  %s  |  %s\nDPS %.1f  |  Schlag %.1f  |  %.2fs",
			pet.variant,
			pet.element,
			slotText,
			pet.dps or 0,
			pet.damage or 0,
			pet.attackInterval or 0
		),
		UDim2.new(0, 12, 0, 33),
		UDim2.new(1, -158, 0, 38),
		12,
		Enum.Font.Gotham,
		Color3.fromRGB(203, 213, 225)
	)

	local button = Instance.new("TextButton")
	button.Name = "Select"
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -12, 0.5, 0)
	button.Size = UDim2.new(0, 126, 0, 38)
	button.BackgroundColor3 = if equipped then Color3.fromRGB(71, 85, 105) elseif selected then Color3.fromRGB(190, 55, 85) else Color3.fromRGB(79, 70, 229)
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 12
	button.Text = if equipped then "AUSGERÜSTET" elseif selected then "ENTFERNEN" else "AUSWÄHLEN"
	button.Active = not equipped and not fusionInFlight
	button.Selectable = button.Active
	button.AutoButtonColor = button.Active
	button.Parent = row
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 8)
	buttonCorner.Parent = button
	button.Activated:Connect(function()
		if not equipped and not fusionInFlight then
			local currentPet = findPet(pet.uid)
			if currentPet then
				local selectedIndex = nil
				for selectedIndexValue, uid in ipairs(selectedUids) do
					if uid == currentPet.uid then
						selectedIndex = selectedIndexValue
						break
					end
				end
				if selectedIndex then
					table.remove(selectedUids, selectedIndex)
					selectedLookup[currentPet.uid] = nil
					setStatus("Pet aus der Fusion entfernt.")
				elseif currentPet.slotIndex then
					setStatus(reasonMessages.PetEquipped)
				elseif currentPet.variant ~= "Normal" and currentPet.variant ~= "Shiny" then
					setStatus(reasonMessages.MaxVariant)
				else
					local first = findPet(selectedUids[1])
					if first and (first.petId ~= currentPet.petId or first.variant ~= currentPet.variant) then
						setStatus(reasonMessages.MixedPets)
					elseif #selectedUids >= getRequiredCount() then
						setStatus(reasonMessages.InvalidCount)
					else
						table.insert(selectedUids, currentPet.uid)
						selectedLookup[currentPet.uid] = true
						setStatus("Pet ausgewählt. Die endgültige Prüfung erfolgt auf dem Server.")
					end
				end
				renderFusion()
			end
		end
	end)
	return button
end

renderFusion = function()
	if not list then
		return
	end
	clearList()
	updateSelectionSummary()
	local firstAction = nil
	if not latestInventory then
		local loading = createTextLabel(list, "Loading", "Inventar wird geladen ...", UDim2.new(0, 12, 0, 12), UDim2.new(1, -24, 0, 40), 16, Enum.Font.Gotham)
		loading.TextXAlignment = Enum.TextXAlignment.Center
		return
	end
	if #latestInventory.pets == 0 then
		local empty = createTextLabel(list, "Empty", "Noch keine Pets vorhanden.", UDim2.new(0, 12, 0, 12), UDim2.new(1, -24, 0, 40), 16, Enum.Font.Gotham)
		empty.TextXAlignment = Enum.TextXAlignment.Center
		return
	end
	for index, pet in ipairs(latestInventory.pets) do
		local action = createPetRow(list, pet, index)
		if action.Active then
			firstAction = firstAction or action
		end
	end
	if panel.Visible and UserInputService.GamepadEnabled and not GuiService.SelectedObject then
		GuiService.SelectedObject = firstAction or closeButton
	end
end

local function applyInventory(inventory)
	if type(inventory) ~= "table" or type(inventory.pets) ~= "table" then
		return
	end
	latestInventory = inventory
	local validSelection = {}
	selectedLookup = {}
	for _, uid in ipairs(selectedUids) do
		local pet = findPet(uid)
		if pet and not pet.slotIndex then
			table.insert(validSelection, uid)
			selectedLookup[uid] = true
		end
	end
	selectedUids = validSelection
	if panel.Visible then
		renderFusion()
	end
end

refreshInventory = function()
	local ok, response = pcall(function()
		return Remotes.waitFor("RequestInventory"):InvokeServer({})
	end)
	if ok and response and response.ok then
		applyInventory(response.inventory)
	elseif ok and response then
		setStatus(reasonMessages[response.reason] or tostring(response.reason))
	elseif not ok then
		setStatus("Verbindungsfehler: " .. tostring(response))
	end
end

local function performFusion()
	local required = getRequiredCount()
	if fusionInFlight or not latestInventory or #selectedUids ~= required then
		return
	end
	local petUids = table.clone(selectedUids)
	fusionInFlight = true
	setStatus("Fusion wird serverseitig geprüft ...")
	renderFusion()
	task.spawn(function()
		local ok, response = pcall(function()
			return Remotes.waitFor("FusePets"):InvokeServer({ petUids = petUids })
		end)
		if not ok then
			setStatus("Verbindungsfehler: " .. tostring(response))
		elseif not response or not response.ok then
			local reason = response and response.reason or "Unavailable"
			setStatus(reasonMessages[reason] or tostring(reason))
		else
			selectedUids = {}
			selectedLookup = {}
			local result = response.result
			local definition = result and EggTiers.Pets[result.petId] or nil
			if result then
				setStatus(string.format(
					"%s fusioniert! %s · Tier %d · %s liegt jetzt im Inventar.",
					definition and definition.DisplayName or result.petId,
					result.rarity,
					result.tier,
					result.variant
				))
			end
		end
		refreshInventory()
		fusionInFlight = false
		renderFusion()
	end)
end

local function getInterfaceCameraContext()
	local camera = workspace.CurrentCamera
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return camera, humanoid, root
end

local function captureInterfaceState()
	local camera = workspace.CurrentCamera
	interfaceState = {
		CameraMode = player.CameraMode,
		CameraType = camera and camera.CameraType or nil,
		CameraSubject = camera and camera.CameraSubject or nil,
		MouseBehavior = UserInputService.MouseBehavior,
		MouseIconEnabled = UserInputService.MouseIconEnabled,
	}
end

local function releaseInterfaceInput()
	TurretClient.setInterfaceProtectionSuspended(true)
	player.CameraMode = Enum.CameraMode.Classic
	local camera, humanoid, root = getInterfaceCameraContext()
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = humanoid or root or camera.CameraSubject
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
end

local function restoreInterfaceInput()
	local state = interfaceState
	if state then
		local camera, humanoid, root = getInterfaceCameraContext()
		if state.CameraMode then
			player.CameraMode = state.CameraMode
		end
		if camera then
			if state.CameraType then
				camera.CameraType = state.CameraType
			end
			local subject = state.CameraSubject
			if subject and subject.Parent then
				camera.CameraSubject = subject
			else
				camera.CameraSubject = humanoid or root or camera.CameraSubject
			end
		end
		if state.MouseBehavior then
			UserInputService.MouseBehavior = state.MouseBehavior
		end
		if state.MouseIconEnabled ~= nil then
			UserInputService.MouseIconEnabled = state.MouseIconEnabled
		end
	end
	interfaceState = nil
	TurretClient.setInterfaceProtectionSuspended(false)
end

local function setOpen(open)
	local wasOpen = panel.Visible
	if open then
		if not wasOpen then
			captureInterfaceState()
			selectedUids = {}
			selectedLookup = {}
		end
		releaseInterfaceInput()
		panel.Visible = true
		GuiService.AutoSelectGuiEnabled = UserInputService.GamepadEnabled
		GuiService.SelectedObject = closeButton
		setStatus("Wähle drei nicht ausgerüstete Pets mit gleicher Pet-ID und Variante.")
		renderFusion()
		task.spawn(refreshInventory)
		return
	end
	panel.Visible = false
	GuiService.AutoSelectGuiEnabled = false
	GuiService.SelectedObject = nil
	if wasOpen or interfaceState then
		restoreInterfaceInput()
	end
end

function FusionClient.setOpen(open)
	setOpen(open)
end

local function createInterface()
	local gui = Instance.new("ScreenGui")
	gui.Name = "FusionStationUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 55
	gui.Parent = player:WaitForChild("PlayerGui")

	panel = Instance.new("Frame")
	panel.Name = "FusionStationPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.new(0.5, 0, 0.5, 0)
	panel.Size = UDim2.new(0.92, 0, 0.86, 0)
	panel.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	panel.BackgroundTransparency = 0.04
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = gui
	local panelCorner = Instance.new("UICorner")
	panelCorner.CornerRadius = UDim.new(0, 12)
	panelCorner.Parent = panel
	local panelStroke = Instance.new("UIStroke")
	panelStroke.Color = Color3.fromRGB(139, 92, 246)
	panelStroke.Thickness = 2
	panelStroke.Parent = panel
	local sizeConstraint = Instance.new("UISizeConstraint")
	sizeConstraint.MaxSize = Vector2.new(850, 650)
	sizeConstraint.Parent = panel

	local title = createTextLabel(panel, "Title", "FUSIONSLAB", UDim2.new(0, 18, 0, 12), UDim2.new(1, -90, 0, 34), 24, Enum.Font.GothamBold)
	title.TextColor3 = Color3.fromRGB(196, 181, 253)
	closeButton = Instance.new("TextButton")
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
	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 8)
	closeCorner.Parent = closeButton
	closeButton.Activated:Connect(function()
		setOpen(false)
	end)

	createTextLabel(
		panel,
		"Rules",
		"3 × Normal → Shiny (×1.6)   |   3 × Shiny → Void (×2.8)   |   kostenlos",
		UDim2.new(0, 18, 0, 48),
		UDim2.new(1, -36, 0, 24),
		14,
		Enum.Font.GothamBold,
		Color3.fromRGB(247, 200, 67)
	)
	statusLabel = createTextLabel(panel, "Status", "Wähle drei Pets.", UDim2.new(0, 18, 0, 76), UDim2.new(1, -36, 0, 34), 13, Enum.Font.Gotham, Color3.fromRGB(165, 180, 252))
	selectionLabel = createTextLabel(panel, "Selection", "0/3 ausgewählt", UDim2.new(0, 18, 0, 114), UDim2.new(1, -36, 0, 28), 15, Enum.Font.GothamBold, Color3.fromRGB(39, 229, 242))

	list = Instance.new("ScrollingFrame")
	list.Name = "FusionPetList"
	list.Position = UDim2.new(0, 18, 0, 150)
	list.Size = UDim2.new(1, -36, 1, -238)
	list.BackgroundColor3 = Color3.fromRGB(2, 6, 23)
	list.BackgroundTransparency = 0.25
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	fuseButton = Instance.new("TextButton")
	fuseButton.Name = "FusePets"
	fuseButton.AnchorPoint = Vector2.new(0, 1)
	fuseButton.Position = UDim2.new(0, 18, 1, -54)
	fuseButton.Size = UDim2.new(1, -36, 0, 40)
	fuseButton.BackgroundColor3 = Color3.fromRGB(71, 85, 105)
	fuseButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	fuseButton.Font = Enum.Font.GothamBold
	fuseButton.TextSize = 16
	fuseButton.Text = "0/3 AUSGEWÄHLT"
	fuseButton.Active = false
	fuseButton.Selectable = false
	fuseButton.Parent = panel
	local fuseCorner = Instance.new("UICorner")
	fuseCorner.CornerRadius = UDim.new(0, 9)
	fuseCorner.Parent = fuseButton
	fuseButton.Activated:Connect(performFusion)

	local footer = createTextLabel(
		panel,
		"Footer",
		"Das Ergebnis erhält das höchste Tier und die höchste Seltenheit der Eingangspets. X / Esc / B: schließen.",
		UDim2.new(0, 18, 1, -12),
		UDim2.new(1, -36, 0, 22),
		11,
		Enum.Font.Gotham,
		Color3.fromRGB(148, 163, 184)
	)
	footer.AnchorPoint = Vector2.new(0, 1)
end

function FusionClient.init()
	if initialized then
		return
	end
	initialized = true
	createInterface()
	Remotes.waitFor("FusionStationOpened").OnClientEvent:Connect(function()
		setOpen(true)
	end)
	Remotes.waitFor("InventoryChanged").OnClientEvent:Connect(applyInventory)
	UserInputService.InputBegan:Connect(function(input)
		if panel.Visible and (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) then
			setOpen(false)
		end
	end)
end

return FusionClient

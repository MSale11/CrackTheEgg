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
local dropZone = nil
local previewSlots = {}
local previewSlotLabels = {}
local resultLabel = nil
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
local activeDrag = nil
local dragGhost = nil
local suppressClickUntil = 0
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
	MixedTraits = "Alle Pets brauchen denselben Trait (oder keinen)",
	InvalidTrait = "Unbekannter Trait",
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
	if first then
		local variant = first.variant or "Normal"
		if variant == "Normal" then
			return fusion.NormalToShinyCount
		elseif variant == "Shiny" then
			return fusion.ShinyToVoidCount
		end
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
		local variant = first.variant or "Normal"
		selectionLabel.Text = string.format(
			"%d/%d ausgewählt  |  %s  |  %s → %s  |  Trait: %s",
			#selectedUids,
			required,
			first.displayName or first.petId,
			variant,
			getNextVariant(variant),
			first.trait or "Keiner"
		)
	else
		selectionLabel.Text = string.format("0/%d ausgewählt  |  Gleiche Pet-ID, Variante und Traits", required)
	end
	local ready = latestInventory ~= nil and #selectedUids == required and not fusionInFlight
	fuseButton.Active = ready
	fuseButton.Selectable = ready
	fuseButton.AutoButtonColor = ready
	fuseButton.BackgroundColor3 = if ready then Color3.fromRGB(124, 58, 237) else Color3.fromRGB(71, 85, 105)
	fuseButton.Text = if fusionInFlight then "FUSION LÄUFT ..." elseif ready then "3 PETS FUSIONIEREN" else string.format("%d/%d AUSGEWÄHLT", #selectedUids, required)
end

local function findSelectedIndex(uid)
	for index, selectedUid in ipairs(selectedUids) do
		if selectedUid == uid then
			return index
		end
	end
	return nil
end

local function selectPet(uid, onlyAdd)
	if fusionInFlight then
		return
	end
	local pet = findPet(uid)
	if not pet then
		setStatus(reasonMessages.UnknownPet)
		renderFusion()
		return
	end
	local selectedIndex = findSelectedIndex(uid)
	if selectedIndex then
		if onlyAdd then
			setStatus("Dieses Pet liegt bereits in der Fusionsvorschau.")
		else
			table.remove(selectedUids, selectedIndex)
			selectedLookup[uid] = nil
			setStatus("Pet aus der Fusionsvorschau entfernt.")
		end
		renderFusion()
		return
	end
	local variant = pet.variant or "Normal"
	if pet.slotIndex then
		setStatus(reasonMessages.PetEquipped)
	elseif variant ~= "Normal" and variant ~= "Shiny" then
		setStatus(reasonMessages.MaxVariant)
	else
		local first = findPet(selectedUids[1])
		local firstVariant = first and first.variant or "Normal"
		if first and first.trait ~= pet.trait then
			setStatus(reasonMessages.MixedTraits)
		elseif first and (first.petId ~= pet.petId or firstVariant ~= variant) then
			setStatus(reasonMessages.MixedPets)
		elseif #selectedUids >= getRequiredCount() then
			setStatus(reasonMessages.InvalidCount)
		else
			table.insert(selectedUids, uid)
			selectedLookup[uid] = true
			setStatus("Pet in der Vorschau platziert. Der Server prüft die Fusion endgültig.")
		end
	end
	renderFusion()
end

local function renderPreview()
	for index, slot in ipairs(previewSlots) do
		local uid = selectedUids[index]
		local pet = uid and findPet(uid) or nil
		local label = previewSlotLabels[index]
		if label then
			if pet then
				label.Text = string.format(
					"%d  %s\n%s · Tier %d\n%s · Trait: %s",
					index,
					pet.displayName or pet.petId,
					pet.variant,
					pet.tier,
					pet.rarity,
					pet.trait or "Keiner"
				)
			else
				label.Text = string.format("%d\nLEER", index)
			end
		end
		slot.BackgroundColor3 = if pet then Color3.fromRGB(76, 29, 149) else Color3.fromRGB(15, 23, 42)
		local stroke = slot:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = if pet then Color3.fromRGB(247, 200, 67) else Color3.fromRGB(139, 92, 246)
		end
	end
	if not resultLabel then
		return
	end
	local first = findPet(selectedUids[1])
	if not first then
		resultLabel.Text = "ERGEBNIS\nPets in die Vorschau ziehen"
		resultLabel.TextColor3 = Color3.fromRGB(148, 163, 184)
		return
	end
	local variant = first.variant or "Normal"
	local nextVariant = getNextVariant(variant)
	local multiplier = if variant == "Shiny" then GameConfig.Hatch.Fusion.VoidMultiplier else GameConfig.Hatch.Fusion.ShinyMultiplier
	local highestTier = 0
	local highestRarity = first.rarity or "Common"
	local highestRank = 0
	for _, uid in ipairs(selectedUids) do
		local pet = findPet(uid)
		if pet then
			highestTier = math.max(highestTier, tonumber(pet.tier) or 1)
			local rank = EggTiers.getRarityRank(pet.rarity)
			if rank > highestRank then
				highestRank = rank
				highestRarity = pet.rarity
			end
		end
	end
	local missing = getRequiredCount() - #selectedUids
	if missing > 0 then
		resultLabel.Text = string.format(
			"ERGEBNIS: %s ×%.1f\nNoch %d Pets · Tier %d · %s\nTrait: %s",
			nextVariant,
			multiplier,
			missing,
			highestTier,
			highestRarity,
			first.trait or "Keiner"
		)
		resultLabel.TextColor3 = Color3.fromRGB(39, 229, 242)
	else
		resultLabel.Text = string.format(
			"BEREIT: %s ×%.1f\n%s · Tier %d · %s\nTrait: %s",
			nextVariant,
			multiplier,
			first.displayName or first.petId,
			highestTier,
			highestRarity,
			first.trait or "Keiner"
		)
		resultLabel.TextColor3 = Color3.fromRGB(247, 200, 67)
	end
end

local function setDropZoneActive(active)
	if not dropZone then
		return
	end
	dropZone.BackgroundColor3 = if active then Color3.fromRGB(76, 29, 149) else Color3.fromRGB(15, 23, 42)
	local stroke = dropZone:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = if active then Color3.fromRGB(247, 200, 67) else Color3.fromRGB(139, 92, 246)
	end
end

local function isPositionInside(position, gui)
	if not position or not gui then
		return false
	end
	local minimum = gui.AbsolutePosition
	local maximum = minimum + gui.AbsoluteSize
	return position.X >= minimum.X and position.X <= maximum.X and position.Y >= minimum.Y and position.Y <= maximum.Y
end

local function beginPetDrag(pet, input)
	if fusionInFlight or pet.slotIndex or not input.Position then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		activeDrag = {
			uid = pet.uid,
			startPosition = input.Position,
			moved = false,
		}
	end
end

local function updatePetDrag(input)
	if not activeDrag or not input.Position then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	if not activeDrag.moved and (input.Position - activeDrag.startPosition).Magnitude >= 8 then
		activeDrag.moved = true
	end
	if not activeDrag.moved then
		return
	end
	local pet = findPet(activeDrag.uid)
	if dragGhost then
		dragGhost.Visible = true
		dragGhost.Text = pet and string.format("%s · %s · %s", pet.displayName or pet.petId, pet.variant, pet.trait or "Kein Trait") or activeDrag.uid
		dragGhost.Position = UDim2.fromOffset(input.Position.X + 14, input.Position.Y + 14)
	end
	setDropZoneActive(isPositionInside(input.Position, dropZone))
end

local function endPetDrag(input)
	if not activeDrag then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local drag = activeDrag
	activeDrag = nil
	if dragGhost then
		dragGhost.Visible = false
	end
	setDropZoneActive(false)
	if not drag.moved then
		return
	end
	suppressClickUntil = os.clock() + 0.25
	if input.Position and panel.Visible and isPositionInside(input.Position, dropZone) then
		selectPet(drag.uid, true)
	end
end

local function createPetRow(parent, pet, index)
	local selected = selectedLookup[pet.uid] == true
	local equipped = pet.slotIndex ~= nil
	local row = Instance.new("TextButton")
	row.Name = "Pet_" .. pet.uid
	row.Text = ""
	row.AutoButtonColor = false
	row.Size = UDim2.new(1, -8, 0, 76)
	row.BackgroundColor3 = if selected then Color3.fromRGB(76, 29, 149) elseif index % 2 == 0 then Color3.fromRGB(30, 41, 59) else Color3.fromRGB(15, 23, 42)
	row.BackgroundTransparency = 0.08
	row.BorderSizePixel = 0
	row.LayoutOrder = index
	row.Active = not equipped and not fusionInFlight
	row.Selectable = row.Active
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
		UDim2.new(1, -116, 0, 24),
		15,
		Enum.Font.GothamBold
	)
	createTextLabel(
		row,
		"Stats",
		string.format(
			"%s  |  %s  |  %s  |  Trait: %s\nDPS %.1f  |  Schlag %.1f  |  %.2fs",
			pet.variant,
			pet.element,
			slotText,
			pet.trait or "Keiner",
			pet.dps or 0,
			pet.damage or 0,
			pet.attackInterval or 0
		),
		UDim2.new(0, 12, 0, 33),
		UDim2.new(1, -116, 0, 38),
		11,
		Enum.Font.Gotham,
		Color3.fromRGB(203, 213, 225)
	)
	local action = createTextLabel(
		row,
		"Action",
		if equipped then "AUSGERÜSTET" elseif selected then "KLICK = ENTFERNEN" else "ZIEHEN / KLICK",
		UDim2.new(1, -8, 0, 8),
		UDim2.new(0, 104, 0, 20),
		10,
		Enum.Font.GothamBold,
		if selected then Color3.fromRGB(247, 200, 67) elseif equipped then Color3.fromRGB(148, 163, 184) else Color3.fromRGB(39, 229, 242)
	)
	action.AnchorPoint = Vector2.new(1, 0)
	action.TextXAlignment = Enum.TextXAlignment.Right
	row.InputBegan:Connect(function(input)
		if row.Active then
			beginPetDrag(pet, input)
		end
	end)
	row.Activated:Connect(function()
		if row.Active and os.clock() >= suppressClickUntil then
			selectPet(pet.uid, false)
		end
	end)
	return row
end

renderFusion = function()
	if not list then
		return
	end
	clearList()
	updateSelectionSummary()
	renderPreview()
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
					"%s fusioniert! %s · Tier %d · %s · Trait: %s. Liegt jetzt im Inventar.",
					definition and definition.DisplayName or result.petId,
					result.rarity,
					result.tier,
					result.variant,
					result.trait or "Keiner"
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

local function isNearFusionStation()
	local world = workspace:FindFirstChild("ColossusHatch-World")
	local station = world and world:FindFirstChild("FusionStation") or nil
	local console = station and station:FindFirstChild("FusionConsole", true) or station and station.PrimaryPart or nil
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and console ~= nil and (root.Position - console.Position).Magnitude <= GameConfig.FusionStation.PromptDistance
end

local function setOpen(open)
	local wasOpen = panel.Visible
	if open and wasOpen then
		return
	end
	if open then
		captureInterfaceState()
		selectedUids = {}
		selectedLookup = {}
		releaseInterfaceInput()
		panel.Visible = true
		GuiService.AutoSelectGuiEnabled = UserInputService.GamepadEnabled
		GuiService.SelectedObject = closeButton
		setStatus("Ziehe drei passende Pets in die Vorschau oder klicke sie an.")
		renderFusion()
		task.spawn(refreshInventory)
		return
	end
	activeDrag = nil
	suppressClickUntil = 0
	if dragGhost then
		dragGhost.Visible = false
	end
	setDropZoneActive(false)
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

	previewSlots = {}
	previewSlotLabels = {}
	local inventoryPane = Instance.new("Frame")
	inventoryPane.Name = "InventoryPane"
	inventoryPane.Position = UDim2.new(0, 18, 0, 150)
	inventoryPane.Size = UDim2.new(0.48, -24, 1, -238)
	inventoryPane.BackgroundTransparency = 1
	inventoryPane.BorderSizePixel = 0
	inventoryPane.Parent = panel
	local inventoryHeader = createTextLabel(
		inventoryPane,
		"Header",
		"INVENTAR · ZIEHEN ODER KLICKEN",
		UDim2.new(0, 4, 0, 4),
		UDim2.new(1, -8, 0, 24),
		13,
		Enum.Font.GothamBold,
		Color3.fromRGB(39, 229, 242)
	)
	inventoryHeader.TextXAlignment = Enum.TextXAlignment.Center

	list = Instance.new("ScrollingFrame")
	list.Name = "FusionPetList"
	list.Position = UDim2.new(0, 0, 0, 34)
	list.Size = UDim2.new(1, 0, 1, -34)
	list.BackgroundColor3 = Color3.fromRGB(2, 6, 23)
	list.BackgroundTransparency = 0.25
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = inventoryPane
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	dropZone = Instance.new("Frame")
	dropZone.Name = "FusionDropZone"
	dropZone.Position = UDim2.new(0.52, 6, 0, 150)
	dropZone.Size = UDim2.new(0.48, -24, 1, -238)
	dropZone.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	dropZone.BackgroundTransparency = 0.05
	dropZone.BorderSizePixel = 0
	dropZone.Parent = panel
	local dropCorner = Instance.new("UICorner")
	dropCorner.CornerRadius = UDim.new(0, 10)
	dropCorner.Parent = dropZone
	local dropStroke = Instance.new("UIStroke")
	dropStroke.Name = "DropStroke"
	dropStroke.Color = Color3.fromRGB(139, 92, 246)
	dropStroke.Thickness = 2
	dropStroke.Parent = dropZone
	local dropHeader = createTextLabel(
		dropZone,
		"Header",
		"FUSIONS-VORSCHAU · HIER ABLEGEN",
		UDim2.new(0, 8, 0, 10),
		UDim2.new(1, -16, 0, 26),
		13,
		Enum.Font.GothamBold,
		Color3.fromRGB(196, 181, 253)
	)
	dropHeader.TextXAlignment = Enum.TextXAlignment.Center

	local slotContainer = Instance.new("Frame")
	slotContainer.Name = "PreviewSlots"
	slotContainer.Position = UDim2.new(0, 12, 0, 46)
	slotContainer.Size = UDim2.new(1, -24, 0, 112)
	slotContainer.BackgroundTransparency = 1
	slotContainer.BorderSizePixel = 0
	slotContainer.Parent = dropZone
	local slotLayout = Instance.new("UIListLayout")
	slotLayout.FillDirection = Enum.FillDirection.Horizontal
	slotLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	slotLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	slotLayout.Padding = UDim.new(0, 8)
	slotLayout.SortOrder = Enum.SortOrder.LayoutOrder
	slotLayout.Parent = slotContainer
	local previewCount = math.max(GameConfig.Hatch.Fusion.NormalToShinyCount, GameConfig.Hatch.Fusion.ShinyToVoidCount)
	for index = 1, previewCount do
		local slot = Instance.new("Frame")
		slot.Name = "PreviewSlot_" .. tostring(index)
		slot.Size = UDim2.new(0.3, -8, 1, 0)
		slot.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
		slot.BorderSizePixel = 0
		slot.LayoutOrder = index
		slot.Parent = slotContainer
		local slotCorner = Instance.new("UICorner")
		slotCorner.CornerRadius = UDim.new(0, 8)
		slotCorner.Parent = slot
		local slotStroke = Instance.new("UIStroke")
		slotStroke.Color = Color3.fromRGB(139, 92, 246)
		slotStroke.Transparency = 0.25
		slotStroke.Parent = slot
		local label = Instance.new("TextLabel")
		label.Name = "PetLabel"
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(1, -8, 1, -8)
		label.Position = UDim2.new(0, 4, 0, 4)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 12
		label.TextColor3 = Color3.fromRGB(255, 255, 255)
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextYAlignment = Enum.TextYAlignment.Center
		label.Text = string.format("%d\nLEER", index)
		label.Parent = slot
		table.insert(previewSlots, slot)
		table.insert(previewSlotLabels, label)
	end

	resultLabel = createTextLabel(
		dropZone,
		"ResultPreview",
		"ERGEBNIS\nPets in die Vorschau ziehen",
		UDim2.new(0, 12, 0, 172),
		UDim2.new(1, -24, 0, 74),
		14,
		Enum.Font.GothamBold,
		Color3.fromRGB(148, 163, 184)
	)
	resultLabel.TextXAlignment = Enum.TextXAlignment.Center
	resultLabel.TextYAlignment = Enum.TextYAlignment.Center
	local dropHint = createTextLabel(
		dropZone,
		"DropHint",
		"Pets hier ablegen\nGleiche Pet-ID + Variante",
		UDim2.new(0, 12, 1, -58),
		UDim2.new(1, -24, 0, 44),
		12,
		Enum.Font.Gotham,
		Color3.fromRGB(148, 163, 184)
	)
	dropHint.AnchorPoint = Vector2.new(0, 1)
	dropHint.TextXAlignment = Enum.TextXAlignment.Center

	dragGhost = Instance.new("TextLabel")
	dragGhost.Name = "FusionDragGhost"
	dragGhost.Size = UDim2.new(0, 190, 0, 46)
	dragGhost.BackgroundColor3 = Color3.fromRGB(124, 58, 237)
	dragGhost.BackgroundTransparency = 0.05
	dragGhost.BorderSizePixel = 0
	dragGhost.Font = Enum.Font.GothamBold
	dragGhost.TextSize = 14
	dragGhost.TextColor3 = Color3.fromRGB(255, 255, 255)
	dragGhost.TextWrapped = true
	dragGhost.TextXAlignment = Enum.TextXAlignment.Center
	dragGhost.TextYAlignment = Enum.TextYAlignment.Center
	dragGhost.Text = ""
	dragGhost.Visible = false
	dragGhost.ZIndex = 100
	dragGhost.Parent = gui
	local ghostCorner = Instance.new("UICorner")
	ghostCorner.CornerRadius = UDim.new(0, 9)
	ghostCorner.Parent = dragGhost
	local ghostStroke = Instance.new("UIStroke")
	ghostStroke.Color = Color3.fromRGB(247, 200, 67)
	ghostStroke.Parent = dragGhost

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
		"Ziehen oder klicken · höchstes Tier und höchste Seltenheit · X / Esc / B: schließen.",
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
	createInterface()
	Remotes.waitFor("FusionStationOpened").OnClientEvent:Connect(function()
		setOpen(true)
	end)
	Remotes.waitFor("InventoryChanged").OnClientEvent:Connect(applyInventory)
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if panel.Visible then
			if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
				setOpen(false)
			end
			return
		end
		if not gameProcessed and input.KeyCode == Enum.KeyCode.E and isNearFusionStation() then
			setOpen(true)
		end
	end)
	UserInputService.InputChanged:Connect(updatePetDrag)
	UserInputService.InputEnded:Connect(endPetDrag)
	initialized = true
	print("[ColossusHatch] FusionClient initialized")
end

return FusionClient

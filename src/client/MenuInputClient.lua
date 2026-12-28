local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ContextActionService = game:GetService("ContextActionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MenuInputMath = require(Shared.MenuInputMath)
local TurretClient = require(script.Parent.TurretClient)

local MenuInputClient = {}
local player = Players.LocalPlayer
local activeMenu = nil
local interfaceState = nil
local closeHandlers = {}
local closeActionBound = false

local function getCameraContext()
	local camera = workspace.CurrentCamera
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return camera, humanoid, root
end

local function captureInterfaceState()
	local camera = workspace.CurrentCamera
	return {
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
	local camera, humanoid, root = getCameraContext()
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = humanoid or root or camera.CameraSubject
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
end

local function restoreInterfaceInput()
	local state = interfaceState
	interfaceState = nil
	if state then
		local camera, humanoid, root = getCameraContext()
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
	TurretClient.setInterfaceProtectionSuspended(false)
end

local function handleCloseAction(_, inputState)
	if inputState == Enum.UserInputState.Begin and activeMenu then
		local menuName = activeMenu
		local closeHandler = closeHandlers[menuName]
		if closeHandler then
			closeHandler(false)
		else
			MenuInputClient.close(menuName)
		end
	end
	return Enum.ContextActionResult.Sink
end

local function bindCloseAction()
	if closeActionBound then
		return
	end
	ContextActionService:BindAction(
		"ColossusHatchCloseMenu",
		handleCloseAction,
		false,
		Enum.KeyCode.E,
		Enum.KeyCode.Escape,
		Enum.KeyCode.ButtonB
	)
	closeActionBound = true
end

local function unbindCloseAction()
	if not closeActionBound then
		return
	end
	ContextActionService:UnbindAction("ColossusHatchCloseMenu")
	closeActionBound = false
end

function MenuInputClient.register(menuName, closeHandler)
	closeHandlers[menuName] = closeHandler
end

function MenuInputClient.open(menuName)
	local nextMenu, previousMenu, changed = MenuInputMath.open(activeMenu, menuName)
	if not changed then
		return activeMenu ~= nil and activeMenu == menuName
	end
	if previousMenu then
		local closeHandler = closeHandlers[previousMenu]
		if closeHandler then
			closeHandler(false)
		end
		if activeMenu == previousMenu then
			MenuInputClient.close(previousMenu)
		end
	end
	interfaceState = captureInterfaceState()
	activeMenu = nextMenu
	bindCloseAction()
	releaseInterfaceInput()
	return true
end

function MenuInputClient.close(menuName)
	local nextMenu, changed = MenuInputMath.close(activeMenu, menuName)
	if not changed then
		return false
	end
	activeMenu = nextMenu
	unbindCloseAction()
	restoreInterfaceInput()
	GuiService.AutoSelectGuiEnabled = false
	return true
end

function MenuInputClient.isOpen(menuName)
	if menuName ~= nil then
		return activeMenu == menuName
	end
	return activeMenu ~= nil
end

function MenuInputClient.getActiveMenu()
	return activeMenu
end

return MenuInputClient

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local CannonConfig = require(Shared.CannonConfig)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local TeamService = require(script.Parent.TeamService)
local HatchPoolService = require(script.Parent.HatchPoolService)

local CannonService = {}
local lastShots = {}
local remotes = {}

local upgradeKeys = {
	Caliber = "caliber",
	FireRate = "fireRate",
	ShellBreaker = "shellBreaker",
}

local function spawnTracer(startPosition, endPosition, isWeakspot)
	local distance = (endPosition - startPosition).Magnitude
	local tracer = Instance.new("Part")
	tracer.Name = "CannonTracer"
	tracer.Anchored = true
	tracer.CanCollide = false
	tracer.CanQuery = false
	tracer.Size = Vector3.new(0.15, 0.15, distance)
	tracer.CFrame = CFrame.new((startPosition + endPosition) / 2, endPosition)
	tracer.Color = if isWeakspot then Color3.fromRGB(248, 113, 113) else Color3.fromRGB(250, 204, 21)
	tracer.Material = Enum.Material.Neon
	tracer.Parent = workspace
	Debris:AddItem(tracer, 0.15)
end

local function hasLineOfSight(player, startPosition, target)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { target.model }
	for _, stationModel in ipairs(TeamService.getStationModels()) do
		table.insert(params.FilterDescendantsInstances, stationModel)
	end
	if player.Character then
		table.insert(params.FilterDescendantsInstances, player.Character)
	end
	local hit = workspace:Raycast(startPosition, target.layerPosition - startPosition, params)
	return hit == nil
end

local function fire(player, payload)
	if not Remotes.validate(payload, Remotes.getDefinition("FireCannon")) then
		return
	end
	if GameConfig.Turret.RequireSeatToFire and not TeamService.isPlayerSeated(player) then
		remotes.Notice:FireClient(player, { code = "SeatRequired", message = "Setze dich zuerst auf den Turret (E oder Debug-Button)" })
		return
	end
	local target = HatchPoolService.getTargetInfo()
	if not target then
		return
	end
	local data = DataManager.getData(player)
	local now = os.clock()
	local cooldown = CannonConfig.getCooldown(data.cannon.fireRate)
	if lastShots[player.UserId] and now - lastShots[player.UserId] < cooldown then
		return
	end

	TeamService.aimCannon(player, target.layerPosition)
	local muzzle = TeamService.getMuzzlePosition(player)
	if (target.layerPosition - muzzle).Magnitude > GameConfig.Boss.MaxAimDistance then
		return
	end
	local layerDistance = (payload.aimPosition - target.layerPosition).Magnitude
	local weakspotDistance = (payload.aimPosition - target.weakspotPosition).Magnitude
	if layerDistance > GameConfig.Boss.AimTolerance and weakspotDistance > GameConfig.Boss.AimTolerance then
		return
	end
	if not hasLineOfSight(player, muzzle, target) then
		remotes.Notice:FireClient(player, { code = "Blocked", message = "Line of sight blocked" })
		return
	end

	lastShots[player.UserId] = now
	local isWeakspot = weakspotDistance <= GameConfig.Boss.WeakspotRadius
	local baseDamage = CannonConfig.getDamage(data.cannon.caliber)
	local shellBreaker = CannonConfig.getShellBreakerMultiplier(data.cannon.shellBreaker, target.layerIndex)
	spawnTracer(muzzle, payload.aimPosition, isWeakspot)
	HatchPoolService.recordShot(player, baseDamage, shellBreaker, isWeakspot)
end

local function upgrade(player, payload)
	if not Remotes.validate(payload, Remotes.getDefinition("UpgradeCannon")) then
		return { ok = false, reason = "InvalidPayload" }
	end
	local key = upgradeKeys[payload.upgrade]
	if not key then
		return { ok = false, reason = "UnknownUpgrade" }
	end
	local data = DataManager.getData(player)
	local currentLevel = data.cannon[key]
	local cost = CannonConfig.getUpgradeCost(payload.upgrade, currentLevel)
	if not cost then
		return { ok = false, reason = "MaxLevel" }
	end
	if data.coins < cost then
		return { ok = false, reason = "NotEnoughCoins", cost = cost }
	end
	DataManager.updatePlayer(player, function(current)
		current.coins -= cost
		current.cannon[key] += 1
	end)
	task.spawn(DataManager.savePlayer, player)
	return { ok = true, level = data.cannon[key], cost = cost }
end

function CannonService.init()
	remotes.FireCannon = Remotes.get("FireCannon")
	remotes.UpgradeCannon = Remotes.get("UpgradeCannon")
	remotes.Notice = Remotes.get("Notice")
	remotes.FireCannon.OnServerEvent:Connect(function(player, payload)
		local ok, err = pcall(fire, player, payload)
		if not ok then
			warn("[Cannon] Shot rejected: " .. tostring(err))
		end
	end)
	remotes.UpgradeCannon.OnServerInvoke = function(player, payload)
		local ok, result = pcall(upgrade, player, payload)
		if ok then
			return result
		end
		warn("[Cannon] Upgrade rejected: " .. tostring(result))
		return { ok = false, reason = "Unavailable" }
	end
	Players.PlayerRemoving:Connect(function(player)
		lastShots[player.UserId] = nil
	end)
end

return CannonService

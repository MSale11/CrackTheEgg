local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local EggTiers = require(Shared.EggTiers)
local CannonConfig = require(Shared.CannonConfig)
local HatchMath = require(Shared.HatchMath)
local BossMath = require(Shared.BossMath)
local Remotes = require(Shared.Remotes)
local DataManager = require(script.Parent.DataManager)
local TeamService = require(script.Parent.TeamService)

local HatchPoolService = {}
local pool = {}
local boss = nil
local cycleCounter = 0
local random = Random.new()
local remotes = {}

local function getWorld()
	local world = workspace:FindFirstChild("ColossusHatch-World")
	if not world then
		world = Instance.new("Folder")
		world.Name = "ColossusHatch-World"
		world.Parent = workspace
	end
	return world
end

local function part(parent, name, size, position, color)
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.Position = position
	instance.Color = color
	instance.Anchored = true
	instance.CanCollide = false
	instance.Parent = parent
	return instance
end

local function bossPosition()
	local position = GameConfig.Boss.Position
	return Vector3.new(position.X, position.Y, position.Z)
end

local function getBossModel()
	return getWorld():FindFirstChild("EggBoss")
end

local function updateWeakspotAnchor()
	if not boss then
		return
	end
	local model = getBossModel()
	local layer = boss.layers[boss.currentLayer]
	local layerPart = model and model:FindFirstChild(layer.name)
	if not model or not layerPart then
		return
	end
	local oldAnchor = model:FindFirstChild("Boss_WeakspotAnchor")
	if oldAnchor then
		oldAnchor:Destroy()
	end
	local offset = Vector3.new(layerPart.Size.X * 0.35, layerPart.Size.Y * 0.25, layerPart.Size.Z * 0.45)
	local anchor = part(model, "Boss_WeakspotAnchor", Vector3.new(2, 2, 2), layerPart.Position + offset, Color3.fromRGB(248, 113, 113))
	anchor.Shape = Enum.PartType.Ball
	anchor.Material = Enum.Material.Neon
end

local function createBossVisual()
	local oldModel = getBossModel()
	if oldModel then
		oldModel:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "EggBoss"
	local center = bossPosition()
	local colors = {
		Color3.fromRGB(250, 204, 21),
		Color3.fromRGB(34, 211, 238),
		Color3.fromRGB(168, 85, 247),
		Color3.fromRGB(239, 68, 68),
		Color3.fromRGB(255, 255, 255),
	}
	for index, layer in ipairs(boss.layers) do
		local diameter = 22 - (index - 1) * 2
		local layerPart = part(model, layer.name, Vector3.new(diameter, diameter * 1.25, diameter), center, colors[index])
		layerPart.Shape = Enum.PartType.Ball
		layerPart.Material = Enum.Material.Neon
		layerPart.Transparency = if index == boss.currentLayer then 0.15 else 1
	end
	local core = part(model, "Boss_CorePetAnchor", Vector3.new(1, 1, 1), center, Color3.fromRGB(255, 255, 255))
	core.Transparency = 1
	model.Parent = getWorld()
	updateWeakspotAnchor()
end

local function buildEntries()
	local entries = {}
	for userId, entry in pairs(pool) do
		if entry.connected then
			local egg = EggTiers.getEgg(entry.eggId)
			if egg then
				entry.userId = userId
				entry.tier = egg.Tier
				entry.eligible = entry.damage > 0 or entry.eggId ~= nil
				table.insert(entries, entry)
			end
		end
	end
	return entries
end

local function addFallbackEntries(entries)
	if #entries > 0 then
		return entries
	end
	for _, player in ipairs(Players:GetPlayers()) do
		local userId = player.UserId
		local entry = pool[userId]
		if not entry then
			entry = { damage = 0 }
			pool[userId] = entry
		end
		entry.userId = userId
		entry.player = player
		entry.connected = true
		entry.eggId = GameConfig.FreeFallbackEggId
		entry.tier = EggTiers.getEgg(entry.eggId).Tier
		entry.damage = 0
		entry.eligible = true
		entry.free = true
		table.insert(entries, entry)
	end
	return entries
end

local function consumeEntries(entries)
	for _, entry in ipairs(entries) do
		local player = Players:GetPlayerByUserId(entry.userId)
		if player then
			DataManager.updatePlayer(player, function(data)
				local egg = EggTiers.getEgg(entry.eggId)
				local available = data.eggs[entry.eggId] or 0
				if available > 0 then
					entry.free = false
				end
				if not entry.free and available <= 0 and not egg.Free then
					entry.eggId = GameConfig.FreeFallbackEggId
					entry.free = true
				end
				if not entry.free and not egg.Free then
					data.eggs[entry.eggId] = available - 1
				end
				entry.tier = EggTiers.getEgg(entry.eggId).Tier
				entry.pity = data.pity
				data.submittedEggId = entry.eggId
			end)
		end
	end
end

local function getTargetInfo()
	if not boss or not boss.active then
		return nil
	end
	local model = getBossModel()
	local layer = boss.layers[boss.currentLayer]
	local layerPart = model and model:FindFirstChild(layer.name)
	local weakspot = model and model:FindFirstChild("Boss_WeakspotAnchor")
	if not model or not layerPart or not weakspot then
		return nil
	end
	return {
		model = model,
		layerIndex = boss.currentLayer,
		layerName = layer.name,
		layerPosition = layerPart.Position,
		weakspotPosition = weakspot.Position,
	}
end

function HatchPoolService.getTargetInfo()
	return getTargetInfo()
end

local function getStateForPlayer(player)
	local data = DataManager.getData(player)
	local target = getTargetInfo()
	local layer = boss and boss.layers[boss.currentLayer]
	local poolResult = if boss then HatchMath.calculatePool(boss.participants, GameConfig.Coop) else HatchMath.calculatePool(buildEntries(), GameConfig.Coop)
	return {
		cycleId = boss and boss.cycleId or 0,
		active = boss ~= nil and boss.active,
		tier = boss and boss.tier or GameConfig.Coop.MinTier,
		layer = boss and boss.currentLayer or 0,
		layerCount = boss and #boss.layers or 0,
		hp = layer and layer.hp or 0,
		maxHP = layer and layer.maxHP or 0,
		averageTier = poolResult.averageTier,
		effectiveTier = poolResult.effectiveTier,
		aimPosition = target and target.layerPosition or nil,
		weakspotPosition = target and target.weakspotPosition or nil,
		coins = data.coins,
		shards = data.shards,
		pity = data.pity,
		totalHatches = data.totalHatches,
		caliber = data.cannon.caliber,
		fireRate = data.cannon.fireRate,
		shellBreaker = data.cannon.shellBreaker,
		submittedEggId = data.submittedEggId,
		armorCrackActive = boss ~= nil and os.clock() < boss.armorCrackUntil,
		weakspotMarkActive = boss ~= nil and os.clock() < boss.weakspotMarkUntil,
	}
end

local function broadcastState()
	for _, player in ipairs(Players:GetPlayers()) do
		local ok, state = pcall(getStateForPlayer, player)
		if ok then
			remotes.StateChanged:FireClient(player, state)
		end
	end
end

local function grantReward(player, reward)
	DataManager.updatePlayer(player, function(data)
		data.shards += reward.compensationShards
		data.pity = reward.pityAfter
		data.totalHatches += 1
		data.highestEggTier = math.max(data.highestEggTier, reward.tier)
	end)
	local slot = TeamService.addPet(player, {
		uid = reward.petUid,
		petId = reward.petId,
		rarity = reward.rarity,
		tier = reward.tier,
		variant = reward.variant,
		acquiredAt = reward.acquiredAt,
	})
	reward.slot = slot
	remotes.HatchResult:FireClient(player, reward)
	task.spawn(DataManager.savePlayer, player)
end

local function claimPendingRewards(player)
	local rewards = {}
	DataManager.updatePlayer(player, function(data)
		rewards = data.pendingRewards
		data.pendingRewards = {}
	end)
	for _, reward in ipairs(rewards) do
		grantReward(player, reward)
	end
end

local function finishHatch()
	local finished = boss
	finished.active = false
	local poolResult = HatchMath.calculatePool(finished.participants, GameConfig.Coop)
	local tierConfig = EggTiers.getTier(poolResult.effectiveTier)

	for _, entry in ipairs(finished.participants) do
		entry.eligible = entry.damage > 0 or entry.eggId ~= nil
		if entry.eligible then
			local userId = tostring(entry.userId)
			local player = entry.player
			local pity = entry.pity or 0
			local luckBonus = 0
			if player and entry.connected then
				local data = DataManager.getData(player)
				pity = data.pity
				if data.serverLuckUntil > os.time() then
					luckBonus = 1
				end
			end
			local compensation = poolResult.compensation[userId] or { shards = 0, pity = 0 }
			local rarity = HatchMath.rollRarity(random:NextNumber() * 100, pity, luckBonus, EggTiers.Rarities, GameConfig.Hatch)
			local pityAfter = HatchMath.nextPity(pity, rarity, EggTiers.Rarities, GameConfig.Hatch) + compensation.pity
			local petId = tierConfig.PetIds[random:NextInteger(1, #tierConfig.PetIds)]
			local reward = {
				cycleId = finished.cycleId,
				petUid = HttpService:GenerateGUID(false),
				petId = petId,
				rarity = rarity,
				tier = poolResult.effectiveTier,
				variant = "Normal",
				acquiredAt = os.time(),
				compensationShards = compensation.shards,
				compensationPity = compensation.pity,
				pityAfter = pityAfter,
			}
			if player and entry.connected then
				grantReward(player, reward)
				DataManager.updatePlayer(player, function(data)
					if data.autoRefill and (data.eggs[entry.eggId] or 0) > 0 then
						entry.free = false
						data.submittedEggId = entry.eggId
					end
				end)
			else
				DataManager.queueReward(entry.userId, reward)
			end
		end
	end

	broadcastState()
	task.delay(GameConfig.Boss.HatchCelebrationDuration, function()
		if boss == finished and not finished.active then
			HatchPoolService.startCycle()
		end
	end)
end

local function handleLayerBreak(player)
	local brokenLayer = boss.currentLayer
	local tierConfig = EggTiers.getTier(boss.tier)
	local coinsAwarded = tierConfig.LayerCoinReward
	DataManager.updatePlayer(player, function(data)
		data.coins += coinsAwarded
		data.shards += tierConfig.LayerShardReward
	end)
	local model = getBossModel()
	local layerPart = model and model:FindFirstChild(boss.layers[brokenLayer].name)
	if layerPart then
		layerPart:Destroy()
	end
	remotes.LayerBroken:FireAllClients({
		cycleId = boss.cycleId,
		layer = brokenLayer,
		nextLayer = if brokenLayer < #boss.layers then brokenLayer + 1 else nil,
		coinsAwarded = coinsAwarded,
	})
	task.spawn(DataManager.savePlayer, player)

	if brokenLayer >= #boss.layers then
		finishHatch()
		return
	end

	boss.currentLayer += 1
	boss.armorCrackUntil = os.clock() + GameConfig.Boss.ArmorCrackDuration
	local nextPart = model and model:FindFirstChild(boss.layers[boss.currentLayer].name)
	if nextPart then
		nextPart.Transparency = 0.15
	end
	updateWeakspotAnchor()
	broadcastState()
end

function HatchPoolService.recordShot(player, baseDamage, shellBreakerMultiplier, isWeakspot)
	if not boss or not boss.active then
		return false, 0
	end
	local entry = pool[player.UserId]
	if not entry or not entry.connected then
		return false, 0
	end
	local layer = boss.layers[boss.currentLayer]
	local now = os.clock()
	local damage = baseDamage * shellBreakerMultiplier
	damage *= BossMath.armorCrackMultiplier(now, boss.armorCrackUntil, GameConfig.Boss)
	if isWeakspot then
		damage *= CannonConfig.WeakspotMultiplier
		boss.weakspotMarkUntil = now + GameConfig.Boss.WeakspotMarkDuration
	end
	local remaining, dealt, broken = BossMath.damageLayer(layer.hp, damage)
	layer.hp = remaining
	entry.damage += dealt
	if broken then
		handleLayerBreak(player)
	else
		broadcastState()
	end
	return true, dealt
end

function HatchPoolService.applyReceiptDamage(player, amount)
	return HatchPoolService.recordShot(player, amount, 1, false)
end

function HatchPoolService.startCycle()
	if boss and boss.active then
		return
	end
	local entries = addFallbackEntries(buildEntries())
	if #entries == 0 then
		return
	end
	consumeEntries(entries)
	local poolResult = HatchMath.calculatePool(entries, GameConfig.Coop)
	local tierConfig = EggTiers.getTier(poolResult.effectiveTier)
	local layers, totalHP = BossMath.createLayers(tierConfig.BaseHP, tierConfig.LayerWeights, #entries, GameConfig.Boss)
	cycleCounter += 1
	boss = {
		cycleId = cycleCounter,
		active = true,
		tier = poolResult.effectiveTier,
		layers = layers,
		totalHP = totalHP,
		currentLayer = 1,
		participants = entries,
		armorCrackUntil = 0,
		weakspotMarkUntil = 0,
		startedAt = os.clock(),
	}
	createBossVisual()
	broadcastState()
end

function HatchPoolService.submitEgg(player, payload)
	if not Remotes.validate(payload, Remotes.getDefinition("SubmitEgg")) then
		return { ok = false, reason = "InvalidPayload" }
	end
	local egg = EggTiers.getEgg(payload.eggId)
	if not egg then
		return { ok = false, reason = "UnknownEgg" }
	end
	if boss and boss.active then
		return { ok = false, reason = "CycleActive" }
	end
	local data = DataManager.getData(player)
	if not egg.Free and (data.eggs[payload.eggId] or 0) <= 0 then
		return { ok = false, reason = "MissingEgg" }
	end
	DataManager.updatePlayer(player, function(current)
		current.submittedEggId = payload.eggId
	end)
	local entry = pool[player.UserId]
	if entry then
		entry.eggId = payload.eggId
		entry.tier = egg.Tier
		entry.free = false
		entry.damage = 0
	end
	if not boss or not boss.active then
		HatchPoolService.startCycle()
	end
	return { ok = true }
end

local function handleJoin(player)
	local data = DataManager.loadPlayer(player)
	TeamService.attachPlayer(player)
	local eggId = EggTiers.getEgg(data.submittedEggId) and data.submittedEggId or GameConfig.StarterEggId
	local entry = pool[player.UserId] or { damage = 0 }
	entry.userId = player.UserId
	entry.player = player
	entry.connected = true
	entry.eggId = eggId
	entry.tier = EggTiers.getEgg(eggId).Tier
	entry.eligible = true
	entry.pity = data.pity
	pool[player.UserId] = entry
	claimPendingRewards(player)
	if not boss or not boss.active then
		HatchPoolService.startCycle()
	else
		local participating = false
		for _, participant in ipairs(boss.participants) do
			if participant.userId == entry.userId then
				participating = true
				break
			end
		end
		if not participating then
			table.insert(boss.participants, entry)
		end
		broadcastState()
	end
	remotes.StateChanged:FireClient(player, getStateForPlayer(player))
end

local function handleLeave(player)
	local entry = pool[player.UserId]
	if entry then
		entry.connected = false
		entry.player = nil
	end
	DataManager.releasePlayer(player)
	TeamService.removePlayer(player)
	broadcastState()
end

function HatchPoolService.init()
	remotes.StateChanged = Remotes.get("StateChanged")
	remotes.LayerBroken = Remotes.get("LayerBroken")
	remotes.HatchResult = Remotes.get("HatchResult")
	remotes.SubmitEgg = Remotes.get("SubmitEgg")
	remotes.RequestState = Remotes.get("RequestState")
	remotes.SubmitEgg.OnServerInvoke = function(player, payload)
		local ok, result = pcall(HatchPoolService.submitEgg, player, payload)
		if ok then
			return result
		end
		warn("[HatchPool] Submit rejected: " .. tostring(result))
		return { ok = false, reason = "Unavailable" }
	end
	remotes.RequestState.OnServerInvoke = function(player)
		local ok, result = pcall(getStateForPlayer, player)
		if ok then
			return result
		end
		warn("[HatchPool] State request rejected: " .. tostring(result))
		return nil
	end
	Players.PlayerAdded:Connect(function(player)
		task.spawn(handleJoin, player)
	end)
	Players.PlayerRemoving:Connect(handleLeave)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(handleJoin, player)
	end
end

return HatchPoolService

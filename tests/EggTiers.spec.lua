local EggTiersSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertNear(actual, expected, tolerance)
	if math.abs(actual - expected) > (tolerance or 0.0001) then
		error("Values differ: expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function countKeys(value)
	local count = 0
	for _ in pairs(value) do
		count += 1
	end
	return count
end

function EggTiersSpec.run(EggTiers, GameConfig)
	local tests = {}

	function tests.configurationMapsEightPackEggs()
		local expected = {
			{ id = "BasicEgg", name = "Common", style = "Commun", model = "Oeuf_Commun", mesh = "73698679735087", texture = "72214809550748" },
			{ id = "WaterEgg", name = "Rare", style = "Rare", model = "Oeuf_Rare", mesh = "81102829400200", texture = "111811475711276" },
			{ id = "IceEgg", name = "Ice", style = "Glace", model = "Oeuf_Glace", mesh = "96263780884503", texture = "84178398369471" },
			{ id = "FireEgg", name = "Fire", style = "Epique", model = "Oeuf_Epique", mesh = "108172811148597", texture = "83363892111996" },
			{ id = "MagmaEgg", name = "Magma", style = "Lave", model = "Oeuf_Lave", mesh = "106178745427951", texture = "105625012352465" },
			{ id = "HeartEgg", name = "Legendary", style = "Legendaire", model = "Oeuf_Legendaire", mesh = "117902134351148", texture = "101508288070761" },
			{ id = "StarEgg", name = "Mythic", style = "Mythique", model = "Oeuf_Mythique", mesh = "128538734094841", texture = "110941875621754" },
			{ id = "GalaxyEgg", name = "Galaxy", style = "Galaxie", model = "Oeuf_Galaxie", mesh = "89281756813895", texture = "124760326483215" },
		}
		assertEqual(countKeys(EggTiers.Eggs), 8)
		assertEqual(countKeys(EggTiers.Tiers), 8)
		assertEqual(GameConfig.Coop.MaxTier, 8)
		assertEqual(GameConfig.Version, 9)
		assertEqual(GameConfig.StarterEggId, "BasicEgg")
		assertEqual(GameConfig.StartingEggs, nil)
		assertEqual(GameConfig.FreeFallbackEggId, nil)
		local firstLayerScale = GameConfig.Boss.BaseLayerScale * GameConfig.Boss.VisualMultiplier
		local expectedCenterY = GameConfig.Boss.PlatformPosition.Y + 0.5 + EggTiers.Eggs[GameConfig.StarterEggId].ShellSize[2] / 2 * firstLayerScale
		assertNear(GameConfig.Boss.Position.Y, expectedCenterY, 0.0001)
		for tier, entry in ipairs(expected) do
			local tierConfig = EggTiers.getTier(tier)
			local egg = EggTiers.getEgg(entry.id)
			assertEqual(tierConfig.EggId, entry.id)
			assertEqual(egg.Id, entry.id)
			assertEqual(egg.Tier, tier)
			assertEqual(egg.DisplayName, entry.name)
			assertEqual(egg.Style, entry.style)
			assertEqual(egg.ModelName, entry.model)
			assertEqual(egg.MeshId, "rbxassetid://" .. entry.mesh)
			assertEqual(egg.TextureId, "rbxassetid://" .. entry.texture)
			assertEqual(#egg.ShellSize, 3)
			local expectedWidth = if tier == 6 or tier == 7 then 2.5559518 else 2.5559523
			assertNear(egg.ShellSize[1], expectedWidth, 0.0000001)
			assertNear(egg.ShellSize[2], 3.2999997, 0.0000001)
			assertNear(egg.ShellSize[3], 2.5559518, 0.0000001)
			local outerScale = GameConfig.Boss.BaseLayerScale + (tier - 1) * GameConfig.Boss.LayerScaleStep
			local outerWidth = egg.ShellSize[1] * outerScale * GameConfig.Boss.VisualMultiplier
			assert(outerWidth <= GameConfig.Boss.PlatformRadius * 2)
		end
		assertEqual(EggTiers.Tiers[9], nil)
	end

	function tests.layerWeightsAndRewardsAreValid()
		local expectedHP = { 240, 600, 1500, 3600, 8000, 16000, 32000, 64000 }
		local expectedCoinTotals = { 120, 270, 720, 1800, 3750, 7500, 15000, 30000 }
		local expectedShardTotals = { 0, 3, 8, 20, 40, 80, 160, 320 }
		local expectedLayers = { 3, 4, 5, 6, 7, 8, 9, 10 }
		for tier = 1, 8 do
			local config = EggTiers.getTier(tier)
			local layerCount = expectedLayers[tier]
			local denominator = layerCount * (layerCount + 1) / 2
			local weightSum = 0
			local coinTotal = 0
			local shardTotal = 0
			assertEqual(#config.LayerWeights, layerCount)
			assertEqual(#config.LayerCoinRewards, layerCount)
			assertEqual(#config.LayerShardRewards, layerCount)
			assertEqual(config.BaseHP, expectedHP[tier])
			for index, weight in ipairs(config.LayerWeights) do
				assertNear(weight, index / denominator)
				weightSum += weight
				local coins = config.LayerCoinRewards[index]
				local shards = config.LayerShardRewards[index]
				assert(coins > 0 and coins % 1 == 0)
				assert(shards >= 0 and shards % 1 == 0)
				if index > 1 then
					assert(weight > config.LayerWeights[index - 1])
					assert(coins > config.LayerCoinRewards[index - 1])
					assert(shards >= config.LayerShardRewards[index - 1])
				end
				coinTotal += coins
				shardTotal += shards
			end
			assertNear(weightSum, 1)
			assertEqual(coinTotal, expectedCoinTotals[tier])
			assertEqual(shardTotal, expectedShardTotals[tier])
			if shardTotal > 0 then
				assert(config.LayerShardRewards[layerCount] > config.LayerShardRewards[layerCount - 1])
			end
		end
		local first = EggTiers.getTier(1)
		assertEqual(first.LayerCoinRewards[1], 20)
		assertEqual(first.LayerCoinRewards[2], 40)
		assertEqual(first.LayerCoinRewards[3], 60)
	end

	function tests.dropTablesUseActiveAnimals()
		for tier = 1, 8 do
			local config = EggTiers.getTier(tier)
			assert(#config.PetIds > 0)
			for _, petId in ipairs(config.PetIds) do
				local definition = EggTiers.Pets[petId]
				assert(definition ~= nil, "Unknown drop pet " .. tostring(petId))
				assert(not definition.Legacy, "Legacy pet in active drop pool " .. tostring(petId))
				assertEqual(definition.MinTier, tier, "Pet assigned to wrong size tier " .. tostring(petId))
			end
		end
	end

	function tests.legacyPetCatalogRemainsAvailable()
		local legacyCount = 0
		local animalCount = 0
		for _, definition in pairs(EggTiers.Pets) do
			if definition.Legacy then
				legacyCount += 1
			else
				animalCount += 1
			end
		end
		assertEqual(countKeys(EggTiers.Pets), 53)
		assertEqual(legacyCount, 11)
		assertEqual(animalCount, 42)
		assertEqual(EggTiers.Pets.StarterPup.BaseDPS, 2)
		assertEqual(EggTiers.Pets.StarterPup.AttackInterval, 1)
		assertEqual(EggTiers.Pets.ColossusWhelp.BaseDPS, 50)
		assertEqual(EggTiers.Pets.ColossusWhelp.MinTier, 5)
		assertEqual(EggTiers.LegacyEggIds, nil)
		assertEqual(EggTiers.migrateSaveData, nil)
	end

	return tests
end

return EggTiersSpec

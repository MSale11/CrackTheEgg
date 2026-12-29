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
			{ id = "BasicEgg", name = "Commun", style = "Commun", model = "Oeuf_Commun", mesh = "73698679735087", texture = "72214809550748" },
			{ id = "WaterEgg", name = "Rare", style = "Rare", model = "Oeuf_Rare", mesh = "81102829400200", texture = "111811475711276" },
			{ id = "IceEgg", name = "Glace", style = "Glace", model = "Oeuf_Glace", mesh = "96263780884503", texture = "84178398369471" },
			{ id = "FireEgg", name = "Epique", style = "Epique", model = "Oeuf_Epique", mesh = "108172811148597", texture = "83363892111996" },
			{ id = "MagmaEgg", name = "Lave", style = "Lave", model = "Oeuf_Lave", mesh = "106178745427951", texture = "105625012352465" },
			{ id = "HeartEgg", name = "Legendaire", style = "Legendaire", model = "Oeuf_Legendaire", mesh = "117902134351148", texture = "101508288070761" },
			{ id = "StarEgg", name = "Mythique", style = "Mythique", model = "Oeuf_Mythique", mesh = "128538734094841", texture = "110941875621754" },
			{ id = "GalaxyEgg", name = "Galaxie", style = "Galaxie", model = "Oeuf_Galaxie", mesh = "89281756813895", texture = "124760326483215" },
		}
		assertEqual(countKeys(EggTiers.Eggs), 8)
		assertEqual(countKeys(EggTiers.Tiers), 8)
		assertEqual(GameConfig.Coop.MaxTier, 8)
		assertEqual(GameConfig.Version, 7)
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
		end
		assertEqual(EggTiers.Tiers[9], nil)
	end

	function tests.layerWeightsAndRewardsAreValid()
		local expectedHP = { 240, 600, 1500, 3600, 8000, 16000, 32000, 64000 }
		local expectedCoins = { 40, 90, 180, 360, 750, 1500, 3000, 6000 }
		local expectedShards = { 0, 1, 2, 4, 8, 16, 32, 64 }
		local expectedLayers = { 3, 3, 4, 5, 5, 5, 5, 5 }
		for tier = 1, 8 do
			local config = EggTiers.getTier(tier)
			local sum = 0
			for _, weight in ipairs(config.LayerWeights) do
				assert(weight > 0)
				sum += weight
			end
			assertNear(sum, 1)
			assertEqual(#config.LayerWeights, expectedLayers[tier])
			assertEqual(config.BaseHP, expectedHP[tier])
			assertEqual(config.LayerCoinReward, expectedCoins[tier])
			assertEqual(config.LayerShardReward, expectedShards[tier])
		end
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

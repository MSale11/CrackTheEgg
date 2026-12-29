local AnimalCatalogSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertAssetId(value)
	assert(type(value) == "string" and string.match(value, "^rbxassetid://%d+$"), "Invalid asset ID " .. tostring(value))
end

local function volume(definition)
	return definition.Size[1] * definition.Size[2] * definition.Size[3]
end

function AnimalCatalogSpec.run(EggTiers, AnimalVariants)
	local tests = {}

	function tests.catalogContainsFortyTwoAnimalsAndElevenLegacyPets()
		local animals = 0
		local legacy = 0
		for _, definition in pairs(EggTiers.Pets) do
			if definition.Legacy then
				legacy += 1
			else
				animals += 1
			end
		end
		assertEqual(animals, 42)
		assertEqual(legacy, 11)
	end

	function tests.lootPoolsCoverEveryAnimalExactlyOnce()
		local seen = {}
		for tier = 1, 8 do
			local config = EggTiers.getTier(tier)
			assertEqual(#config.PetIds, if tier < 8 then 5 else 7)
			for _, petId in ipairs(config.PetIds) do
				assert(not seen[petId], "Duplicate drop pet " .. petId)
				seen[petId] = true
				local definition = EggTiers.Pets[petId]
				assert(definition and not definition.Legacy, "Invalid active drop pet " .. petId)
				assertEqual(definition.MinTier, tier)
			end
		end
		for petId, definition in pairs(EggTiers.Pets) do
			if not definition.Legacy then
				assert(seen[petId], "Animal missing from drop pools " .. petId)
			end
		end
	end

	function tests.lootPoolsFollowExportSizeOrder()
		local previousVolume = 0
		for tier = 1, 8 do
			for _, petId in ipairs(EggTiers.getTier(tier).PetIds) do
				local currentVolume = volume(EggTiers.Pets[petId])
				assert(currentVolume > previousVolume, "Size order violated at " .. petId)
				previousVolume = currentVolume
			end
		end
		assertEqual(EggTiers.getTier(1).PetIds[1], "Hamster")
		assertEqual(EggTiers.getTier(8).PetIds[7], "Triceratops")
	end

	function tests.animalStatsIncreaseBySizeTier()
		local expectedIntervals = { 0.65, 0.70, 0.75, 0.85, 0.95, 1.05, 1.20, 1.35 }
		local previousMaximum = 0
		for tier = 1, 8 do
			local minimum = math.huge
			local maximum = 0
			for _, petId in ipairs(EggTiers.getTier(tier).PetIds) do
				local definition = EggTiers.Pets[petId]
				minimum = math.min(minimum, definition.BaseDPS)
				maximum = math.max(maximum, definition.BaseDPS)
				assertEqual(definition.AttackInterval, expectedIntervals[tier])
				assert(definition.Element ~= nil and definition.Element ~= "")
			end
			assert(minimum > previousMaximum, "DPS range overlaps at tier " .. tostring(tier))
			previousMaximum = maximum
		end
	end

	function tests.variantProgressionIsIndependentFromRarity()
		assertEqual(EggTiers.normalizeVariant("Bunny", "Base"), "Base")
		assertEqual(EggTiers.getNextVariant("Bunny", "Base"), "Gold")
		assertEqual(EggTiers.getNextVariant("Bunny", "Gold"), "Diamond")
		assertEqual(EggTiers.getNextVariant("Bunny", "Diamond"), "Rainbow")
		assertEqual(EggTiers.getNextVariant("Bunny", "Rainbow"), nil)
		assertEqual(EggTiers.normalizeVariant("Hamster", "Base"), "Base")
		assertEqual(EggTiers.getNextVariant("Hamster", "Base"), "Gold")
		assertEqual(EggTiers.getNextVariant("Crab", "Gold"), "Diamond")
		assertEqual(EggTiers.normalizeVariant("Snail", "Rainbow"), "Diamond")
		assertEqual(EggTiers.getNextVariant("Snail", "Diamond"), nil)
		assertEqual(EggTiers.normalizeVariant("StarterPup", "Normal"), "Base")
	end

	function tests.gameplayAvailabilityMatchesRealAndProceduralVariants()
		for petId, definition in pairs(EggTiers.Pets) do
			if not definition.Legacy then
				for _, variant in ipairs(EggTiers.VariantOrder) do
					local gameplayAvailable = definition.Variants[variant] == true
					local asset = AnimalVariants.get(petId, variant)
					assertEqual(asset ~= nil, gameplayAvailable, "Variant availability " .. petId .. "/" .. variant)
					if asset and asset.Procedural then
						assertEqual(definition.ProceduralVariants[variant], true, "Procedural flag " .. petId)
						assertEqual(asset.Source, "Diamond")
						assertEqual(asset.Donor, AnimalVariants.ProceduralDonors[petId])
					end
				end
			end
		end
		assertEqual(AnimalVariants.get("Hamster", "Diamond").Procedural, false)
		assertEqual(AnimalVariants.get("Crab", "Diamond").Procedural, false)
		assertEqual(AnimalVariants.get("Hamster", "Base").Procedural, true)
		assertEqual(AnimalVariants.get("Crab", "Rainbow").Procedural, true)
		assertEqual(AnimalVariants.get("Snail", "Rainbow"), nil)
	end

	function tests.animalAssetReferencesAreComplete()
		for petId, definition in pairs(EggTiers.Pets) do
			if not definition.Legacy then
				for _, variant in ipairs(EggTiers.VariantOrder) do
					local asset = AnimalVariants.get(petId, variant)
					if asset then
						assert(type(asset.SourceScale) == "number" and asset.SourceScale > 0, "SourceScale " .. petId .. "/" .. variant)
						if asset.Procedural then
							assertEqual(asset.SourceScale, AnimalVariants.get(petId, "Diamond").SourceScale, "Procedural SourceScale " .. petId)
						end
						assertAssetId(asset.MeshId)
						assertAssetId(asset.ColorMap)
						assertAssetId(asset.RoughnessMap)
						assertAssetId(asset.TexturePack)
						assertEqual(#asset.Size, 3)
						for _, axis in ipairs(asset.Size) do
							assert(axis > 0)
						end
						assert(type(asset.ParticleCount) == "number" and asset.ParticleCount >= 0)
						assert(type(asset.PointLightCount) == "number" and asset.PointLightCount >= 0)
					end
				end
			end
		end
	end

	function tests.originalTemplateCountsAndVfxArePreserved()
		local models = 0
		local particles = 0
		local enabled = 0
		local lights = 0
		for _, variants in pairs(AnimalVariants.Variants) do
			for _, asset in pairs(variants) do
				if not asset.Procedural then
					models += 1
					particles += asset.ParticleCount
					enabled += asset.EnabledParticleCount
					lights += asset.PointLightCount
				end
			end
		end
		assertEqual(models, 161)
		assertEqual(particles, 771)
		assertEqual(enabled, 692)
		assertEqual(lights, 117)
		assertEqual(AnimalVariants.SourceModelCounts.Base, 40)
		assertEqual(AnimalVariants.SourceModelCounts.Gold, 40)
		assertEqual(AnimalVariants.SourceModelCounts.Diamond, 42)
		assertEqual(AnimalVariants.SourceModelCounts.Rainbow, 39)
	end

	function tests.legacyVariantsMigrateInventoryAndPendingRewardsIdempotently()
		local data = {
			pets = {
				{ petId = "Bunny", variant = "Normal" },
				{ petId = "Bunny", variant = "Shiny" },
				{ petId = "Bunny", variant = "Void" },
				{ petId = "Snail", variant = "Rainbow" },
				{ petId = "UnknownFuturePet", variant = "Void" },
			},
			pendingRewards = {
				{ petId = "Hamster", variant = "Normal" },
				{ petId = "Crab", variant = "Shiny" },
				{ petId = "Bunny", variant = "Void" },
			},
		}
		EggTiers.migratePetVariants(data)
		assertEqual(data.pets[1].variant, "Base")
		assertEqual(data.pets[2].variant, "Gold")
		assertEqual(data.pets[3].variant, "Diamond")
		assertEqual(data.pets[4].variant, "Diamond")
		assertEqual(data.pets[5].variant, "Void")
		assertEqual(data.pendingRewards[1].variant, "Base")
		assertEqual(data.pendingRewards[2].variant, "Gold")
		assertEqual(data.pendingRewards[3].variant, "Diamond")
		local snapshot = data.pets[1].variant .. data.pendingRewards[1].variant
		EggTiers.migratePetVariants(data)
		assertEqual(data.pets[1].variant .. data.pendingRewards[1].variant, snapshot)
	end

	return tests
end

return AnimalCatalogSpec

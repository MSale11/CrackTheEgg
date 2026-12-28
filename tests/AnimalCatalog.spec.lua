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

function AnimalCatalogSpec.run(EggTiers)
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

	function tests.raritySelectsModelVariantWithFallbacks()
		assertEqual(EggTiers.getModelVariant("Bunny", "Common"), "Base")
		assertEqual(EggTiers.getModelVariant("Bunny", "Rare"), "Gold")
		assertEqual(EggTiers.getModelVariant("Bunny", "Epic"), "Gold")
		assertEqual(EggTiers.getModelVariant("Bunny", "Legendary"), "Diamond")
		assertEqual(EggTiers.getModelVariant("Bunny", "Mythic"), "Rainbow")
		assertEqual(EggTiers.getModelVariant("Bunny", "Godly"), "Rainbow")
		assertEqual(EggTiers.getModelVariant("Hamster", "Common"), "Diamond")
		assertEqual(EggTiers.getModelVariant("Hamster", "Godly"), "Diamond")
		assertEqual(EggTiers.getModelVariant("Crab", "Rare"), "Diamond")
		assertEqual(EggTiers.getModelVariant("Snail", "Mythic"), "Base")
		assertEqual(EggTiers.getModelVariant("StarterPup", "Common"), nil)
	end

	function tests.exportVariantAvailabilityMatchesCatalog()
		for petId, definition in pairs(EggTiers.Pets) do
			if not definition.Legacy then
				local expectedBase = petId ~= "Hamster" and petId ~= "Crab"
				local expectedRainbow = expectedBase and petId ~= "Snail"
				assertEqual(definition.Variants.Base == true, expectedBase, "Base availability " .. petId)
				assertEqual(definition.Variants.Gold == true, expectedBase, "Gold availability " .. petId)
				assertEqual(definition.Variants.Diamond == true, true, "Diamond availability " .. petId)
				assertEqual(definition.Variants.Rainbow == true, expectedRainbow, "Rainbow availability " .. petId)
			end
		end
	end

	function tests.animalAssetReferencesAreComplete()
		for petId, definition in pairs(EggTiers.Pets) do
			if not definition.Legacy then
				assertAssetId(definition.MeshId)
				assertEqual(#definition.Size, 3)
				for _, axis in ipairs(definition.Size) do
					assert(axis > 0)
				end
				assertAssetId(definition.SpecialColorMap)
				assertAssetId(definition.SpecialRoughnessMap)
				assertAssetId(definition.SpecialTexturePack)
				if definition.Variants.Base then
					assertAssetId(definition.BaseColorMap)
					assertAssetId(definition.BaseRoughnessMap)
					assertAssetId(definition.BaseTexturePack)
				end
			end
		end
	end

	return tests
end

return AnimalCatalogSpec

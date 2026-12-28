local EggTiers = {
	Tiers = {
		[1] = {
			EggId = "BasicEgg",
			BaseHP = 240,
			LayerWeights = { 0.25, 0.35, 0.40 },
			LayerCoinReward = 40,
			LayerShardReward = 0,
			PetIds = { "StarterPup", "EmberPup", "FrostPup", "VoltPup", "CrownPup", "VoidPup" },
		},
		[2] = {
			EggId = "WaterEgg",
			BaseHP = 600,
			LayerWeights = { 0.20, 0.30, 0.50 },
			LayerCoinReward = 90,
			LayerShardReward = 1,
			PetIds = { "StarterPup", "EmberPup", "FrostPup", "VoltPup", "ShellGuard", "CrownPup", "VoidPup" },
		},
		[3] = {
			EggId = "IceEgg",
			BaseHP = 1500,
			LayerWeights = { 0.20, 0.25, 0.25, 0.30 },
			LayerCoinReward = 180,
			LayerShardReward = 2,
			PetIds = { "EmberPup", "FrostPup", "VoltPup", "ShellGuard", "StormFox", "CrownPup", "VoidPup" },
		},
		[4] = {
			EggId = "FireEgg",
			BaseHP = 3600,
			LayerWeights = { 0.15, 0.20, 0.25, 0.20, 0.20 },
			LayerCoinReward = 360,
			LayerShardReward = 4,
			PetIds = { "ShellGuard", "StormFox", "ObsidianTortoise", "CrownPup", "VoidPup", "AstralDragon" },
		},
		[5] = {
			EggId = "MagmaEgg",
			BaseHP = 8000,
			LayerWeights = { 0.15, 0.20, 0.20, 0.20, 0.25 },
			LayerCoinReward = 750,
			LayerShardReward = 8,
			PetIds = { "StormFox", "ObsidianTortoise", "CrownPup", "VoidPup", "AstralDragon", "ColossusWhelp" },
		},
		[6] = {
			EggId = "HeartEgg",
			BaseHP = 16000,
			LayerWeights = { 0.12, 0.18, 0.20, 0.22, 0.28 },
			LayerCoinReward = 1500,
			LayerShardReward = 16,
			PetIds = { "ShellGuard", "StormFox", "ObsidianTortoise", "CrownPup", "VoidPup", "AstralDragon", "ColossusWhelp" },
		},
		[7] = {
			EggId = "StarEgg",
			BaseHP = 32000,
			LayerWeights = { 0.10, 0.16, 0.20, 0.24, 0.30 },
			LayerCoinReward = 3000,
			LayerShardReward = 32,
			PetIds = { "StormFox", "ObsidianTortoise", "VoidPup", "AstralDragon", "ColossusWhelp" },
		},
		[8] = {
			EggId = "GalaxyEgg",
			BaseHP = 64000,
			LayerWeights = { 0.08, 0.14, 0.20, 0.26, 0.32 },
			LayerCoinReward = 6000,
			LayerShardReward = 64,
			PetIds = { "ObsidianTortoise", "VoidPup", "AstralDragon", "ColossusWhelp" },
		},
	},

	Eggs = {
		BasicEgg = { Id = "BasicEgg", Tier = 1, DisplayName = "Basic / Spotted Egg", Style = "Basic", Free = false },
		WaterEgg = { Id = "WaterEgg", Tier = 2, DisplayName = "Water / Wave Egg", Style = "Water", Free = false },
		IceEgg = { Id = "IceEgg", Tier = 3, DisplayName = "Ice / Snow Egg", Style = "Ice", Free = false },
		FireEgg = { Id = "FireEgg", Tier = 4, DisplayName = "Fire / Flame Egg", Style = "Fire", Free = false },
		MagmaEgg = { Id = "MagmaEgg", Tier = 5, DisplayName = "Magma / Lava Egg", Style = "Magma", Free = false },
		HeartEgg = { Id = "HeartEgg", Tier = 6, DisplayName = "Heart Egg", Style = "Heart", Free = false },
		StarEgg = { Id = "StarEgg", Tier = 7, DisplayName = "Star Egg", Style = "Star", Free = false },
		GalaxyEgg = { Id = "GalaxyEgg", Tier = 8, DisplayName = "Galaxy / Space Egg", Style = "Galaxy", Free = false },
	},

	LegacyEggIds = {
		CommonEgg = "BasicEgg",
		RareEgg = "WaterEgg",
		EpicEgg = "IceEgg",
		LegendaryEgg = "FireEgg",
		MythicEgg = "MagmaEgg",
	},

	Pets = {
		StarterPup = { DisplayName = "Starter Pup", Element = "Neutral", BaseDPS = 2, AttackInterval = 1.0, MinTier = 1 },
		EmberPup = { DisplayName = "Ember Pup", Element = "Pyro", BaseDPS = 3, AttackInterval = 0.9, MinTier = 1 },
		FrostPup = { DisplayName = "Frost Pup", Element = "Cryo", BaseDPS = 3, AttackInterval = 1.1, MinTier = 1 },
		VoltPup = { DisplayName = "Volt Pup", Element = "Volt", BaseDPS = 3, AttackInterval = 0.75, MinTier = 1 },
		ShellGuard = { DisplayName = "Shell Guard", Element = "Neutral", BaseDPS = 6, AttackInterval = 1.4, MinTier = 2 },
		StormFox = { DisplayName = "Storm Fox", Element = "Volt", BaseDPS = 10, AttackInterval = 0.65, MinTier = 3 },
		ObsidianTortoise = { DisplayName = "Obsidian Tortoise", Element = "Void", BaseDPS = 16, AttackInterval = 1.5, MinTier = 4 },
		CrownPup = { DisplayName = "Crown Pup", Element = "Neutral", BaseDPS = 8, AttackInterval = 1.0, MinTier = 1 },
		VoidPup = { DisplayName = "Void Pup", Element = "Void", BaseDPS = 12, AttackInterval = 0.9, MinTier = 1 },
		AstralDragon = { DisplayName = "Astral Dragon", Element = "Pyro", BaseDPS = 28, AttackInterval = 0.8, MinTier = 4 },
		ColossusWhelp = { DisplayName = "Colossus Whelp", Element = "Void", BaseDPS = 50, AttackInterval = 1.0, MinTier = 5 },
	},

	Rarities = {
		{ Id = "Common", Weight = 60 },
		{ Id = "Rare", Weight = 25 },
		{ Id = "Epic", Weight = 10 },
		{ Id = "Legendary", Weight = 4 },
		{ Id = "Mythic", Weight = 0.9 },
		{ Id = "Godly", Weight = 0.1 },
	},
}

function EggTiers.getTier(tier)
	return assert(EggTiers.Tiers[tier], "Unknown egg tier: " .. tostring(tier))
end

function EggTiers.getEgg(eggId)
	return EggTiers.Eggs[eggId]
end

function EggTiers.getPet(petId)
	return assert(EggTiers.Pets[petId], "Unknown pet: " .. tostring(petId))
end

function EggTiers.getRarity(rarityId)
	for _, rarity in ipairs(EggTiers.Rarities) do
		if rarity.Id == rarityId then
			return rarity
		end
	end
	return nil
end

function EggTiers.getRarityRank(rarityId)
	for index, rarity in ipairs(EggTiers.Rarities) do
		if rarity.Id == rarityId then
			return index
		end
	end
	return 0
end

function EggTiers.migrateEggId(eggId)
	return EggTiers.LegacyEggIds[eggId] or eggId
end

function EggTiers.migrateSaveData(data, fallbackEggId)
	if type(data) ~= "table" then
		return data
	end
	if type(data.eggs) == "table" then
		for legacyId, currentId in pairs(EggTiers.LegacyEggIds) do
			local legacyValue = data.eggs[legacyId]
			if legacyValue ~= nil then
				local legacyCount = math.max(0, tonumber(legacyValue) or 0)
				data.eggs[currentId] = math.max(0, tonumber(data.eggs[currentId]) or 0) + legacyCount
				data.eggs[legacyId] = nil
			end
		end
		for eggId, count in pairs(data.eggs) do
			if EggTiers.Eggs[eggId] then
				data.eggs[eggId] = math.max(0, tonumber(count) or 0)
			end
		end
	end
	data.submittedEggId = EggTiers.migrateEggId(data.submittedEggId)
	if not EggTiers.getEgg(data.submittedEggId) then
		data.submittedEggId = fallbackEggId
	end
	return data
end

return EggTiers

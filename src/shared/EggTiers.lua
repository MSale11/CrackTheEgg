local EggTiers = {
	Tiers = {
		[1] = {
			BaseHP = 240,
			LayerWeights = { 0.25, 0.35, 0.40 },
			LayerCoinReward = 40,
			LayerShardReward = 0,
			PetIds = { "StarterPup", "EmberPup", "FrostPup", "VoltPup", "CrownPup", "VoidPup" },
		},
		[2] = {
			BaseHP = 600,
			LayerWeights = { 0.20, 0.30, 0.50 },
			LayerCoinReward = 90,
			LayerShardReward = 1,
			PetIds = { "StarterPup", "EmberPup", "FrostPup", "VoltPup", "ShellGuard", "CrownPup", "VoidPup" },
		},
		[3] = {
			BaseHP = 1500,
			LayerWeights = { 0.20, 0.25, 0.25, 0.30 },
			LayerCoinReward = 180,
			LayerShardReward = 2,
			PetIds = { "EmberPup", "FrostPup", "VoltPup", "ShellGuard", "StormFox", "CrownPup", "VoidPup" },
		},
		[4] = {
			BaseHP = 3600,
			LayerWeights = { 0.15, 0.20, 0.25, 0.20, 0.20 },
			LayerCoinReward = 360,
			LayerShardReward = 4,
			PetIds = { "ShellGuard", "StormFox", "ObsidianTortoise", "CrownPup", "VoidPup", "AstralDragon" },
		},
		[5] = {
			BaseHP = 8000,
			LayerWeights = { 0.15, 0.20, 0.20, 0.20, 0.25 },
			LayerCoinReward = 750,
			LayerShardReward = 8,
			PetIds = { "StormFox", "ObsidianTortoise", "CrownPup", "VoidPup", "AstralDragon", "ColossusWhelp" },
		},
	},

	Eggs = {
		CommonEgg = { Tier = 1, DisplayName = "Common Egg", Free = false },
		RareEgg = { Tier = 2, DisplayName = "Rare Egg", Free = false },
		EpicEgg = { Tier = 3, DisplayName = "Epic Egg", Free = false },
		LegendaryEgg = { Tier = 4, DisplayName = "Legendary Egg", Free = false },
		MythicEgg = { Tier = 5, DisplayName = "Mythic Egg", Free = false },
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

return EggTiers

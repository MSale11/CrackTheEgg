local FusionMath = {}

local function failure(reason)
  return { ok = false, reason = reason }
end

local function rarityRank(definitions, rarity)
  for index, entry in ipairs(definitions.Rarities or {}) do
    if entry.Id == rarity then
      return index
    end
  end
  return 0
end

function FusionMath.getRequiredCount(config, variant)
  local fusionConfig = config.Hatch.Fusion
  local count = if variant == "Base" or variant == "Normal"
    then fusionConfig.BaseToGoldCount
    elseif variant == "Gold" or variant == "Shiny" then fusionConfig.GoldToDiamondCount
    elseif variant == "Diamond" or variant == "Void" then fusionConfig.DiamondToRainbowCount
    else nil
  if type(count) ~= "number" or count < 1 or count % 1 ~= 0 then
    return nil
  end
  return count
end

function FusionMath.evaluateFusion(data, petUids, definitions, config, now, newUid, traitDefinitions)
  if
    type(data) ~= "table"
    or type(data.pets) ~= "table"
    or type(petUids) ~= "table"
    or type(definitions) ~= "table"
    or type(definitions.Pets) ~= "table"
    or type(config) ~= "table"
    or type(traitDefinitions) ~= "table"
    or type(traitDefinitions.Traits) ~= "table"
  then
    return failure("InvalidPayload")
  end
  if type(now) ~= "number" or type(newUid) ~= "string" or newUid == "" then
    return failure("InvalidResult")
  end
  local uids = {}
  local seen = {}
  for _, uid in ipairs(petUids) do
    if type(uid) ~= "string" or uid == "" or seen[uid] then
      return failure("InvalidPetUids")
    end
    seen[uid] = true
    table.insert(uids, uid)
  end
  if #uids == 0 then
    return failure("InvalidCount")
  end
  table.sort(uids)
  local owned = {}
  for _, pet in ipairs(data.pets) do
    if type(pet) ~= "table" or type(pet.uid) ~= "string" or owned[pet.uid] then
      return failure("DuplicatePetUid")
    end
    owned[pet.uid] = pet
  end
  if owned[newUid] then
    return failure("UidConflict")
  end
  local selected = {}
  for _, uid in ipairs(uids) do
    local pet = owned[uid]
    if not pet then
      return failure("UnknownPet")
    end
    table.insert(selected, pet)
  end
  local first = selected[1]
  local petId = first.petId
  if not definitions.Pets[petId] then
    return failure("UnknownPet")
  end
  local trait = first.trait
  if trait ~= nil and not traitDefinitions.Traits[trait] then
    return failure("InvalidTrait")
  end
  local variant = definitions.normalizeVariant(petId, first.variant)
  local nextVariant = definitions.getNextVariant(petId, variant)
  local expectedCount = FusionMath.getRequiredCount(config, variant)
  if not nextVariant or not expectedCount then
    return failure("MaxVariant")
  end
  if #selected ~= expectedCount then
    return failure("InvalidCount")
  end
  local equipped = {}
  if type(data.slots) == "table" and type(data.slots.equipped) == "table" then
    for _, uid in pairs(data.slots.equipped) do
      equipped[uid] = true
    end
  end
  local highestTier = 0
  local lowestRarityRank = math.huge
  local resultRarity = first.rarity or "Common"
  local traitsMatch = true
  for _, pet in ipairs(selected) do
    if pet.trait ~= nil and not traitDefinitions.Traits[pet.trait] then
      return failure("InvalidTrait")
    end
    if pet.trait ~= trait then
      traitsMatch = false
    end
    if pet.petId ~= petId or definitions.normalizeVariant(pet.petId, pet.variant) ~= variant then
      return failure("MixedPets")
    end
    if equipped[pet.uid] then
      return failure("PetEquipped")
    end
    local tier = math.clamp(math.floor(tonumber(pet.tier) or 1), 1, config.Coop.MaxTier)
    highestTier = math.max(highestTier, tier)
    local rarity = pet.rarity or "Common"
    local rank = rarityRank(definitions, rarity)
    if rank <= 0 then
      return failure("InvalidRarity")
    end
    if rank < lowestRarityRank then
      lowestRarityRank = rank
      resultRarity = rarity
    end
  end
  return {
    ok = true,
    consumedUids = uids,
    result = {
      uid = newUid,
      petId = petId,
      rarity = resultRarity,
      tier = highestTier,
      variant = nextVariant,
      trait = if traitsMatch then trait else nil,
      acquiredAt = now,
    },
  }
end

local function isValidAutoFillTrait(traitDefinitions, trait)
  return trait == nil or (type(trait) == "string" and traitDefinitions.Traits[trait] ~= nil)
end

function FusionMath.findAutoFillUids(pets, definitions, config, traitDefinitions)
  if
    type(pets) ~= "table"
    or type(definitions) ~= "table"
    or type(definitions.Pets) ~= "table"
    or type(config) ~= "table"
    or type(config.Hatch) ~= "table"
    or type(config.Hatch.Fusion) ~= "table"
    or type(traitDefinitions) ~= "table"
    or type(traitDefinitions.Traits) ~= "table"
  then
    return nil
  end
  local seen = {}
  for _, pet in ipairs(pets) do
    if type(pet) ~= "table" or type(pet.uid) ~= "string" or pet.uid == "" or seen[pet.uid] then
      return nil
    end
    seen[pet.uid] = true
  end
  local groups = {}
  for _, pet in ipairs(pets) do
    if pet.slotIndex == nil and type(pet.petId) == "string" and definitions.Pets[pet.petId] then
      local variant = definitions.normalizeVariant(pet.petId, pet.variant)
      local required = FusionMath.getRequiredCount(config, variant)
      local rarity = pet.rarity or "Common"
      if
        required
        and definitions.getNextVariant(pet.petId, variant)
        and rarityRank(definitions, rarity) > 0
        and isValidAutoFillTrait(traitDefinitions, pet.trait)
      then
        local traitKey = ""
        local petGroups = groups[pet.petId]
        if not petGroups then
          petGroups = {}
          groups[pet.petId] = petGroups
        end
        local variantGroups = petGroups[variant]
        if not variantGroups then
          variantGroups = {}
          petGroups[variant] = variantGroups
        end
        local group = variantGroups[traitKey]
        if not group then
          group = { uids = {} }
          variantGroups[traitKey] = group
        end
        table.insert(group.uids, pet.uid)
        if #group.uids == required then
          return group.uids
        end
      end
    end
  end
  return nil
end

function FusionMath.applyFusion(data, evaluation)
  if type(data) ~= "table" or type(data.pets) ~= "table" or type(evaluation) ~= "table" or evaluation.ok ~= true then
    return false
  end
  if type(evaluation.consumedUids) ~= "table" or type(evaluation.result) ~= "table" then
    return false
  end
  local consumed = {}
  for _, uid in ipairs(evaluation.consumedUids) do
    consumed[uid] = true
  end
  local remaining = {}
  for _, pet in ipairs(data.pets) do
    if type(pet) == "table" and not consumed[pet.uid] then
      table.insert(remaining, pet)
    end
  end
  if #remaining ~= #data.pets - #evaluation.consumedUids then
    return false
  end
  table.insert(remaining, evaluation.result)
  data.pets = remaining
  return true
end

return FusionMath

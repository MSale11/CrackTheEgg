local PetItemMath = {}

local function failure(reason)
  return { ok = false, reason = reason }
end

local function count(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return 0
  end
  return math.max(0, math.floor(number))
end

local function findPet(data, petUid)
  if type(data) ~= "table" or type(data.pets) ~= "table" or type(petUid) ~= "string" then
    return nil
  end
  for index, pet in ipairs(data.pets) do
    if type(pet) == "table" and pet.uid == petUid then
      return pet, index
    end
  end
  return nil
end

local function isEquipped(data, petUid)
  if type(data.slots) ~= "table" or type(data.slots.equipped) ~= "table" then
    return false
  end
  for _, uid in pairs(data.slots.equipped) do
    if uid == petUid then
      return true
    end
  end
  return false
end

local function validPet(data, petUid)
  local pet = findPet(data, petUid)
  if not pet then
    return nil, failure("UnknownPet")
  end
  if isEquipped(data, petUid) then
    return nil, failure("PetEquipped")
  end
  return pet
end

local function validRarity(definitions, rarity)
  for index, entry in ipairs(definitions.Rarities or {}) do
    if entry.Id == rarity then
      return index
    end
  end
  return nil
end

function PetItemMath.ensureData(data, config, traitConfig)
  if type(data) ~= "table" then
    return data
  end
  if type(data.traitItems) ~= "table" then
    data.traitItems = {}
  end
  for traitId, value in pairs(data.traitItems) do
    local amount = count(value)
    if not traitConfig.Traits[traitId] or amount == 0 then
      data.traitItems[traitId] = nil
    else
      data.traitItems[traitId] = amount
    end
  end
  if type(data.rarityShards) ~= "table" then
    data.rarityShards = {}
  end
  for _, rarity in ipairs(config.RarityOrder) do
    data.rarityShards[rarity] = count(data.rarityShards[rarity])
  end
  return data
end

function PetItemMath.evaluateExtract(data, petUid, config, traitConfig)
  local pet, err = validPet(data, petUid)
  if not pet then
    return err
  end
  local traitId = pet.trait
  if not traitId or not traitConfig.Traits[traitId] then
    return failure("NoTrait")
  end
  if count(data.gems) < config.ExtractGems then
    return failure("NotEnoughGems")
  end
  return { ok = true, pet = pet, traitId = traitId, cost = config.ExtractGems }
end

function PetItemMath.applyExtract(data, evaluation)
  if type(evaluation) ~= "table" or evaluation.ok ~= true or not evaluation.pet then
    return failure("InvalidData")
  end
  data.gems = count(data.gems) - evaluation.cost
  evaluation.pet.trait = nil
  data.traitItems[evaluation.traitId] = count(data.traitItems[evaluation.traitId]) + 1
  return { ok = true, traitId = evaluation.traitId, cost = evaluation.cost, petUid = evaluation.pet.uid }
end

function PetItemMath.evaluateApply(data, petUid, traitId, config, traitConfig)
  local pet, err = validPet(data, petUid)
  if not pet then
    return err
  end
  if not traitConfig.Traits[traitId] then
    return failure("InvalidTrait")
  end
  if pet.trait ~= nil then
    return failure("TraitOccupied")
  end
  if count(data.traitItems[traitId]) < 1 then
    return failure("ItemMissing")
  end
  if count(data.gems) < config.ApplyGems then
    return failure("NotEnoughGems")
  end
  return { ok = true, pet = pet, traitId = traitId, cost = config.ApplyGems }
end

function PetItemMath.applyTrait(data, evaluation)
  if type(evaluation) ~= "table" or evaluation.ok ~= true or not evaluation.pet then
    return failure("InvalidData")
  end
  data.gems = count(data.gems) - evaluation.cost
  data.traitItems[evaluation.traitId] = count(data.traitItems[evaluation.traitId]) - 1
  if data.traitItems[evaluation.traitId] == 0 then
    data.traitItems[evaluation.traitId] = nil
  end
  evaluation.pet.trait = evaluation.traitId
  return { ok = true, traitId = evaluation.traitId, cost = evaluation.cost, petUid = evaluation.pet.uid }
end

function PetItemMath.evaluateUpgrade(data, petUid, definitions, config)
  local pet, err = validPet(data, petUid)
  if not pet then
    return err
  end
  local rarity = pet.rarity or "Common"
  if not validRarity(definitions, rarity) then
    return failure("InvalidRarity")
  end
  local nextRarity = config.getNextRarity(rarity)
  if not nextRarity then
    return failure("MaxRarity")
  end
  local cost = config.UpgradeCosts[rarity]
  if count(data.rarityShards[rarity]) < cost then
    return failure("NotEnoughShards")
  end
  return { ok = true, pet = pet, currentRarity = rarity, nextRarity = nextRarity, cost = cost }
end

function PetItemMath.applyUpgrade(data, evaluation)
  if type(evaluation) ~= "table" or evaluation.ok ~= true or not evaluation.pet then
    return failure("InvalidData")
  end
  data.rarityShards[evaluation.currentRarity] = count(data.rarityShards[evaluation.currentRarity]) - evaluation.cost
  evaluation.pet.rarity = evaluation.nextRarity
  return {
    ok = true,
    petUid = evaluation.pet.uid,
    currentRarity = evaluation.currentRarity,
    rarity = evaluation.nextRarity,
    cost = evaluation.cost,
  }
end

function PetItemMath.evaluateRecycle(data, petUid, definitions, config)
  local pet, err = validPet(data, petUid)
  if not pet then
    return err
  end
  local rarity = pet.rarity or "Common"
  if not validRarity(definitions, rarity) then
    return failure("InvalidRarity")
  end
  local yield = config.RecycleYields[rarity]
  if not yield or yield <= 0 then
    return failure("InvalidRarity")
  end
  return { ok = true, pet = pet, rarity = rarity, yield = yield }
end

function PetItemMath.applyRecycle(data, evaluation)
  if type(evaluation) ~= "table" or evaluation.ok ~= true or not evaluation.pet then
    return failure("InvalidData")
  end
  local remaining = {}
  local removed = false
  for _, pet in ipairs(data.pets) do
    if pet.uid == evaluation.pet.uid then
      removed = true
    else
      table.insert(remaining, pet)
    end
  end
  if not removed then
    return failure("UnknownPet")
  end
  data.pets = remaining
  data.rarityShards[evaluation.rarity] = count(data.rarityShards[evaluation.rarity]) + evaluation.yield
  return { ok = true, petUid = evaluation.pet.uid, rarity = evaluation.rarity, yield = evaluation.yield }
end

function PetItemMath.getTraitItemSnapshot(data, traitConfig)
  local items = {}
  for _, traitId in ipairs(traitConfig.Order) do
    local amount = count(data.traitItems and data.traitItems[traitId])
    if amount > 0 then
      local definition = traitConfig.Traits[traitId]
      local item = {
        traitId = traitId,
        displayName = definition.DisplayName,
        description = definition.Description,
        count = amount,
      }
      table.insert(items, item)
    end
  end
  return items
end

return PetItemMath

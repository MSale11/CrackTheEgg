local PetCombatMath = {}

function PetCombatMath.findPet(data, petUid)
  if type(data) ~= "table" or type(data.pets) ~= "table" or type(petUid) ~= "string" then
    return nil
  end
  for _, pet in ipairs(data.pets) do
    if type(pet) == "table" and pet.uid == petUid then
      return pet
    end
  end
  return nil
end

function PetCombatMath.normalizeSlotIndex(value, maxSlots)
  local index = tonumber(value)
  if not index or index % 1 ~= 0 or index < 1 or index > maxSlots then
    return nil
  end
  return index
end

local function hasTeamSlotPass(data)
  return type(data) == "table"
    and type(data.monetization) == "table"
    and type(data.monetization.passes) == "table"
    and data.monetization.passes.TeamSlots == true
end

local function isPassSlot(slotIndex, passSlots)
  for _, candidate in ipairs(passSlots or {}) do
    if slotIndex == candidate then
      return true
    end
  end
  return false
end

function PetCombatMath.isSlotUnlocked(data, slotIndex, maxSlots, passSlots)
  local index = PetCombatMath.normalizeSlotIndex(slotIndex, maxSlots)
  if not index or type(data) ~= "table" or type(data.slots) ~= "table" then
    return false
  end
  local unlocked = math.clamp(math.floor(tonumber(data.slots.unlocked) or 0), 0, maxSlots)
  if index <= unlocked then
    return true
  end
  return unlocked >= 1 and hasTeamSlotPass(data) and isPassSlot(index, passSlots)
end

function PetCombatMath.getAvailableSlots(data, maxSlots, passSlots)
  local available = {}
  for slotIndex = 1, maxSlots do
    if PetCombatMath.isSlotUnlocked(data, slotIndex, maxSlots, passSlots) then
      table.insert(available, slotIndex)
    end
  end
  return available
end

function PetCombatMath.getSlotUnlockText(slotIndex, config)
  local index = PetCombatMath.normalizeSlotIndex(slotIndex, config.Slots.MaxSlots)
  if not index then
    return "Ungültiger Slot"
  end
  if index == 1 then
    return "Erster Hatch"
  end
  local cost = config.Slots.UnlockCosts[index]
  if cost then
    return string.format("%d Coins", cost)
  end
  local milestone = config.Slots.HatchMilestones[index]
  local rebirth = config.Slots.RebirthRequirements[index]
  if milestone and rebirth then
    return string.format("%d Hatches oder Rebirth %d", milestone, rebirth)
  elseif milestone then
    return string.format("%d Hatches insgesamt", milestone)
  elseif rebirth then
    return string.format("Rebirth %d", rebirth)
  end
  return "Fortschritt erforderlich"
end

function PetCombatMath.evaluateSlotUnlock(data, slotIndex, config)
  local index = PetCombatMath.normalizeSlotIndex(slotIndex, config.Slots.MaxSlots)
  if not index or type(data) ~= "table" or type(data.slots) ~= "table" then
    return { ok = false, reason = "InvalidSlot" }
  end
  local unlocked = math.clamp(math.floor(tonumber(data.slots.unlocked) or 0), 0, config.Slots.MaxSlots)
  if index ~= unlocked + 1 then
    return { ok = false, reason = "InvalidSlot" }
  end
  local cost = config.Slots.UnlockCosts[index]
  local milestone = config.Slots.HatchMilestones[index]
  local rebirthRequirement = config.Slots.RebirthRequirements[index]
  local passUnlocked = PetCombatMath.isSlotUnlocked(data, index, config.Slots.MaxSlots, config.Slots.PassSlots)
    and index > unlocked
  if cost and not passUnlocked and (tonumber(data.coins) or 0) < cost then
    return { ok = false, reason = "NotEnoughCoins", cost = cost }
  end
  local milestoneMet = not milestone or (tonumber(data.totalHatches) or 0) >= milestone
  local rebirthMet = not rebirthRequirement or (tonumber(data.rebirths) or 0) >= rebirthRequirement
  if milestone and rebirthRequirement then
    if not milestoneMet and not rebirthMet then
      return {
        ok = false,
        reason = "MilestoneRequired",
        required = milestone,
        rebirthRequired = rebirthRequirement,
      }
    end
  elseif not milestoneMet then
    return { ok = false, reason = "MilestoneRequired", required = milestone }
  elseif not rebirthMet then
    return { ok = false, reason = "RebirthRequired", required = rebirthRequirement }
  end
  if not cost and not milestone and not rebirthRequirement then
    return { ok = false, reason = "ProgressionRequired" }
  end
  return {
    ok = true,
    slotIndex = index,
    cost = if passUnlocked then 0 else cost or 0,
    passUnlocked = passUnlocked,
  }
end

function PetCombatMath.isPetEquipped(data, slotIndex, petUid, maxSlots)
  local index = PetCombatMath.normalizeSlotIndex(slotIndex, maxSlots)
  if not index or type(data) ~= "table" or type(data.slots) ~= "table" or type(data.slots.equipped) ~= "table" then
    return false
  end
  for equippedSlot, equippedUid in pairs(data.slots.equipped) do
    if PetCombatMath.normalizeSlotIndex(equippedSlot, maxSlots) == index and equippedUid == petUid then
      return true
    end
  end
  return false
end

function PetCombatMath.countEquippedPets(data, maxSlots, passSlots)
  if type(data) ~= "table" or type(data.slots) ~= "table" or type(data.slots.equipped) ~= "table" then
    return 0
  end
  local counted = {}
  local count = 0
  for slotIndex, petUid in pairs(data.slots.equipped) do
    local index = PetCombatMath.normalizeSlotIndex(slotIndex, maxSlots)
    if
      index
      and PetCombatMath.isSlotUnlocked(data, index, maxSlots, passSlots)
      and not counted[petUid]
      and PetCombatMath.findPet(data, petUid)
    then
      counted[petUid] = true
      count += 1
    end
  end
  return count
end

function PetCombatMath.countEquippedTraits(data, traitId, maxSlots, passSlots)
  if
    type(traitId) ~= "string"
    or type(data) ~= "table"
    or type(data.slots) ~= "table"
    or type(data.slots.equipped) ~= "table"
  then
    return 0
  end
  local counted = {}
  local count = 0
  for slotIndex, petUid in pairs(data.slots.equipped) do
    local index = PetCombatMath.normalizeSlotIndex(slotIndex, maxSlots)
    local pet = PetCombatMath.findPet(data, petUid)
    if
      index
      and PetCombatMath.isSlotUnlocked(data, index, maxSlots, passSlots)
      and pet
      and pet.trait == traitId
      and not counted[petUid]
      and PetCombatMath.isPetEquipped(data, index, petUid, maxSlots)
    then
      counted[petUid] = true
      count += 1
    end
  end
  return count
end

function PetCombatMath.hasEquippedTrait(data, traitId, maxSlots, passSlots)
  return PetCombatMath.countEquippedTraits(data, traitId, maxSlots, passSlots) > 0
end

function PetCombatMath.normalizeEquipment(data, maxSlots, passSlots)
  if type(data) ~= "table" or type(data.pets) ~= "table" or type(data.slots) ~= "table" then
    return
  end
  local unlocked = math.clamp(math.floor(tonumber(data.slots.unlocked) or 0), 0, maxSlots)
  local petUids = {}
  for _, pet in ipairs(data.pets) do
    if type(pet) == "table" and type(pet.uid) == "string" then
      petUids[pet.uid] = true
    end
  end
  local rawEquipped = if type(data.slots.equipped) == "table" then data.slots.equipped else {}
  local equipped = {}
  local used = {}
  for _, index in ipairs(PetCombatMath.getAvailableSlots(data, maxSlots, passSlots)) do
    local petUid = rawEquipped[index]
    if petUid == nil then
      petUid = rawEquipped[tostring(index)]
    end
    if type(petUid) == "string" and petUids[petUid] and not used[petUid] then
      equipped[index] = petUid
      used[petUid] = true
    end
  end
  data.slots.unlocked = unlocked
  data.slots.equipped = equipped
end

function PetCombatMath.calculateStats(pet, definition, config, traitConfig)
  if type(pet) ~= "table" or type(definition) ~= "table" then
    return nil
  end
  local combatConfig = config.PetCombat
  local tier = math.clamp(math.floor(tonumber(pet.tier) or 1), 1, config.Coop.MaxTier)
  local tierMultiplier = 1 + (tier - 1) * combatConfig.TierDamageStep
  local rarityMultiplier = combatConfig.RarityMultipliers[pet.rarity] or 1
  local fusionConfig = config.Hatch.Fusion
  local variantMultiplier = fusionConfig.BaseMultiplier or 1
  if pet.variant == "Gold" or pet.variant == "Shiny" then
    variantMultiplier = fusionConfig.GoldMultiplier
  elseif pet.variant == "Diamond" or pet.variant == "Void" then
    variantMultiplier = fusionConfig.DiamondMultiplier
  elseif pet.variant == "Rainbow" then
    variantMultiplier = fusionConfig.RainbowMultiplier
  end
  local tempoMultiplier = 1
  if type(traitConfig) == "table" and type(traitConfig.Traits) == "table" and pet.trait == "Overclock" then
    tempoMultiplier = traitConfig.Traits.Overclock.TempoMultiplier
  end
  local baseDPS = math.max(0, tonumber(definition.BaseDPS) or 0)
  local dps = baseDPS * tierMultiplier * rarityMultiplier * variantMultiplier * tempoMultiplier
  local attackInterval = math.max(0.1, (tonumber(definition.AttackInterval) or 1) / tempoMultiplier)
  local projectileSize = math.clamp(
    combatConfig.ProjectileBaseSize + math.sqrt(dps) * combatConfig.ProjectileDPSScale,
    combatConfig.ProjectileBaseSize,
    combatConfig.MaxProjectileSize
  )
  return {
    DPS = dps,
    DamagePerProjectile = dps * attackInterval,
    AttackInterval = attackInterval,
    ProjectileSize = projectileSize,
    TierMultiplier = tierMultiplier,
    RarityMultiplier = rarityMultiplier,
    VariantMultiplier = variantMultiplier,
    TempoMultiplier = tempoMultiplier,
  }
end

function PetCombatMath.rankPetsForTarget(data, definitions, config, targetElement, elementMultiplier, traitConfig)
  local ranked = {}
  if
    type(data) ~= "table"
    or type(data.pets) ~= "table"
    or type(definitions) ~= "table"
    or type(elementMultiplier) ~= "function"
  then
    return ranked
  end
  local seen = {}
  for _, pet in ipairs(data.pets) do
    if type(pet) == "table" and type(pet.uid) == "string" and not seen[pet.uid] then
      local definition = definitions[pet.petId]
      local stats = PetCombatMath.calculateStats(pet, definition, config, traitConfig)
      if definition and stats then
        seen[pet.uid] = true
        local multiplier = tonumber(
          elementMultiplier(definition.Element, targetElement or "Neutral", config.Hatch.Elements)
        ) or 1
        table.insert(ranked, {
          uid = pet.uid,
          baseDPS = stats.DPS,
          elementMultiplier = multiplier,
          targetDPS = stats.DPS * multiplier,
        })
      end
    end
  end
  table.sort(ranked, function(left, right)
    if left.targetDPS == right.targetDPS then
      return left.uid < right.uid
    end
    return left.targetDPS > right.targetDPS
  end)
  return ranked
end

function PetCombatMath.buildBestEquipment(data, definitions, config, targetElement, elementMultiplier, traitConfig)
  local unlocked = 0
  if type(data) == "table" and type(data.slots) == "table" then
    unlocked = math.clamp(math.floor(tonumber(data.slots.unlocked) or 0), 0, config.Slots.MaxSlots)
  end
  local available = PetCombatMath.getAvailableSlots(data, config.Slots.MaxSlots, config.Slots.PassSlots)
  local ranked =
    PetCombatMath.rankPetsForTarget(data, definitions, config, targetElement, elementMultiplier, traitConfig)
  local equipped = {}
  for index = 1, math.min(#available, #ranked) do
    equipped[available[index]] = ranked[index].uid
  end
  return equipped, ranked, unlocked, available
end

return PetCombatMath

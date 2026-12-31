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

function PetCombatMath.isSamePetIdentity(left, right)
  if type(left) ~= "table" or type(right) ~= "table" then
    return false
  end
  return left.petId == right.petId
    and (tonumber(left.acquiredAt) or 0) == (tonumber(right.acquiredAt) or 0)
    and (left.rarity or "Common") == (right.rarity or "Common")
    and (tonumber(left.tier) or 1) == (tonumber(right.tier) or 1)
    and (left.variant or "Base") == (right.variant or "Base")
    and (left.trait or "") == (right.trait or "")
end

function PetCombatMath.validatePetGrant(data, pet, definitions)
  if
    type(pet) ~= "table"
    or type(pet.uid) ~= "string"
    or pet.uid == ""
    or type(pet.petId) ~= "string"
    or type(definitions) ~= "table"
    or not definitions[pet.petId]
  then
    return "InvalidPet"
  end
  local existing = PetCombatMath.findPet(data, pet.uid)
  if existing and not PetCombatMath.isSamePetIdentity(existing, pet) then
    return "PetUidCollision"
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

function PetCombatMath.getTeamSlotsPurchased(data)
  if type(data) ~= "table" or type(data.monetization) ~= "table" then
    return 0
  end
  local raw = tonumber(data.monetization.teamSlotsPurchased)
  if raw == nil and type(data.monetization.passes) == "table" and data.monetization.passes.TeamSlots == true then
    return 2
  end
  if not raw or raw ~= raw or raw == math.huge or raw == -math.huge then
    return 0
  end
  return math.max(0, math.floor(raw))
end

local function getFreeTeamSlotCount(unlocked, passSlots)
  local count = 0
  for _, candidate in ipairs(passSlots or {}) do
    if candidate <= unlocked then
      count += 1
    end
  end
  return count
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
  if unlocked < 1 then
    return false
  end
  local position = nil
  for candidatePosition, candidate in ipairs(passSlots or {}) do
    if candidate == index then
      position = candidatePosition
      break
    end
  end
  if not position then
    return false
  end
  local freeCount = getFreeTeamSlotCount(unlocked, passSlots)
  local purchased = PetCombatMath.getTeamSlotsPurchased(data)
  return position > freeCount and position <= freeCount + purchased
end

function PetCombatMath.getTeamSlotPurchaseStatus(data, purchaseIndex, maxSlots, passSlots)
  local index = PetCombatMath.normalizeSlotIndex(purchaseIndex, #(passSlots or {}))
  if not index or type(data) ~= "table" or type(data.slots) ~= "table" then
    return { ok = false, reason = "InvalidSlot" }
  end
  local purchased = PetCombatMath.getTeamSlotsPurchased(data)
  if purchased >= index then
    return { ok = false, reason = "AlreadyOwned", owned = true, purchased = purchased }
  end
  if purchased + 1 ~= index then
    return { ok = false, reason = "TeamSlotSequence", owned = false, purchased = purchased }
  end
  local unlocked = math.clamp(math.floor(tonumber(data.slots.unlocked) or 0), 0, maxSlots)
  if unlocked < 1 then
    return { ok = false, reason = "SlotProgressRequired", owned = false, purchased = purchased }
  end
  local freeCount = getFreeTeamSlotCount(unlocked, passSlots)
  if freeCount + purchased >= #(passSlots or {}) then
    return { ok = false, reason = "NoLockedTeamSlot", owned = false, purchased = purchased }
  end
  return {
    ok = true,
    owned = false,
    purchased = purchased,
    freeTeamSlots = freeCount,
    reason = nil,
  }
end

function PetCombatMath.purchaseTeamSlot(data, purchaseIndex, maxSlots, passSlots)
  local status = PetCombatMath.getTeamSlotPurchaseStatus(data, purchaseIndex, maxSlots, passSlots)
  if not status.ok then
    return status
  end
  if type(data.monetization) ~= "table" then
    data.monetization = {}
  end
  data.monetization.teamSlotsPurchased = purchaseIndex
  return {
    ok = true,
    purchased = purchaseIndex,
    availableSlots = PetCombatMath.getAvailableSlots(data, maxSlots, passSlots),
  }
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

local function normalizeProgressCount(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return 0
  end
  return math.max(0, math.floor(number))
end

local function getUnlockRequirements(slotIndex, config)
  if type(config) ~= "table" or type(config.Slots) ~= "table" then
    return nil
  end
  local requirements = config.Slots.UnlockRequirements and config.Slots.UnlockRequirements[slotIndex]
  if type(requirements) == "table" then
    return requirements
  end
  local fallback = {}
  local cost = config.Slots.UnlockCosts and config.Slots.UnlockCosts[slotIndex]
  local hatches = config.Slots.HatchMilestones and config.Slots.HatchMilestones[slotIndex]
  local rebirths = config.Slots.RebirthRequirements and config.Slots.RebirthRequirements[slotIndex]
  if cost then
    table.insert(fallback, { Type = "Coins", Value = cost })
  end
  if hatches then
    table.insert(fallback, { Type = "Hatches", Value = hatches })
  end
  if rebirths then
    table.insert(fallback, { Type = "Rebirths", Value = rebirths })
  end
  return fallback
end

local function getRequirementText(requirement, config)
  local value = normalizeProgressCount(requirement.Value)
  if requirement.Type == "Coins" then
    return string.format("%d Coins", value)
  elseif requirement.Type == "LayerBreaks" then
    return if value == 1 then "1 Layer-Break" else string.format("%d Layer-Breaks", value)
  elseif requirement.Type == "Hatches" then
    return string.format("%d Hatches", value)
  elseif requirement.Type == "Rebirths" then
    return string.format("Rebirth %d", value)
  elseif requirement.Type == "QuestClaims" then
    return if value == 1 then "1 Quest-Claim" else string.format("%d Quest-Claims", value)
  elseif requirement.Type == "Group" then
    local groupId = tonumber(config.Slots.GroupId) or 0
    return if groupId > 0 then "Join group" else "Group (ID missing)"
  end
  return "Unknown requirement"
end

local function getRequirementCurrent(requirement, data, context, config)
  if requirement.Type == "Coins" then
    return normalizeProgressCount(data.coins)
  elseif requirement.Type == "LayerBreaks" then
    return normalizeProgressCount(data.totalLayerBreaks)
  elseif requirement.Type == "Hatches" then
    return normalizeProgressCount(data.totalHatches)
  elseif requirement.Type == "Rebirths" then
    return normalizeProgressCount(data.rebirths)
  elseif requirement.Type == "QuestClaims" then
    return normalizeProgressCount(data.totalQuestClaims)
  elseif requirement.Type == "Group" then
    local configured = context.groupConfigured
    if configured == nil then
      configured = (tonumber(config.Slots.GroupId) or 0) > 0
    end
    return if configured and context.groupMember == true then 1 else 0
  end
  return 0
end

local function evaluateRequirement(requirement, data, context, config)
  local required = if requirement.Type == "Group" then 1 else normalizeProgressCount(requirement.Value)
  local current = getRequirementCurrent(requirement, data, context, config)
  local known = requirement.Type == "Coins"
    or requirement.Type == "LayerBreaks"
    or requirement.Type == "Hatches"
    or requirement.Type == "Rebirths"
    or requirement.Type == "QuestClaims"
    or requirement.Type == "Group"
  return {
    type = requirement.Type,
    current = current,
    required = required,
    met = known and required > 0 and current >= required,
    text = getRequirementText(requirement, config),
  }
end

function PetCombatMath.getSlotUnlockText(slotIndex, config)
  local index = PetCombatMath.normalizeSlotIndex(slotIndex, config.Slots.MaxSlots)
  if not index then
    return "Invalid slot"
  end
  if index == 1 then
    return "First hatch"
  end
  local requirements = getUnlockRequirements(index, config)
  if not requirements or #requirements == 0 then
    return "Progress required"
  end
  local labels = {}
  for _, requirement in ipairs(requirements) do
    table.insert(labels, getRequirementText(requirement, config))
  end
  return table.concat(labels, " or ")
end

function PetCombatMath.getSlotProgressText(evaluation)
  if type(evaluation) ~= "table" or type(evaluation.requirements) ~= "table" then
    return "Progress required"
  end
  local parts = {}
  for _, requirement in ipairs(evaluation.requirements) do
    if requirement.met then
      table.insert(parts, "MET · " .. requirement.text)
    else
      table.insert(parts, string.format("%s: %d/%d", requirement.text, requirement.current, requirement.required))
    end
  end
  return if #parts > 0 then table.concat(parts, " · ") else "Progress required"
end

function PetCombatMath.evaluateSlotUnlock(data, slotIndex, config, context)
  local index = PetCombatMath.normalizeSlotIndex(slotIndex, config.Slots.MaxSlots)
  if not index or type(data) ~= "table" or type(data.slots) ~= "table" then
    return { ok = false, reason = "InvalidSlot" }
  end
  context = if type(context) == "table" then context else data
  local unlocked = math.clamp(normalizeProgressCount(data.slots.unlocked), 0, config.Slots.MaxSlots)
  if index ~= unlocked + 1 then
    return { ok = false, reason = "InvalidSlot" }
  end
  local requirements = getUnlockRequirements(index, config)
  if not requirements or #requirements == 0 then
    return { ok = false, reason = "ProgressionRequired", requirements = {} }
  end
  local statuses = {}
  local selected = nil
  local coinCost = nil
  local rebirthRequired = nil
  local hasHatches = false
  for _, requirement in ipairs(requirements) do
    local status = evaluateRequirement(requirement, data, context, config)
    table.insert(statuses, status)
    if status.type == "Coins" then
      coinCost = status.required
    elseif status.type == "Rebirths" then
      rebirthRequired = status.required
    elseif status.type == "Hatches" then
      hasHatches = true
    end
    if status.met and (not selected or (selected.type == "Coins" and status.type ~= "Coins")) then
      selected = status
    end
  end
  local passUnlocked = PetCombatMath.isSlotUnlocked(data, index, config.Slots.MaxSlots, config.Slots.PassSlots)
    and index > unlocked
  if not selected then
    local reason = "ProgressionRequired"
    if #statuses == 1 and statuses[1].type == "Coins" then
      reason = "NotEnoughCoins"
    elseif hasHatches then
      reason = "MilestoneRequired"
    elseif #statuses == 1 and statuses[1].type == "Rebirths" then
      reason = "RebirthRequired"
    end
    return {
      ok = false,
      reason = reason,
      cost = coinCost,
      coinCost = coinCost,
      required = statuses[1].required,
      rebirthRequired = rebirthRequired,
      requirements = statuses,
    }
  end
  return {
    ok = true,
    slotIndex = index,
    cost = if selected.type == "Coins" and not passUnlocked then selected.required else 0,
    coinCost = coinCost,
    passUnlocked = passUnlocked,
    requirementType = selected.type,
    requirements = statuses,
  }
end

function PetCombatMath.evaluateInventorySlotUnlock(inventory, slotIndex, config)
  if type(inventory) ~= "table" then
    return { ok = false, reason = "InvalidSlot", requirements = {} }
  end
  return PetCombatMath.evaluateSlotUnlock({
    coins = inventory.coins,
    totalHatches = inventory.totalHatches,
    totalLayerBreaks = inventory.totalLayerBreaks,
    totalQuestClaims = inventory.totalQuestClaims,
    rebirths = inventory.rebirths,
    groupConfigured = inventory.groupConfigured,
    groupMember = inventory.groupMember,
    slots = { unlocked = inventory.unlockedSlots },
    monetization = { teamSlotsPurchased = inventory.teamSlotsPurchased or 0 },
  }, slotIndex, config)
end

function PetCombatMath.migrateSlotProgress(data, questConfig)
  if type(data) ~= "table" then
    return data
  end
  local layerValue = tonumber(data.totalLayerBreaks)
  if not layerValue or layerValue < 0 or layerValue ~= layerValue or layerValue == math.huge then
    layerValue = 0
    if type(data.quests) == "table" and type(data.quests.Normal) == "table" then
      local progress = data.quests.Normal.progress
      if type(progress) == "table" then
        layerValue = tonumber(progress.layer) or 0
      end
    end
  end
  data.totalLayerBreaks = normalizeProgressCount(layerValue)
  local questValue = tonumber(data.totalQuestClaims)
  if not questValue or questValue < 0 or questValue ~= questValue or questValue == math.huge then
    questValue = 0
    if type(data.quests) == "table" and type(questConfig) == "table" then
      for _, quest in ipairs(questConfig.Quests or {}) do
        local group = data.quests[quest.Group]
        if type(group) == "table" and type(group.claimed) == "table" and group.claimed[quest.Id] == true then
          questValue += 1
        end
      end
    end
  end
  data.totalQuestClaims = normalizeProgressCount(questValue)
  return data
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

function PetCombatMath.calculateEquippedDps(data, definitions, config, traitConfig)
  if
    type(data) ~= "table"
    or type(definitions) ~= "table"
    or type(config) ~= "table"
    or type(data.slots) ~= "table"
    or type(data.slots.equipped) ~= "table"
  then
    return 0
  end
  local counted = {}
  local totalDps = 0
  for slotIndex, petUid in pairs(data.slots.equipped) do
    local index = PetCombatMath.normalizeSlotIndex(slotIndex, config.Slots.MaxSlots)
    local pet = PetCombatMath.findPet(data, petUid)
    local definition = pet and definitions[pet.petId] or nil
    if
      index
      and type(petUid) == "string"
      and not counted[petUid]
      and PetCombatMath.isSlotUnlocked(data, index, config.Slots.MaxSlots, config.Slots.PassSlots)
      and definition
    then
      local stats = PetCombatMath.calculateStats(pet, definition, config, traitConfig)
      if stats then
        counted[petUid] = true
        totalDps += stats.DPS
      end
    end
  end
  return totalDps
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

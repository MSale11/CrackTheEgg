local InventoryMath = {}

local function normalizeCount(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return 0
  end
  return math.max(0, math.floor(number))
end

function InventoryMath.getEggSnapshot(data, eggTiers, maxTier)
  if
    type(data) ~= "table"
    or type(eggTiers) ~= "table"
    or type(eggTiers.Tiers) ~= "table"
    or type(eggTiers.Eggs) ~= "table"
  then
    return {}
  end
  local tierCount = normalizeCount(maxTier)
  local counts = if type(data.eggs) == "table" then data.eggs else {}
  local submittedEggId = data.submittedEggId
  local eggs = {}
  for tier = 1, tierCount do
    local tierConfig = eggTiers.Tiers[tier]
    local egg = tierConfig and eggTiers.Eggs[tierConfig.EggId]
    if egg then
      table.insert(eggs, {
        eggId = egg.Id,
        displayName = egg.DisplayName or egg.Id,
        tier = tier,
        count = normalizeCount(counts[egg.Id]),
        submitted = submittedEggId == egg.Id,
      })
    end
  end
  return eggs
end

return InventoryMath

local PlayerDataMath = {}

function PlayerDataMath.migrateV7(data)
  if type(data) ~= "table" then
    return data
  end
  data.eggs = nil
  data.submittedEggId = nil
  data.autoRefill = nil
  data.tierShield = nil
  data.pityCharm = nil
  data.serverLuckUntil = nil
  data.starterPackClaimed = nil
  data.starterLuckUntil = nil
  return data
end

return PlayerDataMath

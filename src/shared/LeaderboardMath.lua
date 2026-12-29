local LeaderboardMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

function LeaderboardMath.rank(entries, limit)
  local numericLimit = finiteNumber(limit) or 0
  if type(entries) ~= "table" or numericLimit <= 0 then
    return {}
  end
  local normalizedLimit = math.max(0, math.floor(numericLimit))
  if normalizedLimit == 0 then
    return {}
  end
  local ranked = {}
  for _, entry in ipairs(entries) do
    if type(entry) == "table" then
      local userId = if type(entry.userId) == "number" then finiteNumber(entry.userId) else nil
      local value = finiteNumber(entry.value)
      local displayName = entry.displayName
      if
        userId
        and userId > 0
        and userId == math.floor(userId)
        and value
        and value > 0
        and type(displayName) == "string"
        and displayName ~= ""
      then
        table.insert(ranked, {
          userId = userId,
          displayName = displayName,
          value = value,
          tieValue = math.max(0, finiteNumber(entry.tieValue) or 0),
        })
      end
    end
  end
  table.sort(ranked, function(left, right)
    if left.value ~= right.value then
      return left.value > right.value
    end
    if left.tieValue ~= right.tieValue then
      return left.tieValue > right.tieValue
    end
    if left.displayName ~= right.displayName then
      return left.displayName < right.displayName
    end
    return left.userId < right.userId
  end)
  local result = {}
  for index = 1, math.min(normalizedLimit, #ranked) do
    local entry = ranked[index]
    table.insert(result, {
      rank = index,
      userId = entry.userId,
      displayName = entry.displayName,
      value = entry.value,
    })
  end
  return result
end

return LeaderboardMath

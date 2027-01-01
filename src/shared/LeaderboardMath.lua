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

function LeaderboardMath.formatValue(kind, value)
  local normalized = math.max(0, finiteNumber(value) or 0)
  if kind == "tier" then
    return string.format("Tier %d", math.floor(normalized + 0.5))
  elseif kind == "hatches" then
    return string.format("%d Hatches", math.floor(normalized + 0.5))
  end
  return string.format("%d DMG", math.floor(normalized + 0.5))
end

local MAX_DISPLAY_NAME_LENGTH = 16

local function truncateDisplayName(value)
  local displayName = tostring(value or "Unknown"):gsub("[\r\n]+", " ")
  if displayName == "" then
    displayName = "Unknown"
  end
  local length = utf8.len(displayName)
  if length and length > MAX_DISPLAY_NAME_LENGTH then
    return string.sub(displayName, 1, utf8.offset(displayName, MAX_DISPLAY_NAME_LENGTH + 1) - 1) .. "…"
  end
  return displayName
end

local function compactNumber(value)
  local normalized = math.max(0, finiteNumber(value) or 0)
  if normalized < 1000 then
    return tostring(math.floor(normalized + 0.5))
  end
  if normalized >= 1e15 then
    return (string.format("%.1e", normalized):gsub("%.0e", "e"))
  end
  for _, unit in ipairs({ { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }) do
    if normalized >= unit[1] then
      return (string.format("%.1f", normalized / unit[1]):gsub("%.0$", "")) .. unit[2]
    end
  end
  return tostring(math.floor(normalized + 0.5))
end

local function formatCompactValue(kind, value)
  if kind == "tier" then
    return "T" .. tostring(math.floor(math.max(0, finiteNumber(value) or 0) + 0.5))
  end
  return compactNumber(value)
end

function LeaderboardMath.formatEntries(entries, kind)
  if type(entries) ~= "table" or #entries == 0 then
    return "No entries yet"
  end
  local lines = {}
  for index, entry in ipairs(entries) do
    if type(entry) == "table" then
      local rank = finiteNumber(entry.rank) or index
      table.insert(
        lines,
        string.format(
          "%d. %s · %s",
          rank,
          truncateDisplayName(entry.displayName),
          formatCompactValue(kind, entry.value)
        )
      )
    end
  end
  if #lines == 0 then
    return "No entries yet"
  end
  return table.concat(lines, "\n")
end

return LeaderboardMath

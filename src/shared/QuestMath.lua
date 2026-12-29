local QuestMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if not number or number ~= number or number == math.huge or number == -math.huge then
    return nil
  end
  return number
end

local function normalizeCount(value)
  local number = finiteNumber(value)
  if not number then
    return 0
  end
  return math.max(0, math.floor(number or 0))
end

local function copyTable(value)
  return table.clone(value or {})
end

local function getPeriods(now)
  local timestamp = normalizeCount(now)
  local dayStart = timestamp - timestamp % 86400
  local weekday = tonumber(os.date("!%w", dayStart)) or 0
  local daysSinceMonday = (weekday + 6) % 7
  local weekStart = dayStart - daysSinceMonday * 86400
  return {
    timestamp = timestamp,
    dailyKey = os.date("!%Y-%m-%d", dayStart),
    weeklyKey = os.date("!%Y-%m-%d", weekStart),
    dailyResetAt = dayStart + 86400,
    weeklyResetAt = weekStart + 7 * 86400,
  }
end

local function countDiscoveries(data)
  if type(data.petIndex) ~= "table" or type(data.petIndex.discovered) ~= "table" then
    return 0
  end
  local count = 0
  for _ in pairs(data.petIndex.discovered) do
    count += 1
  end
  return count
end

local function getCurrencies(data)
  return {
    coins = normalizeCount(data.coins),
    shards = normalizeCount(data.shards),
    gems = normalizeCount(data.gems),
  }
end

function QuestMath.getQuest(config, questId)
  if type(config) ~= "table" or type(config.Quests) ~= "table" or type(questId) ~= "string" then
    return nil
  end
  for _, quest in ipairs(config.Quests) do
    if quest.Id == questId then
      return quest
    end
  end
  return nil
end

function QuestMath.formatRewards(rewards, config)
  if type(rewards) ~= "table" or type(config) ~= "table" then
    return ""
  end
  local parts = {}
  for _, currency in ipairs(config.CurrencyOrder or {}) do
    local amount = normalizeCount(rewards[currency])
    if amount > 0 then
      local label = config.CurrencyLabels and config.CurrencyLabels[currency] or currency
      table.insert(parts, string.format("%d %s", amount, label))
    end
  end
  return table.concat(parts, " + ")
end

local function ensureGroup(data, quests, groupId, periodKey, config)
  local group = quests[groupId]
  local changed = false
  if type(group) ~= "table" then
    group = { progress = {}, claimed = {} }
    if periodKey then
      group.period = periodKey
    end
    if groupId == "Normal" then
      group.progress.hatch = normalizeCount(data.totalHatches)
      group.progress.discovery = countDiscoveries(data)
      group.progress.rebirth = normalizeCount(data.rebirths)
    end
    quests[groupId] = group
    return group, true
  end
  if periodKey and group.period ~= periodKey then
    quests[groupId] = { period = periodKey, progress = {}, claimed = {} }
    return quests[groupId], true
  end
  if type(group.progress) ~= "table" then
    group.progress = {}
    changed = true
  end
  if type(group.claimed) ~= "table" then
    group.claimed = {}
    changed = true
  end
  for _, quest in ipairs(config.Quests) do
    if quest.Group == groupId then
      local rawProgress = group.progress[quest.Metric]
      if rawProgress ~= nil then
        local normalized = normalizeCount(rawProgress)
        if rawProgress ~= normalized then
          group.progress[quest.Metric] = normalized
          changed = true
        end
      end
      local claimed = group.claimed[quest.Id]
      if claimed ~= nil and claimed ~= true then
        group.claimed[quest.Id] = nil
        changed = true
      end
    end
  end
  return group, changed
end

function QuestMath.ensureData(data, config, now)
  local periods = getPeriods(now)
  if type(data) ~= "table" or type(config) ~= "table" or type(config.Quests) ~= "table" then
    return nil, false, periods
  end
  local changed = false
  if type(data.quests) ~= "table" then
    data.quests = {}
    changed = true
  end
  local quests = data.quests
  if quests.version ~= config.Version then
    quests.version = config.Version
    changed = true
  end
  local _, dailyChanged = ensureGroup(data, quests, "Daily", periods.dailyKey, config)
  local _, weeklyChanged = ensureGroup(data, quests, "Weekly", periods.weeklyKey, config)
  local _, normalChanged = ensureGroup(data, quests, "Normal", nil, config)
  changed = changed or dailyChanged or weeklyChanged or normalChanged
  return quests, changed, periods
end

local function isKnownMetric(config, metric)
  for _, quest in ipairs(config.Quests or {}) do
    if quest.Metric == metric then
      return true
    end
  end
  return false
end

function QuestMath.addProgress(data, metric, amount, config, now)
  if type(metric) ~= "string" or type(config) ~= "table" or not isKnownMetric(config, metric) then
    return false
  end
  local normalizedAmount = normalizeCount(amount)
  if normalizedAmount <= 0 then
    return false
  end
  local quests = QuestMath.ensureData(data, config, now)
  if not quests then
    return false
  end
  for _, groupId in ipairs(config.GroupOrder or { "Daily", "Weekly", "Normal" }) do
    local group = quests[groupId]
    group.progress[metric] = normalizeCount(group.progress[metric]) + normalizedAmount
  end
  return true
end

function QuestMath.getSnapshot(data, config, now)
  local quests, changed, periods = QuestMath.ensureData(data, config, now)
  if not quests then
    return { ok = false, reason = "InvalidData" }, changed, periods
  end
  local snapshot = {
    ok = true,
    serverTime = periods.timestamp,
    dailyResetAt = periods.dailyResetAt,
    weeklyResetAt = periods.weeklyResetAt,
    periods = { Daily = periods.dailyKey, Weekly = periods.weeklyKey },
    currencies = getCurrencies(data),
    groupOrder = copyTable(config.GroupOrder),
    groups = {},
  }
  for _, groupId in ipairs(config.GroupOrder or {}) do
    local groupConfig = config.Groups and config.Groups[groupId] or {}
    local groupState = quests[groupId]
    local groupSnapshot = {
      id = groupId,
      label = groupConfig.Label or groupId,
      resetLabel = groupConfig.ResetLabel or "",
      quests = {},
    }
    for _, quest in ipairs(config.Quests) do
      if quest.Group == groupId then
        local rawProgress = normalizeCount(groupState.progress[quest.Metric])
        local target = normalizeCount(quest.Target)
        local claimed = groupState.claimed[quest.Id] == true
        local completed = rawProgress >= target
        table.insert(groupSnapshot.quests, {
          id = quest.Id,
          name = quest.Name,
          description = quest.Description,
          metric = quest.Metric,
          target = target,
          progress = math.min(rawProgress, target),
          rawProgress = rawProgress,
          completed = completed,
          claimed = claimed,
          claimable = completed and not claimed,
          rewards = copyTable(quest.Rewards),
          rewardText = QuestMath.formatRewards(quest.Rewards, config),
        })
      end
    end
    snapshot.groups[groupId] = groupSnapshot
  end
  return snapshot, changed, periods
end

function QuestMath.claim(data, questId, config, now)
  local quests = QuestMath.ensureData(data, config, now)
  if not quests then
    return { ok = false, reason = "InvalidData" }
  end
  local quest = QuestMath.getQuest(config, questId)
  if not quest then
    return { ok = false, reason = "UnknownQuest" }
  end
  local group = quests[quest.Group]
  if group.claimed[questId] == true then
    return { ok = false, reason = "AlreadyClaimed" }
  end
  local rawProgress = normalizeCount(group.progress[quest.Metric])
  local target = normalizeCount(quest.Target)
  if rawProgress < target then
    return { ok = false, reason = "Incomplete", progress = rawProgress, target = target }
  end
  if type(quest.Rewards) ~= "table" then
    return { ok = false, reason = "InvalidRewards" }
  end
  for currency, amount in pairs(quest.Rewards) do
    if not config.CurrencyLabels or not config.CurrencyLabels[currency] or normalizeCount(amount) <= 0 then
      return { ok = false, reason = "InvalidRewards" }
    end
  end
  group.claimed[questId] = true
  data.totalQuestClaims = normalizeCount(data.totalQuestClaims) + 1
  for currency, amount in pairs(quest.Rewards) do
    data[currency] = normalizeCount(data[currency]) + normalizeCount(amount)
  end
  return {
    ok = true,
    questId = questId,
    group = quest.Group,
    name = quest.Name,
    rewards = copyTable(quest.Rewards),
    rewardText = QuestMath.formatRewards(quest.Rewards, config),
    currencies = getCurrencies(data),
  }
end

return QuestMath

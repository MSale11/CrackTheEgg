local QuestMathSpec = {}

local NOW = 1798545600
local NEXT_DAY = 1798588800
local SUNDAY = 1799020799
local MONDAY = 1799020800

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function makeData()
	return {
		coins = 10,
		shards = 2,
		gems = 1,
		totalHatches = 0,
		rebirths = 0,
		petIndex = { discovered = {} },
	}
end

local function getQuest(snapshot, groupId, questId)
	for _, quest in ipairs(snapshot.groups[groupId].quests) do
		if quest.id == questId then
			return quest
		end
	end
	error("Missing quest " .. questId, 2)
end

function QuestMathSpec.run(QuestMath, QuestConfig)
	local tests = {}

	function tests.configurationContainsNineValidQuests()
		assertEqual(#QuestConfig.Quests, 9)
		assertEqual(#QuestConfig.GroupOrder, 3)
		assertEqual(QuestConfig.Groups.Daily.ResetLabel, "Daily at 00:00 UTC")
		assertEqual(QuestConfig.Groups.Weekly.ResetLabel, "Mondays at 00:00 UTC")
		assertEqual(QuestConfig.Groups.Normal.ResetLabel, "Persistent")
		local ids = {}
		local counts = { Daily = 0, Weekly = 0, Normal = 0 }
		for _, quest in ipairs(QuestConfig.Quests) do
			assertEqual(ids[quest.Id], nil)
			ids[quest.Id] = true
			counts[quest.Group] += 1
			assert(quest.Target > 0)
			assert(type(quest.Name) == "string" and quest.Name ~= "")
			assert(type(quest.Description) == "string" and quest.Description ~= "")
			local rewardCount = 0
			for currency, amount in pairs(quest.Rewards) do
				assert(QuestConfig.CurrencyLabels[currency] ~= nil)
				assert(amount > 0 and amount % 1 == 0)
				rewardCount += 1
			end
			assert(rewardCount > 0)
		end
		assertEqual(counts.Daily, 3)
		assertEqual(counts.Weekly, 3)
		assertEqual(counts.Normal, 3)
	end

	function tests.periodsUseUtcDayAndMondayBoundaries()
		local data = makeData()
		local snapshot = QuestMath.getSnapshot(data, QuestConfig, NOW)
		assertEqual(snapshot.periods.Daily, "2026-12-29")
		assertEqual(snapshot.periods.Weekly, "2026-12-28")
		assertEqual(snapshot.dailyResetAt, NEXT_DAY)
		assertEqual(snapshot.weeklyResetAt, MONDAY)
		local sunday = QuestMath.getSnapshot(data, QuestConfig, SUNDAY)
		assertEqual(sunday.periods.Daily, "2027-01-03")
		assertEqual(sunday.periods.Weekly, "2026-12-28")
		local monday = QuestMath.getSnapshot(data, QuestConfig, MONDAY)
		assertEqual(monday.periods.Daily, "2027-01-04")
		assertEqual(monday.periods.Weekly, "2027-01-04")
	end

	function tests.migrationSeedsOnlyReconstructableNormalProgress()
		local data = makeData()
		data.totalHatches = 30
		data.rebirths = 2
		data.petIndex.discovered = { Alpha = {}, Beta = {} }
		local snapshot = QuestMath.getSnapshot(data, QuestConfig, NOW)
		assertEqual(data.quests.version, QuestConfig.Version)
		assertEqual(getQuest(snapshot, "Normal", "NormalHatch25").rawProgress, 30)
		assertEqual(getQuest(snapshot, "Normal", "NormalHatch25").claimable, true)
		assertEqual(getQuest(snapshot, "Normal", "NormalDiscovery15").rawProgress, 2)
		assertEqual(getQuest(snapshot, "Daily", "DailyHatch3").rawProgress, 0)
		assertEqual(getQuest(snapshot, "Weekly", "WeeklyHatch15").rawProgress, 0)
		assertEqual(data.quests.Normal.progress.rebirth, 2)
		assertEqual(data.quests.Normal.progress.layer, nil)
		assertEqual(data.quests.Normal.progress.fusion, nil)
	end

	function tests.progressUpdatesEveryGroupAndSnapshotCapsDisplay()
		local data = makeData()
		data.totalHatches = 30
		QuestMath.ensureData(data, QuestConfig, NOW)
		assertEqual(QuestMath.addProgress(data, "hatch", 3, QuestConfig, NOW), true)
		assertEqual(QuestMath.addProgress(data, "layer", 6, QuestConfig, NOW), true)
		local snapshot = QuestMath.getSnapshot(data, QuestConfig, NOW)
		assertEqual(getQuest(snapshot, "Daily", "DailyHatch3").rawProgress, 3)
		assertEqual(getQuest(snapshot, "Daily", "DailyHatch3").claimable, true)
		assertEqual(getQuest(snapshot, "Weekly", "WeeklyHatch15").rawProgress, 3)
		assertEqual(getQuest(snapshot, "Normal", "NormalHatch25").rawProgress, 33)
		assertEqual(getQuest(snapshot, "Daily", "DailyLayers5").progress, 5)
		assertEqual(getQuest(snapshot, "Daily", "DailyLayers5").rawProgress, 6)
	end

	function tests.claimPaysExactlyOnce()
		local data = makeData()
		data.totalHatches = 25
		QuestMath.ensureData(data, QuestConfig, NOW)
		local response = QuestMath.claim(data, "NormalHatch25", QuestConfig, NOW)
		assertEqual(response.ok, true)
		assertEqual(response.rewardText, "500 Coins")
		assertEqual(data.coins, 510)
		assertEqual(data.totalQuestClaims, 1)
		local second = QuestMath.claim(data, "NormalHatch25", QuestConfig, NOW)
		assertEqual(second.ok, false)
		assertEqual(second.reason, "AlreadyClaimed")
		assertEqual(data.coins, 510)
		assertEqual(data.totalQuestClaims, 1)
	end

	function tests.incompleteAndUnknownClaimsDoNotPay()
		local data = makeData()
		QuestMath.ensureData(data, QuestConfig, NOW)
		QuestMath.addProgress(data, "hatch", 2, QuestConfig, NOW)
		local incomplete = QuestMath.claim(data, "DailyHatch3", QuestConfig, NOW)
		assertEqual(incomplete.ok, false)
		assertEqual(incomplete.reason, "Incomplete")
		assertEqual(incomplete.progress, 2)
		assertEqual(incomplete.target, 3)
		assertEqual(QuestMath.claim(data, "Missing", QuestConfig, NOW).reason, "UnknownQuest")
		assertEqual(data.coins, 10)
		assertEqual(data.quests.Daily.claimed.DailyHatch3, nil)
	end

	function tests.dailyResetClearsDailyButPreservesNormal()
		local data = makeData()
		data.totalHatches = 25
		QuestMath.ensureData(data, QuestConfig, NOW)
		QuestMath.addProgress(data, "hatch", 3, QuestConfig, NOW)
		assertEqual(QuestMath.claim(data, "DailyHatch3", QuestConfig, NOW).ok, true)
		assertEqual(QuestMath.claim(data, "NormalHatch25", QuestConfig, NOW).ok, true)
		local snapshot = QuestMath.getSnapshot(data, QuestConfig, NEXT_DAY)
		assertEqual(getQuest(snapshot, "Daily", "DailyHatch3").rawProgress, 0)
		assertEqual(getQuest(snapshot, "Daily", "DailyHatch3").claimed, false)
		assertEqual(getQuest(snapshot, "Normal", "NormalHatch25").rawProgress, 28)
		assertEqual(getQuest(snapshot, "Normal", "NormalHatch25").claimed, true)
		assertEqual(data.totalQuestClaims, 2)
	end

	function tests.weeklyResetStartsOnMonday()
		local data = makeData()
		QuestMath.ensureData(data, QuestConfig, SUNDAY)
		QuestMath.addProgress(data, "fusion", 3, QuestConfig, SUNDAY)
		assertEqual(QuestMath.claim(data, "WeeklyFusion3", QuestConfig, SUNDAY).ok, true)
		local snapshot = QuestMath.getSnapshot(data, QuestConfig, MONDAY)
		assertEqual(getQuest(snapshot, "Weekly", "WeeklyFusion3").rawProgress, 0)
		assertEqual(getQuest(snapshot, "Weekly", "WeeklyFusion3").claimed, false)
		assertEqual(data.quests.Normal.progress.fusion, 3)
	end

	function tests.multipleRewardsAndCurrenciesAreReturned()
		local data = makeData()
		QuestMath.ensureData(data, QuestConfig, NOW)
		QuestMath.addProgress(data, "rebirth", 1, QuestConfig, NOW)
		local response = QuestMath.claim(data, "WeeklyRebirth1", QuestConfig, NOW)
		assertEqual(response.ok, true)
		assertEqual(response.rewardText, "1500 Coins + 5 Shards")
		assertEqual(response.currencies.coins, 1510)
		assertEqual(response.currencies.shards, 7)
		assertEqual(response.currencies.gems, 1)
		local snapshot = QuestMath.getSnapshot(data, QuestConfig, NOW)
		assertEqual(snapshot.currencies.coins, 1510)
		assertEqual(snapshot.currencies.shards, 7)
	end

	function tests.invalidInputsDoNotMutateProgress()
		assertEqual(QuestMath.addProgress(nil, "hatch", 1, QuestConfig, NOW), false)
		local data = makeData()
		QuestMath.ensureData(data, QuestConfig, NOW)
		assertEqual(QuestMath.addProgress(data, "unknown", 1, QuestConfig, NOW), false)
		assertEqual(QuestMath.addProgress(data, "hatch", -2, QuestConfig, NOW), false)
		assertEqual(QuestMath.addProgress(data, "hatch", 0, QuestConfig, NOW), false)
		assertEqual(data.quests.Daily.progress.hatch, nil)
		assertEqual(QuestMath.getSnapshot(nil, QuestConfig, NOW).ok, false)
		assertEqual(QuestMath.claim(nil, "DailyHatch3", QuestConfig, NOW).reason, "InvalidData")
	end

	return tests
end

return QuestMathSpec

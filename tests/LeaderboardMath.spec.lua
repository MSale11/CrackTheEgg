local LeaderboardMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error(string.format("expected %s, got %s", tostring(expected), tostring(actual)), 2)
	end
end

local function entry(userId, displayName, value, tieValue)
	return {
		userId = userId,
		displayName = displayName,
		value = value,
		tieValue = tieValue,
	}
end

function LeaderboardMathSpec.run(LeaderboardMath)
	local tests = {}

	function tests.ranksDescendingValuesAndAppliesLimit()
		local result = LeaderboardMath.rank({
			entry(1, "One", 10, 0),
			entry(2, "Two", 30, 0),
			entry(3, "Three", 20, 0),
		}, 2)
		assertEqual(#result, 2)
		assertEqual(result[1].rank, 1)
		assertEqual(result[1].userId, 2)
		assertEqual(result[1].value, 30)
		assertEqual(result[2].rank, 2)
		assertEqual(result[2].userId, 3)
		assertEqual(result[2].value, 20)
		assertEqual(result[1].tieValue, nil)
	end

	function tests.tieBreakersAreSecondaryNameAndUserId()
		local result = LeaderboardMath.rank({
			entry(5, "Zed", 10, 5),
			entry(4, "Amy", 10, 5),
			entry(3, "Secondary", 10, 7),
			entry(2, "Amy", 10, 5),
			entry(1, "Amy", 10, 5),
		}, 8)
		assertEqual(#result, 5)
		assertEqual(result[1].userId, 3)
		assertEqual(result[2].userId, 1)
		assertEqual(result[3].userId, 2)
		assertEqual(result[4].userId, 4)
		assertEqual(result[5].userId, 5)
	end

	function tests.invalidEntriesAreFilteredWithoutMutatingInput()
		local valid = entry(1, "Valid", 5, 2)
		local entries = {
			valid,
			entry(2, "Zero", 0, 0),
			entry(3, "Negative", -4, 0),
			entry(4, "Infinite", math.huge, 0),
			entry(5, "NotANumber", 0 / 0, 0),
			entry("6", "WrongId", 10, 0),
			entry(7, "", 10, 0),
			{ userId = 8, value = 10 },
		}
		local result = LeaderboardMath.rank(entries, 8)
		assertEqual(#result, 1)
		assertEqual(result[1].userId, 1)
		assertEqual(result[1].value, 5)
		assertEqual(entries[1], valid)
		assertEqual(entries[2].displayName, "Zero")
		assertEqual(valid.rank, nil)
	end

	function tests.emptyAndInvalidLimitsReturnDeterministicResults()
		local entries = { entry(1, "One", 1, 0), entry(2, "Two", 2, 0), entry(3, "Three", 3, 0) }
		assertEqual(#LeaderboardMath.rank(entries, 0), 0)
		assertEqual(#LeaderboardMath.rank(entries, -2), 0)
		assertEqual(#LeaderboardMath.rank(entries, 0 / 0), 0)
		assertEqual(#LeaderboardMath.rank(nil, 2), 0)
		assertEqual(#LeaderboardMath.rank({}, 2), 0)
		assertEqual(#LeaderboardMath.rank(entries, 2.9), 2)
		assertEqual(#LeaderboardMath.rank(entries, "2"), 2)
		assertEqual(#LeaderboardMath.rank(entries, 20), 3)
	end

	function tests.displayEntriesKeepOneExplicitLinePerEntry()
		local formatted = LeaderboardMath.formatEntries({
			{ rank = 1, displayName = "BarschPB", value = 420 },
			{ rank = 2, displayName = "Second Player", value = 7.4 },
			{ rank = 3, displayName = "Line\nBreak", value = 0 },
		}, "damage")
		assertEqual(formatted, "1. BarschPB · 420\n2. Second Player · 7\n3. Line Break · 0")
	end

	function tests.displayEntriesHandleEmptyInvalidAndMissingRanks()
		assertEqual(LeaderboardMath.formatEntries(nil, "damage"), "No entries yet")
		assertEqual(LeaderboardMath.formatEntries({}, "damage"), "No entries yet")
		assertEqual(LeaderboardMath.formatEntries({ false, "invalid" }, "damage"), "No entries yet")
		assertEqual(
			LeaderboardMath.formatEntries({ { displayName = "No Rank", value = 2 } }, "tier"),
			"1. No Rank · T2"
		)
		assertEqual(LeaderboardMath.formatEntries({ { value = 2 } }, "tier"), "1. Unknown · T2")
	end

	function tests.displayEntriesUseCompactNamesAndValues()
		local formatted = LeaderboardMath.formatEntries({
			{ rank = 1, displayName = "ABCDEFGHIJKLMNOPQ", value = 12500 },
			{ rank = 2, displayName = "Million", value = 1000000 },
		}, "damage")
		assertEqual(formatted, "1. ABCDEFGHIJKLMNOP… · 12.5K\n2. Million · 1M")
		assertEqual(LeaderboardMath.formatEntries({ { displayName = "Tier", value = 8 } }, "tier"), "1. Tier · T8")
	end

	function tests.displayValuesUseStableUnitsAndFiniteRounding()
		assertEqual(LeaderboardMath.formatValue("damage", 420.49), "420 DMG")
		assertEqual(LeaderboardMath.formatValue("damage", 420.5), "421 DMG")
		assertEqual(LeaderboardMath.formatValue("hatches", 12.5), "13 Hatches")
		assertEqual(LeaderboardMath.formatValue("tier", 8), "Tier 8")
		assertEqual(LeaderboardMath.formatValue("damage", -10), "0 DMG")
		assertEqual(LeaderboardMath.formatValue("damage", 0 / 0), "0 DMG")
		assertEqual(LeaderboardMath.formatValue("damage", math.huge), "0 DMG")
	end

	return tests
end

return LeaderboardMathSpec

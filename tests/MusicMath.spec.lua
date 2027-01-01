local MusicMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertNear(actual, expected)
	if math.abs(actual - expected) > 0.0001 then
		error("Expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function MusicMathSpec.run(MusicMath, GameConfig)
	local tests = {}

	function tests.ownerSelectedTracksHaveStableOrderAndConservativeVolume()
		local tracks = GameConfig.Music.Tracks
		assertEqual(#tracks, 2)
		assertEqual(tracks[1].Name, "Marimba Street Celebrations")
		assertEqual(tracks[1].SoundId, "rbxassetid://129345637953330")
		assertEqual(tracks[2].Name, "Marimba Sunshine")
		assertEqual(tracks[2].SoundId, "rbxassetid://86098854099019")
		assertNear(GameConfig.Music.Volume, 0.35)
	end

	function tests.unverifiedMusicIsDisabledPendingRightsProof()
		assertEqual(GameConfig.Music.Enabled, false)
	end

	function tests.sequenceAlternatesAndWraps()
		local trackCount = #GameConfig.Music.Tracks
		assertEqual(MusicMath.getNextIndex(1, trackCount), 2)
		assertEqual(MusicMath.getNextIndex(2, trackCount), 1)
		local index = 1
		local expected = { 2, 1, 2, 1, 2, 1 }
		for step, expectedIndex in ipairs(expected) do
			index = MusicMath.getNextIndex(index, trackCount)
			assertEqual(index, expectedIndex, "sequence step " .. tostring(step))
		end
	end

	function tests.longerPlaylistsWrapWithoutSkipping()
		assertEqual(MusicMath.getNextIndex(1, 3), 2)
		assertEqual(MusicMath.getNextIndex(2, 3), 3)
		assertEqual(MusicMath.getNextIndex(3, 3), 1)
		assertEqual(MusicMath.getNextIndex(1, 1), 1)
	end

	function tests.invalidIndicesAndTrackCountsReturnNil()
		for _, index in ipairs({ 0, -1, 3, 1.5 }) do
			assertEqual(MusicMath.getNextIndex(index, 2), nil)
		end
		assertEqual(MusicMath.getNextIndex("1", 2), nil)
		assertEqual(MusicMath.getNextIndex(nil, 2), nil)
		for _, trackCount in ipairs({ 0, -1, 1.5 }) do
			assertEqual(MusicMath.getNextIndex(1, trackCount), nil)
		end
		assertEqual(MusicMath.getNextIndex(1, "2"), nil)
		assertEqual(MusicMath.getNextIndex(1, nil), nil)
	end

	return tests
end

return MusicMathSpec

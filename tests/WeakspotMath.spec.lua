local WeakspotMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function WeakspotMathSpec.run(WeakspotMath, BossMath, GameConfig)
	local tests = {}

	function tests.createStatesStartsWithFiveActiveWeakspots()
		local states = WeakspotMath.createStates(GameConfig.Boss.WeakspotDirections, GameConfig.Boss.WeakspotCount)
		assertEqual(#states, 5)
		for index, state in ipairs(states) do
			assertEqual(state.directionIndex, index)
			assertEqual(state.hits, 0)
			assertEqual(state.active, true)
		end
		assertEqual(#WeakspotMath.createStates(GameConfig.Boss.WeakspotDirections, 99), 12)
		assertEqual(#WeakspotMath.createStates(nil, 5), 0)
	end

	function tests.secondHitRequestsRespawnOnlyForActiveWeakspot()
		local state = { hits = 0, active = true }
		local firstHits, firstRespawn = WeakspotMath.recordHit(state, 2, 0)
		assertEqual(firstHits, 1)
		assertEqual(firstRespawn, false)
		state.hits = firstHits
		local secondHits, secondRespawn = WeakspotMath.recordHit(state, 2, 1)
		assertEqual(secondHits, 2)
		assertEqual(secondRespawn, true)
		state.active = false
		local inactiveHits, inactiveRespawn = WeakspotMath.recordHit(state, 2, 2)
		assertEqual(inactiveHits, 0)
		assertEqual(inactiveRespawn, false)
	end

	function tests.respawnChoosesDifferentFreeDirectionAwayFromArmor()
		local directions = {
			{ X = 1, Y = 0, Z = 0 },
			{ X = -1, Y = 0, Z = 0 },
			{ X = 0, Y = 1, Z = 0 },
			{ X = 0, Y = -1, Z = 0 },
			{ X = 0, Y = 0, Z = 1 },
			{ X = 0, Y = 0, Z = -1 },
		}
		local states = {
			{ directionIndex = 1, active = false, hits = 2 },
			{ directionIndex = 2, active = true, hits = 0 },
		}
		local shellSize = { X = 2, Y = 2, Z = 2 }
		local chosen = WeakspotMath.chooseRespawnDirection(
			states,
			1,
			directions,
			{ directions[3] },
			shellSize,
			BossMath.getEllipsoidSurface
		)
		assertEqual(chosen, 4)
		assertEqual(
			WeakspotMath.chooseRespawnDirection(states, 1, directions, {}, shellSize, BossMath.getEllipsoidSurface),
			3
		)
		assertEqual(WeakspotMath.chooseRespawnDirection({}, 1, directions, {}, shellSize, BossMath.getEllipsoidSurface), nil)
	end

	function tests.respawnSkipsOutsideEquatorDirections()
		local directions = {
			{ X = 1, Y = 0, Z = 0 },
			{ X = -1, Y = 0, Z = 0 },
			{ X = 0, Y = 1, Z = 0 },
			{ X = 0, Y = -1, Z = 0 },
			{ X = 0, Y = 0, Z = 1 },
			{ X = 0, Y = 0, Z = -1 },
		}
		local states = {
			{ directionIndex = 1, active = false, hits = 2 },
			{ directionIndex = 2, active = true, hits = 0 },
		}
		local shellSize = { X = 2, Y = 2, Z = 2 }
		local function spawnProjector(direction, size)
			return BossMath.getWeakspotSpawnSurface(direction, size, GameConfig.Boss.WeakspotEquatorHalfBandFraction)
		end
		local chosen = WeakspotMath.chooseRespawnDirection(
			states,
			1,
			directions,
			{ directions[6] },
			shellSize,
			spawnProjector
		)
		assertEqual(chosen, 5)
		local capOnlyDirections = { directions[1], directions[3], directions[4] }
		local capOnlyStates = { { directionIndex = 1, active = false, hits = 2 } }
		assertEqual(
			WeakspotMath.chooseRespawnDirection(capOnlyStates, 1, capOnlyDirections, {}, shellSize, spawnProjector),
			nil
		)
	end

	function tests.eightSecondExpirationAndRestartAreDeterministic()
		local states = WeakspotMath.createStates(GameConfig.Boss.WeakspotDirections, 2, 100, 8)
		local state = states[1]
		assertEqual(state.expiresAt, 108)
		assertEqual(WeakspotMath.getTimeRemaining(state, 100), 8)
		assertEqual(WeakspotMath.getTimeRemaining(state, 104), 4)
		assertEqual(WeakspotMath.getTimeRemaining(state, 108), 0)
		assertEqual(WeakspotMath.getTimeRemaining(state, 109), 0)
		assertEqual(WeakspotMath.isExpired(state, 107.999), false)
		assertEqual(WeakspotMath.isExpired(state, 108), true)
		assertEqual(WeakspotMath.restartExpiration(state, 200, 8), 208)
		assertEqual(WeakspotMath.getTimeRemaining(state, 204), 4)
		state.active = false
		assertEqual(WeakspotMath.getTimeRemaining(state, 204), 0)
		assertEqual(WeakspotMath.isExpired(state, 209), false)
		assertEqual(WeakspotMath.restartExpiration(state, nil, 8), nil)
	end

	function tests.missingTimeSourceRejectsHitWithoutMutatingState()
		local expiring = WeakspotMath.createStates(GameConfig.Boss.WeakspotDirections, 1, 100, 8)[1]
		expiring.hits = 1
		local hits, shouldRespawn = WeakspotMath.recordHit(expiring, 2)
		assertEqual(hits, 0)
		assertEqual(shouldRespawn, false)
		assertEqual(expiring.hits, 1)
		assertEqual(WeakspotMath.canRecordHit(expiring), false)

		local withoutExpiration = { hits = 1, active = true }
		hits, shouldRespawn = WeakspotMath.recordHit(withoutExpiration, 2)
		assertEqual(hits, 0)
		assertEqual(shouldRespawn, false)
		assertEqual(withoutExpiration.hits, 1)
		hits, shouldRespawn = WeakspotMath.recordHit(withoutExpiration, 2, 0)
		assertEqual(hits, 2)
		assertEqual(shouldRespawn, true)
	end

	function tests.expiredWeakspotRejectsHitAtExpirationBoundary()
		local state = WeakspotMath.createStates(GameConfig.Boss.WeakspotDirections, 1, 100, 8)[1]
		state.hits = 1
		assertEqual(WeakspotMath.canRecordHit(state, 107.999), true)
		local hits, shouldRespawn = WeakspotMath.recordHit(state, 2, 107.999)
		assertEqual(hits, 2)
		assertEqual(shouldRespawn, true)
		state.hits = 1
		assertEqual(WeakspotMath.canRecordHit(state, 108), false)
		hits, shouldRespawn = WeakspotMath.recordHit(state, 2, 108)
		assertEqual(hits, 0)
		assertEqual(shouldRespawn, false)
		assertEqual(state.hits, 1)
		hits, shouldRespawn = WeakspotMath.recordHit(state, 2, 108.001)
		assertEqual(hits, 0)
		assertEqual(shouldRespawn, false)
	end

	function tests.secondHitAndTimeoutCannotRequestDuplicateRespawn()
		local secondHitState = WeakspotMath.createStates(GameConfig.Boss.WeakspotDirections, 1, 100, 8)[1]
		secondHitState.hits = 1
		local hits, shouldRespawn = WeakspotMath.recordHit(secondHitState, 2, 107.999)
		assertEqual(hits, 2)
		assertEqual(shouldRespawn, true)
		secondHitState.hits = hits
		secondHitState.active = false
		secondHitState.expiresAt = nil
		hits, shouldRespawn = WeakspotMath.recordHit(secondHitState, 2, 108.001)
		assertEqual(hits, 0)
		assertEqual(shouldRespawn, false)

		local timeoutState = WeakspotMath.createStates(GameConfig.Boss.WeakspotDirections, 1, 100, 8)[1]
		timeoutState.hits = 1
		assertEqual(WeakspotMath.isExpired(timeoutState, 108.001), true)
		hits, shouldRespawn = WeakspotMath.recordHit(timeoutState, 2, 108.001)
		assertEqual(hits, 0)
		assertEqual(shouldRespawn, false)
		timeoutState.active = false
		timeoutState.expiresAt = nil
		hits, shouldRespawn = WeakspotMath.recordHit(timeoutState, 2, 108.002)
		assertEqual(hits, 0)
		assertEqual(shouldRespawn, false)
	end

	return tests
end

return WeakspotMathSpec

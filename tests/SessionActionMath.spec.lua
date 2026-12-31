local SessionActionMathSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function runNext(state, SessionActionMath)
	local action = state.actions[1]
	assertEqual(type(action), "table", "missing queued action")
	local ok, result = pcall(action.run)
	SessionActionMath.completeNext(state, ok, result)
	return action
end

local function copyPending(data)
	local copied = {}
	for index, reward in ipairs(data.pendingRewards) do
		copied[index] = reward
	end
	return copied
end

function SessionActionMathSpec.run(SessionActionMath)
	local tests = {}

	function tests.readOnlyAndReleasingFailClosedButAllowFinalSave()
		local state = SessionActionMath.createState()
		assertEqual(SessionActionMath.canMutate(state), nil)
		assertEqual(SessionActionMath.canSave(state), nil)
		state.readOnly = true
		assertEqual(SessionActionMath.canMutate(state), "ReadOnlySession")
		assertEqual(SessionActionMath.canSave(state), "ReadOnlySession")
		state.readOnly = false
		assertEqual(SessionActionMath.beginRelease(state), true)
		assertEqual(SessionActionMath.beginRelease(state), false)
		assertEqual(SessionActionMath.canMutate(state), "SessionReleasing")
		assertEqual(SessionActionMath.canSave(state), nil)
		SessionActionMath.endRelease(state, false)
		assertEqual(SessionActionMath.canMutate(state), nil)
		SessionActionMath.beginRelease(state)
		SessionActionMath.endRelease(state, true)
		assertEqual(state.releasing, true)
	end

	function tests.saveRequestsAreFifoWithOneWorkerAndLatestSnapshot()
		local state = SessionActionMath.createState()
		state.data = { value = 1 }
		local log = {}
		local persisted = nil
		local first, startFirst = SessionActionMath.enqueue(state, {
			run = function()
				table.insert(log, "first")
				persisted = state.data.value
			end,
		})
		assertEqual(startFirst, true)
		assertEqual(first.run ~= nil, true)
		first.run()
		state.data.value = 2
		local second, startSecond = SessionActionMath.enqueue(state, {
			run = function()
				table.insert(log, "second")
				persisted = state.data.value
			end,
		})
		assertEqual(startSecond, false)
		assertEqual(#log, 1)
		SessionActionMath.completeNext(state, true, nil)
		assertEqual(state.actionRunning, true)
		runNext(state, SessionActionMath)
		assertEqual(second.done, true)
		assertEqual(state.actionRunning, false)
		assertEqual(log[1], "first")
		assertEqual(log[2], "second")
		assertEqual(persisted, 2)
	end

	function tests.rewardBeforeAndAfterReleaseAreSerializedWithoutLoss()
		local state = SessionActionMath.createState()
		state.data = { pendingRewards = {} }
		local active = true
		local persisted = nil
		local offline = {}
		local log = {}
		SessionActionMath.enqueue(state, {
			run = function()
				table.insert(log, "reward-before")
				table.insert(state.data.pendingRewards, "before")
				persisted = copyPending(state.data)
			end,
		})
		SessionActionMath.enqueue(state, {
			run = function()
				table.insert(log, "release")
				SessionActionMath.beginRelease(state)
				persisted = copyPending(state.data)
				active = false
				SessionActionMath.endRelease(state, true)
			end,
		})
		SessionActionMath.enqueue(state, {
			run = function()
				table.insert(log, "reward-after")
				if active then
					table.insert(state.data.pendingRewards, "after")
				else
					table.insert(offline, "after")
				end
			end,
		})
		runNext(state, SessionActionMath)
		runNext(state, SessionActionMath)
		runNext(state, SessionActionMath)
		assertEqual(log[1], "reward-before")
		assertEqual(log[2], "release")
		assertEqual(log[3], "reward-after")
		assertEqual(#persisted, 1)
		assertEqual(persisted[1], "before")
		assertEqual(#offline, 1)
		assertEqual(offline[1], "after")
		assertEqual(#state.data.pendingRewards, 1)
	end

	function tests.failedReleaseKeepsSessionForRetryAndLaterReward()
		local state = SessionActionMath.createState()
		state.orphaned = true
		state.data = { pendingRewards = {} }
		local active = true
		local offline = {}
		local release = SessionActionMath.enqueue(state, {
			run = function()
				SessionActionMath.beginRelease(state)
				local saveOk = false
				SessionActionMath.endRelease(state, saveOk)
				return saveOk
			end,
		})
		SessionActionMath.enqueue(state, {
			run = function()
				if active then
					table.insert(state.data.pendingRewards, "retry")
				else
					table.insert(offline, "retry")
				end
			end,
		})
		runNext(state, SessionActionMath)
		assertEqual(release.result, false)
		assertEqual(state.releasing, false)
		assertEqual(state.orphaned, true)
		assertEqual(SessionActionMath.canMutate(state), nil)
		state.orphaned = false
		runNext(state, SessionActionMath)
		assertEqual(state.data.pendingRewards[1], "retry")
		assertEqual(#offline, 0)
	end

	function tests.pendingSaveCanBeCoalescedWithoutCoalescingRewards()
		local state = SessionActionMath.createState()
		local firstSave = SessionActionMath.enqueue(state, { kind = "save", run = function() end })
		local reward = SessionActionMath.enqueue(state, { kind = "reward", run = function() end })
		assertEqual(SessionActionMath.findPending(state, "save"), firstSave)
		assertEqual(SessionActionMath.findPending(state, "reward"), reward)
		SessionActionMath.completeNext(state, true, nil)
		assertEqual(SessionActionMath.findPending(state, "save"), nil)
		assertEqual(SessionActionMath.findPending(state, "reward"), reward)
		SessionActionMath.completeNext(state, true, nil)
		assertEqual(state.actionRunning, false)
	end

	function tests.actionErrorDoesNotBlockFollowingActions()
		local state = SessionActionMath.createState()
		local reached = false
		local failed = SessionActionMath.enqueue(state, {
			run = function()
				error("injected action failure")
			end,
		})
		SessionActionMath.enqueue(state, {
			run = function()
				reached = true
			end,
		})
		runNext(state, SessionActionMath)
		assertEqual(failed.ok, false)
		assertEqual(state.actionRunning, true)
		runNext(state, SessionActionMath)
		assertEqual(reached, true)
		assertEqual(state.actionRunning, false)
	end

	function tests.saveCoalescingRequiresCoveringTargetRevision()
		local state = SessionActionMath.createState()
		local first = SessionActionMath.enqueue(state, { kind = "save", targetRevision = 1, run = function() end })
		local second = SessionActionMath.enqueue(state, { kind = "save", targetRevision = 2, run = function() end })
		assertEqual(SessionActionMath.findPending(state, "save", 1), first)
		assertEqual(SessionActionMath.findPending(state, "save", 2), second)
		assertEqual(SessionActionMath.findPending(state, "save", 3), nil)
	end

	function tests.saveAndLockFailuresBlockMutationButOnlySaveFailureCanRetry()
		local state = SessionActionMath.createState()
		state.saveFailed = true
		assertEqual(SessionActionMath.canMutate(state), "SessionSaveFailed")
		assertEqual(SessionActionMath.canSave(state), nil)
		assertEqual(SessionActionMath.canRollback(state), nil)
		state.lockLost = true
		assertEqual(SessionActionMath.canMutate(state), "SessionLockLost")
		assertEqual(SessionActionMath.canSave(state), "SessionLockLost")
		assertEqual(SessionActionMath.canRollback(state), "SessionLockLost")
	end

	function tests.localSnapshotPolicyAllowsOnlyHealthyAndSaveFailedStates()
		local state = SessionActionMath.createState()
		assertEqual(SessionActionMath.canUseLocalSnapshot(state), nil)
		state.saveFailed = true
		assertEqual(SessionActionMath.canUseLocalSnapshot(state), nil)
		state.lockLost = true
		assertEqual(SessionActionMath.canUseLocalSnapshot(state), "SessionLockLost")
		state.lockLost = false
		state.readOnly = true
		assertEqual(SessionActionMath.canUseLocalSnapshot(state), "ReadOnlySession")
		state.readOnly = false
		state.releasing = true
		assertEqual(SessionActionMath.canUseLocalSnapshot(state), "SessionReleasing")
		assertEqual(SessionActionMath.canUseLocalSnapshot(nil), "InvalidSession")
	end

	return tests
end

return SessionActionMathSpec

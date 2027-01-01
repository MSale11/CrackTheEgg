local TweenLifecycleSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function newFakeTween()
	local callbacks = {}
	local tween = { CancelCount = 0, DestroyCount = 0 }
	tween.Completed = {}
	function tween.Completed.Connect(_self, callback)
		local connection = { Callback = callback, Connected = true }
		function connection:Disconnect()
			self.Connected = false
		end
		table.insert(callbacks, connection)
		return connection
	end
	function tween:Fire(playbackState)
		local pending = {}
		for _, connection in ipairs(callbacks) do
			if connection.Connected then
				table.insert(pending, connection)
			end
		end
		for _, connection in ipairs(pending) do
			if connection.Connected then
				connection.Callback(playbackState)
			end
		end
	end
	function tween:Cancel()
		self.CancelCount += 1
		self:Fire("Cancelled")
	end
	function tween:Destroy()
		self.DestroyCount += 1
	end
	return tween
end

function TweenLifecycleSpec.run(TweenLifecycle)
	local tests = {}

	function tests.naturalCompletionDisposesAndCallsBackExactlyOnce()
		local tweens = {}
		local tween = newFakeTween()
		local completions = 0
		TweenLifecycle.track(tweens, tween, function()
			completions += 1
		end, "Completed")
		assertEqual(#tweens, 1)
		tween:Fire("Completed")
		assertEqual(completions, 1)
		assertEqual(tween.CancelCount, 0)
		assertEqual(tween.DestroyCount, 1)
		assertEqual(#tweens, 0)
		tween:Fire("Completed")
		TweenLifecycle.cancel(tween)
		assertEqual(completions, 1)
		assertEqual(tween.CancelCount, 0)
		assertEqual(tween.DestroyCount, 1)
	end

	function tests.cancelledPlaybackDisposesWithoutCompletionCallback()
		local tweens = {}
		local tween = newFakeTween()
		local completions = 0
		TweenLifecycle.track(tweens, tween, function()
			completions += 1
		end, "Completed")
		tween:Fire("Cancelled")
		assertEqual(completions, 0)
		assertEqual(tween.DestroyCount, 1)
		assertEqual(#tweens, 0)
	end

	function tests.cancelDisconnectsBeforeCancellationAndIsIdempotent()
		local tweens = {}
		local tween = newFakeTween()
		local completions = 0
		TweenLifecycle.track(tweens, tween, function()
			completions += 1
		end, "Completed")
		assertEqual(TweenLifecycle.cancel(tween), true)
		assertEqual(TweenLifecycle.cancel(tween), false)
		assertEqual(tween.CancelCount, 1)
		assertEqual(tween.DestroyCount, 1)
		assertEqual(completions, 0)
		assertEqual(#tweens, 0)
	end

	function tests.cancelAllClearsCapturedListWithoutSkipping()
		local tweens = {}
		local first = newFakeTween()
		local second = newFakeTween()
		local third = newFakeTween()
		TweenLifecycle.track(tweens, first, nil, "Completed")
		TweenLifecycle.track(tweens, second, nil, "Completed")
		TweenLifecycle.track(tweens, third, nil, "Completed")
		TweenLifecycle.cancelAll(tweens)
		assertEqual(#tweens, 0)
		for _, tween in ipairs({ first, second, third }) do
			assertEqual(tween.CancelCount, 1)
			assertEqual(tween.DestroyCount, 1)
		end
	end

	function tests.staleCompletionCannotRemoveReplacementOrReleaseOwner()
		local owner = { Tweens = {}, Active = true }
		local stale = newFakeTween()
		TweenLifecycle.track(owner.Tweens, stale, nil, "Completed")
		local captured = owner.Tweens
		owner.Tweens = {}
		TweenLifecycle.cancelAll(captured)
		local replacement = newFakeTween()
		TweenLifecycle.track(owner.Tweens, replacement, nil, "Completed")
		stale:Fire("Completed")
		assertEqual(owner.Active, true)
		assertEqual(#owner.Tweens, 1)
		assertEqual(owner.Tweens[1], replacement)
		assertEqual(stale.DestroyCount, 1)
		assertEqual(replacement.DestroyCount, 0)
		TweenLifecycle.cancelAll(owner.Tweens)
		assertEqual(replacement.DestroyCount, 1)
	end

	function tests.naturalCallbackCanStartNestedTweenAfterOldDisposal()
		local tweens = {}
		local first = newFakeTween()
		local second = newFakeTween()
		TweenLifecycle.track(tweens, first, function()
			assertEqual(first.DestroyCount, 1)
			assertEqual(#tweens, 0)
			TweenLifecycle.track(tweens, second, nil, "Completed")
		end, "Completed")
		first:Fire("Completed")
		assertEqual(#tweens, 1)
		assertEqual(tweens[1], second)
		assertEqual(first.DestroyCount, 1)
		assertEqual(second.DestroyCount, 0)
		second:Fire("Completed")
		assertEqual(#tweens, 0)
		assertEqual(second.DestroyCount, 1)
	end

	return tests
end

return TweenLifecycleSpec

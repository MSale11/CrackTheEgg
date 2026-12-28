local EffectPoolMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error(string.format("expected %s, got %s", tostring(expected), tostring(actual)), 2)
	end
end

function EffectPoolMathSpec.run(EffectPoolMath)
	local tests = {}

	function tests.releasedEntriesAreReusedAndStaleGenerationsCannotReleaseThem()
		local pool = EffectPoolMath.newPool(2)
		local first = EffectPoolMath.acquire(pool)
		local firstGeneration = first.Generation
		assertEqual(EffectPoolMath.release(pool, first, firstGeneration), true)
		assertEqual(EffectPoolMath.release(pool, first, firstGeneration), false)
		local reused = EffectPoolMath.acquire(pool)
		assertEqual(reused == first, true)
		assertEqual(reused.Generation > firstGeneration, true)
		assertEqual(EffectPoolMath.release(pool, reused, firstGeneration), false)
		assertEqual(reused.Active, true)
		assertEqual(EffectPoolMath.release(pool, reused, reused.Generation), true)
	end

	function tests.cappedPoolRecyclesOldestActiveEntryWithoutGrowing()
		local pool = EffectPoolMath.newPool(2)
		local first = EffectPoolMath.acquire(pool)
		local second = EffectPoolMath.acquire(pool)
		local recycled = nil
		local third = EffectPoolMath.acquire(pool, {
			recycle = function(entry)
				recycled = entry
			end,
		})
		assertEqual(third == first, true)
		assertEqual(recycled == first, true)
		assertEqual(second.Active, true)
		assertEqual(#pool.Active, 2)
		assertEqual(#pool.Available, 0)
		assertEqual(pool.Total, 2)
		assertEqual(EffectPoolMath.release(pool, second, second.Generation), true)
		assertEqual(EffectPoolMath.release(pool, third, third.Generation), true)
		assertEqual(#pool.Available, 2)
	end

	function tests.invalidPoolsAndDiscardedEntriesAreNotReused()
		assertEqual(EffectPoolMath.newPool(nil), nil)
		assertEqual(EffectPoolMath.newPool(0), nil)
		assertEqual(EffectPoolMath.newPool(-1), nil)
		assertEqual(EffectPoolMath.newPool(1.5), nil)
		local pool = EffectPoolMath.newPool(1)
		local discarded = EffectPoolMath.acquire(pool)
		assertEqual(EffectPoolMath.discard(pool, discarded), true)
		assertEqual(EffectPoolMath.discard(pool, discarded), false)
		assertEqual(discarded.Retired, true)
		assertEqual(pool.Total, 0)
		assertEqual(#pool.Active, 0)
		assertEqual(#pool.Available, 0)
		local replacement = EffectPoolMath.acquire(pool)
		assertEqual(replacement == discarded, false)
		assertEqual(pool.Total, 1)
	end

	return tests
end

return EffectPoolMathSpec

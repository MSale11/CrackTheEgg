local JuiceMathSpec = {}

local function assertEqual(actual, expected)
	if actual ~= expected then
		error(string.format("expected %s, got %s", tostring(expected), tostring(actual)), 2)
	end
end

local function assertNear(actual, expected)
	if math.abs(actual - expected) > 0.00001 then
		error(string.format("expected %.5f, got %.5f", expected, actual), 2)
	end
end

local function magnitude(offset)
	local total = 0
	for _, value in pairs(offset) do
		total += math.abs(value)
	end
	return total
end

function JuiceMathSpec.run(JuiceMath, JuiceConfig)
	local tests = {}

	function tests.layerStylesCoverElementsAndNeutralFallback()
		for _, element in ipairs({ "Neutral", "Cryo", "Volt", "Pyro", "Void" }) do
			local style = JuiceMath.getLayerStyle(element, JuiceConfig)
			assertEqual(style ~= nil, true)
			assertEqual(style.Brightness > 0, true)
			assertEqual(style.Range > 0, true)
			for _, component in pairs(style.Color) do
				assertEqual(component >= 0 and component <= 1, true)
			end
		end
		assertEqual(JuiceMath.getLayerStyle("Unknown", JuiceConfig), JuiceConfig.LayerStyles.Neutral)
		assertEqual(JuiceMath.getLayerStyle(nil, JuiceConfig), JuiceConfig.LayerStyles.Neutral)
		assertEqual(JuiceMath.getLayerStyle("Cryo", JuiceConfig) == JuiceMath.getLayerStyle("Void", JuiceConfig), false)
	end

	function tests.shakeIsDeterministicDecaysAndExpires()
		local first = JuiceMath.getShakeOffset(0, JuiceConfig)
		local second = JuiceMath.getShakeOffset(0, JuiceConfig)
		assertEqual(first.X, second.X)
		assertEqual(first.Yaw, second.Yaw)
		assertEqual(magnitude(first) > 0, true)
		local late = JuiceMath.getShakeOffset(JuiceConfig.ShakeDuration * 0.99, JuiceConfig)
		assertEqual(magnitude(late) < magnitude(first), true)
		assertEqual(JuiceMath.getShakeOffset(JuiceConfig.ShakeDuration, JuiceConfig), nil)
		assertEqual(JuiceMath.getShakeOffset(-1, JuiceConfig), nil)
	end

	function tests.zoomWeightPeaksMidpointAndReturnsToZero()
		local duration = JuiceConfig.HatchZoomDuration
		local maximum = JuiceConfig.HatchZoomMaxWeight
		assertNear(JuiceMath.getZoomWeight(0, duration, maximum), 0)
		assertNear(JuiceMath.getZoomWeight(duration / 2, duration, maximum), maximum)
		assertNear(JuiceMath.getZoomWeight(duration, duration, maximum), 0)
		assertNear(JuiceMath.getZoomWeight(duration + 1, duration, maximum), 0)
		assertNear(JuiceMath.getZoomWeight(0.1, 0, maximum), 0)
	end

	function tests.debrisVelocitiesAreDeterministicRadialAndUpward()
		local velocities = {}
		for index = 1, JuiceConfig.DebrisPerBurst do
			local velocity = JuiceMath.getDebrisVelocity(index, JuiceConfig.DebrisPerBurst, JuiceConfig)
			assertEqual(velocity ~= nil, true)
			assertEqual(velocity.Y > 0, true)
			assertEqual(velocity.X == velocity.X and velocity.Z == velocity.Z, true)
			table.insert(velocities, velocity)
		end
		local repeated = JuiceMath.getDebrisVelocity(1, JuiceConfig.DebrisPerBurst, JuiceConfig)
		assertNear(velocities[1].X, repeated.X)
		assertNear(velocities[1].Y, repeated.Y)
		assertNear(velocities[1].Z, repeated.Z)
		assertEqual(velocities[1].X == velocities[2].X or velocities[1].Z ~= velocities[2].Z, true)
		assertEqual(JuiceMath.getDebrisVelocity(0, 10, JuiceConfig), nil)
		assertEqual(JuiceMath.getDebrisVelocity(1, 0, JuiceConfig), nil)
	end

	function tests.damageTextFormatsCritsAndThousands()
		assertEqual(JuiceMath.formatDamageText(1250, "Weakspot"), "CRIT! 1,250")
		assertEqual(JuiceMath.formatDamageText(1250, "Cannon"), "1,250")
		assertEqual(JuiceMath.formatDamageText(0.25, "Weakspot"), "CRIT! 0.2")
		assertEqual(JuiceMath.formatDamageText(0, "Weakspot"), nil)
		assertEqual(JuiceMath.formatDamageText(0 / 0, "Weakspot"), nil)
		assertEqual(JuiceMath.formatInteger(1234567), "1,234,567")
	end

	function tests.effectActivityHonorsModalAndExpiration()
		assertEqual(JuiceMath.isEffectActive(false, 10, 11), true)
		assertEqual(JuiceMath.isEffectActive(true, 10, 11), false)
		assertEqual(JuiceMath.isEffectActive(false, 11, 11), false)
		assertEqual(JuiceMath.isEffectActive(false, 12, 11), false)
		assertEqual(JuiceMath.isEffectActive(false, 10, nil), false)
	end

	function tests.hitSoundKindsAreExclusiveAndElementAware()
		assertEqual(JuiceMath.getHitSoundKind("Cannon", "Neutral"), "Impact")
		assertEqual(JuiceMath.getHitSoundKind("Pet", "Cryo"), "Crystal")
		assertEqual(JuiceMath.getHitSoundKind("Weakspot", "Cryo"), "Weakspot")
		assertEqual(JuiceMath.getHitSoundKind("Receipt", "Void"), "Impact")
	end

	function tests.ownerAudioMixUsesOfficialAssetsAndCaps()
		local audio = JuiceConfig.Audio
		assertEqual(audio.MaxDistance, 250)
		assertEqual(audio.Impact.SoundId, "rbxassetid://9118628948")
		assertNear(audio.Impact.Volume, 0.35)
		assertEqual(audio.Impact.MaxActive, 6)
		assertEqual(audio.Crystal.SoundId, "rbxassetid://9126073011")
		assertNear(audio.Crystal.Volume, 0.45)
		assertEqual(audio.Crystal.MaxActive, 4)
		assertEqual(audio.Weakspot.SoundId, "rbxassetid://9126072433")
		assertNear(audio.Weakspot.Volume, 0.55)
		assertEqual(audio.Weakspot.MaxActive, 4)
		assertEqual(audio.Hatch.SoundId, "rbxassetid://1836370118")
		assertNear(audio.Hatch.Volume, 0.70)
		assertEqual(audio.Hatch.MaxActive, 1)
	end

	return tests
end

return JuiceMathSpec

local PetAnimationMath = {}

function PetAnimationMath.phaseForUid(uid)
  local hash = 0
  for index = 1, #(uid or "") do
    hash = (hash * 33 + string.byte(uid, index)) % 100000
  end
  return hash / 100000 * math.pi * 2
end

function PetAnimationMath.getIdleOffset(time, phase, config)
  if not config.Enabled then
    return 0, 0
  end
  local bob = math.sin(time * config.Speed + phase) * config.BobHeight
  local sway = math.sin(time * config.SwaySpeed + phase * 0.73) * config.SwayRadians
  return bob, sway
end

return PetAnimationMath

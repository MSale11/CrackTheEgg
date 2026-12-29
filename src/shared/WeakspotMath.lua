local WeakspotMath = {}

local function finiteNumber(value)
  local number = tonumber(value)
  if number == nil or number ~= number or math.abs(number) == math.huge then
    return nil
  end
  return number
end

local function distance(first, second)
  local x = first.X - second.X
  local y = first.Y - second.Y
  local z = first.Z - second.Z
  return math.sqrt(x * x + y * y + z * z)
end

function WeakspotMath.createStates(directions, count)
  local states = {}
  if type(directions) ~= "table" then
    return states
  end
  local total = math.clamp(math.floor(finiteNumber(count) or 0), 0, #directions)
  for index = 1, total do
    states[index] = {
      directionIndex = index,
      hits = 0,
      active = true,
    }
  end
  return states
end

function WeakspotMath.recordHit(state, hitsRequired)
  if type(state) ~= "table" or state.active == false then
    return 0, false
  end
  local hits = math.max(0, math.floor(finiteNumber(state.hits) or 0)) + 1
  local required = math.max(1, math.floor(finiteNumber(hitsRequired) or 1))
  return hits, hits >= required
end

function WeakspotMath.chooseRespawnDirection(states, respawningIndex, directions, armorDirections, shellSize, projector)
  if type(states) ~= "table" or type(directions) ~= "table" or type(projector) ~= "function" then
    return nil
  end
  local current = states[respawningIndex]
  if type(current) ~= "table" then
    return nil
  end
  local occupied = {}
  for index, state in pairs(states) do
    if index ~= respawningIndex and type(state) == "table" and state.active ~= false then
      local directionIndex = tonumber(state.directionIndex)
      if directionIndex then
        occupied[directionIndex] = true
      end
    end
  end
  local currentSurface = projector(directions[current.directionIndex], shellSize)
  local bestIndex = nil
  local bestScore = -1
  for candidateIndex, direction in ipairs(directions) do
    if candidateIndex ~= current.directionIndex and not occupied[candidateIndex] then
      local candidate = projector(direction, shellSize)
      if candidate and (not currentSurface or distance(candidate.Position, currentSurface.Position) > 0.0001) then
        local score = math.huge
        for index, state in pairs(states) do
          if index ~= respawningIndex and type(state) == "table" and state.active ~= false then
            local other = projector(directions[state.directionIndex], shellSize)
            if other then
              score = math.min(score, distance(candidate.Position, other.Position))
            end
          end
        end
        for _, armorDirection in ipairs(armorDirections or {}) do
          local armor = projector(armorDirection, shellSize)
          if armor then
            score = math.min(score, distance(candidate.Position, armor.Position))
          end
        end
        if score > bestScore then
          bestScore = score
          bestIndex = candidateIndex
        end
      end
    end
  end
  return bestIndex
end

return WeakspotMath

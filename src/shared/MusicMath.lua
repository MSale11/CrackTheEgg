local MusicMath = {}

local function isValidIndex(index, trackCount)
  return type(index) == "number"
    and type(trackCount) == "number"
    and index >= 1
    and trackCount >= 1
    and index <= trackCount
    and index % 1 == 0
    and trackCount % 1 == 0
end

function MusicMath.getNextIndex(currentIndex, trackCount)
  if not isValidIndex(currentIndex, trackCount) then
    return nil
  end
  if currentIndex == trackCount then
    return 1
  end
  return currentIndex + 1
end

return MusicMath

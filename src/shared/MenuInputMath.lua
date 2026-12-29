local MenuInputMath = {}

function MenuInputMath.open(activeMenu, requestedMenu)
  if type(requestedMenu) ~= "string" or requestedMenu == "" then
    return activeMenu, nil, false
  end
  if activeMenu == requestedMenu then
    return activeMenu, nil, false
  end
  return requestedMenu, activeMenu, true
end

function MenuInputMath.close(activeMenu, requestedMenu)
  if activeMenu == nil or activeMenu ~= requestedMenu then
    return activeMenu, false
  end
  return nil, true
end

function MenuInputMath.shouldConfigureSeat(suspended)
  return suspended ~= true
end

function MenuInputMath.shouldCorrectModalValue(activeMenu, currentValue, expectedValue)
  return activeMenu ~= nil and currentValue ~= expectedValue
end

return MenuInputMath

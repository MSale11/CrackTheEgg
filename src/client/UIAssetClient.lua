local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIAssetConfig = require(Shared.UIAssetConfig)

local UIAssetClient = {
  Icons = UIAssetConfig.Icons,
  ProceduralIcons = UIAssetConfig.ProceduralIcons,
}

local SIZE = UIAssetConfig.ProceduralSize
local generated = {}
local failed = {}
local proceduralLookup = {}
local fallbackNameById = {}
for _, name in ipairs(UIAssetConfig.ProceduralIcons) do
  proceduralLookup[name] = true
end
for name, iconId in pairs(UIAssetConfig.Icons) do
  fallbackNameById[iconId] = name
end

local C = {
  Dark = Color3.fromRGB(15, 18, 38),
  Navy = Color3.fromRGB(18, 22, 48),
  White = Color3.fromRGB(255, 255, 255),
  Blue = Color3.fromRGB(65, 165, 255),
  BlueDark = Color3.fromRGB(28, 105, 225),
  Cyan = Color3.fromRGB(85, 245, 255),
  Gold = Color3.fromRGB(255, 225, 75),
  GoldDark = Color3.fromRGB(245, 145, 20),
  Orange = Color3.fromRGB(255, 175, 75),
  Green = Color3.fromRGB(115, 235, 75),
  GreenDark = Color3.fromRGB(45, 175, 40),
  Purple = Color3.fromRGB(195, 105, 255),
  PurpleDark = Color3.fromRGB(125, 45, 215),
  Pink = Color3.fromRGB(255, 105, 180),
  Red = Color3.fromRGB(255, 95, 95),
  RedDark = Color3.fromRGB(205, 35, 45),
  Cream = Color3.fromRGB(255, 241, 205),
  Grey = Color3.fromRGB(110, 120, 145),
  GreyDark = Color3.fromRGB(70, 78, 98),
  Steel = Color3.fromRGB(185, 205, 245),
}

local function v(x, y)
  return Vector2.new(x, y)
end

local function circle(image, x, y, radius, color, transparency)
  image:DrawCircle(
    v(x, y),
    radius,
    color,
    transparency or 0,
    Enum.ImageCombineType.AlphaBlend,
    Enum.AntiAliasing.Enabled,
    Enum.ImageAlphaType.Default
  )
end

local function eraseCircle(image, x, y, radius)
  image:DrawCircle(
    v(x, y),
    radius,
    Color3.new(0, 0, 0),
    1,
    Enum.ImageCombineType.Overwrite,
    Enum.AntiAliasing.Enabled,
    Enum.ImageAlphaType.Default
  )
end

local function rectangle(image, x, y, width, height, color, transparency)
  image:DrawRectangle(v(x, y), v(width, height), color, transparency or 0)
end

local function roundedRect(image, x, y, width, height, radius, color, transparency)
  local r = math.min(radius, width / 2, height / 2)
  rectangle(image, x + r, y, width - 2 * r, height, color, transparency)
  rectangle(image, x, y + r, width, height - 2 * r, color, transparency)
  circle(image, x + r, y + r, r, color, transparency)
  circle(image, x + width - r, y + r, r, color, transparency)
  circle(image, x + r, y + height - r, r, color, transparency)
  circle(image, x + width - r, y + height - r, r, color, transparency)
end

local function triangle(image, a, b, c, color, transparency)
  image:DrawTriangle(a, b, c, color, transparency or 0)
end

local function thickLine(image, a, b, width, color, transparency)
  local length = (b - a).Magnitude
  local steps = math.max(1, math.ceil(length / math.max(1, width * 0.45)))
  for index = 0, steps do
    local point = a:Lerp(b, index / steps)
    circle(image, point.X, point.Y, width / 2, color, transparency)
  end
end

local function arc(image, center, radius, startDegrees, endDegrees, width, color)
  local steps = math.max(8, math.ceil(math.abs(endDegrees - startDegrees) / 8))
  local previous = nil
  for index = 0, steps do
    local angle = math.rad(startDegrees + (endDegrees - startDegrees) * index / steps)
    local point = center + v(math.cos(angle) * radius, math.sin(angle) * radius)
    if previous then
      thickLine(image, previous, point, width, color)
    end
    previous = point
  end
end

local function polygon(image, points, color, transparency)
  local center = v(0, 0)
  for _, point in ipairs(points) do
    center += point
  end
  center /= #points
  for index, point in ipairs(points) do
    triangle(image, center, point, points[index % #points + 1], color, transparency)
  end
end

local function star(image, center, outerRadius, innerRadius, color, rotation)
  local points = {}
  for index = 0, 9 do
    local angle = (rotation or -math.pi / 2) + index * math.pi / 5
    local radius = if index % 2 == 0 then outerRadius else innerRadius
    table.insert(points, center + v(math.cos(angle) * radius, math.sin(angle) * radius))
  end
  polygon(image, points, color)
end

local function gloss(image, x, y, width, height, radius)
  roundedRect(image, x, y, width, height, radius, C.White, 0.68)
end

local function drawBackpack(image)
  thickLine(image, v(46, 38), v(46, 24), 10, C.Dark)
  thickLine(image, v(46, 24), v(82, 24), 10, C.Dark)
  thickLine(image, v(82, 24), v(82, 38), 10, C.Dark)
  roundedRect(image, 28, 32, 72, 82, 16, C.Dark)
  roundedRect(image, 34, 36, 60, 72, 12, C.Blue)
  roundedRect(image, 40, 70, 48, 36, 9, C.Dark)
  roundedRect(image, 45, 73, 38, 28, 7, C.Orange)
  rectangle(image, 39, 48, 8, 30, C.BlueDark)
  rectangle(image, 81, 48, 8, 30, C.BlueDark)
  roundedRect(image, 54, 80, 20, 8, 3, C.Gold)
  gloss(image, 43, 42, 34, 12, 6)
end

local function drawCollection(image)
  circle(image, 34, 40, 18, C.Dark)
  circle(image, 34, 40, 12, C.Gold)
  eraseCircle(image, 34, 40, 7)
  circle(image, 94, 40, 18, C.Dark)
  circle(image, 94, 40, 12, C.Gold)
  eraseCircle(image, 94, 40, 7)
  roundedRect(image, 38, 14, 52, 54, 10, C.Dark)
  roundedRect(image, 44, 18, 40, 44, 7, C.Gold)
  rectangle(image, 58, 64, 12, 24, C.Dark)
  rectangle(image, 62, 64, 8, 24, C.GoldDark)
  roundedRect(image, 36, 88, 56, 18, 7, C.Dark)
  roundedRect(image, 42, 88, 44, 11, 5, C.Gold)
  star(image, v(64, 39), 15, 7, C.Cream)
  gloss(image, 49, 23, 12, 24, 6)
end

local function drawQuests(image)
  roundedRect(image, 28, 14, 72, 100, 12, C.Dark)
  roundedRect(image, 35, 20, 58, 88, 8, C.Cream)
  roundedRect(image, 25, 18, 78, 18, 8, C.Dark)
  roundedRect(image, 31, 20, 66, 11, 5, C.Orange)
  roundedRect(image, 25, 96, 78, 18, 8, C.Dark)
  roundedRect(image, 31, 98, 66, 11, 5, C.Orange)
  for index = 0, 2 do
    thickLine(image, v(45, 48 + index * 15), v(80, 48 + index * 15), 4, C.GreyDark)
  end
  thickLine(image, v(72, 82), v(80, 90), 7, C.GreenDark)
  thickLine(image, v(80, 90), v(96, 66), 7, C.GreenDark)
  gloss(image, 41, 38, 10, 42, 5)
end

local function drawShop(image)
  thickLine(image, v(18, 24), v(32, 24), 8, C.Dark)
  thickLine(image, v(32, 24), v(42, 82), 8, C.Dark)
  polygon(image, { v(34, 36), v(110, 36), v(96, 82), v(44, 82) }, C.Dark)
  polygon(image, { v(41, 43), v(101, 43), v(90, 74), v(49, 74) }, C.Cyan)
  for _, x in ipairs({ 52, 70, 88 }) do
    thickLine(image, v(x, 46), v(x - 3, 72), 4, C.BlueDark)
  end
  thickLine(image, v(42, 86), v(96, 86), 8, C.Dark)
  circle(image, 50, 102, 12, C.Dark)
  circle(image, 50, 102, 6, C.Steel)
  circle(image, 90, 102, 12, C.Dark)
  circle(image, 90, 102, 6, C.Steel)
  gloss(image, 48, 47, 36, 8, 4)
end

local function drawOptions(image)
  for index = 0, 2 do
    local y = 34 + index * 30
    thickLine(image, v(22, y), v(106, y), 8, C.Dark)
    thickLine(image, v(25, y), v(103, y), 4, C.Steel)
    local x = if index == 1 then 82 else 46
    circle(image, x, y, 13, C.Dark)
    circle(image, x, y, 9, C.Blue)
    circle(image, x - 3, y - 3, 3, C.White, 0.35)
  end
end

local function drawCoins(image)
  circle(image, 64, 68, 54, C.Dark)
  circle(image, 64, 64, 49, C.GoldDark)
  circle(image, 64, 60, 43, C.Gold)
  circle(image, 64, 60, 34, C.Orange)
  circle(image, 64, 60, 30, C.Gold)
  thickLine(image, v(64, 34), v(64, 86), 7, C.GoldDark)
  thickLine(image, v(48, 45), v(76, 45), 7, C.GoldDark)
  thickLine(image, v(48, 75), v(76, 75), 7, C.GoldDark)
  thickLine(image, v(48, 45), v(48, 59), 7, C.GoldDark)
  thickLine(image, v(76, 61), v(76, 75), 7, C.GoldDark)
  thickLine(image, v(48, 59), v(76, 59), 7, C.GoldDark)
  circle(image, 45, 37, 13, C.White, 0.35)
end

local function drawGems(image)
  polygon(image, { v(64, 6), v(118, 44), v(64, 122), v(10, 44) }, C.Dark)
  polygon(image, { v(64, 14), v(108, 46), v(64, 110), v(20, 46) }, C.PurpleDark)
  polygon(image, { v(64, 14), v(86, 46), v(64, 110), v(42, 46) }, C.Purple)
  polygon(image, { v(20, 46), v(42, 46), v(64, 110) }, C.Pink)
  thickLine(image, v(20, 46), v(108, 46), 4, C.White, 0.35)
  thickLine(image, v(64, 14), v(42, 46), 4, C.White, 0.35)
  thickLine(image, v(64, 14), v(86, 46), 4, C.White, 0.35)
  triangle(image, v(42, 46), v(58, 24), v(52, 46), C.White, 0.35)
end

local function drawClose(image)
  circle(image, 64, 68, 55, C.Dark)
  circle(image, 64, 64, 49, C.RedDark)
  circle(image, 64, 60, 43, C.Red)
  thickLine(image, v(43, 39), v(85, 81), 10, C.White)
  thickLine(image, v(85, 39), v(43, 81), 10, C.White)
  circle(image, 45, 35, 12, C.White, 0.28)
end

local function drawFusion(image)
  roundedRect(image, 48, 10, 32, 44, 7, C.Dark)
  roundedRect(image, 54, 14, 20, 36, 5, C.Steel)
  polygon(image, { v(55, 40), v(114, 112), v(14, 112) }, C.Dark)
  polygon(image, { v(61, 52), v(101, 101), v(27, 101) }, C.Purple)
  polygon(image, { v(43, 82), v(85, 82), v(101, 101), v(27, 101) }, C.Cyan)
  circle(image, 52, 76, 7, C.White, 0.45)
  circle(image, 76, 64, 5, C.White, 0.45)
  star(image, v(102, 28), 15, 6, C.Gold)
  star(image, v(24, 44), 10, 4, C.White)
  gloss(image, 57, 18, 8, 20, 4)
end

local function drawRebirth(image)
  arc(image, v(64, 66), 43, -80, 115, 13, C.Dark)
  arc(image, v(64, 66), 43, -80, 115, 8, C.Gold)
  arc(image, v(64, 66), 43, 100, 295, 13, C.Dark)
  arc(image, v(64, 66), 43, 100, 295, 8, C.Green)
  polygon(image, { v(98, 20), v(112, 48), v(82, 43) }, C.Gold)
  polygon(image, { v(30, 112), v(16, 84), v(46, 89) }, C.Green)
  star(image, v(64, 66), 25, 11, C.Gold)
end

local function drawRecycle(image)
  arc(image, v(64, 66), 40, -90, 25, 15, C.Dark)
  arc(image, v(64, 66), 40, -90, 25, 9, C.Green)
  arc(image, v(64, 66), 40, 30, 145, 15, C.Dark)
  arc(image, v(64, 66), 40, 30, 145, 9, C.Green)
  arc(image, v(64, 66), 40, 150, 265, 15, C.Dark)
  arc(image, v(64, 66), 40, 150, 265, 9, C.Green)
  polygon(image, { v(98, 22), v(116, 48), v(82, 46) }, C.Green)
  polygon(image, { v(28, 92), v(12, 66), v(46, 70) }, C.Green)
  polygon(image, { v(48, 116), v(80, 116), v(64, 88) }, C.Green)
end

local function drawCannon(image)
  thickLine(image, v(30, 90), v(94, 38), 34, C.Dark)
  thickLine(image, v(32, 86), v(92, 40), 24, C.Grey)
  circle(image, 96, 36, 20, C.Dark)
  circle(image, 96, 36, 13, C.Steel)
  circle(image, 96, 36, 8, C.Navy)
  roundedRect(image, 20, 82, 56, 24, 8, C.Dark)
  roundedRect(image, 26, 84, 44, 15, 6, C.GoldDark)
  circle(image, 42, 104, 15, C.Dark)
  circle(image, 42, 104, 8, C.Grey)
  thickLine(image, v(74, 78), v(92, 100), 10, C.Dark)
  gloss(image, 48, 66, 28, 8, 4)
end

local function drawFireRate(image)
  roundedRect(image, 52, 8, 24, 16, 5, C.Dark)
  roundedRect(image, 57, 10, 14, 12, 4, C.Gold)
  circle(image, 64, 70, 50, C.Dark)
  circle(image, 64, 70, 42, C.GoldDark)
  circle(image, 64, 70, 35, C.Steel)
  circle(image, 64, 70, 29, C.BlueDark)
  thickLine(image, v(64, 70), v(64, 45), 6, C.White)
  thickLine(image, v(64, 70), v(84, 80), 6, C.Gold)
  circle(image, 64, 70, 6, C.White)
  thickLine(image, v(92, 34), v(104, 22), 8, C.Dark)
  gloss(image, 43, 43, 14, 20, 7)
end

local function drawShellBreaker(image)
  polygon(image, { v(64, 8), v(110, 26), v(102, 82), v(64, 120), v(26, 82), v(18, 26) }, C.Dark)
  polygon(image, { v(64, 17), v(100, 32), v(93, 77), v(64, 108), v(35, 77), v(28, 32) }, C.BlueDark)
  polygon(image, { v(64, 17), v(100, 32), v(93, 77), v(64, 108) }, C.Blue)
  thickLine(image, v(72, 28), v(52, 58), 8, C.Gold)
  thickLine(image, v(52, 58), v(72, 72), 8, C.Gold)
  thickLine(image, v(72, 72), v(56, 96), 8, C.Gold)
  gloss(image, 37, 32, 12, 30, 6)
end

local function drawAutoTurret(image)
  polygon(image, { v(28, 12), v(100, 74), v(66, 78), v(52, 112), v(28, 12) }, C.Dark)
  polygon(image, { v(36, 26), v(88, 70), v(60, 70), v(48, 96), v(36, 26) }, C.Gold)
  for index = 0, 4 do
    local angle = -2.6 + index * 0.32
    local a = v(64, 64) + v(math.cos(angle) * 48, math.sin(angle) * 48)
    local b = v(64, 64) + v(math.cos(angle) * 60, math.sin(angle) * 60)
    thickLine(image, a, b, 5, C.Gold)
  end
  gloss(image, 40, 32, 10, 26, 5)
end

local function drawPetSlots(image)
  roundedRect(image, 16, 82, 96, 26, 8, C.Dark)
  roundedRect(image, 23, 84, 82, 17, 6, C.Purple)
  roundedRect(image, 34, 58, 60, 28, 8, C.Dark)
  roundedRect(image, 40, 60, 48, 20, 6, C.Blue)
  circle(image, 64, 38, 22, C.Dark)
  circle(image, 64, 38, 16, C.Gold)
  star(image, v(64, 38), 12, 5, C.Cream)
  gloss(image, 29, 88, 54, 6, 3)
end

local function drawCombatBundle(image)
  polygon(image, { v(64, 8), v(108, 26), v(100, 82), v(64, 118), v(28, 82), v(20, 26) }, C.Dark)
  polygon(image, { v(64, 17), v(99, 32), v(92, 77), v(64, 106), v(36, 77), v(29, 32) }, C.GoldDark)
  star(image, v(64, 58), 30, 13, C.Gold)
  thickLine(image, v(38, 92), v(90, 40), 9, C.RedDark)
  thickLine(image, v(42, 88), v(88, 42), 4, C.White)
end

local function drawCoinBoost(image)
  drawCoins(image)
  circle(image, 100, 96, 24, C.Dark)
  circle(image, 100, 96, 19, C.Green)
  thickLine(image, v(100, 84), v(100, 108), 6, C.White)
  thickLine(image, v(88, 96), v(112, 96), 6, C.White)
end

local function drawDamageBoost(image)
  polygon(image, { v(90, 8), v(112, 18), v(102, 42), v(42, 102), v(22, 82), v(90, 8) }, C.Dark)
  polygon(image, { v(90, 18), v(102, 24), v(96, 36), v(44, 88), v(36, 80), v(90, 18) }, C.Red)
  thickLine(image, v(28, 92), v(48, 112), 10, C.GoldDark)
  thickLine(image, v(18, 102), v(38, 82), 8, C.Gold)
  star(image, v(34, 32), 18, 7, C.Gold)
  star(image, v(96, 88), 13, 5, C.White)
end

local function drawTeamSlot(image)
  circle(image, 44, 38, 20, C.Dark)
  circle(image, 44, 38, 14, C.Blue)
  circle(image, 86, 38, 20, C.Dark)
  circle(image, 86, 38, 14, C.Purple)
  roundedRect(image, 14, 64, 60, 46, 14, C.Dark)
  roundedRect(image, 20, 68, 48, 36, 11, C.BlueDark)
  roundedRect(image, 56, 64, 60, 46, 14, C.Dark)
  roundedRect(image, 62, 68, 48, 36, 11, C.PurpleDark)
  star(image, v(64, 28), 13, 5, C.Gold)
end

local function drawLuck(image)
  for _, point in ipairs({ v(44, 40), v(84, 40), v(44, 78), v(84, 78) }) do
    circle(image, point.X, point.Y, 25, C.Dark)
    circle(image, point.X, point.Y, 19, C.Green)
    circle(image, point.X - 5, point.Y - 5, 6, C.White, 0.3)
  end
  thickLine(image, v(66, 82), v(88, 116), 10, C.Dark)
  thickLine(image, v(66, 82), v(88, 116), 6, C.GreenDark)
  star(image, v(104, 24), 14, 5, C.Gold)
end

local function drawWarning(image)
  polygon(image, { v(64, 8), v(120, 112), v(8, 112) }, C.Dark)
  polygon(image, { v(64, 20), v(108, 102), v(20, 102) }, C.Gold)
  thickLine(image, v(64, 42), v(64, 76), 10, C.RedDark)
  circle(image, 64, 91, 6, C.RedDark)
  gloss(image, 46, 42, 8, 24, 4)
end

local function drawCheck(image)
  circle(image, 64, 68, 55, C.Dark)
  circle(image, 64, 64, 48, C.GreenDark)
  circle(image, 64, 60, 41, C.Green)
  thickLine(image, v(34, 62), v(55, 82), 11, C.White)
  thickLine(image, v(55, 82), v(96, 38), 11, C.White)
  circle(image, 44, 35, 11, C.White, 0.3)
end

local function drawLock(image)
  arc(image, v(64, 54), 30, 180, 360, 14, C.Dark)
  arc(image, v(64, 54), 30, 180, 360, 8, C.Grey)
  roundedRect(image, 24, 54, 80, 62, 12, C.Dark)
  roundedRect(image, 31, 60, 66, 49, 9, C.GoldDark)
  roundedRect(image, 36, 64, 56, 39, 7, C.Gold)
  circle(image, 64, 80, 8, C.Dark)
  rectangle(image, 60, 82, 8, 14, C.Dark)
  gloss(image, 42, 68, 28, 8, 4)
end

local function drawStar(image)
  star(image, v(64, 68), 58, 25, C.Dark)
  star(image, v(64, 62), 49, 21, C.Gold)
  star(image, v(64, 62), 25, 11, C.Cream)
  circle(image, 43, 35, 10, C.White, 0.35)
end

local function drawPet(image)
  roundedRect(image, 34, 62, 60, 48, 22, C.Dark)
  roundedRect(image, 40, 66, 48, 38, 18, C.Steel)
  for _, point in ipairs({ v(30, 48), v(52, 30), v(78, 30), v(100, 48) }) do
    circle(image, point.X, point.Y, 17, C.Dark)
    circle(image, point.X, point.Y, 12, C.Steel)
  end
  gloss(image, 48, 72, 24, 10, 5)
end

local function drawTrait(image)
  polygon(image, { v(18, 28), v(78, 12), v(114, 48), v(98, 108), v(38, 116), v(12, 76) }, C.Dark)
  polygon(image, { v(26, 36), v(76, 22), v(102, 52), v(89, 98), v(42, 104), v(22, 72) }, C.Purple)
  circle(image, 76, 42, 10, C.Dark)
  circle(image, 76, 42, 6, C.Cream)
  star(image, v(58, 70), 25, 10, C.Gold)
  gloss(image, 36, 40, 28, 9, 4)
end

local function drawRarity(image)
  polygon(image, { v(64, 6), v(94, 42), v(64, 78), v(34, 42) }, C.Dark)
  polygon(image, { v(64, 14), v(86, 42), v(64, 68), v(42, 42) }, C.Purple)
  polygon(image, { v(28, 50), v(52, 78), v(28, 108), v(4, 78) }, C.Dark)
  polygon(image, { v(28, 58), v(44, 78), v(28, 98), v(12, 78) }, C.Blue)
  polygon(image, { v(100, 50), v(124, 78), v(100, 108), v(76, 78) }, C.Dark)
  polygon(image, { v(100, 58), v(116, 78), v(100, 98), v(84, 78) }, C.Gold)
  thickLine(image, v(64, 82), v(64, 118), 8, C.White)
  polygon(image, { v(64, 78), v(48, 96), v(80, 96) }, C.White)
end

local drawers = {
  Backpack = drawBackpack,
  Collection = drawCollection,
  Quests = drawQuests,
  Shop = drawShop,
  Options = drawOptions,
  Coins = drawCoins,
  Gems = drawGems,
  Close = drawClose,
  Fusion = drawFusion,
  Rebirth = drawRebirth,
  Recycle = drawRecycle,
  Cannon = drawCannon,
  FireRate = drawFireRate,
  ShellBreaker = drawShellBreaker,
  AutoTurret = drawAutoTurret,
  PetSlots = drawPetSlots,
  CombatBundle = drawCombatBundle,
  CoinBoost = drawCoinBoost,
  DamageBoost = drawDamageBoost,
  TeamSlot = drawTeamSlot,
  Luck = drawLuck,
  Warning = drawWarning,
  Check = drawCheck,
  Lock = drawLock,
  Star = drawStar,
  Pet = drawPet,
  Trait = drawTrait,
  Rarity = drawRarity,
}

local function canonicalName(name)
  return UIAssetConfig.IconAliases[name] or name
end

local function getProcedural(name)
  local canonical = canonicalName(name)
  if not proceduralLookup[canonical] or not drawers[canonical] then
    return nil
  end
  if generated[canonical] then
    return generated[canonical]
  end
  if failed[canonical] then
    return nil
  end
  local ok, result = pcall(function()
    local image = AssetService:CreateEditableImage({
      Size = Vector2.new(SIZE, SIZE),
    })
    drawers[canonical](image)
    return {
      Content = Content.fromObject(image),
      Image = image,
    }
  end)
  if ok then
    generated[canonical] = result
    return result
  end
  failed[canonical] = true
  return nil
end

local function hideGlyphFallback(icon)
  local glyph = icon:FindFirstChild("GlyphFallback")
  if glyph then
    glyph.Visible = false
  end
end

local function showGlyphFallback(icon, requested)
  local canonical = canonicalName(requested)
  local glyph = icon:FindFirstChild("GlyphFallback")
  if not glyph then
    glyph = Instance.new("TextLabel")
    glyph.Name = "GlyphFallback"
    glyph.BackgroundTransparency = 1
    glyph.BorderSizePixel = 0
    glyph.Position = UDim2.new()
    glyph.Size = UDim2.new(1, 0, 1, 0)
    glyph.Font = Enum.Font.GothamBlack
    glyph.TextColor3 = C.White
    glyph.TextStrokeColor3 = C.Dark
    glyph.TextStrokeTransparency = 0.1
    glyph.TextScaled = true
    glyph.TextWrapped = false
    glyph.TextXAlignment = Enum.TextXAlignment.Center
    glyph.TextYAlignment = Enum.TextYAlignment.Center
    glyph.Active = false
    glyph.Selectable = false
    glyph.Parent = icon
    local constraint = Instance.new("UITextSizeConstraint")
    constraint.MinTextSize = 10
    constraint.MaxTextSize = 64
    constraint.Parent = glyph
    icon:GetPropertyChangedSignal("ZIndex"):Connect(function()
      if glyph.Parent then
        glyph.ZIndex = icon.ZIndex + 1
      end
    end)
  end
  glyph.Text = UIAssetConfig.FallbackGlyphs[canonical] or "?"
  glyph.ZIndex = icon.ZIndex + 1
  glyph.Visible = true
  pcall(function()
    icon.ImageContent = Content.none
  end)
  icon.Image = ""
  icon.Visible = true
  icon:SetAttribute("IconSource", "GlyphFallback")
  return icon
end

function UIAssetClient.createIcon(parent, name, iconId, position, size, proceduralName)
  local icon = parent:FindFirstChild(name)
  if icon and not icon:IsA("ImageLabel") then
    icon:Destroy()
    icon = nil
  end
  if not icon then
    icon = Instance.new("ImageLabel")
    icon.Name = name
    icon.Parent = parent
  end
  icon.BackgroundTransparency = 1
  icon.BorderSizePixel = 0
  icon.Position = position or UDim2.new()
  icon.Size = size or UDim2.new(1, 0, 1, 0)
  icon.ImageColor3 = C.White
  icon.ImageTransparency = 0
  icon.ScaleType = Enum.ScaleType.Fit
  icon.Active = false
  icon.Selectable = false
  if parent:IsA("GuiObject") then
    icon.ZIndex = parent.ZIndex + 1
  end

  local requested = proceduralName or fallbackNameById[iconId] or iconId
  local canonical = requested and canonicalName(requested) or nil
  local entry = requested and getProcedural(requested) or nil
  local contentAssigned = false
  if entry then
    contentAssigned = pcall(function()
      icon.ImageContent = entry.Content
    end)
  end
  local fallbackId = iconId or UIAssetConfig.Icons[requested]
  if contentAssigned then
    hideGlyphFallback(icon)
    icon:SetAttribute("IconSource", "ProceduralEditableImage")
    icon.Visible = true
  elseif canonical == "Close" then
    showGlyphFallback(icon, canonical)
  elseif fallbackId and fallbackId ~= "" then
    hideGlyphFallback(icon)
    pcall(function()
      icon.ImageContent = Content.none
    end)
    icon.Image = fallbackId
    icon:SetAttribute("IconSource", "PackFallback")
    icon.Visible = true
  else
    showGlyphFallback(icon, canonical)
  end
  return icon
end

function UIAssetClient.styleCloseButton(button)
  if button.Name ~= "Close" then
    return
  end
  button.Text = ""
  local icon = UIAssetClient.createIcon(
    button,
    "PackIcon",
    UIAssetClient.Icons.Close,
    UDim2.new(0.08, 0, 0.08, 0),
    UDim2.new(0.84, 0, 0.84, 0),
    "Close"
  )
  icon.ZIndex = button.ZIndex + 2
end

return UIAssetClient

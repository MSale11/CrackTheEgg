local UIThemeConfig = {
  Version = 1,
  Colors = {
    DarkWindowTop = { 48, 56, 115 },
    DarkWindowBottom = { 28, 33, 74 },
    InnerPanel = { 35, 42, 92 },
    InnerDark = { 22, 26, 58 },
    WindowBevel = { 18, 22, 50 },
    PrimaryBlueTop = { 65, 165, 255 },
    PrimaryBlueBottom = { 28, 105, 225 },
    ActionGreenTop = { 115, 235, 75 },
    ActionGreenBottom = { 45, 175, 40 },
    ActionGreenBevel = { 25, 110, 22 },
    ActionGoldTop = { 255, 225, 75 },
    ActionGoldBottom = { 245, 145, 20 },
    ActionPurpleTop = { 195, 105, 255 },
    ActionPurpleBottom = { 125, 45, 215 },
    ActionRedTop = { 255, 95, 95 },
    ActionRedBottom = { 205, 35, 45 },
    LockedGreyTop = { 110, 120, 145 },
    LockedGreyBottom = { 70, 78, 98 },
    SteelBlue = { 135, 175, 255 },
    Navy = { 18, 22, 48 },
    TextOutline = { 15, 18, 38 },
    White = { 255, 255, 255 },
    GoldText = { 255, 215, 65 },
    Mint = { 85, 245, 195 },
    IceBlue = { 185, 205, 245 },
    BossHP = { 255, 75, 145 },
    BossHPBottom = { 205, 35, 95 },
  },
  Gradients = {
    DarkWindow = { "DarkWindowTop", "DarkWindowBottom" },
    PrimaryBlue = { "PrimaryBlueTop", "PrimaryBlueBottom" },
    ActionGreen = { "ActionGreenTop", "ActionGreenBottom" },
    ActionGold = { "ActionGoldTop", "ActionGoldBottom" },
    ActionPurple = { "ActionPurpleTop", "ActionPurpleBottom" },
    ActionRed = { "ActionRedTop", "ActionRedBottom" },
    LockedGrey = { "LockedGreyTop", "LockedGreyBottom" },
    BossHP = { "BossHP", "BossHPBottom" },
  },
  RarityColors = {
    Common = { 110, 120, 145 },
    Rare = { 45, 175, 40 },
    Epic = { 125, 45, 215 },
    Legendary = { 205, 35, 45 },
    Mythic = { 245, 145, 20 },
    Godly = { 85, 245, 195 },
  },
  Radii = {
    Window = 18,
    Card = 12,
    Button = 10,
    PillScale = 0.5,
  },
  Metrics = {
    BottomBevelOffset = 5,
    WindowStroke = 3.5,
    OuterStroke = 3,
    GlossStroke = 2,
    GlossTransparency = 0.25,
    HighlightWidthScale = 0.92,
    HighlightHeightScale = 0.22,
    HighlightTransparency = 0.78,
    NavigationSize = 76,
    NavigationPadding = 10,
    NavigationHorizontalMargin = 16,
    NavigationIconHeightRatio = 0.7,
    NavigationLabelHeightRatio = 0.3,
    FloatingHeaderOffset = -18,
    FloatingHeaderHeight = 52,
    CloseButtonSize = 44,
    PetCardSize = 148,
    PetGridPadding = 10,
  },
  Fonts = {
    Title = "FredokaOne",
    Stats = "GothamBlack",
    Body = "Gotham",
  },
}

function UIThemeConfig.getGradient(name)
  local gradient = UIThemeConfig.Gradients[name]
  if not gradient then
    return nil
  end
  return UIThemeConfig.Colors[gradient[1]], UIThemeConfig.Colors[gradient[2]]
end

function UIThemeConfig.getRarityColor(rarity)
  return UIThemeConfig.RarityColors[rarity] or UIThemeConfig.RarityColors.Common
end

function UIThemeConfig.darken(rgb, amount)
  local factor = 1 - math.clamp(tonumber(amount) or 0.45, 0, 1)
  return {
    math.floor(rgb[1] * factor + 0.5),
    math.floor(rgb[2] * factor + 0.5),
    math.floor(rgb[3] * factor + 0.5),
  }
end

return UIThemeConfig

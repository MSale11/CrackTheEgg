local UIThemeConfigSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function assertRGB(actual, expected, message)
	assertEqual(type(actual), "table", message)
	for index = 1, 3 do
		assertEqual(actual[index], expected[index], (message or "RGB") .. " channel " .. tostring(index))
	end
end

function UIThemeConfigSpec.run(UIThemeConfig, InterfaceShellMath)
	local tests = {}

	function tests.referenceWindowAndActionGradientsAreExact()
		local top, bottom = UIThemeConfig.getGradient("DarkWindow")
		assertRGB(top, { 48, 56, 115 }, "DarkWindow top")
		assertRGB(bottom, { 28, 33, 74 }, "DarkWindow bottom")
		local expected = {
			PrimaryBlue = { { 65, 165, 255 }, { 28, 105, 225 } },
			ActionGreen = { { 115, 235, 75 }, { 45, 175, 40 } },
			ActionGold = { { 255, 225, 75 }, { 245, 145, 20 } },
			ActionPurple = { { 195, 105, 255 }, { 125, 45, 215 } },
			ActionRed = { { 255, 95, 95 }, { 205, 35, 45 } },
			LockedGrey = { { 110, 120, 145 }, { 70, 78, 98 } },
			BossHP = { { 255, 75, 145 }, { 205, 35, 95 } },
		}
		for role, colors in pairs(expected) do
			local roleTop, roleBottom = UIThemeConfig.getGradient(role)
			assertRGB(roleTop, colors[1], role .. " top")
			assertRGB(roleBottom, colors[2], role .. " bottom")
		end
	end

	function tests.referenceMetricsAndFontsAreExact()
		assertEqual(UIThemeConfig.Radii.Window, 18)
		assertEqual(UIThemeConfig.Radii.Card, 12)
		assertEqual(UIThemeConfig.Radii.Button, 10)
		assertEqual(UIThemeConfig.Radii.PillScale, 0.5)
		local metrics = UIThemeConfig.Metrics
		assertEqual(metrics.BottomBevelOffset, 5)
		assertEqual(metrics.WindowStroke, 3.5)
		assertEqual(metrics.GlossStroke, 2)
		assertEqual(metrics.GlossTransparency, 0.25)
		assertEqual(metrics.HighlightWidthScale, 0.92)
		assertEqual(metrics.HighlightHeightScale, 0.22)
		assertEqual(metrics.HighlightTransparency, 0.78)
		assertEqual(metrics.FloatingHeaderOffset, -18)
		assertEqual(metrics.FloatingHeaderHeight, 52)
		assertEqual(metrics.CloseButtonSize, 44)
		assertEqual(metrics.PetCardSize, 148)
		assertEqual(UIThemeConfig.Fonts.Title, "FredokaOne")
		assertEqual(UIThemeConfig.Fonts.Stats, "GothamBlack")
	end

	function tests.navigationMatchesSquareReferenceLayout()
		local navigation = InterfaceShellMath.Navigation
		local metrics = UIThemeConfig.Metrics
		assertEqual(navigation.Width, metrics.NavigationSize)
		assertEqual(navigation.ButtonHeight, metrics.NavigationSize)
		assertEqual(navigation.Padding, metrics.NavigationPadding)
		assertEqual(navigation.HorizontalMargin, metrics.NavigationHorizontalMargin)
		assertEqual(navigation.IconHeightRatio, metrics.NavigationIconHeightRatio)
		assertEqual(navigation.LabelHeightRatio, metrics.NavigationLabelHeightRatio)
	end

	function tests.rarityColorsAndFallbacksAreStable()
		assertRGB(UIThemeConfig.getRarityColor("Common"), { 110, 120, 145 })
		assertRGB(UIThemeConfig.getRarityColor("Rare"), { 45, 175, 40 })
		assertRGB(UIThemeConfig.getRarityColor("Epic"), { 125, 45, 215 })
		assertRGB(UIThemeConfig.getRarityColor("Legendary"), { 205, 35, 45 })
		assertRGB(UIThemeConfig.getRarityColor("Mythic"), { 245, 145, 20 })
		assertRGB(UIThemeConfig.getRarityColor("Godly"), { 85, 245, 195 })
		assertRGB(UIThemeConfig.getRarityColor("Unknown"), UIThemeConfig.RarityColors.Common)
	end

	function tests.gradientAndDarkenHelpersHandleInvalidValues()
		local top, bottom = UIThemeConfig.getGradient("Missing")
		assertEqual(top, nil)
		assertEqual(bottom, nil)
		assertRGB(UIThemeConfig.darken({ 100, 150, 200 }, 0.45), { 55, 83, 110 })
		assertRGB(UIThemeConfig.darken({ 100, 150, 200 }, -1), { 100, 150, 200 })
		assertRGB(UIThemeConfig.darken({ 100, 150, 200 }, 2), { 0, 0, 0 })
	end

	return tests
end

return UIThemeConfigSpec

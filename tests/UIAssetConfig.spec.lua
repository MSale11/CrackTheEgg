local UIAssetConfigSpec = {}

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function UIAssetConfigSpec.run(UIAssetConfig)
	local tests = {}

	function tests.navigationIconsMatchVerifiedPackTemplates()
		assertEqual(UIAssetConfig.Icons.Backpack, "rbxassetid://95338657327605")
		assertEqual(UIAssetConfig.Icons.Collection, "rbxassetid://122400187905753")
		assertEqual(UIAssetConfig.Icons.Quests, "rbxassetid://77359789350483")
		assertEqual(UIAssetConfig.Icons.Shop, "rbxassetid://132000942692847")
		assertEqual(UIAssetConfig.Icons.Options, "rbxassetid://109558273647021")
	end

	function tests.currencyAndCloseIconsMatchVerifiedPackTemplates()
		assertEqual(UIAssetConfig.Icons.Coins, "rbxassetid://132123388448433")
		assertEqual(UIAssetConfig.Icons.Gems, "rbxassetid://108846984313264")
		assertEqual(UIAssetConfig.Icons.Close, "rbxassetid://93352627659643")
	end

	function tests.iconUrisAreValidIndividualAssets()
		assertEqual(UIAssetConfig.SourceAssetId, 96940797507934)
		local count = 0
		for name, iconId in pairs(UIAssetConfig.Icons) do
			count += 1
			assertEqual(type(iconId), "string", name)
			assert(string.match(iconId, "^rbxassetid://%d+$") ~= nil, name)
			assert(iconId ~= "rbxassetid://" .. tostring(UIAssetConfig.SourceAssetId), name)
		end
		assertEqual(count, 8)
	end

	function tests.proceduralIconsAreUniqueAndAliasesResolve()
		assertEqual(UIAssetConfig.ProceduralSize, 128)
		local lookup = {}
		local count = 0
		for _, name in ipairs(UIAssetConfig.ProceduralIcons) do
			count += 1
			assertEqual(type(name), "string")
			assertEqual(lookup[name], nil, "Duplicate procedural icon " .. name)
			lookup[name] = true
		end
		assertEqual(count, 28)
		for alias, target in pairs(UIAssetConfig.IconAliases) do
			assertEqual(lookup[alias], nil, "Alias shadows a canonical icon " .. alias)
			assertEqual(lookup[target], true, "Unknown alias target " .. target)
		end
	end

	function tests.fallbackGlyphsCoverEveryProceduralIcon()
		local count = 0
		for name, glyph in pairs(UIAssetConfig.FallbackGlyphs) do
			count += 1
			assertEqual(type(glyph), "string", name)
			assert(#glyph > 0, "Empty glyph for " .. name)
		end
		assertEqual(count, 28)
		for _, name in ipairs(UIAssetConfig.ProceduralIcons) do
			assertEqual(type(UIAssetConfig.FallbackGlyphs[name]), "string", "Missing glyph for " .. name)
		end
		assertEqual(UIAssetConfig.FallbackGlyphs.Close, "×")
	end

	return tests
end

return UIAssetConfigSpec

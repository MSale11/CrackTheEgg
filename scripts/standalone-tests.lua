local GameConfig = require("../src/shared/GameConfig")
local EggTiers = require("../src/shared/EggTiers")
local AnimalVariants = require("../src/shared/AnimalVariants")
local HatchMath = require("../src/shared/HatchMath")
local HatchRewardMath = require("../src/shared/HatchRewardMath")
local BossMath = require("../src/shared/BossMath")
local ComboMath = require("../src/shared/ComboMath")
local DamageMeterMath = require("../src/shared/DamageMeterMath")
local WeakspotMath = require("../src/shared/WeakspotMath")
local WeakspotVisualMath = require("../src/shared/WeakspotVisualMath")
local MusicMath = require("../src/shared/MusicMath")
local AudioSettingsMath = require("../src/shared/AudioSettingsMath")
local BossEggConfig = require("../src/shared/BossEggConfig")
local BossEggMath = require("../src/shared/BossEggMath")
local CannonConfig = require("../src/shared/CannonConfig")
local TurretMath = require("../src/shared/TurretMath")
local PetCombatMath = require("../src/shared/PetCombatMath")
local PetAnimationMath = require("../src/shared/PetAnimationMath")
local FusionMath = require("../src/shared/FusionMath")
local PetItemConfig = require("../src/shared/PetItemConfig")
local PetItemMath = require("../src/shared/PetItemMath")
local InitGuard = require("../src/shared/InitGuard")
local TraitConfig = require("../src/shared/TraitConfig")
local TraitMath = require("../src/shared/TraitMath")
local MenuInputMath = require("../src/shared/MenuInputMath")
local InterfaceShellMath = require("../src/shared/InterfaceShellMath")
local QuestConfig = require("../src/shared/QuestConfig")
local QuestMath = require("../src/shared/QuestMath")
local UIAssetConfig = require("../src/shared/UIAssetConfig")
local UIThemeConfig = require("../src/shared/UIThemeConfig")
local FormationMath = require("../src/shared/FormationMath")
local PortraitMath = require("../src/shared/PortraitMath")
local StationLayoutMath = require("../src/shared/StationLayoutMath")
local GalleryLayoutMath = require("../src/shared/GalleryLayoutMath")
local NatureDecorConfig = require("../src/shared/NatureDecorConfig")
local RebirthConfig = require("../src/shared/RebirthConfig")
local RebirthMath = require("../src/shared/RebirthMath")
local PetIndexConfig = require("../src/shared/PetIndexConfig")
local PetIndexMath = require("../src/shared/PetIndexMath")
local LeaderboardMath = require("../src/shared/LeaderboardMath")
local JuiceConfig = require("../src/shared/JuiceConfig")
local JuiceMath = require("../src/shared/JuiceMath")
local JoinIntroConfig = require("../src/shared/JoinIntroConfig")
local JoinIntroMath = require("../src/shared/JoinIntroMath")
local CrossPlatformMath = require("../src/shared/CrossPlatformMath")
local EffectPoolMath = require("../src/shared/EffectPoolMath")
local TweenLifecycle = require("../src/shared/TweenLifecycle")
local TelemetryMath = require("../src/shared/TelemetryMath")
local MonetizationConfig = require("../src/shared/MonetizationConfig")
local MonetizationMath = require("../src/shared/MonetizationMath")
local PlayerDataMath = require("../src/shared/PlayerDataMath")
local SessionActionMath = require("../src/shared/SessionActionMath")
local RemoteSchemas = require("../src/shared/RemoteSchemas")
local SchemaValidate = require("../src/shared/SchemaValidate")
local EggTiersSpec = require("../tests/EggTiers.spec")
local AnimalCatalogSpec = require("../tests/AnimalCatalog.spec")
local HatchMathSpec = require("../tests/HatchMath.spec")
local HatchRewardMathSpec = require("../tests/HatchRewardMath.spec")
local BossMathSpec = require("../tests/BossMath.spec")
local ComboMathSpec = require("../tests/ComboMath.spec")
local DamageMeterMathSpec = require("../tests/DamageMeterMath.spec")
local WeakspotMathSpec = require("../tests/WeakspotMath.spec")
local WeakspotVisualMathSpec = require("../tests/WeakspotVisualMath.spec")
local MusicMathSpec = require("../tests/MusicMath.spec")
local AudioSettingsMathSpec = require("../tests/AudioSettingsMath.spec")
local BossEggMathSpec = require("../tests/BossEggMath.spec")
local CannonConfigSpec = require("../tests/CannonConfig.spec")
local TurretMathSpec = require("../tests/TurretMath.spec")
local PetCombatMathSpec = require("../tests/PetCombatMath.spec")
local PetAnimationMathSpec = require("../tests/PetAnimationMath.spec")
local FusionMathSpec = require("../tests/FusionMath.spec")
local PetItemMathSpec = require("../tests/PetItemMath.spec")
local InitGuardSpec = require("../tests/InitGuard.spec")
local TraitMathSpec = require("../tests/TraitMath.spec")
local MenuInputMathSpec = require("../tests/MenuInputMath.spec")
local InterfaceShellMathSpec = require("../tests/InterfaceShellMath.spec")
local QuestMathSpec = require("../tests/QuestMath.spec")
local UIAssetConfigSpec = require("../tests/UIAssetConfig.spec")
local UIThemeConfigSpec = require("../tests/UIThemeConfig.spec")
local FormationMathSpec = require("../tests/FormationMath.spec")
local PortraitMathSpec = require("../tests/PortraitMath.spec")
local SocketScaleCatalogSpec = require("../tests/SocketScaleCatalog.spec")
local StationLayoutMathSpec = require("../tests/StationLayoutMath.spec")
local GalleryLayoutMathSpec = require("../tests/GalleryLayoutMath.spec")
local RebirthMathSpec = require("../tests/RebirthMath.spec")
local PetIndexMathSpec = require("../tests/PetIndexMath.spec")
local LeaderboardMathSpec = require("../tests/LeaderboardMath.spec")
local JuiceMathSpec = require("../tests/JuiceMath.spec")
local JoinIntroMathSpec = require("../tests/JoinIntroMath.spec")
local CrossPlatformMathSpec = require("../tests/CrossPlatformMath.spec")
local EffectPoolMathSpec = require("../tests/EffectPoolMath.spec")
local TweenLifecycleSpec = require("../tests/TweenLifecycle.spec")
local TelemetryMathSpec = require("../tests/TelemetryMath.spec")
local MonetizationMathSpec = require("../tests/MonetizationMath.spec")
local PlayerDataMathSpec = require("../tests/PlayerDataMath.spec")
local RemoteSchemasSpec = require("../tests/RemoteSchemas.spec")
local RemoteWiringManifest = require("../tests/RemoteWiringManifest")
local StabilityAuditSpec = require("../tests/StabilityAudit.spec")
local SessionActionMathSpec = require("../tests/SessionActionMath.spec")

local suites = {
	{ name = "EggTiers", tests = EggTiersSpec.run(EggTiers, GameConfig) },
	{ name = "AnimalCatalog", tests = AnimalCatalogSpec.run(EggTiers, AnimalVariants) },
	{ name = "HatchMath", tests = HatchMathSpec.run(HatchMath, GameConfig, EggTiers) },
	{ name = "HatchRewardMath", tests = HatchRewardMathSpec.run(HatchRewardMath) },
	{ name = "BossMath", tests = BossMathSpec.run(BossMath, GameConfig) },
	{ name = "ComboMath", tests = ComboMathSpec.run(ComboMath, GameConfig) },
	{ name = "DamageMeterMath", tests = DamageMeterMathSpec.run(DamageMeterMath) },
	{ name = "WeakspotMath", tests = WeakspotMathSpec.run(WeakspotMath, BossMath, GameConfig) },
	{ name = "WeakspotVisualMath", tests = WeakspotVisualMathSpec.run(WeakspotVisualMath, GameConfig) },
	{ name = "MusicMath", tests = MusicMathSpec.run(MusicMath, GameConfig) },
	{ name = "AudioSettingsMath", tests = AudioSettingsMathSpec.run(AudioSettingsMath) },
	{ name = "BossEggMath", tests = BossEggMathSpec.run(BossEggMath, BossEggConfig) },
	{ name = "CannonConfig", tests = CannonConfigSpec.run(CannonConfig, GameConfig) },
	{ name = "TurretMath", tests = TurretMathSpec.run(TurretMath) },
	{ name = "PetCombatMath", tests = PetCombatMathSpec.run(PetCombatMath, GameConfig, EggTiers, BossMath) },
	{ name = "PetAnimationMath", tests = PetAnimationMathSpec.run(PetAnimationMath, GameConfig) },
	{ name = "FusionMath", tests = FusionMathSpec.run(FusionMath, GameConfig, EggTiers, TraitConfig) },
	{ name = "PetItemMath", tests = PetItemMathSpec.run(PetItemMath, PetItemConfig, EggTiers, TraitConfig) },
	{ name = "InitGuard", tests = InitGuardSpec.run(InitGuard) },
	{ name = "TraitMath", tests = TraitMathSpec.run(TraitMath, TraitConfig, PetCombatMath, GameConfig, EggTiers) },
	{ name = "MenuInputMath", tests = MenuInputMathSpec.run(MenuInputMath) },
	{ name = "InterfaceShellMath", tests = InterfaceShellMathSpec.run(InterfaceShellMath) },
	{ name = "QuestMath", tests = QuestMathSpec.run(QuestMath, QuestConfig) },
	{ name = "UIAssetConfig", tests = UIAssetConfigSpec.run(UIAssetConfig) },
	{ name = "UIThemeConfig", tests = UIThemeConfigSpec.run(UIThemeConfig, InterfaceShellMath) },
	{ name = "FormationMath", tests = FormationMathSpec.run(FormationMath, GameConfig) },
	{ name = "PortraitMath", tests = PortraitMathSpec.run(PortraitMath, EggTiers, AnimalVariants) },
	{ name = "SocketScaleCatalog", tests = SocketScaleCatalogSpec.run(EggTiers, AnimalVariants, FormationMath, GameConfig) },
	{ name = "StationLayoutMath", tests = StationLayoutMathSpec.run(StationLayoutMath, GameConfig, NatureDecorConfig, FormationMath) },
	{ name = "GalleryLayoutMath", tests = GalleryLayoutMathSpec.run(GalleryLayoutMath, GameConfig, StationLayoutMath, FormationMath, NatureDecorConfig) },
	{ name = "RebirthMath", tests = RebirthMathSpec.run(RebirthMath, RebirthConfig, GameConfig) },
	{ name = "PetIndexMath", tests = PetIndexMathSpec.run(PetIndexMath, PetIndexConfig, EggTiers, RebirthMath, RebirthConfig, GameConfig) },
	{ name = "LeaderboardMath", tests = LeaderboardMathSpec.run(LeaderboardMath) },
	{ name = "JuiceMath", tests = JuiceMathSpec.run(JuiceMath, JuiceConfig) },
	{ name = "JoinIntroMath", tests = JoinIntroMathSpec.run(JoinIntroMath, JoinIntroConfig) },
	{ name = "CrossPlatformMath", tests = CrossPlatformMathSpec.run(CrossPlatformMath, GameConfig) },
	{ name = "EffectPoolMath", tests = EffectPoolMathSpec.run(EffectPoolMath) },
	{ name = "TweenLifecycle", tests = TweenLifecycleSpec.run(TweenLifecycle) },
	{ name = "TelemetryMath", tests = TelemetryMathSpec.run(TelemetryMath) },
	{ name = "MonetizationMath", tests = MonetizationMathSpec.run(MonetizationMath, MonetizationConfig, GameConfig, PetCombatMath) },
	{ name = "PlayerDataMath", tests = PlayerDataMathSpec.run(PlayerDataMath, BossEggConfig) },
	{ name = "RemoteSchemas", tests = RemoteSchemasSpec.run(RemoteSchemas, SchemaValidate, RemoteWiringManifest) },
	{ name = "SessionActionMath", tests = SessionActionMathSpec.run(SessionActionMath) },
	{
		name = "StabilityAudit",
		tests = StabilityAuditSpec.run(
			HatchRewardMath,
			PetIndexMath,
			PetIndexConfig,
			EggTiers,
			BossEggMath,
			BossEggConfig,
			QuestMath,
			QuestConfig,
			PetCombatMath,
			PlayerDataMath,
			RebirthMath,
			RebirthConfig,
			GameConfig,
			BossMath
		),
	},
}

local total = 0
local failures = 0
for _, suite in ipairs(suites) do
	for name, test in pairs(suite.tests) do
		total += 1
		local ok, err = pcall(test)
		if ok then
			print("PASS " .. suite.name .. "." .. name)
		else
			failures += 1
			print("FAIL " .. suite.name .. "." .. name .. ": " .. tostring(err))
		end
	end
end

if failures > 0 then
	error(string.format("%d/%d tests failed", failures, total))
end
print(string.format("%d tests passed", total))

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() then
	return
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local EggTiers = require(Shared.EggTiers)
local AnimalVariants = require(Shared.AnimalVariants)
local HatchMath = require(Shared.HatchMath)
local HatchRewardMath = require(Shared.HatchRewardMath)
local BossMath = require(Shared.BossMath)
local ComboMath = require(Shared.ComboMath)
local DamageMeterMath = require(Shared.DamageMeterMath)
local WeakspotMath = require(Shared.WeakspotMath)
local WeakspotVisualMath = require(Shared.WeakspotVisualMath)
local MusicMath = require(Shared.MusicMath)
local AudioSettingsMath = require(Shared.AudioSettingsMath)
local BossEggConfig = require(Shared.BossEggConfig)
local BossEggMath = require(Shared.BossEggMath)
local CannonConfig = require(Shared.CannonConfig)
local TurretMath = require(Shared.TurretMath)
local PetCombatMath = require(Shared.PetCombatMath)
local PetAnimationMath = require(Shared.PetAnimationMath)
local FusionMath = require(Shared.FusionMath)
local PetItemConfig = require(Shared.PetItemConfig)
local PetItemMath = require(Shared.PetItemMath)
local InitGuard = require(Shared.InitGuard)
local TraitConfig = require(Shared.TraitConfig)
local TraitMath = require(Shared.TraitMath)
local MenuInputMath = require(Shared.MenuInputMath)
local InterfaceShellMath = require(Shared.InterfaceShellMath)
local QuestConfig = require(Shared.QuestConfig)
local QuestMath = require(Shared.QuestMath)
local UIAssetConfig = require(Shared.UIAssetConfig)
local UIThemeConfig = require(Shared.UIThemeConfig)
local FormationMath = require(Shared.FormationMath)
local PortraitMath = require(Shared.PortraitMath)
local StationLayoutMath = require(Shared.StationLayoutMath)
local GalleryLayoutMath = require(Shared.GalleryLayoutMath)
local NatureDecorConfig = require(Shared.NatureDecorConfig)
local RebirthConfig = require(Shared.RebirthConfig)
local RebirthMath = require(Shared.RebirthMath)
local PetIndexConfig = require(Shared.PetIndexConfig)
local PetIndexMath = require(Shared.PetIndexMath)
local LeaderboardMath = require(Shared.LeaderboardMath)
local JuiceConfig = require(Shared.JuiceConfig)
local JuiceMath = require(Shared.JuiceMath)
local JoinIntroConfig = require(Shared.JoinIntroConfig)
local JoinIntroMath = require(Shared.JoinIntroMath)
local CrossPlatformMath = require(Shared.CrossPlatformMath)
local EffectPoolMath = require(Shared.EffectPoolMath)
local TweenLifecycle = require(Shared.TweenLifecycle)
local TelemetryMath = require(Shared.TelemetryMath)
local MonetizationConfig = require(Shared.MonetizationConfig)
local MonetizationMath = require(Shared.MonetizationMath)
local PlayerDataMath = require(Shared.PlayerDataMath)
local SessionActionMath = require(Shared.SessionActionMath)
local RewardRollMath = require(Shared.RewardRollMath)
local RemoteSchemas = require(Shared.RemoteSchemas)
local SchemaValidate = require(Shared.SchemaValidate)
local EggTiersSpec = require(script:WaitForChild("EggTiers.spec"))
local AnimalCatalogSpec = require(script:WaitForChild("AnimalCatalog.spec"))
local HatchMathSpec = require(script:WaitForChild("HatchMath.spec"))
local HatchRewardMathSpec = require(script:WaitForChild("HatchRewardMath.spec"))
local BossMathSpec = require(script:WaitForChild("BossMath.spec"))
local ComboMathSpec = require(script:WaitForChild("ComboMath.spec"))
local DamageMeterMathSpec = require(script:WaitForChild("DamageMeterMath.spec"))
local WeakspotMathSpec = require(script:WaitForChild("WeakspotMath.spec"))
local WeakspotVisualMathSpec = require(script:WaitForChild("WeakspotVisualMath.spec"))
local MusicMathSpec = require(script:WaitForChild("MusicMath.spec"))
local AudioSettingsMathSpec = require(script:WaitForChild("AudioSettingsMath.spec"))
local BossEggMathSpec = require(script:WaitForChild("BossEggMath.spec"))
local CannonConfigSpec = require(script:WaitForChild("CannonConfig.spec"))
local TurretMathSpec = require(script:WaitForChild("TurretMath.spec"))
local PetCombatMathSpec = require(script:WaitForChild("PetCombatMath.spec"))
local PetAnimationMathSpec = require(script:WaitForChild("PetAnimationMath.spec"))
local FusionMathSpec = require(script:WaitForChild("FusionMath.spec"))
local PetItemMathSpec = require(script:WaitForChild("PetItemMath.spec"))
local InitGuardSpec = require(script:WaitForChild("InitGuard.spec"))
local TraitMathSpec = require(script:WaitForChild("TraitMath.spec"))
local MenuInputMathSpec = require(script:WaitForChild("MenuInputMath.spec"))
local InterfaceShellMathSpec = require(script:WaitForChild("InterfaceShellMath.spec"))
local QuestMathSpec = require(script:WaitForChild("QuestMath.spec"))
local UIAssetConfigSpec = require(script:WaitForChild("UIAssetConfig.spec"))
local UIThemeConfigSpec = require(script:WaitForChild("UIThemeConfig.spec"))
local FormationMathSpec = require(script:WaitForChild("FormationMath.spec"))
local PortraitMathSpec = require(script:WaitForChild("PortraitMath.spec"))
local SocketScaleCatalogSpec = require(script:WaitForChild("SocketScaleCatalog.spec"))
local StationLayoutMathSpec = require(script:WaitForChild("StationLayoutMath.spec"))
local GalleryLayoutMathSpec = require(script:WaitForChild("GalleryLayoutMath.spec"))
local RebirthMathSpec = require(script:WaitForChild("RebirthMath.spec"))
local PetIndexMathSpec = require(script:WaitForChild("PetIndexMath.spec"))
local LeaderboardMathSpec = require(script:WaitForChild("LeaderboardMath.spec"))
local JuiceMathSpec = require(script:WaitForChild("JuiceMath.spec"))
local JoinIntroMathSpec = require(script:WaitForChild("JoinIntroMath.spec"))
local CrossPlatformMathSpec = require(script:WaitForChild("CrossPlatformMath.spec"))
local EffectPoolMathSpec = require(script:WaitForChild("EffectPoolMath.spec"))
local TweenLifecycleSpec = require(script:WaitForChild("TweenLifecycle.spec"))
local TelemetryMathSpec = require(script:WaitForChild("TelemetryMath.spec"))
local MonetizationMathSpec = require(script:WaitForChild("MonetizationMath.spec"))
local PlayerDataMathSpec = require(script:WaitForChild("PlayerDataMath.spec"))
local RemoteSchemasSpec = require(script:WaitForChild("RemoteSchemas.spec"))
local RemoteWiringManifest = require(script:WaitForChild("RemoteWiringManifest"))
local StabilityAuditSpec = require(script:WaitForChild("StabilityAudit.spec"))
local SessionActionMathSpec = require(script:WaitForChild("SessionActionMath.spec"))
local RewardRollMathSpec = require(script:WaitForChild("RewardRollMath.spec"))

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
	{ name = "RewardRollMath", tests = RewardRollMathSpec.run(RewardRollMath) },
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
			print("[Tests] PASS " .. suite.name .. "." .. name)
		else
			failures += 1
			warn("[Tests] FAIL " .. suite.name .. "." .. name .. ": " .. tostring(err))
		end
	end
end

if failures > 0 then
	error(string.format("[Tests] %d/%d failed", failures, total))
end
print(string.format("[Tests] %d passed", total))

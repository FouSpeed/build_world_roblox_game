--!strict
-- Lance toutes les suites. Dans la barre de commandes de Studio :
--   print(require(game.ServerStorage.Tests.RunAll).run())
-- Studio garde un module en mémoire après le premier appel : rouvrir le lieu après avoir
-- modifié le code.

local RunAll = {}

function RunAll.run(): string
	-- Le mode turbo (aide de test) fausserait les mesures : coupé le temps des tests.
	local Turbo = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Game.Turbo) :: any
	local turbo = Turbo.value
	Turbo.value = 1
	local ok, result = pcall(RunAll.runAll)
	Turbo.value = turbo
	if not ok then
		error(result, 0)
	end
	return result
end

function RunAll.runAll(): string
	local reports, failed = {}, 0
	local suites = {
		"PlanetTests",
		"GameTests",
		"AnimalTests",
		"TreeTests",
		"SaveTests",
		"SkillTests",
		"VisitTests",
		"UpgradeTests",
		"ObservatoryTests",
		"RelicTests",
		"ExpansionTests",
		"GeneratorTests",
		"CoreTests",
		"RebirthTests",
		"GuestTests",
		"StoreTests",
		"CometTests",
		"TravelerTests",
		"EventTests",
		"FriendTests",
		"LeaderboardTests",
		"OnboardingTests",
		"AutoTests",
		"QualityTests",
		"DailyTests",
		"CollectionTests",
		"BadgeTests",
		"GuideTests",
		"SceneryTests",
		"PaceTests",
	}
	for _, name in suites do
		local report, count = (require(script.Parent:FindFirstChild(name) :: ModuleScript) :: any).run()
		table.insert(reports, report)
		failed += count
	end
	table.insert(reports, 1, if failed == 0 then "TOUT PASSE" else `{failed} ÉCHEC(S)`)
	return table.concat(reports, "\n\n")
end

return RunAll

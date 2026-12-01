--!strict
-- Lance toutes les suites. Dans la barre de commandes de Studio :
--   print(require(game.ServerStorage.Tests.RunAll).run())
-- Studio garde un module en mémoire après le premier appel : rouvrir le lieu après avoir
-- modifié le code.

local RunAll = {}

function RunAll.run(): string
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
		"FriendTests",
		"LeaderboardTests",
		"OnboardingTests",
		"AutoTests",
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

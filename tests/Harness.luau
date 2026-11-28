--!strict
-- Mini cadre de test : une suite est une liste de cas ; un cas échoue s'il lève une erreur.

export type Case = { name: string, body: () -> string? }

export type Suite = {
	test: (self: Suite, name: string, body: () -> string?) -> (),
	run: (self: Suite) -> (string, number),
}

local Harness = {}

function Harness.check(condition: any, message: string)
	if not condition then
		error(message, 2)
	end
end

function Harness.suite(title: string): Suite
	local cases: { Case } = {}
	return {
		test = function(_, name: string, body: () -> string?)
			table.insert(cases, { name = name, body = body })
		end,
		-- Renvoie le rapport et le nombre d'échecs.
		run = function(_)
			local lines, failed = {}, 0
			for _, case in cases do
				local ok, result = pcall(case.body)
				if ok then
					table.insert(lines, `OK    {case.name}{if result then ` : {result}` else ""}`)
				else
					failed += 1
					table.insert(lines, `ÉCHEC {case.name} : {result}`)
				end
				task.wait()
			end
			table.insert(lines, 1, `— {title} : {#cases - failed}/{#cases} réussis`)
			return table.concat(lines, "\n"), failed
		end,
	}
end

return Harness

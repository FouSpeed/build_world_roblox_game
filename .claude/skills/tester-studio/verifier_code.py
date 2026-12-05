"""Écrit le code Luau qui compare les scripts du disque avec ceux ouverts dans Studio.

python -P .claude/skills/tester-studio/verifier_code.py            fichiers modifiés par rapport à main
python -P .claude/skills/tester-studio/verifier_code.py --tout     tous les scripts (avant de publier)
python -P .claude/skills/tester-studio/verifier_code.py a.luau b.luau

Lancer depuis la racine du projet, puis exécuter la sortie dans Studio (execute_luau, mode Edit).
On compare la taille et la somme des octets, sans les retours chariot.
"""

import json
import subprocess
import sys
from pathlib import Path


def git(*args):
    return subprocess.run(["git", *args], capture_output=True, text=True, check=True).stdout.splitlines()


def mounts(node, path=()):
    """(dossier du disque, chemin dans Studio), d'après default.project.json."""
    if "$path" in node:
        yield node["$path"], path
    for name, child in node.items():
        if not name.startswith("$"):
            yield from mounts(child, (*path, name))


def studio_path(file, folders):
    for folder, base in folders:
        if file.startswith(folder + "/"):
            parts = file[len(folder) + 1 :].removesuffix(".luau").split("/")
            parts[-1] = parts[-1].removesuffix(".server").removesuffix(".client")
            if parts[-1] == "init":
                parts.pop()
            return [*base, *parts]
    return None


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    folders = list(mounts(json.loads(Path("default.project.json").read_text(encoding="utf-8"))["tree"]))
    args = [a.replace("\\", "/") for a in sys.argv[1:]]
    if args == ["--tout"]:
        files = git("ls-files", *[f for f, _ in folders])
    elif args:
        files = args
    else:
        files = git("diff", "--name-only", "main") + git("ls-files", "--others", "--exclude-standard")

    rows = []
    for file in files:
        path = studio_path(file, folders) if file.endswith(".luau") else None
        if path and Path(file).is_file():
            data = Path(file).read_bytes().replace(b"\r", b"")
            rows.append(f'\t{{"{"/".join(path)}", {len(data)}, {sum(data) % 2**32}}},')
    if not rows:
        print("-- aucun script à comparer (donner des fichiers, ou --tout)")
        return

    print("local files = {")
    print("\n".join(rows))
    print("""}
local bad = {}
for _, file in files do
	local node: any = game
	for name in file[1]:gmatch("[^/]+") do
		node = node and node:FindFirstChild(name)
	end
	if not node then
		table.insert(bad, "ABSENT " .. file[1])
	else
		local source = node.Source:gsub("\\r", "")
		local sum = 0
		for i = 1, #source do
			sum = (sum + source:byte(i)) % 2^32
		end
		if #source ~= file[2] or sum ~= file[3] then
			table.insert(bad, "DIFFÉRENT " .. file[1])
		end
	end
end
return if #bad == 0 then `À JOUR : {#files} scripts` else table.concat(bad, "\\n")""")


main()

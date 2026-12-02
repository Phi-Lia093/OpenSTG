"""Inventory the source tree: what is in it, and what depends on what.

The next piece of work is abstraction and the removal of what is duplicated, and neither can be planned
without knowing what every file is for and which files speak to which. This prints that, so the document
that follows is written from evidence rather than from names.

    python tools/src_inventory.py [--json]
"""

import json
import re
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"

INCLUDE = re.compile(r'^\s*#include\s+"([^"]+)"')
DECL = re.compile(r"^(?:[A-Za-z_][\w:<>,*&\s]*?)\b([A-Za-z_]\w*)\s*\(")
TYPE = re.compile(r"^(?:struct|class|enum|union|namespace)\s+([A-Za-z_]\w*)")


def scan(path: Path):
    text = path.read_text(encoding="utf-8", errors="replace")
    includes = [m.group(1) for m in (INCLUDE.match(line) for line in text.splitlines()) if m]
    types, functions = [], []
    depth = 0
    for line in text.splitlines():
        stripped = line.strip()
        if depth == 0:
            found = TYPE.match(stripped)
            if found:
                types.append(found.group(1))
            elif stripped and not stripped.startswith(("//", "#", "*", "}", "{")):
                found = DECL.match(stripped)
                if found and found.group(1) not in ("if", "for", "while", "switch", "return"):
                    functions.append(found.group(1))
        depth += line.count("{") - line.count("}")
        depth = max(0, depth)
    return {
        "lines": text.count("\n") + 1,
        "includes": includes,
        "types": types,
        "functions": functions[:14],
    }


def main() -> int:
    files = sorted(p for p in SRC.rglob("*") if p.is_file() and p.suffix in (".cpp", ".hpp", ".h"))
    inventory = {}
    included_by = defaultdict(list)
    for path in files:
        key = str(path.relative_to(SRC)).replace("\\", "/")
        info = scan(path)
        inventory[key] = info
        for include in info["includes"]:
            if include.startswith(("core/", "game/", "script/", "ui/", "audio/", "render/",
                                   "data/", "support/")):
                included_by[include].append(key)

    if "--json" in sys.argv:
        print(json.dumps(inventory, indent=1))
        return 0

    print(f"{len(files)} files, {sum(i['lines'] for i in inventory.values())} lines\n")
    for key, info in inventory.items():
        users = included_by.get(key, [])
        head = f"{key:44} {info['lines']:6}"
        print(head)
        if info["types"]:
            print(f"    types     {', '.join(info['types'][:6])}")
        if info["functions"]:
            print(f"    declares  {', '.join(info['functions'][:8])}")
        if users:
            print(f"    used by   {', '.join(sorted(users)[:6])}{' …' if len(users) > 6 else ''}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

"""How much of the game a standalone ECL interpreter would have to link.

The plan is to run the original interpreter side by side with the Lua one and compare instruction
sequences. That needs the original to compile outside the game, which means the types it names have
to be available without the managers behind them.

This measures that: the headers the interpreter's own file includes, and what those headers reach.
What matters is not the count but whether the reach is shallow -- a struct's fields, not the systems
that fill them.

    python test/host_scope.py
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
INCLUDE = re.compile(r'#include\s+"([^"]+)"')


def reach(start: Path) -> dict[str, int]:
    """Header path -> how deeply it sits in the include graph."""
    seen: dict[str, int] = {}
    queue = [(start, 0)]
    while queue:
        path, depth = queue.pop(0)
        if str(path) in seen:
            continue
        seen[str(path)] = depth
        if depth > 6 or not path.exists():
            continue
        for match in INCLUDE.finditer(path.read_text(encoding='utf-8', errors='replace')):
            queue.append((ROOT / 'src' / match.group(1), depth + 1))
    return seen


def main() -> int:
    target = ROOT / 'src/script/EclManager.cpp'
    text = target.read_text(encoding='utf-8')
    direct = [ROOT / 'src' / name for name in INCLUDE.findall(text)]

    print(f'{target.name} includes {len(direct)} headers directly\n')

    everything: dict[str, int] = {}
    for header in direct:
        for path, depth in reach(header).items():
            if path not in everything or everything[path] > depth:
                everything[path] = depth

    print(f'the transitive closure is {len(everything)} headers')
    by_depth: dict[int, int] = {}
    for depth in everything.values():
        by_depth[depth] = by_depth.get(depth, 0) + 1
    for depth in sorted(by_depth):
        print(f'  depth {depth}: {by_depth[depth]}')

    print('\nthe ones it reaches at depth 0 or 1:')
    for path, depth in sorted(everything.items(), key=lambda kv: (kv[1], kv[0])):
        if depth <= 1:
            print(f'  {depth}  {path.removeprefix(str(ROOT / "src") + "/")}')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())

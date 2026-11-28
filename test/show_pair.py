"""Show both sequences for one subroutine side by side, to see where they part."""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))

from compare_run import trace_sequence, lua_sequence

def main() -> int:
    sub = int(sys.argv[1]) if len(sys.argv) > 1 else 9
    trace = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / 'build/run/ecltrace-stage3.txt'
    stage = Path(sys.argv[3]) if len(sys.argv) > 3 else ROOT / 'test/ecldata3_lua.lua'
    difficulty = sys.argv[4] if len(sys.argv) > 4 else '3'

    import re
    counts = {}
    for line in trace.read_text(encoding='utf-8', errors='replace').splitlines():
        match = re.match(rf'run enemy=(\S+) sub={sub} ', line)
        if match:
            counts[match.group(1)] = counts.get(match.group(1), 0) + 1
    enemy = max(counts, key=counts.get)

    traced = trace_sequence(trace, enemy, sub)
    lua = lua_sequence(stage, sub, 20000, int(difficulty))

    print(f'sub {sub}, enemy {enemy}')
    print(f'{"trace":>34} | lua')
    for index in range(min(20, max(len(traced), len(lua)))):
        left = str(traced[index]) if index < len(traced) else ''
        right = str(lua[index]) if index < len(lua) else ''
        mark = '  ' if left and right and traced[index][3] == lua[index][2] else '>>'
        print(f'{mark} {left:32} | {right}')
    return 0


if __name__ == '__main__':
    sys.exit(main())

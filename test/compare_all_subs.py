"""Compare every subroutine the trace covers against the Lua conversion of it.

One run of a stage exercises whatever the player happened to meet; this checks all of it at once
rather than one subroutine at a time, and reports per subroutine so a fault can be traced to the one
that has it.

The comparison is the same one test_ecl_vm.py makes: the game's trace of one enemy's life, against
the instructions the Lua description reports, in order, with the same names and the same clock.

    python test/compare_all_subs.py [stage] [steps]
"""

from __future__ import annotations

import re
import struct
import subprocess
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))

import ecl_to_lua_flow
from test_ecl_vm import load_trace, names_of

DRIVER = ROOT / '.tools/ecl-vm-test/driver.exe'
RUNNER = ROOT / 'test/vm/ecl_runner.lua'
TRACE = ROOT / 'build/run/ecltrace.txt'


def subroutines_in_trace(trace: Path) -> dict[int, dict[str, int]]:
    """For each subroutine, how many times each enemy ran it."""
    found: dict[int, dict[str, int]] = {}
    for line in trace.read_text(encoding='utf-8', errors='replace').splitlines():
        match = re.match(r'run enemy=(\S+) sub=(\d+)', line)
        if match:
            sub = int(match.group(2))
            enemy = match.group(1)
            found.setdefault(sub, {})
            found[sub][enemy] = found[sub].get(enemy, 0) + 1
    return found


def best_enemy(trace: Path, sub: int, enemies: dict[str, int]) -> tuple[str, list]:
    """The enemy whose single life of this subroutine ran furthest."""
    best = (None, [])
    for enemy in enemies:
        sequence = load_trace(trace, enemy, sub)
        if len(sequence) > len(best[1]):
            best = (enemy, sequence)
    return best


def run_lua(stage: Path, sub: int, steps: str, difficulty: str = '0') -> list[str] | None:
    result = subprocess.run([str(DRIVER), str(RUNNER), str(stage), str(sub), steps, difficulty],
                            capture_output=True, text=True, timeout=120)
    if result.returncode != 0:
        return None
    return result.stdout.splitlines()


def main() -> int:
    stage = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'test/stage1_generated.lua'
    steps = sys.argv[2] if len(sys.argv) > 2 else '600'

    if not TRACE.exists():
        print(f'no trace at {TRACE}')
        return 1
    if not stage.exists():
        print(f'no converted stage at {stage}; write it with test/ecl_to_lua_flow.py')
        return 1

    names = names_of()
    covered = subroutines_in_trace(TRACE)

    print(f'{len(covered)} subroutines in the trace, {stage.name} to compare against\n')

    agreed = 0
    differed = []
    missing = []
    by_difficulty = Counter()
    settled = {}

    for sub in sorted(covered):
        enemy, sequence = best_enemy(TRACE, sub, covered[sub])
        if not sequence:
            continue

        trace_names = [(names.get(opcode, str(opcode)), time) for _, opcode, time in sequence]

        best = None
        for difficulty in range(4):
            lines = run_lua(stage, sub, steps, str(difficulty))
            if lines is None:
                continue
            lua_names = []
            for line in lines:
                match = re.match(r't=(\d+) (\w+)', line)
                if match:
                    lua_names.append((match.group(2), int(match.group(1))))
            common = min(len(trace_names), len(lua_names))
            first_difference = None
            for index in range(common):
                if trace_names[index] != lua_names[index]:
                    first_difference = (index, trace_names[index], lua_names[index])
                    break
            whole = first_difference is None and len(lua_names) >= len(trace_names)
            score = common if first_difference is None else first_difference[0]
            if best is None or score > best[0] or (whole and not best[3]):
                best = (score, difficulty, lua_names, whole, first_difference)

        if best is None:
            missing.append((sub, 'the Lua runner could not run it at any difficulty'))
            continue

        score, difficulty, lua_names, whole, first_difference = best
        settled[sub] = difficulty
        if whole:
            agreed += 1
            by_difficulty[difficulty] += 1
        else:
            differed.append((sub, len(sequence), len(lua_names), first_difference, difficulty))

    print(f'agreed:   {agreed}')
    print(f'differed: {len(differed)}')
    print(f'could not run: {len(missing)}')
    if by_difficulty:
        # Which difficulty a subroutine agrees on says which one the trace was played at; the one
        # most of them agree on is the answer, and a subroutine that only agrees at another one is
        # worth looking at.
        print(f'  agreed at difficulty (Easy 0 .. Lunatic 3): {dict(by_difficulty)}')

    if differed:
        print('\nthe ones that differ (sub, trace length, lua length, first difference, difficulty):')
        for entry in differed[:25]:
            sub, tn, ln, diff, difficulty = entry
            print(f'  sub {sub:3}  trace {tn:6} lua {ln:6}  difficulty {difficulty}  {diff}')

    if missing:
        print('\ncould not run:')
        for sub, why in missing[:10]:
            print(f'  sub {sub}: {why}')

    return 0 if not differed and not missing else 1


if __name__ == '__main__':
    sys.exit(main())

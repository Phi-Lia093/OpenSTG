"""Compare one execution of a stage against the Lua conversion, calls and all.

A subroutine's offsets are measured from its own start, and a call begins again at zero, so a
sequence has to say which subroutine each instruction belongs to. Both sides do: the game's trace
carries the subroutine it is running, and the Lua report carries the one it is in.

The whole call tree is compared, not one subroutine at a time. That matters because a subroutine
entered by a call reads registers the caller put there -- a counter a wave sets before calling the
subroutine that counts it down -- and a comparison that starts the callee alone sees them as zero and
finds a difference that is not there.

    python test/compare_run.py --difficulty 1 --sub 1
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))

from test_ecl_vm import names_of

DRIVER = ROOT / '.tools/ecl-vm-test/driver.exe'
RUNNER = ROOT / 'test/vm/ecl_runner.lua'

RUN_LINE = re.compile(r'run enemy=(\S+) sub=(\d+) depth=(\d+) t=(\d+)')
INSTR_LINE = re.compile(r'\s+instr enemy=(\S+) \+(\d+) id=(-?\d+) time=(\d+)')
LUA_LINE = re.compile(r's=(-?\d+) depth=(\d+) t=(\d+) (\w+)')


def trace_sequence(trace: Path, enemy: str, root_sub: int) -> list[tuple[int, int, int, str]]:
    """One execution of `root_sub` by `enemy`, calls included, as (sub, offset, time, name).

    An instruction belongs to this execution only while the runner is inside this subroutine or one
    it called. A `run` line naming a subroutine that is neither means the address has been reused,
    and recording stops -- which is also what a second entry to the root subroutine means.
    """
    names = names_of()
    sequence = []
    # The subroutine whose instructions are being added, and how deep the root was when it began.
    current = None
    root_depth = None
    entered = False
    in_tree = False

    with trace.open(encoding='utf-8', errors='replace') as handle:
        for line in handle:
            run = RUN_LINE.match(line)
            if run:
                if run.group(1) != enemy:
                    continue
                sub, depth, clock = int(run.group(2)), int(run.group(3)), int(run.group(4))

                if depth == 0:
                    # A top-level entry. The root is only entered here, and only once.
                    if sub != root_sub:
                        if entered:
                            break
                        current = None
                        continue
                    tick = re.search(r'instr=\+(\d+)', line)
                    if entered and clock == 0 and tick and int(tick.group(1)) == 0:
                        break
                    entered = True
                    root_depth = depth
                    in_tree = True
                    current = sub
                    continue

                # Deeper: a call, which belongs to this execution if the root was running.
                if not in_tree:
                    current = None
                    continue
                current = sub
                continue

            instr = INSTR_LINE.match(line)
            if not instr or current is None or instr.group(1) != enemy:
                continue
            sequence.append((current, int(instr.group(2)), int(instr.group(4)),
                             names.get(int(instr.group(3)), str(instr.group(3)))))
    return sequence


def lua_sequence(stage: Path, sub: int, steps: int, difficulty: int,
                 seed: int = 0) -> list | None:
    result = subprocess.run([str(DRIVER), str(RUNNER), str(stage), str(sub), str(steps),
                             str(difficulty), str(seed)], capture_output=True, text=True,
                            timeout=300)
    if result.returncode != 0:
        return None
    out = []
    for line in result.stdout.splitlines():
        match = LUA_LINE.match(line.strip())
        if match:
            out.append((int(match.group(1)), int(match.group(3)), match.group(4)))
    return out


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument('--trace', default=str(ROOT / 'build/run/ecltrace.txt'))
    parser.add_argument('--stage', default=str(ROOT / 'test/stage1_generated.lua'))
    parser.add_argument('--difficulty', type=int, default=1, help='Easy 0 .. Lunatic 3')
    parser.add_argument('--steps', type=int, default=4000)
    parser.add_argument('--sub', type=int, default=1)
    parser.add_argument('--seed', type=int, default=0,
                        help="the generator's seed the recording was played with")
    parser.add_argument('--show', type=int, default=0)
    args = parser.parse_args()

    trace = Path(args.trace)
    stage = Path(args.stage)

    # The enemy that ran the subroutine most is the one the trace says most about.
    counts: dict[str, int] = {}
    for line in trace.read_text(encoding='utf-8', errors='replace').splitlines():
        run = RUN_LINE.match(line)
        if run and int(run.group(2)) == args.sub:
            counts[run.group(1)] = counts.get(run.group(1), 0) + 1
    if not counts:
        print(f'no enemy ran sub {args.sub}')
        return 1
    enemy = max(counts, key=counts.get)

    traced = trace_sequence(trace, enemy, args.sub)
    lua = lua_sequence(stage, args.sub, args.steps, args.difficulty, args.seed)
    if lua is None:
        print('the Lua runner failed to run it')
        return 1

    print(f'sub {args.sub}, enemy {enemy}, difficulty {args.difficulty}')
    print(f'trace: {len(traced)} instructions, lua: {len(lua)} instructions')

    # The trace carries (sub, offset, time); the Lua carries (sub, time) with the name. Compare by
    # position, which the two must agree on if the sequence is the same.
    pairs = min(len(traced), len(lua))
    differences = []
    for index in range(pairs):
        _, _, trace_time, trace_name = traced[index]
        lua_sub, lua_time, lua_name = lua[index]
        if trace_name != lua_name or trace_time != lua_time or traced[index][0] != lua_sub:
            differences.append((index, traced[index][:1] + (trace_time, trace_name),
                                (lua_sub, lua_time, lua_name)))
            if len(differences) >= 10:
                break

    if args.show:
        print('\ntrace:')
        for item in traced[:args.show]:
            print('  ', item)
        print('\nlua:')
        for item in lua[:args.show]:
            print('  ', item)

    if differences:
        print(f'\n{len(differences)} differences in the first {pairs}:')
        for index, want, got in differences:
            print(f'  [{index}] trace {want}  lua {got}')
        return 1

    if len(lua) < len(traced):
        print(f'\nthe Lua stopped early: {len(lua)} of {len(traced)}')
        return 1

    print(f'\nPASS: {pairs} instructions agree, including the subroutines they called')
    return 0


if __name__ == '__main__':
    sys.exit(main())

"""Compare a run of a stage against the Lua conversion of it, call tree and all.

A subroutine call changes which subroutine is running, and the trace says so on every line. Comparing
the caller alone leaves a hole where the callee was; comparing everything at one address mixes
lives together. So the sequence is keyed by the subroutine as well as the offset: `(5, +40)` is
instruction +40 of subroutine 5, whoever called it.

    python test/compare_run.py --trace build/run/ecltrace.txt --stage test/stage1_generated.lua \\
        --difficulty 1 --sub 20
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


def trace_runs(trace: Path) -> dict[tuple[str, int], list]:
    """Every execution in the trace, keyed by (enemy, subroutine), as a sequence of instructions.

    Each is `(sub, offset, opcode, time)`. The subroutine is part of the key because an
    instruction's offset is measured from its own subroutine: the same offset means different
    things in different subroutines, and a call's callee starts again at zero.
    """
    runs: dict[tuple[str, int], list] = {}
    current = None
    with trace.open(encoding='utf-8', errors='replace') as handle:
        for line in handle:
            run = RUN_LINE.match(line)
            if run:
                current = (run.group(1), int(run.group(2)), int(run.group(3)))
                key = (current[0], current[1])
                runs.setdefault(key, [])
                continue
            instr = INSTR_LINE.match(line)
            if instr and current and instr.group(1) == current[0]:
                key = (current[0], current[1])
                runs.setdefault(key, []).append(
                    (current[1], int(instr.group(2)), int(instr.group(3)), int(instr.group(4))))
            elif instr:
                current = None
    return runs


def first_life(sequence: list) -> list:
    """One execution, up to where it begins again."""
    out = []
    for entry in sequence:
        if out and entry[1] == 0 and entry[3] == 0 and len(out) > 1:
            break
        out.append(entry)
    return out


def lua_run(stage: Path, sub: int, steps: int, difficulty: int) -> list[tuple[int, int, int]] | None:
    result = subprocess.run([str(DRIVER), str(RUNNER), str(stage), str(sub), str(steps),
                             str(difficulty)], capture_output=True, text=True, timeout=180)
    if result.returncode != 0:
        return None
    out = []
    for line in result.stdout.splitlines():
        match = re.match(r't=(\d+) (\w+)', line)
        if match:
            out.append((match.group(2), int(match.group(1))))
    return out


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument('--trace', default=str(ROOT / 'build/run/ecltrace.txt'))
    parser.add_argument('--stage', default=str(ROOT / 'test/stage1_generated.lua'))
    parser.add_argument('--difficulty', type=int, default=1, help='Easy 0 .. Lunatic 3')
    parser.add_argument('--steps', type=int, default=3000)
    parser.add_argument('--sub', type=int, default=None)
    parser.add_argument('--show', type=int, default=0, help='print this many lines of each')
    args = parser.parse_args()

    names = names_of()
    runs = trace_runs(Path(args.trace))
    stage = Path(args.stage)

    targets = [args.sub] if args.sub is not None else sorted({key[1] for key in runs})
    print(f'comparing {len(targets)} subroutines at difficulty {args.difficulty}\n')

    agreed = []
    differed = []
    unrunnable = []

    for sub in targets:
        candidates = [(enemy, seq) for (enemy, key_sub), seq in runs.items() if key_sub == sub]
        if not candidates:
            continue
        # The execution that ran furthest is the one that shows most of the subroutine.
        enemy, raw = max(candidates, key=lambda item: len(item[1]))
        sequence = first_life(raw)

        lua = lua_run(stage, sub, args.steps, args.difficulty)
        if lua is None:
            unrunnable.append(sub)
            continue

        traced = [(names.get(opcode, str(opcode)), time) for _, _, opcode, time in sequence]
        common = min(len(traced), len(lua))
        difference = None
        for index in range(common):
            if traced[index] != lua[index]:
                difference = (index, traced[index], lua[index])
                break

        if difference is None and len(lua) >= len(traced):
            agreed.append(sub)
        else:
            differed.append((sub, len(traced), len(lua), difference))

        if args.show and sub == args.sub:
            print(f'trace ({len(traced)} lines):')
            for item in traced[:args.show]:
                print('  ', item)
            print(f'lua ({len(lua)} lines):')
            for item in lua[:args.show]:
                print('  ', item)

    print(f'agreed:   {len(agreed)}  {agreed}')
    print(f'differed: {len(differed)}')
    for sub, tn, ln, diff in differed:
        print(f'  sub {sub:3}  trace {tn:6} lua {ln:6}  {diff}')
    if unrunnable:
        print(f'could not run: {unrunnable}')
    return 0 if not differed and not unrunnable else 1


if __name__ == '__main__':
    sys.exit(main())

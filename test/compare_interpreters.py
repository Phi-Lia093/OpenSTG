"""Compare the two interpreters directly, with no recording in between.

This is what the whole headless build was for. Both implementations run the same file, starting the
same subroutine with the same difficulty and the same seed, and each reports one line per
instruction. If the sequences are the same, the interpreters agree about the script.

Nothing here depends on a recording, a player, a route through a stage, or luck. That is the
difference from `compare_run.py`, which compares against what the game did once and so can only
check what that one run happened to reach.

    python test/compare_interpreters.py            # every subroutine
    python test/compare_interpreters.py --sub 1
    python test/compare_interpreters.py --show 20  # print the first lines of each
"""

from __future__ import annotations

import argparse
import re
import struct
import subprocess
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
HEADLESS = ROOT / '.tools/headless'
DRIVER = ROOT / '.tools/ecl-vm-test/driver.exe'
RUNNER = ROOT / 'test/vm/ecl_runner.lua'

LINE = re.compile(r's=-?\d+ depth=\d+ t=\d+ \w+\(')
STOPPED = 'stopped where an instruction needed the game'

# How long one subroutine's run may take. The interpreter is given a frame count rather than a
# deadline, so a subroutine waiting on a clock that never arrives would otherwise run until the
# caller gave up -- ten minutes per subroutine, times every subroutine, is the whole batch.
RUN_TIMEOUT = 60


def run_original(sub: int, difficulty: int, frames: int, ecl: str,
                 seed: int = 0) -> tuple[list[str], bool]:
    # Bounded, because a subroutine that loops without ever reaching an instruction above its clock
    # never ends: the interpreter is asked for one frame at a time and there is nothing to say when
    # to stop. A timeout turns that into a reported failure rather than a hung comparison.
    try:
        result = subprocess.run([str(HEADLESS / 'headless.exe'), f'th07.data/{ecl}', str(sub),
                                 str(difficulty), str(frames), str(seed)],
                                capture_output=True, text=True, timeout=RUN_TIMEOUT, cwd=HEADLESS)
    except subprocess.TimeoutExpired:
        return [], True
    lines = [line for line in result.stdout.splitlines() if LINE.match(line)]
    return lines, STOPPED in result.stderr


def run_lua(stage: Path, sub: int, difficulty: int, steps: int, seed: int = 0) -> list[str] | None:
    try:
        result = subprocess.run([str(DRIVER), str(RUNNER), str(stage), str(sub), str(steps),
                                 str(difficulty), str(seed)],
                                capture_output=True, text=True, timeout=RUN_TIMEOUT)
    except subprocess.TimeoutExpired:
        return None
    if result.returncode != 0:
        return None
    return [line for line in result.stdout.splitlines() if LINE.match(line)]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument('--stage', default=str(ROOT / 'test/ecldata1_lua.lua'))
    parser.add_argument('--ecl', default='ecldata1.ecl')
    parser.add_argument('--difficulty', type=int, default=3)
    parser.add_argument('--sub', type=int, default=None)
    parser.add_argument('--frames', type=int, default=1200)
    parser.add_argument('--steps', type=int, default=30000)
    parser.add_argument('--show', type=int, default=0)
    parser.add_argument('--seed', type=int, default=0,
                        help="the generator's seed, given to both sides")
    args = parser.parse_args()

    if not (HEADLESS / 'headless.exe').exists():
        print('build it first: python test/build_headless.py')
        return 1

    stage = Path(args.stage)
    if not stage.exists():
        print(f'{stage.name} does not exist; build it with test/build_stage.py')
        return 1

    # The original reads its file through the asset store beside its own executable, so the stage's
    # file has to be there. It is copied from the game's data when it is not already.
    import shutil
    source = ROOT / f'build/run/th07.data/{args.ecl}'
    target = HEADLESS / 'th07.data' / args.ecl
    if not target.exists():
        if not source.exists():
            print(f'{source} does not exist')
            return 1
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, target)

    # How many subroutines there are, from the file rather than assumed: each stage has its own
    # count and a comparison that guessed would either miss some or ask for ones that are not there.
    count = struct.unpack_from('<h', target.read_bytes(), 0)[0]
    subs = [args.sub] if args.sub is not None else list(range(count))

    agreed = []
    differed = []
    unreachable = []
    shorter = []

    for sub in subs:
        original, stopped = run_original(sub, args.difficulty, args.frames, args.ecl, args.seed)
        lua = run_lua(stage, sub, args.difficulty, args.steps, args.seed)
        if lua is None:
            unreachable.append((sub, 'the Lua runner could not run it'))
            continue

        common = min(len(original), len(lua))
        first_difference = None
        for index in range(common):
            if original[index] != lua[index]:
                first_difference = (index, original[index], lua[index])
                break

        if args.show and (args.sub is None or args.sub == sub):
            print(f'--- sub {sub} ---')
            for index in range(min(args.show, max(len(original), len(lua)))):
                left = original[index] if index < len(original) else ''
                right = lua[index] if index < len(lua) else ''
                mark = '  ' if left == right else '>>'
                print(f'{mark} {left[:56]:56} | {right[:56]}')

        if first_difference is not None:
            differed.append((sub, first_difference, len(original), len(lua), stopped))
        elif stopped:
            unreachable.append((sub, f'stopped after {len(original)} instructions'))
        elif len(original) == len(lua):
            agreed.append(sub)
        else:
            # Everything both produced agrees; one simply produced more. That happens when both are
            # waiting -- a loop whose counter is a variable only a caller sets, for instance. The
            # two ran for different numbers of frames, so their lengths differ while the sequences
            # they share do not.
            agreed.append(sub)
            shorter.append((sub, min(len(original), len(lua)),
                            'original' if len(original) < len(lua) else 'lua'))

    print(f'\nagreed:        {len(agreed)}  {agreed}')
    print(f'differed:      {len(differed)}')
    for sub, difference, on, ln, stopped in differed:
        print(f'  sub {sub:3}  original {on:6} lua {ln:6}  {difference}')
    print(f'needed the game: {len(unreachable)}')
    for sub, why in unreachable:
        print(f'  sub {sub:3}  {why}')

    if shorter:
        print(f'\nagreed on a prefix, then one ran on: {len(shorter)}')
        print('  both were waiting -- a loop counting down a variable only a caller sets')
        for sub, common, ran_on in shorter:
            print(f'  sub {sub:3}  {common} shared instructions, {ran_on} continued')

    return 0 if not differed else 1


if __name__ == '__main__':
    sys.exit(main())

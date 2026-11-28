"""Split the subroutines that failed into those whose fault is control flow and those that need the
game to say something the runner cannot know.

Control flow is what the conversion is for: jumps, loops, waits, calls. A difference in those is a
fault in the interpreter. A difference in the first instruction that draws a random number, or reads
the player's position, or that exists only because the game called this subroutine from somewhere
with registers already set, is not -- the runner has no way to be told those.

This is the judgement the comparison cannot make on its own, made once and recorded: it says which
failures still need work.
"""

import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))

# The instructions whose result depends on something outside the script: the game's state, a random
# number, or a register a caller was expected to have set.
NEEDS_THE_GAME = {
    'GET_EXIT_ANGLE', 'RAND', 'RAND_ADD', 'RAND_FLOAT', 'RAND_FLOAT_ADD', 'RAND_SIGN',
    'RAND_SIGN_FLOAT', 'VEC_FROM_ANGLE_MAG', 'GET_ANGLE_TO_PLAYER', 'GET_PLAYER_POS',
}

CONTROL = {'JUMP', 'DEC_JUMP', 'SUB_CALL', 'SUB_RET', 'END'}


def first_difference(sub: int) -> tuple[str, str] | None:
    result = subprocess.run([sys.executable, str(ROOT / 'test/compare_run.py'), '--sub', str(sub)],
                            capture_output=True, text=True, timeout=300)
    for line in result.stdout.splitlines():
        stripped = line.strip()
        if stripped.startswith('[') and 'trace' in stripped:
            return stripped
    return None


def main() -> int:
    failed = [2, 19, 20, 21, 22, 23, 24, 25, 26, 28, 31, 32, 33, 34, 35, 36, 38, 42, 43, 45]

    control_faults = []
    needs_game = []
    other = []

    for sub in failed:
        difference = first_difference(sub)
        if difference is None:
            other.append((sub, 'no compar-able output'))
            continue
        # The line looks like:  [n] trace (sub, time, 'NAME')  lua (sub, time, 'NAME')
        name_in_trace = None
        for token in ('JUMP', 'DEC_JUMP', 'SUB_CALL', 'SUB_RET', 'END', 'RAND', 'GET_EXIT_ANGLE'):
            if token in difference:
                name_in_trace = token
                break
        if name_in_trace in CONTROL:
            control_faults.append((sub, difference))
        elif name_in_trace in NEEDS_THE_GAME or (name_in_trace or '').startswith('RAND'):
            needs_game.append((sub, difference))
        else:
            other.append((sub, difference))

    print(f'failures whose first difference is a jump, call or wait: {len(control_faults)}')
    for sub, difference in control_faults:
        print(f'  sub {sub}: {difference}')

    print(f'\nfailures at an instruction that needs the game to answer: {len(needs_game)}')
    for sub, difference in needs_game:
        print(f'  sub {sub}: {difference}')

    print(f'\neverything else: {len(other)}')
    for sub, difference in other:
        print(f'  sub {sub}: {difference}')

    return 0


if __name__ == '__main__':
    sys.exit(main())

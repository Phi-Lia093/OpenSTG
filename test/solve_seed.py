"""Find the seed that makes the runner's draws agree with a trace's branches.

The generator is a sixteen-bit seed stepped by a fixed recurrence, so a run of it is a function of
the seed and the number of draws taken. A trace does not show the numbers, but it shows what the
script did with them: which branch was taken, which shot was fired.

This does not simulate the script. What it does is put every seed through the recurrence and keep
the ones whose draws would have taken the branches the trace shows -- using what the trace's first
subroutine reveals about the first few draws. With enough observed branches the set shrinks to one.

    python test/find_seed.py --sub 36 --draws 2 --expect nonzero,zero
"""

import argparse
import sys


def step(seed: int) -> int:
    value = ((seed ^ 0x9630) - 0x6553) & 0xFFFF
    return (((value & 0xC000) >> 14) + value * 4) & 0xFFFF


def random_u32(seed: int) -> tuple[int, int]:
    """One GetRandomU32: two steps, the first becoming the high half.

    Returns the value and the seed it leaves behind. The combining matters: a script's RAND takes
    this value modulo its range, and taking a single step instead would give a different number.
    """
    first = step(seed)
    second = step(first)
    return ((first << 16) | second) & 0xFFFFFFFF, second


def draw_sequence(seed: int, count: int) -> list[int]:
    values = []
    current = seed
    for _ in range(count):
        value, current = random_u32(current)
        values.append(value)
    return values


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument('--draws', type=int, default=2)
    parser.add_argument('--expect', default='',
                        help='comma separated: nonzero or zero, one per draw')
    parser.add_argument('--range', type=int, default=2,
                        help='the modulus the script applied to each draw')
    args = parser.parse_args()

    expectations = [item.strip() for item in args.expect.split(',') if item.strip()]

    candidates = []
    for seed in range(0x10000):
        values = draw_sequence(seed, args.draws)
        ok = True
        for index, expectation in enumerate(expectations):
            if index >= len(values):
                ok = False
                break
            zero = (values[index] % args.range) == 0
            if (expectation == 'zero') != zero:
                ok = False
                break
        if ok:
            candidates.append(seed)

    print(f'{len(candidates)} of 65536 seeds would take those branches')
    for seed in candidates[:10]:
        print(f'  seed {seed}: {draw_sequence(seed, args.draws)}')
    if len(candidates) > 10:
        print(f'  ... {len(candidates) - 10} more')
    return 0


if __name__ == '__main__':
    sys.exit(main())

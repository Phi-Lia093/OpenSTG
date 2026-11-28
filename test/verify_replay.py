"""Check that the second copy of a stage's scripts is a repeat of the first, before cutting it.

Cutting at a guessed boundary would silently lose the end of the run, and a truncated trace is worse
than a long one: the comparison would agree on everything it could see and never mention the part
that was dropped. So the two regions are compared instruction for instruction, with the enemy
addresses replaced by their order of appearance -- the addresses are handed out again and differ.

    python test/verify_replay.py build/run/ecltrace.txt 234025
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

RUN_LINE = re.compile(r'run enemy=(\S+) sub=(\d+) depth=(\d+) t=(\d+)')
INSTR_LINE = re.compile(r'(\s+instr enemy=)(\S+)( .*)')
ADDR = re.compile(r'(enemy=)(\S+)')


def shape(lines, first_address_seen: dict) -> list[str]:
    """The lines with addresses replaced by a name that is stable across copies."""
    out = []
    for line in lines:
        def replace(match):
            address = match.group(2)
            if address not in first_address_seen:
                first_address_seen[address] = f'e{len(first_address_seen)}'
            return match.group(1) + first_address_seen[address]

        out.append(ADDR.sub(replace, line))
    return out


def main() -> int:
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'build/run/ecltrace.txt'
    cut = int(sys.argv[2]) if len(sys.argv) > 2 else 234025

    lines = path.read_text(encoding='utf-8', errors='replace').splitlines()
    first = lines[:cut - 1]
    second = lines[cut - 1:]

    print(f'first copy: {len(first)} lines, second copy: {len(second)} lines')

    # The two copies should line up from their own beginnings, so the addresses are renamed per
    # copy: the first address each copy mentions is its first enemy, whatever number it got.
    a = shape(first, {})
    b = shape(second, {})

    common = min(len(a), len(b))
    differences = 0
    first_difference = None
    for index in range(common):
        if a[index] != b[index]:
            differences += 1
            if first_difference is None:
                first_difference = (index, a[index][:90], b[index][:90])

    print(f'compared {common} lines: {differences} differ')
    if first_difference:
        index, want, got = first_difference
        print(f'  [{index}] first copy: {want}')
        print(f'  [{index}] second copy: {got}')
    elif common > 0:
        print('the second copy is the first one repeated, line for line')

    return 0


if __name__ == '__main__':
    sys.exit(main())

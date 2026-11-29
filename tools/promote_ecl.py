"""Promote a stage's Lua from the test build into assets/, where it becomes the source.

The generator in test/ produced this file, and two subroutines were then written by hand because
the generator could not express them. From here on the file is the source: it is read by the game,
not rebuilt from the binary, and an edit to it is an edit to the game's scripts.

The header says where the file came from and what was hand-written, so that a reader knows which
parts carry a comment explaining a choice and which were transcribed mechanically.

    python tools/promote_ecl.py 1
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def main() -> int:
    stage = sys.argv[1] if len(sys.argv) > 1 else '1'
    source = ROOT / f'test/ecldata{stage}_lua.lua'
    if not source.exists():
        print(f'{source.name} does not exist; build it with test/build_stage.py first')
        return 1

    text = source.read_text(encoding='utf-8')

    # The subroutines the test build marked as hand-written, so the header can say so.
    hand = sorted({int(m.group(1)) for m in re.finditer(r'-- \[(\d+)\] written by hand', text)})
    total = len(set(re.findall(r'^\s*\[(\d+)\] = function', text, re.M)))

    header = [
        f'-- Stage {stage} enemy scripts, as Lua.',
        '--',
        f'-- {total} subroutines. Each is one script a enemy runs: a run of instructions, waits, and',
        '-- jumps written as loops and conditions over a clock.',
        '--',
        '-- Two things about the form, which the whole file relies on:',
        '--',
        '--   e:at(t)      waits for the script clock to reach t. The instructions of one time are a',
        '--                run of calls between two of these.',
        '--',
        '--   e:compare(a, op, b, name, isFloat)',
        '--                a conditional jump as a value. The block it guards runs when the',
        '--                comparison does *not* hold, because the jump happens when it does.',
        '--',
        '-- A jump is not written as a jump: Lua has no cursor to move. A backwards one becomes a',
        '-- loop, a forwards one the middle of an if/else, and the instruction itself is reported',
        '-- with e:jumped so that the sequence stays comparable with the game\'s own.',
        '--',
        '-- Instructions a difficulty does not reach are written e:only(mask).NAME(...): the',
        '-- instruction is reported either way, and takes effect only where its mask says.',
    ]
    if hand:
        header.append('--')
        header.append('-- Written by hand rather than generated, because the generator mis-nests them:')
        header.append('--   ' + ', '.join(str(n) for n in hand))
    header.append('')

    body = text
    # Drop the test build's own header; the loops keep working without it.
    body = re.sub(r'\A(--[^\n]*\n)+', '', body)

    target = ROOT / 'assets/ecl' / f'ecldata{stage}.lua'
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text('\n'.join(header) + body, encoding='utf-8')

    print(f'{target.relative_to(ROOT)}: {total} subroutines'
          + (f', {len(hand)} hand-written ({", ".join(map(str, hand))})' if hand else ''))
    return 0


if __name__ == '__main__':
    sys.exit(main())

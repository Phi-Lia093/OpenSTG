"""Turn a trace into one enemy's sequence of executed instructions.

The trace records every instruction executed for every enemy. For a comparison one enemy is
enough: the point is to check that running the same subroutine produces the same instructions in
the same order, and one enemy is a clean statement of that.

    python test/trace_sequence.py build/run/ecltrace.txt [enemy]
"""

import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

path = Path(sys.argv[1] if len(sys.argv) > 1 else ROOT / 'build/run/ecltrace.txt')
wanted = sys.argv[2] if len(sys.argv) > 2 else None
text = path.read_text(encoding='utf-8', errors='replace')

# Who ran what, so the busiest enemy can be picked when none is named.
counts = Counter()
for line in text.splitlines():
    run = re.match(r'run enemy=(\S+) sub=(\d+)', line)
    if run:
        counts[(run.group(1), int(run.group(2)))] += 1

print('enemies in the trace:')
for (enemy, sub), count in counts.most_common(6):
    print(f'  {enemy}  sub {sub}  {count} calls')

if wanted is None:
    wanted = counts.most_common(1)[0][0][0]
    print(f'\nusing {wanted}')

print(f'\ninstructions executed by {wanted}:')

sequence = []
for line in text.splitlines():
    match = re.match(r'\s+instr enemy=(\S+) \+(\d+) id=(-?\d+) time=(\d+)', line)
    if match and match.group(1) == wanted:
        sequence.append((int(match.group(2)), int(match.group(3)), int(match.group(4))))

print(f'{len(sequence)} instructions\n')
for offset, opcode, time in sequence[:40]:
    print(f'  +{offset:4}  id={opcode:3}  time={time}')
if len(sequence) > 40:
    print(f'  ... {len(sequence) - 40} more')

# The distinct opcodes, which is what the Lua has to cover.
opcodes = sorted({opcode for _, opcode, _ in sequence})
print(f'\ndistinct opcodes: {opcodes}')

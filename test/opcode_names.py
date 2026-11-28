"""Name the opcodes correctly, honouring explicit values in the enum.

The enum mixes implicit and explicit numbering, and counting entries in order gets the numbers
wrong wherever an explicit value appears. This reads it the way the compiler does.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
header = (ROOT / 'src/script/EclManager.hpp').read_text(encoding='utf-8')
block = header[header.find('enum EclOpcode'):]
block = block[:block.find('};')]

names = {}
value = 0
for match in re.finditer(r'^\s*(ECL_\w+)\s*(?:=\s*(-?\d+))?\s*,', block, re.M):
    if match.group(2) is not None:
        value = int(match.group(2))
    names[value] = match.group(1)[4:]
    value += 1

if len(sys.argv) > 1:
    for number in (int(x) for x in sys.argv[1:]):
        print(number, names.get(number, '?'))
else:
    for number in sorted(names):
        print(f'{number:4} {names[number]}')
